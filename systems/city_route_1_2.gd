extends RefCounted
## 失控城区 / 地下设施的空间结构层（P1-03 代码侧）。
##
## 地图生成器只保证「有房间、有走廊、能连通」；这个模块回答玩家真正会问的问题：
## 我在哪个区、这个区有什么风险、Boss 会在哪里、从出生点到撤离台要经过什么。
## 它不生成几何、不改碰撞、不碰数值，只读取已打包的 world_map 并给出带标签的分区。
##
## 数据来源：world_map["rooms"]（每个 8×8 区块的房间），spawn / device / pad 三个锚点。
## 所有分类都是确定性的：同一 seed、同一布局，分区结果完全一致。

const MapChunks = preload("res://systems/map_chunks.gd")
const MapLayout = preload("res://systems/map_layout_1_2.gd")
const MapNavigation = preload("res://systems/map_navigation.gd")

const SCHEMA_VERSION := 1
const RISK_LOW := 1
const RISK_MID := 2
const RISK_HIGH := 3
const RISK_LABELS := {1: "低风险", 2: "中风险", 3: "高风险"}

## 区块 → 默认分区语义。房间名用玩家读得懂的中文，不用 chunk_id 糊脸。
const CHUNK_ROLES := {
	"corridor_ns": {"role": "纵向通道", "tag": "通道", "risk": RISK_MID, "color": "6f7f9a"},
	"corridor_ew": {"role": "横向通道", "tag": "通道", "risk": RISK_MID, "color": "6f7f9a"},
	"crossroads": {"role": "十字路口", "tag": "交火", "risk": RISK_HIGH, "color": "c98a3a"},
	"facility_room": {"role": "设施房", "tag": "资源", "risk": RISK_MID, "color": "3fa9a0"},
	"extraction_pad": {"role": "撤离平台", "tag": "撤离", "risk": RISK_LOW, "color": "4de1ff"},
}
const DEFAULT_ROLE := {"role": "普通房间", "tag": "战斗", "risk": RISK_MID, "color": "8a8fa8"}

## 三个特殊分区，覆盖默认语义。
const SPAWN_ROLE := {"role": "入口区", "tag": "起点", "risk": RISK_LOW, "color": "9fb4c8"}
const BOSS_ROLE := {"role": "首领竞技场", "tag": "首领", "risk": RISK_HIGH, "color": "d0484f"}
const ELITE_ROLE := {"role": "精英竞技场", "tag": "精英", "risk": RISK_HIGH, "color": "e0a33a"}


static func build(map: Dictionary) -> Dictionary:
	var empty := {
		"schema_version": SCHEMA_VERSION,
		"zones": [], "legs": [], "boss_arena": 0, "elite_arena": 0,
		"spawn_zone": 0, "pad_zone": 0, "route_hash": "",
	}
	if map.is_empty() or not map.has("rooms"):
		return empty
	var cell := float(map.get("cell", MapLayout.CELL))
	var room_size := float(MapChunks.GRID) * cell
	var spawn: Vector2 = map.get("spawn", Vector2.ZERO)
	var pad: Vector2 = map.get("pad", spawn)
	var device: Vector2 = map.get("device", spawn)
	var zones: Array = []
	var rooms: Array = map["rooms"]
	for index in range(rooms.size()):
		var room: Dictionary = rooms[index]
		var center: Vector2 = room.get("center", Vector2.ZERO)
		var chunk_id := str(room.get("chunk_id", ""))
		var spec: Dictionary = CHUNK_ROLES.get(chunk_id, DEFAULT_ROLE)
		var half := Vector2(room_size * 0.5, room_size * 0.5)
		zones.append({
			"id": index,
			"chunk_id": chunk_id,
			"cell": Vector2i(int(room.get("cx", 0)), int(room.get("cy", 0))),
			"center": center,
			"rect": Rect2(center - half, half * 2.0),
			"role": str(spec["role"]),
			"tag": str(spec["tag"]),
			"risk": int(spec["risk"]),
			"color": str(spec["color"]),
			"hint": "",
		})
	# 出生区：最近的房间一定是玩家的第一现场，固定为低风险入口。
	var spawn_zone := _nearest_zone(zones, spawn)
	if spawn_zone >= 0:
		var z: Dictionary = zones[spawn_zone]
		z["role"] = str(SPAWN_ROLE["role"])
		z["tag"] = str(SPAWN_ROLE["tag"])
		z["risk"] = int(SPAWN_ROLE["risk"])
		z["color"] = str(SPAWN_ROLE["color"])
	var pad_zone := _nearest_zone(zones, pad)
	if pad_zone >= 0:
		var zp: Dictionary = zones[pad_zone]
		zp["role"] = str(CHUNK_ROLES["extraction_pad"]["role"])
		zp["tag"] = str(CHUNK_ROLES["extraction_pad"]["tag"])
		zp["risk"] = RISK_LOW
		zp["color"] = str(CHUNK_ROLES["extraction_pad"]["color"])
	# 竞技场：离出生点最远的两间房。要求是真正的房间（不是走廊），否则 Boss 会被塞进 1 格宽的道里。
	var ranked: Array = []
	for z in zones:
		var zd: Dictionary = z
		if int(zd["id"]) == spawn_zone or int(zd["id"]) == pad_zone:
			continue
		if str(zd["tag"]) == "通道":
			continue
		ranked.append({"id": int(zd["id"]), "dist": Vector2(zd["center"]).distance_to(spawn)})
	ranked.sort_custom(func(a, b): return float(a["dist"]) > float(b["dist"]))
	var boss_arena := -1
	var elite_arena := -1
	var arena_points := {}
	# 房间中心可能正好压在隔断上（city/4242 就是这样），所以竞技场要落到
	# 「房间内离出生点最远的一块空地」，而不是房间矩形中心。
	for entry in ranked:
		var candidate := int(entry["id"])
		var point := _arena_point(map, (zones[candidate] as Dictionary)["rect"], spawn)
		if point == Vector2.ZERO:
			continue
		if boss_arena < 0:
			boss_arena = candidate
			arena_points[candidate] = point
		elif elite_arena < 0:
			elite_arena = candidate
			arena_points[candidate] = point
		else:
			break
	for zone_id in arena_points.keys():
		(zones[int(zone_id)] as Dictionary)["arena_point"] = arena_points[zone_id]
	for pair in [[boss_arena, BOSS_ROLE], [elite_arena, ELITE_ROLE]]:
		var zone_id := int(pair[0])
		if zone_id < 0:
			continue
		var role_def: Dictionary = pair[1]
		var za: Dictionary = zones[zone_id]
		za["role"] = str(role_def["role"])
		za["tag"] = str(role_def["tag"])
		za["risk"] = int(role_def["risk"])
		za["color"] = str(role_def["color"])
	for z in zones:
		var zone: Dictionary = z
		zone["hint"] = hint_for(zone)
	var legs := _legs(map, spawn, device, pad, zones)
	var route_hash := _route_hash(legs)
	return {
		"schema_version": SCHEMA_VERSION,
		"zones": zones,
		"legs": legs,
		"boss_arena": boss_arena,
		"elite_arena": elite_arena,
		"spawn_zone": spawn_zone,
		"pad_zone": pad_zone,
		"route_hash": route_hash,
	}


## 分区提示语：先给风险等级，再给一句「为什么危险」，玩家不用看颜色也能判断。
static func hint_for(zone: Dictionary) -> String:
	var risk := int(zone.get("risk", RISK_MID))
	var label := str(RISK_LABELS.get(risk, "中风险"))
	var tag := str(zone.get("tag", ""))
	match tag:
		"起点":
			return label + " · 敌人稀少，适合整备"
		"资源":
			return label + " · 有可交互设施，引导时会被打断"
		"交火":
			return label + " · 四面来敌，别在中央停留"
		"通道":
			return label + " · 空间狭窄，投射物难躲"
		"首领":
			return label + " · 首领区域，先清场再进"
		"精英":
			return label + " · 精英巡逻，收益与风险并存"
		"撤离":
			return label + " · 撤离区，守点与倒计时都在这里"
		_:
			return label + " · 普通战斗区"


static func area_at(route: Dictionary, point: Vector2) -> Dictionary:
	for z in route.get("zones", []):
		var zone: Dictionary = z
		if (zone["rect"] as Rect2).has_point(point):
			return zone
	return {}


## 一段路线跨过的分区 id（去重，保持经过顺序），用于「这条路会穿过什么」的提示。
static func zones_on_path(route: Dictionary, from: Vector2, to: Vector2) -> Array:
	var out: Array = []
	var length := from.distance_to(to)
	var steps := maxi(1, int(length / 48.0))
	for i in range(steps + 1):
		var point := from.lerp(to, float(i) / float(steps))
		var zone := area_at(route, point)
		if zone.is_empty():
			continue
		var zone_id := int(zone["id"])
		if not out.has(zone_id):
			out.append(zone_id)
	return out


static func boss_spawn_point(route: Dictionary, map: Dictionary, player: Vector2) -> Vector2:
	## Boss 落点：优先竞技场中心，被墙或离玩家过近时退到原来的「玩家上方」逻辑。
	var fallback := player + Vector2(0, -340)
	if route.is_empty():
		return fallback
	var arena_id := int(route.get("boss_arena", -1))
	if arena_id < 0:
		return fallback
	var zones: Array = route.get("zones", [])
	if arena_id >= zones.size():
		return fallback
	var arena: Dictionary = zones[arena_id]
	var point := Vector2(arena.get("arena_point", arena.get("center", Vector2.ZERO)))
	var snapped := MapLayout.snap_to_open(map, point, 26.0)
	if MapLayout.blocks_point(map, snapped):
		return fallback
	if snapped.distance_to(player) < 320.0:
		return fallback
	return snapped


## 房间内离出生点最远的一块空地；找不到（整间被隔断切成墙）返回 ZERO，让上层换一间。
static func _arena_point(map: Dictionary, rect: Rect2, spawn: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_distance := -1.0
	var width := int(map.get("width", MapLayout.WIDTH))
	var height := int(map.get("height", MapLayout.HEIGHT))
	for cy in range(height):
		for cx in range(width):
			var cell := Vector2i(cx, cy)
			var center := MapLayout.cell_center(cell)
			if not rect.has_point(center):
				continue
			if MapLayout.is_blocked_cell(map, cell):
				continue
			if MapLayout.blocks_point(map, center):
				continue
			var distance := center.distance_to(spawn)
			if distance > best_distance:
				best_distance = distance
				best = center
	return best


static func summary(route: Dictionary) -> String:
	return "zones=%d legs=%d boss=%d elite=%d route=%s" % [
		route.get("zones", []).size(), route.get("legs", []).size(),
		int(route.get("boss_arena", -1)), int(route.get("elite_arena", -1)),
		str(route.get("route_hash", "")),
	]


## 起始 → 任务终端 → 撤离台三跳，每跳记录长度、穿过的分区、最高风险与是否真能走通。
static func _legs(map: Dictionary, spawn: Vector2, device: Vector2, pad: Vector2, zones: Array) -> Array:
	var out: Array = []
	var layout: Dictionary = map.get("layout", {})
	var stops := [spawn, device, pad]
	for index in range(stops.size() - 1):
		var from: Vector2 = stops[index]
		var to: Vector2 = stops[index + 1]
		var crossed: Array = []
		var max_risk := 0
		var steps := maxi(1, int(from.distance_to(to) / 48.0))
		for i in range(steps + 1):
			var point := from.lerp(to, float(i) / float(steps))
			var zone := _zone_at(zones, point)
			if zone.is_empty():
				continue
			var zone_id := int(zone["id"])
			if not crossed.has(zone_id):
				crossed.append(zone_id)
			max_risk = maxi(max_risk, int(zone["risk"]))
		var path_ok := false
		if not layout.is_empty():
			var path := MapNavigation.find_path(layout, MapLayout.cell_of(from), MapLayout.cell_of(to))
			path_ok = not path.is_empty()
		out.append({
			"from": from,
			"to": to,
			"length": from.distance_to(to),
			"zones": crossed,
			"risk": maxi(max_risk, RISK_LOW),
			"path_ok": path_ok,
			"hint": str(RISK_LABELS.get(maxi(max_risk, RISK_LOW), "中风险")) + (" · 通行顺畅" if path_ok else " · 需绕行"),
		})
	return out


static func _zone_at(zones: Array, point: Vector2) -> Dictionary:
	for z in zones:
		var zone: Dictionary = z
		if (zone["rect"] as Rect2).has_point(point):
			return zone
	return {}


static func _nearest_zone(zones: Array, point: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for z in zones:
		var zone: Dictionary = z
		var distance := Vector2(zone["center"]).distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = int(zone["id"])
	return best


static func _route_hash(legs: Array) -> String:
	var parts: Array = []
	for leg in legs:
		var entry: Dictionary = leg
		parts.append("%d:%.0f:%s" % [int(entry["risk"]), float(entry["length"]), str(entry["zones"])])
	return "|".join(parts).md5_text()


## 自检：分区完整、风险合法、竞技场可达、设施落在分区里、路线每一跳走得通。
static func validate(map: Dictionary, route: Dictionary) -> Array:
	var problems: Array = []
	var zones: Array = route.get("zones", [])
	if zones.is_empty():
		problems.append("zones 为空")
		return problems
	if zones.size() != map.get("rooms", []).size():
		problems.append("分区数量与房间数量不一致")
	var seen := {}
	for z in zones:
		var zone: Dictionary = z
		var zone_id := int(zone.get("id", -1))
		if zone_id < 0 or seen.has(zone_id):
			problems.append("分区 id 非法或重复：" + str(zone_id))
		seen[zone_id] = true
		if str(zone.get("role", "")) == "":
			problems.append("分区缺 role：" + str(zone_id))
		var risk := int(zone.get("risk", 0))
		if risk < RISK_LOW or risk > RISK_HIGH:
			problems.append("分区风险越界：" + str(zone_id))
		if str(zone.get("hint", "")) == "":
			problems.append("分区缺提示：" + str(zone_id))
	var spawn_zone := int(route.get("spawn_zone", -1))
	if spawn_zone < 0 or spawn_zone >= zones.size():
		problems.append("出生分区缺失")
	elif int((zones[spawn_zone] as Dictionary)["risk"]) != RISK_LOW:
		problems.append("出生分区不是低风险")
	var boss_arena := int(route.get("boss_arena", -1))
	if boss_arena < 0:
		problems.append("没有首领竞技场")
	else:
		var arena_zone: Dictionary = zones[boss_arena]
		var arena := Vector2(arena_zone.get("arena_point", arena_zone.get("center", Vector2.ZERO)))
		if Vector2(map.get("spawn", Vector2.ZERO)).distance_to(arena) < 520.0:
			problems.append("首领竞技场离出生点过近")
		if MapLayout.blocks_point(map, arena):
			problems.append("首领竞技场落点在墙里")
		var layout: Dictionary = map.get("layout", {})
		if not layout.is_empty():
			var path := MapNavigation.find_path(layout, MapLayout.cell_of(map.get("spawn", arena)), MapLayout.cell_of(arena))
			if path.is_empty():
				problems.append("首领竞技场从出生点不可达")
	for spot in map.get("facility_spots", []):
		var zone := area_at(route, Vector2(spot))
		if zone.is_empty():
			problems.append("设施落在分区之外：" + str(spot))
			continue
		if str(zone.get("tag", "")) == "撤离":
			problems.append("设施被放进撤离平台分区")
	for leg in route.get("legs", []):
		var entry: Dictionary = leg
		if not bool(entry.get("path_ok", false)):
			problems.append("路线一段不可达：" + str(entry.get("from", Vector2.ZERO)))
	return problems
