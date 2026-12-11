extends RefCounted

## 1.2 WP3→WP4 桥接层：把 map_generator 的语义网格变成主流程可以直接使用的世界数据。
## 这一层只做换算与校验，不创建 Node、不绘制：main.gd 负责按 wall_rects 绘制，
## 按 blockers / resolve / line_clear 做碰撞与寻路，按 spawn / device / pad 落位。
## 预案 54.2：生成结果必须带 generator_version 与 layout_hash，才能复现同一张图。

const MapGenerator = preload("res://systems/map_generator.gd")
const MapChunks = preload("res://systems/map_chunks.gd")
const MapNavigation = preload("res://systems/map_navigation.gd")

const SCHEMA_VERSION := 1
## 生成规则一改就必须 +1：否则旧种子会被当成"同一张图"，复现结论失效。
const GENERATOR_VERSION := 1

## 世界尺度：4×3 个模块 × 8 格 × 50 px = 1600×1200，与 main.gd 的 MAP 完全重合，
## 这样接入布局不需要改镜头、不需要改旧模式的场地尺寸。
const CELL := 50.0
const CHUNKS_X := 4
const CHUNKS_Y := 3
const WIDTH := 32
const HEIGHT := 24

const THEMES := {
	"industrial": {"name": "废弃工业区", "floor": "131722", "wall": "2b3442", "edge": "5d7186"},
	"wastes": {"name": "灰烬荒原", "floor": "1a120d", "wall": "3a2a20", "edge": "8b5f3c"},
	"rift": {"name": "裂隙带", "floor": "10101f", "wall": "262043", "edge": "6b5ab5"},
	"city": {"name": "失控城区", "floor": "161310", "wall": "3d3428", "edge": "a08a5f"},
}
const DEFAULT_THEME := {"name": "未知区域", "floor": "101522", "wall": "232a36", "edge": "5b6a80"}

## 每张图自己的模块配比：工业区是厂房（房间为主），城区是街区（路口更密、房间更碎）。
## 不写在 map_generator 里，是因为「哪张图长什么样」属于地图层，不是生成器规则。
const MAP_WEIGHTS := {
	"city": {"facility_room": 2, "crossroads": 2},
}


static func theme_for(map_id: String) -> Dictionary:
	return THEMES.get(map_id, DEFAULT_THEME)


## 生成一局的布局。失败时退回"全开放"布局并把失败原因留在 problems 里，
## 而不是让一局游戏在软锁地图上开始。
static func build(map_id: String, seed_value: int) -> Dictionary:
	var layout := MapGenerator.generate(seed_value, CHUNKS_X, CHUNKS_Y, MAP_WEIGHTS.get(map_id, {}))
	_seal_border(layout)
	var problems := MapNavigation.validate_navigation(layout, [])
	var data := _pack(map_id, seed_value, layout, problems.is_empty())
	if not problems.is_empty():
		# 首次校验失败：保留失败原因，改用全开放布局保证可开局。
		layout = open_fallback(layout)
		data = _pack(map_id, seed_value, layout, true)
		data["problems"] = problems
		data["fallback"] = true
	return data


## 备用布局：清空全部阻挡，只保留三类锚点。用于生成失败或校验失败的对局。
static func open_fallback(layout: Dictionary) -> Dictionary:
	var out := layout.duplicate(true)
	var width := int(out.get("width", WIDTH))
	var height := int(out.get("height", HEIGHT))
	var rows: Array = []
	for _y in range(height):
		rows.append(".".repeat(width))
	for p in out.get("spawn_points", []):
		_set_cell(rows, p, "S")
	for p in out.get("interaction_points", []):
		_set_cell(rows, p, "?")
	for p in out.get("extraction_points", []):
		_set_cell(rows, p, "?")
	out["cells"] = rows
	out["fallback"] = true
	return out


static func _set_cell(rows: Array, cell: Vector2i, ch: String) -> void:
	if cell.y < 0 or cell.y >= rows.size():
		return
	var row := str(rows[cell.y])
	if cell.x < 0 or cell.x >= row.length():
		return
	rows[cell.y] = row.substr(0, cell.x) + ch + row.substr(cell.x + 1)


## 地图最外圈一律封成墙：模块在边缘会开出朝虚空的门口，走进去只能撞 MAP 边界。
static func _seal_border(layout: Dictionary) -> void:
	var cells: Array = layout.get("cells", [])
	if cells.is_empty():
		return
	var width := int(layout.get("width", WIDTH))
	for y in range(cells.size()):
		var row := str(cells[y])
		if y == 0 or y == cells.size() - 1:
			cells[y] = "#".repeat(width)
			continue
		if row.length() >= 2:
			cells[y] = "#" + row.substr(1, row.length() - 2) + "#"
	layout["cells"] = cells


static func _pack(map_id: String, seed_value: int, layout: Dictionary, valid: bool) -> Dictionary:
	var blockers := {}
	var rects: Array = []
	var edges: Array = []
	var cells: Array = layout.get("cells", [])
	var width := int(layout.get("width", WIDTH))
	var height := int(layout.get("height", HEIGHT))
	for y in range(cells.size()):
		var row := str(cells[y])
		var run_start := -1
		for x in range(row.length()):
			var blocked := MapChunks.semantic_of(row.substr(x, 1)) == MapChunks.SEM_BLOCKING
			if blocked:
				blockers[_key(Vector2i(x, y))] = true
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				rects.append(_run_rect(run_start, x - 1, y))
				run_start = -1
		if run_start >= 0:
			rects.append(_run_rect(run_start, row.length() - 1, y))
	# 只描外墙边：相邻墙块之间不画线，否则整面墙会布满格线接缝。
	for y in range(height):
		for x in range(width):
			if not blockers.has(_key(Vector2i(x, y))):
				continue
			var left := float(x) * CELL
			var top := float(y) * CELL
			var right := left + CELL
			var bottom := top + CELL
			if not blockers.has(_key(Vector2i(x, y - 1))):
				edges.append([Vector2(left, top), Vector2(right, top)])
			if not blockers.has(_key(Vector2i(x, y + 1))):
				edges.append([Vector2(left, bottom), Vector2(right, bottom)])
			if not blockers.has(_key(Vector2i(x - 1, y))):
				edges.append([Vector2(left, top), Vector2(left, bottom)])
			if not blockers.has(_key(Vector2i(x + 1, y))):
				edges.append([Vector2(right, top), Vector2(right, bottom)])
	var spawn_points: Array = layout.get("spawn_points", [])
	var spawn := cell_center(spawn_points[0]) if not spawn_points.is_empty() else Vector2(CELL * 0.5, CELL * 0.5)
	var pad := spawn
	var extractions: Array = layout.get("extraction_points", [])
	if not extractions.is_empty():
		pad = cell_center(extractions[0])
	var device := _pick_device(layout, spawn, pad)
	var theme := theme_for(map_id)
	var rooms := _rooms(layout)
	var facilities := _facility_spots(layout, rooms, spawn)
	return {
		"schema_version": SCHEMA_VERSION,
		"generator_version": GENERATOR_VERSION,
		"map_id": map_id,
		"seed": seed_value,
		"layout_hash": layout_hash(layout, seed_value),
		"cell": CELL,
		"width": int(layout.get("width", WIDTH)),
		"height": int(layout.get("height", HEIGHT)),
		"layout": layout,
		"blockers": blockers,
		"wall_rects": rects,
		"wall_edges": edges,
		"spawn": spawn,
		"device": device,
		"pad": pad,
		"rooms": rooms,
		"facility_spots": facilities,
		"theme": theme,
		"nav_ok": valid,
		"fallback": false,
		"problems": [],
	}


static func _run_rect(from_x: int, to_x: int, y: int) -> Rect2:
	return Rect2(float(from_x) * CELL, float(y) * CELL, float(to_x - from_x + 1) * CELL, CELL)


## 任务终端放在离出生点最远的交互格，且不能是撤离平台自带的那个控制台。
## 这样一局的动线是「出生房间 → 目标房间 → 撤离平台」，而不是出门两步就通关。
static func _pick_device(layout: Dictionary, spawn: Vector2, pad: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_dist := -1.0
	for point in layout.get("interaction_points", []):
		var v: Vector2i = point
		var world := cell_center(v)
		if world.distance_to(pad) < CELL * 3.0:
			continue
		var span := world.distance_to(spawn)
		if span > best_dist:
			best_dist = span
			best = world
	if best != Vector2.ZERO:
		return best
	# 没有第二个交互格（极小地图或全部退化成路口）：退到地图中心附近的可走格。
	var center := Vector2i(int(layout.get("width", WIDTH)) / 2, int(layout.get("height", HEIGHT)) / 2)
	var origin: Vector2i = (layout.get("spawn_points", [Vector2i(1, 1)]) as Array)[0]
	for ring in range(0, 8):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var cell := center + Vector2i(dx, dy)
				if not MapGenerator.is_walkable(layout, cell.x, cell.y):
					continue
				if MapNavigation.find_path(layout, origin, cell).is_empty():
					continue
				return cell_center(cell)
	return spawn


static func layout_hash(layout: Dictionary, seed_value: int) -> String:
	# FNV-1a（32 位）：版本 + 种子 + 网格内容，任何一项变化都会换哈希。
	var h := 2166136261
	var text := "%d|%d|%s" % [GENERATOR_VERSION, seed_value, "\n".join(layout.get("cells", []))]
	for i in range(text.length()):
		h = (h ^ text.unicode_at(i)) & 0xFFFFFFFF
		h = (h * 16777619) & 0xFFFFFFFF
	return "%08x" % h


static func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


static func cell_of(world: Vector2) -> Vector2i:
	return Vector2i(int(floor(world.x / CELL)), int(floor(world.y / CELL)))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * CELL, (float(cell.y) + 0.5) * CELL)


static func is_blocked_cell(data: Dictionary, cell: Vector2i) -> bool:
	if data.is_empty():
		return false
	var width := int(data.get("width", WIDTH))
	var height := int(data.get("height", HEIGHT))
	if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
		return true
	return (data.get("blockers", {}) as Dictionary).has(_key(cell))


static func blocks_point(data: Dictionary, point: Vector2) -> bool:
	return is_blocked_cell(data, cell_of(point))


## 视线：沿线段按半格采样，任一采样点落在墙里就算被遮挡。
## 敌人用它决定「直线追」还是「沿路径绕」，不需要每帧 BFS。
static func line_clear(data: Dictionary, from: Vector2, to: Vector2) -> bool:
	if data.is_empty():
		return true
	var span := from.distance_to(to)
	var steps := maxi(1, int(ceil(span / (CELL * 0.5))))
	for i in range(1, steps):
		var point := from.lerp(to, float(i) / float(steps))
		if blocks_point(data, point):
			return false
	return true


## 圆形单位与墙的分离：把圆心推出所有重叠的墙格，最多迭代两轮处理墙角。
## 场外视为硬边界（先夹回场内），仍推不出来就退到最近的可站立格心。
static func resolve(data: Dictionary, point: Vector2, radius: float) -> Vector2:
	if data.is_empty():
		return point
	var limit := Vector2(WIDTH * CELL, HEIGHT * CELL)
	var p := Vector2(clampf(point.x, radius, limit.x - radius), clampf(point.y, radius, limit.y - radius))
	for _pass in range(3):
		var moved := false
		var min_cell := cell_of(p - Vector2(radius, radius))
		var max_cell := cell_of(p + Vector2(radius, radius))
		for cy in range(min_cell.y, max_cell.y + 1):
			for cx in range(min_cell.x, max_cell.x + 1):
				var cell := Vector2i(cx, cy)
				# 场外不算墙：边界由上一步的夹取负责，否则会把单位推出地图。
				if cx < 0 or cy < 0 or cx >= WIDTH or cy >= HEIGHT:
					continue
				if not (data.get("blockers", {}) as Dictionary).has(_key(cell)):
					continue
				var rect := Rect2(float(cx) * CELL, float(cy) * CELL, CELL, CELL)
				var closest := Vector2(
					clampf(p.x, rect.position.x, rect.end.x),
					clampf(p.y, rect.position.y, rect.end.y))
				var offset := p - closest
				var distance := offset.length()
				if distance >= radius:
					continue
				if distance <= 0.001:
					# 圆心已经在格子里：沿最近的一面推出去。
					var left := p.x - rect.position.x
					var right := rect.end.x - p.x
					var top := p.y - rect.position.y
					var bottom := rect.end.y - p.y
					var minimum := minf(minf(left, right), minf(top, bottom))
					if minimum == left:
						p = Vector2(rect.position.x - radius, p.y)
					elif minimum == right:
						p = Vector2(rect.end.x + radius, p.y)
					elif minimum == top:
						p = Vector2(p.x, rect.position.y - radius)
					else:
						p = Vector2(p.x, rect.end.y + radius)
				else:
					p = closest + offset / distance * radius
				moved = true
		if not moved:
			break
	if not blocks_point(data, p):
		return p
	return _nearest_open_center(data, p, radius)


## 环形搜索最近的可站立格心：只作为 resolve 的最后兜底，不进常规路径。
static func _nearest_open_center(data: Dictionary, point: Vector2, radius: float) -> Vector2:
	var origin := cell_of(point)
	for ring in range(0, 12):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var cell := origin + Vector2i(dx, dy)
				if is_blocked_cell(data, cell):
					continue
				var center := cell_center(cell)
				if not blocks_point(data, center):
					return center
	return point


## 把一个点吸附到最近的空地：生成器给的坐标理论上合法，但随机落位（设施、拾取物）
## 可能落在墙里，进门前必须先吸出来，否则单位一出生就被判成卡墙。
static func snap_to_open(data: Dictionary, point: Vector2, radius: float) -> Vector2:
	if data.is_empty():
		return point
	var resolved := resolve(data, point, radius)
	if not blocks_point(data, resolved):
		return resolved
	var origin := cell_of(point)
	for ring in range(1, 10):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var cell := origin + Vector2i(dx, dy)
				if is_blocked_cell(data, cell):
					continue
				var center := cell_center(cell)
				if resolve(data, center, radius).distance_to(center) < 0.5:
					return center
	return point


## 撤离调度器用自己的 40 px 网格；这里把墙换算成它认的格子，避免刷怪刷进墙里。
static func blocked_cells_for_grid(data: Dictionary, cell_size: float) -> Array:
	var out: Array = []
	if data.is_empty() or cell_size <= 0.0:
		return out
	var width := int(ceil(float(WIDTH) * CELL / cell_size))
	var height := int(ceil(float(HEIGHT) * CELL / cell_size))
	for gy in range(height):
		for gx in range(width):
			var center := Vector2((float(gx) + 0.5) * cell_size, (float(gy) + 0.5) * cell_size)
			if blocks_point(data, center):
				out.append([gx, gy])
	return out


## 沿格心走一步：给敌人的「贴墙改造」用，返回下一个足够远的路径点。
static func next_waypoint(layout: Dictionary, from: Vector2, to: Vector2) -> Vector2:
	var path := MapNavigation.find_path(layout, cell_of(from), cell_of(to))
	if path.size() < 2:
		return to
	for i in range(1, path.size()):
		var point := cell_center(path[i])
		if point.distance_to(from) > CELL * 0.55:
			return point
	return to


## 每个模块在世界里的位置与类型，供设施/事件按房间摆放。
static func _rooms(layout: Dictionary) -> Array:
	var out: Array = []
	for p in layout.get("placements", []):
		var entry: Dictionary = p
		var origin: Vector2i = entry.get("origin", Vector2i.ZERO)
		out.append({
			"chunk_id": str(entry.get("chunk_id", "")),
			"cx": int(entry.get("cx", 0)),
			"cy": int(entry.get("cy", 0)),
			"center": cell_center(origin + Vector2i(MapChunks.GRID / 2, MapChunks.GRID / 2)),
		})
	return out


## 设施落位：出生房间与撤离平台之外，每个房间给一个点，优先用房间自带的交互格。
## 早先是「玩家脚下随机撒 260~480 px」，会甩进墙里、也会三个设施挤在同一间房。
static func _facility_spots(layout: Dictionary, rooms: Array, spawn: Vector2) -> Array:
	var out: Array = []
	var spawn_cell := cell_of(spawn)
	var pad := Vector2.ZERO
	var extractions: Array = layout.get("extraction_points", [])
	if not extractions.is_empty():
		pad = cell_center(extractions[0])
	var probe := {
		"blockers": _blockers_of(layout),
		"width": int(layout.get("width", WIDTH)),
		"height": int(layout.get("height", HEIGHT)),
	}
	for room in rooms:
		var entry: Dictionary = room
		var center: Vector2 = entry["center"]
		if center.distance_to(spawn) < CELL * 2.0:
			continue
		if pad != Vector2.ZERO and center.distance_to(pad) < CELL * 2.0:
			continue
		var at := center
		if str(entry["chunk_id"]) == "facility_room":
			# facility_room 的 (3,2) 就是它自带的交互格，落在那里语义最正。
			var origin := Vector2i(int(entry["cx"]) * MapChunks.GRID, int(entry["cy"]) * MapChunks.GRID)
			var console := origin + Vector2i(3, 2)
			if MapGenerator.is_walkable(layout, console.x, console.y):
				at = cell_center(console)
		if blocks_point(probe, at):
			# 房间中心正好压在隔断上时退到格心之外，绝不把设施放进墙里。
			at = snap_to_open(probe, at, 18.0)
			if blocks_point(probe, at):
				continue
		if MapNavigation.find_path(layout, spawn_cell, cell_of(at)).is_empty():
			continue
		out.append(at)
		if out.size() >= 4:
			break
	return out


static func _blockers_of(layout: Dictionary) -> Dictionary:
	var blockers := {}
	var cells: Array = layout.get("cells", [])
	for y in range(cells.size()):
		var row := str(cells[y])
		for x in range(row.length()):
			if MapChunks.semantic_of(row.substr(x, 1)) == MapChunks.SEM_BLOCKING:
				blockers[_key(Vector2i(x, y))] = true
	return blockers


static func summary(data: Dictionary) -> String:
	if data.is_empty():
		return "no layout"
	return "%s seed=%d hash=%s walls=%d fallback=%s" % [
		str(data.get("map_id", "?")),
		int(data.get("seed", 0)),
		str(data.get("layout_hash", "?")),
		(data.get("wall_rects", []) as Array).size(),
		str(bool(data.get("fallback", false)))]
