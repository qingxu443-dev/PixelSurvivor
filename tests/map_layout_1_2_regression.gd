extends SceneTree

## 1.2 WP3→WP4 — 布局桥接层与主流程契约回归。
## 覆盖预案 MAP-001（同种子同图）、MAP-002（版本化）、MAP-005（不穿墙）、
## MAP-011/012/013（出生点/目标/撤离点可达与失败回退）、MAP-016（越界安全）。

const MapLayout = preload("res://systems/map_layout_1_2.gd")
const MapGenerator = preload("res://systems/map_generator.gd")
const MapNavigation = preload("res://systems/map_navigation.gd")
const MapChunks = preload("res://systems/map_chunks.gd")

const MAP := Rect2(0, 0, 1600, 1200)

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("LAYOUT FAILURE: " + label)


func _initialize() -> void:
	var data := MapLayout.build("industrial", 20261211)
	expect((data.get("problems", []) as Array).is_empty(), "seed 20261211 produces a valid layout: " + str(data.get("problems", [])))
	expect(not bool(data.get("fallback", false)), "valid layout does not need the fallback")
	expect(int(data.get("generator_version", 0)) == MapLayout.GENERATOR_VERSION, "layout carries generator_version")
	expect(str(data.get("layout_hash", "")).length() == 8, "layout carries an 8-char layout_hash")

	# MAP-001 / MAP-002：同种子同图同哈希，换种子换哈希。
	var again := MapLayout.build("industrial", 20261211)
	expect(str(again["layout_hash"]) == str(data["layout_hash"]), "same seed reproduces the same layout_hash")
	expect(str(again["layout"]["cells"]) == str(data["layout"]["cells"]), "same seed reproduces the same cells")
	var other := MapLayout.build("industrial", 20261212)
	expect(str(other["layout_hash"]) != str(data["layout_hash"]), "different seed changes layout_hash")
	expect(int(data["cell"]) == 50, "cell size keeps 32x24 cells inside the 1600x1200 arena")
	expect(int(data["width"]) * int(data["cell"]) == int(MAP.size.x), "layout width matches the arena width")
	expect(int(data["height"]) * int(data["cell"]) == int(MAP.size.y), "layout height matches the arena height")

	# 锚点：出生点、任务终端、撤离平台都必须在场内且不在墙里。
	for key in ["spawn", "device", "pad"]:
		var point: Vector2 = data[key]
		expect(MAP.has_point(point), "%s lies inside the arena" % key)
		expect(not MapLayout.blocks_point(data, point), "%s is not inside a wall" % key)
	expect(data["device"] != data["spawn"], "device is not on the spawn cell")
	expect(data["pad"].distance_to(data["device"]) > 50.0, "pad is not the device console")

	# MAP-012 / MAP-013：两条动线都必须真的走得通。
	var layout: Dictionary = data["layout"]
	var spawn_cell: Vector2i = MapLayout.cell_of(data["spawn"])
	var device_cell: Vector2i = MapLayout.cell_of(data["device"])
	var pad_cell: Vector2i = MapLayout.cell_of(data["pad"])
	expect(not MapNavigation.find_path(layout, spawn_cell, device_cell).is_empty(), "spawn reaches the device")
	expect(not MapNavigation.find_path(layout, device_cell, pad_cell).is_empty(), "device reaches the pad")

	# 外圈封闭：不允许走到场外，也不允许有朝虚空的门口。
	var sealed := true
	for x in range(int(data["width"])):
		if not MapLayout.is_blocked_cell(data, Vector2i(x, 0)) or not MapLayout.is_blocked_cell(data, Vector2i(x, int(data["height"]) - 1)):
			sealed = false
			break
	expect(sealed, "map border is sealed on top and bottom")
	var sealed_sides := true
	for y in range(int(data["height"])):
		if not MapLayout.is_blocked_cell(data, Vector2i(0, y)) or not MapLayout.is_blocked_cell(data, Vector2i(int(data["width"]) - 1, y)):
			sealed_sides = false
			break
	expect(sealed_sides, "map border is sealed on left and right")

	# MAP-005：圆心落进墙里必须被推出来，且只推一格以内。
	var wall_cell := Vector2i(-1, -1)
	for y in range(int(data["height"])):
		for x in range(int(data["width"])):
			var cell := Vector2i(x, y)
			if MapLayout.is_blocked_cell(data, cell):
				wall_cell = cell
				break
		if wall_cell.x >= 0:
			break
	expect(wall_cell.x >= 0, "the generated layout actually contains walls")
	var stuck := MapLayout.cell_center(wall_cell)
	var freed := MapLayout.resolve(data, stuck, 10.0)
	expect(not MapLayout.blocks_point(data, freed), "resolve pushes a point out of a wall")
	expect(freed.distance_to(stuck) <= MapLayout.CELL * 1.5, "resolve only nudges within one cell")

	var snapped := MapLayout.snap_to_open(data, stuck, 10.0)
	expect(not MapLayout.blocks_point(data, snapped), "snap_to_open returns an open position")

	# 视线：同点/近点必然通，跨房间必然断。
	expect(MapLayout.line_clear(data, data["spawn"], data["spawn"]), "line of sight to itself is clear")
	expect(MapLayout.line_clear(data, data["spawn"], data["spawn"] + Vector2(1, 0)), "line of sight to an adjacent point is clear")
	expect(not MapLayout.line_clear(data, data["spawn"], data["pad"]), "line of sight across the map is blocked by walls")

	# 调度器网格换算：每个被标记的 40 px 格，格心确实在墙里。
	var grid_cells := MapLayout.blocked_cells_for_grid(data, 40.0)
	expect(not grid_cells.is_empty(), "blocked cells exist on the 40 px enemy grid")
	var grid_ok := true
	for entry in grid_cells:
		var cell: Array = entry
		var center := Vector2((float(cell[0]) + 0.5) * 40.0, (float(cell[1]) + 0.5) * 40.0)
		if not MapLayout.blocks_point(data, center):
			grid_ok = false
			break
	expect(grid_ok, "every blocked 40 px cell really sits in a wall")

	# MAP-016：越界一律当成墙。
	expect(MapLayout.blocks_point(data, Vector2(-1, -1)), "outside the arena counts as blocked")
	expect(MapLayout.blocks_point(data, MAP.size + Vector2(10, 10)), "past the far corner counts as blocked")

	# 失败回退：全封死的地图必须退回开放布局，且回退后校验通过。
	var closed := MapGenerator.generate(4242, 2, 2)
	var rows: Array = []
	for _y in range(int(closed["height"])):
		rows.append("#".repeat(int(closed["width"])))
	closed["cells"] = rows
	expect(not MapNavigation.validate_navigation(closed).is_empty(), "a fully walled map fails navigation validation")
	var opened := MapLayout.open_fallback(closed)
	expect(MapNavigation.validate_navigation(opened).is_empty(), "open fallback passes navigation validation")
	var fallback_data := MapLayout.build("wastes", 4242)
	expect(fallback_data.has("problems"), "layout data always reports a problems list")

	# 三个既有地图共用几何规则，但主题不同。
	var themes: Array = []
	for id in ["industrial", "wastes", "rift"]:
		var each := MapLayout.build(id, 777)
		themes.append(str(each["theme"]["name"]))
		expect(not MapLayout.blocks_point(each, each["pad"]), "%s pad is walkable" % id)
		expect(not MapLayout.blocks_point(each, each["device"]), "%s device is walkable" % id)
	expect(themes[0] != themes[1] and themes[1] != themes[2], "each map keeps its own theme name")

	# 多种子压力：12 张图都必须给出可用锚点与合法路线。
	var stress_ok := true
	for s in [1, 42, 99, 4096, 20261211, 88888, 31337, 500]:
		var one := MapLayout.build("industrial", int(s))
		if bool(one["fallback"]):
			continue
		if MapLayout.blocks_point(one, one["spawn"]) or MapLayout.blocks_point(one, one["pad"]):
			stress_ok = false
			break
		var path := MapNavigation.find_path(one["layout"], MapLayout.cell_of(one["spawn"]), MapLayout.cell_of(one["pad"]))
		if path.is_empty():
			stress_ok = false
			break
	expect(stress_ok, "eight seeds all give a walkable spawn → pad route")

	# 房间清单与设施落位：设施只能在「出生房间与撤离平台之外」的可达房间里。
	expect((data["rooms"] as Array).size() == 12, "4x3 chunks produce twelve rooms")
	var spots: Array = data["facility_spots"]
	expect(not spots.is_empty(), "the layout offers facility spots")
	var spots_ok := true
	var seen_cells: Dictionary = {}
	for spot in spots:
		var point: Vector2 = spot
		if MapLayout.blocks_point(data, point):
			spots_ok = false
			break
		if MapNavigation.find_path(layout, MapLayout.cell_of(data["spawn"]), MapLayout.cell_of(point)).is_empty():
			spots_ok = false
			break
		var key := str(MapLayout.cell_of(point))
		if seen_cells.has(key):
			spots_ok = false
			break
		seen_cells[key] = true
	expect(spots_ok, "every facility spot is open, reachable and in its own room")
	expect(spots.size() >= 2, "at least two rooms can host a facility")

	# 失控城区：同一套几何规则，不同的模块配比与主题。
	var city := MapLayout.build("city", 20261211)
	expect(str(city["theme"]["name"]) == "失控城区", "city keeps its own theme")
	expect(not bool(city["fallback"]), "city layout passes validation")
	expect(not MapLayout.blocks_point(city, city["spawn"]), "city spawn is walkable")
	expect(not MapLayout.blocks_point(city, city["pad"]), "city pad is walkable")
	expect(not (city["facility_spots"] as Array).is_empty(), "city layout offers facility spots")
	expect(not MapNavigation.find_path(city["layout"], MapLayout.cell_of(city["spawn"]), MapLayout.cell_of(city["pad"])).is_empty(), "city spawn reaches the pad")

	expect(MapChunks.WALKABLE.has(MapChunks.SEM_SPAWN), "spawn cells are walkable")
	expect(str(MapLayout.summary(data)).contains("hash="), "summary exposes the layout hash for reproduction")

	if failures.is_empty():
		print("MAP LAYOUT REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("MAP LAYOUT REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
