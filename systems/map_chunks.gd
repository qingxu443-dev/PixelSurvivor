extends RefCounted

## 1.2 WP2 — 地图模块库（MapChunkDefinition）与连接器规则。
## 语义网格用字符表达五类玩法语义，不把贴图 ID 当作玩法语义（预案 54.1）。
## 纯数据层：不创建 Node、不绘制、不改 main.gd。

const SEM_TERRAIN := "terrain"
const SEM_BLOCKING := "blocking"
const SEM_NAVIGATION := "navigation"
const SEM_INTERACTION := "interaction"
const SEM_SPAWN := "spawn"

const CHAR_SEMANTIC := {
	".": SEM_TERRAIN,
	"#": SEM_BLOCKING,
	"+": SEM_NAVIGATION,
	"?": SEM_INTERACTION,
	"S": SEM_SPAWN,
}

const WALKABLE: Array = [SEM_TERRAIN, SEM_NAVIGATION, SEM_INTERACTION, SEM_SPAWN]
const SIDES: Array = ["N", "E", "S", "W"]
const GRID := 8
const CONNECTOR_OFFSET := 3

const CHUNK_LIBRARY := {
	"corridor_ns": {
		"id": "corridor_ns",
		"tags": ["corridor"],
		"rows": [
			"###.####",
			"###.####",
			"###.####",
			"###.####",
			"###.####",
			"###.####",
			"###.####",
			"###.####",
		],
		"connectors": [
			{"side": "N", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "S", "offset": CONNECTOR_OFFSET, "kind": "passage"},
		],
	},
	"corridor_ew": {
		"id": "corridor_ew",
		"tags": ["corridor"],
		"rows": [
			"########",
			"########",
			"########",
			"........",
			"########",
			"########",
			"########",
			"########",
		],
		"connectors": [
			{"side": "E", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "W", "offset": CONNECTOR_OFFSET, "kind": "passage"},
		],
	},
	"crossroads": {
		"id": "crossroads",
		"tags": ["junction"],
		"rows": [
			"###.####",
			"###.####",
			"###.####",
			"........",
			"###.####",
			"###.####",
			"###.####",
			"###.####",
		],
		"connectors": [
			{"side": "N", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "E", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "S", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "W", "offset": CONNECTOR_OFFSET, "kind": "passage"},
		],
	},
	"facility_room": {
		"id": "facility_room",
		"tags": ["room", "facility"],
		"rows": [
			"###.####",
			"#......#",
			"#..?...#",
			"........",
			"#......#",
			"#..S...#",
			"#......#",
			"###.####",
		],
		"connectors": [
			{"side": "N", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "E", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "S", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "W", "offset": CONNECTOR_OFFSET, "kind": "passage"},
		],
	},
	"extraction_pad": {
		"id": "extraction_pad",
		"tags": ["extraction"],
		"rows": [
			"###.####",
			"#......#",
			"#..?...#",
			"........",
			"#......#",
			"#......#",
			"#......#",
			"###.####",
		],
		"connectors": [
			{"side": "N", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "S", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "E", "offset": CONNECTOR_OFFSET, "kind": "passage"},
			{"side": "W", "offset": CONNECTOR_OFFSET, "kind": "passage"},
		],
	},
}


static func chunks() -> Dictionary:
	return CHUNK_LIBRARY.duplicate(true)


static func definition_for(chunk_id: String) -> Dictionary:
	if not CHUNK_LIBRARY.has(chunk_id):
		return {}
	var d: Dictionary = CHUNK_LIBRARY[chunk_id]
	return d.duplicate(true)


static func semantic_of(ch: String) -> String:
	return str(CHAR_SEMANTIC.get(ch, SEM_BLOCKING))


static func semantic_at(def: Dictionary, x: int, y: int) -> String:
	var rows: Array = def.get("rows", [])
	if y < 0 or y >= rows.size() or x < 0 or x >= GRID:
		return SEM_BLOCKING
	var row := str(rows[y])
	if x >= row.length():
		return SEM_BLOCKING
	return semantic_of(row.substr(x, 1))


static func is_walkable(def: Dictionary, x: int, y: int) -> bool:
	return WALKABLE.has(semantic_at(def, x, y))


static func connectors_on(def: Dictionary, side: String) -> Array:
	var out: Array = []
	for c in def.get("connectors", []):
		if c is Dictionary and str(c.get("side", "")) == side:
			out.append((c as Dictionary).duplicate(true))
	return out


static func connector_cell(side: String, offset: int) -> Vector2i:
	match side:
		"N": return Vector2i(offset, 0)
		"S": return Vector2i(offset, GRID - 1)
		"E": return Vector2i(GRID - 1, offset)
		"W": return Vector2i(0, offset)
	return Vector2i(-1, -1)


static func opposite_side(side: String) -> String:
	match side:
		"N": return "S"
		"S": return "N"
		"E": return "W"
		"W": return "E"
	return ""


## 两侧连接器必须数量一致、kind 一致、offset 对称、且两边边缘格都可走。
static func can_connect(a: Dictionary, a_side: String, b: Dictionary, b_side: String) -> bool:
	if opposite_side(a_side) != b_side:
		return false
	var left := connectors_on(a, a_side)
	var right := connectors_on(b, b_side)
	if left.is_empty() or left.size() != right.size():
		return false
	for c in left:
		var matched := false
		for d in right:
			if str(c.get("kind", "")) == str(d.get("kind", "")) and int(c.get("offset", -1)) == int(d.get("offset", -2)):
				matched = true
				break
		if not matched:
			return false
		var cell_a := connector_cell(a_side, int(c.get("offset", -1)))
		var cell_b := connector_cell(b_side, int(c.get("offset", -1)))
		if not is_walkable(a, cell_a.x, cell_a.y) or not is_walkable(b, cell_b.x, cell_b.y):
			return false
	return true


static func validate_chunk(def: Dictionary) -> Array:
	var problems: Array = []
	var rows: Array = def.get("rows", [])
	if rows.size() != GRID:
		problems.append("%s needs exactly %d rows" % [str(def.get("id", "?")), GRID])
	for row in rows:
		if str(row).length() != GRID:
			problems.append("%s has a row of wrong width" % str(def.get("id", "?")))
			break
	var seen: Dictionary = {}
	for c in def.get("connectors", []):
		if not (c is Dictionary):
			problems.append("connector is not a dictionary")
			continue
		var side := str(c.get("side", ""))
		if not SIDES.has(side):
			problems.append("unknown connector side %s" % side)
			continue
		var offset := int(c.get("offset", -1))
		if offset < 0 or offset >= GRID:
			problems.append("connector offset out of range")
			continue
		var sig := "%s:%d" % [side, offset]
		if seen.has(sig):
			problems.append("duplicate connector %s" % sig)
		seen[sig] = true
		var cell := connector_cell(side, offset)
		if not is_walkable(def, cell.x, cell.y):
			problems.append("connector %s opens into a wall" % sig)
	return problems


static func validate_library() -> Array:
	var problems: Array = []
	for id in CHUNK_LIBRARY.keys():
		var def: Dictionary = CHUNK_LIBRARY[id]
		if str(def.get("id", "")) != str(id):
			problems.append("%s id mismatch" % str(id))
		for p in validate_chunk(def):
			problems.append("%s: %s" % [str(id), str(p)])
	return problems
