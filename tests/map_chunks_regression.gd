extends SceneTree

## 1.2 WP2 — 地图模块库与连接器规则回归。

const MapChunks = preload("res://systems/map_chunks.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("CHUNK FAILURE: " + label)


func _initialize() -> void:
	var problems := MapChunks.validate_library()
	expect(problems.is_empty(), "chunk library validates: " + str(problems))
	var library := MapChunks.chunks()
	expect(library.size() >= 5, "library exposes at least five chunk definitions")
	for id in library.keys():
		var def: Dictionary = library[id]
		expect(def["rows"].size() == MapChunks.GRID, "%s has 8 rows" % str(id))
		expect(MapChunks.validate_chunk(def).is_empty(), "%s chunk definition is valid" % str(id))

	var room := MapChunks.definition_for("facility_room")
	expect(MapChunks.semantic_at(room, 3, 2) == MapChunks.SEM_INTERACTION, "facility room declares an interaction cell")
	expect(MapChunks.semantic_at(room, 3, 5) == MapChunks.SEM_SPAWN, "facility room declares a spawn cell")
	expect(MapChunks.semantic_at(room, 0, 0) == MapChunks.SEM_BLOCKING, "corner wall is blocking")
	expect(MapChunks.is_walkable(room, 3, 3), "room centre is walkable")
	expect(not MapChunks.is_walkable(room, 0, 0), "wall is not walkable")
	expect(MapChunks.semantic_at(room, -1, 0) == MapChunks.SEM_BLOCKING, "outside column is blocking")
	expect(MapChunks.semantic_at(room, 0, 99) == MapChunks.SEM_BLOCKING, "outside row is blocking")
	expect(MapChunks.semantic_at(room, 3, 0) == MapChunks.SEM_TERRAIN, "north connector opens into terrain")

	expect(MapChunks.connectors_on(room, "N").size() == 1, "room has one north connector")
	expect(MapChunks.connectors_on(room, "E").size() == 1, "room has one east connector")
	expect(MapChunks.connectors_on(room, "UP").is_empty(), "unknown side returns no connectors")
	expect(MapChunks.opposite_side("N") == "S" and MapChunks.opposite_side("W") == "E", "opposite sides are symmetric")
	expect(MapChunks.connector_cell("N", 3) == Vector2i(3, 0), "north connector cell")
	expect(MapChunks.connector_cell("W", 3) == Vector2i(0, 3), "west connector cell")

	var cross := MapChunks.definition_for("crossroads")
	expect(MapChunks.can_connect(room, "E", cross, "W"), "room to crossroads east-west connects")
	expect(MapChunks.can_connect(cross, "E", room, "W"), "reverse orientation connects")
	expect(MapChunks.can_connect(room, "N", cross, "S"), "north-south connects")
	expect(not MapChunks.can_connect(room, "E", cross, "E"), "same-side connectors are rejected")
	expect(not MapChunks.can_connect(room, "E", MapChunks.definition_for("corridor_ns"), "W"), "mismatched connector sets are rejected")

	var pad := MapChunks.definition_for("extraction_pad")
	expect(MapChunks.connectors_on(pad, "N").size() == 1, "extraction pad is four-way connected")
	expect(MapChunks.can_connect(room, "E", pad, "W"), "extraction pad joins the corridor grid")
	expect(MapChunks.semantic_at(pad, 3, 2) == MapChunks.SEM_INTERACTION, "extraction pad has an interaction hint")

	var broken: Dictionary = cross.duplicate(true)
	broken["connectors"] = [{"side": "N", "offset": 0, "kind": "passage"}]
	expect(not MapChunks.validate_chunk(broken).is_empty(), "connector opening into a wall is rejected")
	var duplicate: Dictionary = cross.duplicate(true)
	duplicate["connectors"] = [
		{"side": "N", "offset": 3, "kind": "passage"},
		{"side": "N", "offset": 3, "kind": "passage"},
	]
	expect(not MapChunks.validate_chunk(duplicate).is_empty(), "duplicate connectors are rejected")
	var wrong_width: Dictionary = cross.duplicate(true)
	wrong_width["rows"] = ["###"] + cross["rows"].slice(1)
	expect(not MapChunks.validate_chunk(wrong_width).is_empty(), "wrong row width is rejected")
	expect(MapChunks.definition_for("does_not_exist").is_empty(), "unknown chunk returns empty")

	if failures.is_empty():
		print("MAP CHUNKS REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("MAP CHUNKS REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
