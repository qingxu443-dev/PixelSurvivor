extends RefCounted

## 1.2 WP4 — 碰撞语义、导航可达性与动态障碍。
## 基于 WP3 生成的语义网格做 BFS，不引入 NavigationServer 或 TileMap 节点，
## 与现有「圆碰撞 + _draw 程序化绘制」的渲染层保持兼容。

const MapGenerator = preload("res://systems/map_generator.gd")
const MapChunks = preload("res://systems/map_chunks.gd")

const SCHEMA_VERSION := 1
const MAX_EXPANSIONS := 20000


static func reachable(layout: Dictionary, from: Vector2i, blockers: Array = []) -> Dictionary:
	var blocked: Dictionary = {}
	for p in blockers:
		if p is Vector2i:
			blocked["%d,%d" % [p.x, p.y]] = true
	var visited: Dictionary = {}
	if not _walkable(layout, from, blocked):
		return visited
	var queue: Array = [from]
	visited["%d,%d" % [from.x, from.y]] = from
	var head := 0
	while head < queue.size() and visited.size() <= MAX_EXPANSIONS:
		var current: Vector2i = queue[head]
		head += 1
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = current + step
			var key := "%d,%d" % [next.x, next.y]
			if visited.has(key) or not _walkable(layout, next, blocked):
				continue
			visited[key] = next
			queue.append(next)
	return visited


static func _walkable(layout: Dictionary, cell: Vector2i, blocked: Dictionary) -> bool:
	if blocked.has("%d,%d" % [cell.x, cell.y]):
		return false
	return MapGenerator.is_walkable(layout, cell.x, cell.y)


static func find_path(layout: Dictionary, from: Vector2i, to: Vector2i, blockers: Array = []) -> Array:
	var blocked: Dictionary = {}
	for p in blockers:
		if p is Vector2i:
			blocked["%d,%d" % [p.x, p.y]] = true
	if not _walkable(layout, from, blocked) or not _walkable(layout, to, blocked):
		return []
	var previous: Dictionary = {}
	var start_key := "%d,%d" % [from.x, from.y]
	previous[start_key] = null
	var queue: Array = [from]
	var head := 0
	var goal_key := "%d,%d" % [to.x, to.y]
	while head < queue.size() and previous.size() <= MAX_EXPANSIONS:
		var current: Vector2i = queue[head]
		head += 1
		if "%d,%d" % [current.x, current.y] == goal_key:
			break
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = current + step
			var key := "%d,%d" % [next.x, next.y]
			if previous.has(key) or not _walkable(layout, next, blocked):
				continue
			previous[key] = current
			queue.append(next)
	if not previous.has(goal_key):
		return []
	var path: Array = []
	var cursor: Variant = to
	while cursor != null:
		path.push_front(cursor)
		var key := "%d,%d" % [cursor.x, cursor.y]
		cursor = previous[key]
	return path


## 动态障碍必须显式登记生命周期；这里只做纯数据校验，不持有计时器。
static func validate_blockers(layout: Dictionary, blockers: Array) -> Array:
	var problems: Array = []
	var seen: Dictionary = {}
	for entry in blockers:
		if not (entry is Vector2i):
			problems.append("blocker is not a grid cell")
			continue
		var v: Vector2i = entry
		var key := "%d,%d" % [v.x, v.y]
		if seen.has(key):
			problems.append("duplicate blocker %s" % key)
		seen[key] = true
		if not MapGenerator.is_walkable(layout, v.x, v.y):
			problems.append("blocker %s sits on a non-walkable cell" % key)
	return problems


## 生成后验证：出生点、任务交互点、撤离点必须在同一连通分量内，
## 且撤离区在动态障碍存在时仍不封闭。
static func validate_navigation(layout: Dictionary, blockers: Array = []) -> Array:
	var problems: Array = MapGenerator.validate(layout).duplicate()
	var spawns: Array = layout.get("spawn_points", [])
	if spawns.is_empty():
		return problems
	var origin: Vector2i = spawns[0]
	var area := reachable(layout, origin, blockers)
	for point in layout.get("interaction_points", []):
		var v: Vector2i = point
		if not area.has("%d,%d" % [v.x, v.y]):
			problems.append("interaction point %d,%d is unreachable" % [v.x, v.y])
	for point in layout.get("extraction_points", []):
		var v: Vector2i = point
		if not area.has("%d,%d" % [v.x, v.y]):
			problems.append("extraction point %d,%d is enclosed" % [v.x, v.y])
	for point in spawns:
		var v: Vector2i = point
		if not area.has("%d,%d" % [v.x, v.y]):
			problems.append("spawn point %d,%d is isolated" % [v.x, v.y])
	return problems


static func path_length(path: Array) -> int:
	return maxi(path.size() - 1, 0)
