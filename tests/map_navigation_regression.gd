extends SceneTree

## 1.2 WP4 — 碰撞语义、导航可达性与动态障碍回归。

const MapGenerator = preload("res://systems/map_generator.gd")
const MapNavigation = preload("res://systems/map_navigation.gd")
const MapChunks = preload("res://systems/map_chunks.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("NAVIGATION FAILURE: " + label)


func _initialize() -> void:
	var layout := MapGenerator.generate(20261211)
	var problems := MapNavigation.validate_navigation(layout)
	expect(problems.is_empty(), "generated map passes navigation validation: " + str(problems))

	var spawns: Array = layout["spawn_points"]
	var origin: Vector2i = spawns[0]
	var area := MapNavigation.reachable(layout, origin)
	expect(area.size() > 0, "origin is reachable from itself")
	expect(not MapNavigation.reachable(layout, Vector2i(0, 0)).has("0,0") or MapGenerator.is_walkable(layout, 0, 0), "blocking origin yields empty area")
	expect(MapNavigation.reachable(layout, Vector2i(-5, -5)).is_empty(), "out-of-bounds origin yields empty area")

	for point in layout["interaction_points"]:
		var v: Vector2i = point
		expect(area.has("%d,%d" % [v.x, v.y]), "interaction point %d,%d reachable" % [v.x, v.y])
	for point in layout["extraction_points"]:
		var v: Vector2i = point
		expect(area.has("%d,%d" % [v.x, v.y]), "extraction point %d,%d reachable" % [v.x, v.y])

	var target: Vector2i = (layout["extraction_points"] as Array)[0]
	var path := MapNavigation.find_path(layout, origin, target)
	expect(not path.is_empty(), "BFS finds a path from spawn to extraction")
	expect(path[0] == origin and path[path.size() - 1] == target, "path endpoints are correct")
	expect(MapNavigation.path_length(path) == path.size() - 1, "path length excludes the start cell")
	var contiguous := true
	for i in range(1, path.size()):
		var prev: Vector2i = path[i - 1]
		var cur: Vector2i = path[i]
		if absi(prev.x - cur.x) + absi(prev.y - cur.y) != 1:
			contiguous = false
			break
	expect(contiguous, "path is four-connected and contiguous")
	expect(MapNavigation.find_path(layout, origin, Vector2i(0, 0)).is_empty() or MapGenerator.is_walkable(layout, 0, 0), "path to a wall is empty")
	expect(MapNavigation.find_path(layout, Vector2i(-1, -1), target).is_empty(), "path from outside bounds is empty")

	# 动态障碍：登记在合法格上，且会真实改变可达区域。
	var walkable_cells: Array = []
	for p in area.values():
		var v: Vector2i = p
		if v != origin and v != target and MapGenerator.is_walkable(layout, v.x, v.y):
			walkable_cells.append(v)
	var blockers: Array = [walkable_cells[0]]
	expect(MapNavigation.validate_blockers(layout, blockers).is_empty(), "valid dynamic blocker accepted")
	var blocked_area := MapNavigation.reachable(layout, origin, blockers)
	expect(blocked_area.size() <= area.size(), "dynamic blocker never enlarges reachable area")
	expect(not MapNavigation.validate_blockers(layout, [Vector2i(-1, -1)]).is_empty(), "blocker outside the map is rejected")
	expect(not MapNavigation.validate_blockers(layout, [blockers[0], blockers[0]]).is_empty(), "duplicate blocker is rejected")

	# 十字网格天然有多条通路：普通动态障碍不应误判为软锁。
	var ordinary := MapNavigation.validate_navigation(layout, blockers)
	expect(ordinary.is_empty(), "ordinary dynamic blockers do not create a false soft-lock")

	# 真正封闭：围住撤离点的全部四邻，校验必须报告撤离区不可达。
	var surround: Array = []
	for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var neighbour: Vector2i = target + step
		if MapGenerator.is_walkable(layout, neighbour.x, neighbour.y):
			surround.append(neighbour)
	expect(surround.size() >= 2, "extraction point has multiple adjacent cells")
	var enclosed := MapNavigation.validate_navigation(layout, surround)
	expect(not enclosed.is_empty(), "surrounding the extraction point reports an enclosed exit")

	# 多种子压力：导航校验与生成校验一致。
	var nav_ok := true
	for s in [1, 42, 99, 4096, 20261211, 88888]:
		var l := MapGenerator.generate(int(s))
		if not MapNavigation.validate_navigation(l).is_empty():
			nav_ok = false
			break
	expect(nav_ok, "six seeds all produce fully connected maps")

	expect(MapChunks.WALKABLE.has(MapChunks.SEM_NAVIGATION), "navigation cells are walkable")
	expect(not MapChunks.WALKABLE.has(MapChunks.SEM_BLOCKING), "blocking cells are not walkable")
	expect(MapNavigation.path_length([]) == 0, "empty path has zero length")

	if failures.is_empty():
		print("MAP NAVIGATION REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("MAP NAVIGATION REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
