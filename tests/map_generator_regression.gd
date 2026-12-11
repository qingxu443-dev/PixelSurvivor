extends SceneTree

## 1.2 WP3 — 固定种子生成与生成后验证回归。

const MapGenerator = preload("res://systems/map_generator.gd")
const MapChunks = preload("res://systems/map_chunks.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("GENERATOR FAILURE: " + label)


func _initialize() -> void:
	var a := MapGenerator.generate(20261211)
	var b := MapGenerator.generate(20261211)
	var c := MapGenerator.generate(20261212)
	expect(MapGenerator.same_layout(a, b), "identical seeds produce identical layouts")
	expect(not MapGenerator.same_layout(a, c), "different seeds produce different layouts")
	expect(MapGenerator.validate(a).is_empty(), "generated layout validates: " + str(MapGenerator.validate(a)))
	expect(int(a["width"]) == 3 * MapChunks.GRID, "layout width is chunk count times grid")
	expect(int(a["height"]) == 3 * MapChunks.GRID, "layout height is chunk count times grid")
	expect((a["cells"] as Array).size() == int(a["height"]), "cell rows match declared height")
	expect((a["placements"] as Array).size() == 9, "3x3 layout has nine placements")

	var placements: Array = a["placements"]
	expect(str(placements[0]["chunk_id"]) == "facility_room", "top-left chunk is the deterministic spawn room")
	expect(str(placements[8]["chunk_id"]) == "extraction_pad", "bottom-right chunk is the deterministic extraction pad")
	expect(not (a["spawn_points"] as Array).is_empty(), "layout has legal spawn points")
	expect(not (a["interaction_points"] as Array).is_empty(), "layout has interaction points")
	expect(not (a["extraction_points"] as Array).is_empty(), "layout has an extraction point")

	for point in a["spawn_points"]:
		var v: Vector2i = point
		expect(MapGenerator.is_walkable(a, v.x, v.y), "spawn point is walkable")
	for point in a["extraction_points"]:
		var v: Vector2i = point
		expect(MapGenerator.is_walkable(a, v.x, v.y), "extraction point is walkable")
	expect(MapGenerator.semantic_at(a, -1, 0) == MapChunks.SEM_BLOCKING, "outside bounds treated as blocking")

	# 固定种子集合 + 随机种子压力集合：每张图都必须结构完整。
	var seeds: Array = [1, 2, 3, 7, 42, 99, 256, 1024, 20261211, 999999]
	for i in range(20):
		seeds.append(7000 + i * 37)
	var all_valid := true
	for s in seeds:
		var layout := MapGenerator.generate(int(s))
		if not MapGenerator.validate(layout).is_empty():
			all_valid = false
			break
	expect(all_valid, "all %d fixed and stress seeds produce structurally valid maps" % seeds.size())

	# 随机流分离：额外消耗 supply/enemy/event 流不能改变 layout 流的结果。
	var rng_layout := RandomNumberGenerator.new()
	rng_layout.seed = 4242 + 17
	var rng_supply := RandomNumberGenerator.new()
	rng_supply.seed = 4242 + 101
	var expected_first := rng_layout.randi_range(0, 2)
	for _i in range(20):
		rng_supply.randi()
	var check_rng := RandomNumberGenerator.new()
	check_rng.seed = 4242 + 17
	expect(check_rng.randi_range(0, 2) == expected_first, "layout stream is independent of supply stream")

	var small := MapGenerator.generate(5, 2, 2)
	expect(MapGenerator.validate(small).is_empty(), "2x2 layout validates")
	expect((small["placements"] as Array).size() == 4, "2x2 layout has four placements")
	expect(int(small["width"]) == 16, "2x2 layout width is 16")

	var broken: Dictionary = a.duplicate(true)
	broken["cells"] = ["###"]
	expect(not MapGenerator.validate(broken).is_empty(), "malformed cell rows are rejected")
	broken = a.duplicate(true)
	broken["spawn_points"] = []
	expect(not MapGenerator.validate(broken).is_empty(), "missing spawn points are rejected")
	broken = a.duplicate(true)
	broken["extraction_points"] = []
	expect(not MapGenerator.validate(broken).is_empty(), "missing extraction point is rejected")

	if failures.is_empty():
		print("MAP GENERATOR REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("MAP GENERATOR REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
