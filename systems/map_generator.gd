extends RefCounted

## 1.2 WP3 — 固定种子地图生成与生成后验证。
## 随机数流按用途分离（layout / supply / enemy / event），
## 某个系统多调用一次随机数不会改变整张地图（预案 46 节）。
## 生成结果是可校验的语义网格，不创建 Node、不做绘制。

const MapChunks = preload("res://systems/map_chunks.gd")

const SCHEMA_VERSION := 1
const STREAM_SALT := {
	"layout": 17,
	"supply": 101,
	"enemy": 211,
	"event": 307,
}
const MAX_PLACEMENT_ATTEMPTS := 12
## 模块权重：房间为主、路口连接。早先等概率抽取时，十字路口占了多数，
## 生成的整张图是 1 格宽的迷宫，清群玩法在里面会被同伴堵死；
## 加权后骨架是「大房间 + 一格门」，走廊只负责把房间连起来。
const CHUNK_WEIGHTS := {"facility_room": 4, "crossroads": 1}


static func generate(seed_value: int, width_chunks: int = 3, height_chunks: int = 3, weights: Dictionary = {}) -> Dictionary:
	var layout_rng := _stream(seed_value, "layout")
	var library := MapChunks.chunks()
	# 生成器只使用四向连通模块，保证任意拼接都处于同一连通分量；
	# corridor 模块仍留在库中，供后续手工地图与连接器规则测试使用。
	var ids: Array = []
	for id in library.keys():
		var tags: Array = library[id].get("tags", [])
		# 撤离平台只出现在右下角的强制位：随机位再塞一个，会多出无用的撤离点与控制台。
		if tags.has("extraction"):
			continue
		if tags.has("junction") or tags.has("room"):
			ids.append(str(id))
	ids.sort()
	var placements: Array = []
	var chosen: Dictionary = {}
	for cy in range(height_chunks):
		for cx in range(width_chunks):
			# 确定性骨架：左上角必有出生点与交互设施，右下角必有撤离平台。
			var forced := ""
			if cx == 0 and cy == 0:
				forced = "facility_room"
			elif cx == width_chunks - 1 and cy == height_chunks - 1:
				forced = "extraction_pad"
			var pick := forced if forced != "" else _pick_chunk(library, ids, layout_rng, chosen, cx, cy, width_chunks, height_chunks, weights)
			chosen["%d,%d" % [cx, cy]] = pick
			placements.append({
				"cx": cx, "cy": cy, "chunk_id": pick,
				"origin": Vector2i(cx * MapChunks.GRID, cy * MapChunks.GRID),
			})
	var cells: Array = []
	for _y in range(height_chunks * MapChunks.GRID):
		cells.append("")
	for p in placements:
		var def: Dictionary = library[str(p["chunk_id"])]
		var origin: Vector2i = p["origin"]
		for y in range(MapChunks.GRID):
			var line := ""
			for x in range(MapChunks.GRID):
				line += _char_for(MapChunks.semantic_at(def, x, y))
			cells[origin.y + y] = _splice(cells[origin.y + y], origin.x, line)
	return {
		"schema_version": SCHEMA_VERSION,
		"seed": seed_value,
		"width_chunks": width_chunks,
		"height_chunks": height_chunks,
		"width": width_chunks * MapChunks.GRID,
		"height": height_chunks * MapChunks.GRID,
		"cells": cells,
		"placements": placements,
		"spawn_points": _cells_of_type(cells, MapChunks.SEM_SPAWN),
		"interaction_points": _cells_of_type(cells, MapChunks.SEM_INTERACTION),
		"extraction_points": _extraction_points(placements),
	}


static func _stream(seed_value: int, purpose: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + int(STREAM_SALT.get(purpose, 0))
	return rng


static func _pick_chunk(library: Dictionary, ids: Array, rng: RandomNumberGenerator, chosen: Dictionary, cx: int, cy: int, width_chunks: int, height_chunks: int, weights: Dictionary = {}) -> String:
	var candidates: Array = ids.duplicate()
	for _attempt in range(MAX_PLACEMENT_ATTEMPTS):
		if candidates.is_empty():
			break
		var candidate := _weighted_pick(candidates, rng, weights)
		candidates.erase(candidate)
		if _compatible(library, chosen, candidate, cx, cy):
			return candidate
	# 回退：路口模块四向连通，保证生成器总能收束，避免软锁。
	return "crossroads"


## 按权重抽一个候选：调用方传入的配比优先，其次用全局 CHUNK_WEIGHTS，最后是 1。
static func _weighted_pick(candidates: Array, rng: RandomNumberGenerator, weights: Dictionary = {}) -> String:
	var total := 0
	for id in candidates:
		total += _weight_of(str(id), weights)
	var roll := rng.randi_range(1, maxi(total, 1))
	for id in candidates:
		roll -= _weight_of(str(id), weights)
		if roll <= 0:
			return str(id)
	return str(candidates[candidates.size() - 1])


static func _weight_of(id: String, weights: Dictionary) -> int:
	if weights.has(id):
		return maxi(int(weights[id]), 0)
	return maxi(int(CHUNK_WEIGHTS.get(id, 1)), 1)


static func _compatible(library: Dictionary, chosen: Dictionary, candidate: String, cx: int, cy: int) -> bool:
	var def: Dictionary = library[candidate]
	if cx > 0:
		var left := str(chosen.get("%d,%d" % [cx - 1, cy], ""))
		if left != "" and not MapChunks.can_connect(def, "W", library[left], "E"):
			return false
	if cy > 0:
		var up := str(chosen.get("%d,%d" % [cx, cy - 1], ""))
		if up != "" and not MapChunks.can_connect(def, "N", library[up], "S"):
			return false
	return true


static func _char_for(semantic: String) -> String:
	for ch in MapChunks.CHAR_SEMANTIC.keys():
		if str(MapChunks.CHAR_SEMANTIC[ch]) == semantic:
			return str(ch)
	return "#"


static func _splice(target: String, offset: int, piece: String) -> String:
	while target.length() < offset:
		target += "#"
	if target.length() == offset:
		return target + piece
	return target.substr(0, offset) + piece + target.substr(offset + piece.length())


static func _cells_of_type(cells: Array, semantic: String) -> Array:
	var out: Array = []
	for y in range(cells.size()):
		var row := str(cells[y])
		for x in range(row.length()):
			if MapChunks.semantic_of(row.substr(x, 1)) == semantic:
				out.append(Vector2i(x, y))
	return out


static func _extraction_points(placements: Array) -> Array:
	var out: Array = []
	for p in placements:
		if str(p["chunk_id"]) == "extraction_pad":
			var origin: Vector2i = p["origin"]
			out.append(origin + Vector2i(MapChunks.CONNECTOR_OFFSET, MapChunks.CONNECTOR_OFFSET))
	return out


static func semantic_at(layout: Dictionary, x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= int(layout.get("width", 0)) or y >= int(layout.get("height", 0)):
		return MapChunks.SEM_BLOCKING
	var cells: Array = layout.get("cells", [])
	if y >= cells.size():
		return MapChunks.SEM_BLOCKING
	var row := str(cells[y])
	if x >= row.length():
		return MapChunks.SEM_BLOCKING
	return MapChunks.semantic_of(row.substr(x, 1))


static func is_walkable(layout: Dictionary, x: int, y: int) -> bool:
	return MapChunks.WALKABLE.has(semantic_at(layout, x, y))


static func validate(layout: Dictionary) -> Array:
	var problems: Array = []
	if int(layout.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	var cells: Array = layout.get("cells", [])
	if cells.size() != int(layout.get("height", 0)):
		problems.append("cell row count mismatch")
	for row in cells:
		if str(row).length() != int(layout.get("width", 0)):
			problems.append("cell row width mismatch")
			break
	var spawns: Array = layout.get("spawn_points", [])
	if spawns.is_empty():
		problems.append("no legal spawn point")
	var seen: Dictionary = {}
	for p in spawns:
		var v: Vector2i = p
		var key := "%d,%d" % [v.x, v.y]
		if seen.has(key):
			problems.append("duplicate spawn point %s" % key)
		seen[key] = true
	var interactions: Array = layout.get("interaction_points", [])
	if interactions.is_empty():
		problems.append("no interaction point")
	var extractions: Array = layout.get("extraction_points", [])
	if extractions.is_empty():
		problems.append("no extraction point")
	return problems


static func same_layout(a: Dictionary, b: Dictionary) -> bool:
	return str(a.get("cells", [])) == str(b.get("cells", [])) and int(a.get("seed", -1)) == int(b.get("seed", -2))
