extends SceneTree

## 1.2 WP3 前置 —— 六类撤离设施目录回归。
##
## 目录本身不含玩法数值（`numbers_frozen` 全为 false），所以这里不校验数字大小，
## 只校验「ID / 状态 / 音效键 / 美术 ID」四者是否对齐，以及设施表与
## core/entity_feedback.gd 的 12 条 facility 音效是否双向不漂移。
##
## 人话：以后谁改了设施状态名却忘了改音效表（或反过来），这条测试必须红。

const Catalog = preload("res://data/content_catalog.gd")
const EntityFeedback = preload("res://core/entity_feedback.gd")
const Main = preload("res://main.gd")

const EXPECTED_IDS: Array = [
	"alarm_tower", "furnace_valve", "jam_zone",
	"power_node", "surveillance_terminal", "transfer_point",
]
const VALID_KINDS: Array = ["interactive", "zone", "exit"]

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("FACILITY CATALOG FAILURE: " + label)


func _initialize() -> void:
	_test_id_set()
	_test_entry_shape()
	_test_audio_alignment()
	_test_reverse_coverage()
	_test_no_leak_into_1_1()
	if failures.is_empty():
		print("FACILITY CATALOG REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("FACILITY CATALOG REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_id_set() -> void:
	var ids := Catalog.extraction_facility_ids()
	expect(ids.size() == 6, "exactly six extraction facilities, got %d" % ids.size())
	expect(ids == EXPECTED_IDS, "facility ids match the frozen set, got %s" % str(ids))
	for id in EXPECTED_IDS:
		expect(not Catalog.extraction_facility(str(id)).is_empty(), "facility resolves: " + str(id))
	expect(Catalog.extraction_facility("does_not_exist").is_empty(), "unknown facility returns an empty dictionary")
	# 深拷贝：改返回值不能污染常量表
	var probe: Dictionary = Catalog.extraction_facility("power_node")
	probe["name"] = "被改坏了"
	expect(str(Catalog.EXTRACTION_FACILITIES["power_node"]["name"]) == "电力节点", "accessor returns a deep copy")


func _test_entry_shape() -> void:
	var seen_art: Dictionary = {}
	for id in EXPECTED_IDS:
		var fid := str(id)
		var f: Dictionary = Catalog.extraction_facility(fid)
		var name := str(f.get("name", ""))
		var kind := str(f.get("kind", ""))
		expect(name != "", "%s has a display name" % fid)
		expect(VALID_KINDS.has(kind), "%s has a valid kind, got %s" % [fid, kind])
		var states: Array = f.get("states", [])
		expect(states.size() == 2, "%s has exactly two states, got %d" % [fid, states.size()])
		expect(states.has(str(f.get("default_state", ""))), "%s default_state is one of its states" % fid)
		# 音效与美术都以「状态名」为键，键集必须完全一致，否则状态切换时会对不上
		var audio: Dictionary = f.get("audio", {})
		var art: Dictionary = f.get("art", {})
		var state_keys: Array = states.duplicate()
		state_keys.sort()
		var audio_keys: Array = audio.keys()
		audio_keys.sort()
		var art_keys: Array = art.keys()
		art_keys.sort()
		expect(audio_keys == state_keys, "%s audio keys mirror its states, got %s" % [fid, str(audio_keys)])
		expect(art_keys == state_keys, "%s art keys mirror its states, got %s" % [fid, str(art_keys)])
		# 美术 ID 只有 idle / active 两种底图，命名必须是 <id>_idle / <id>_active
		for state in states:
			var art_id := str(art.get(state, ""))
			expect(
				art_id == fid + "_idle" or art_id == fid + "_active",
				"%s art id follows <id>_idle|<id>_active, got %s" % [fid, art_id]
			)
			expect(not seen_art.has(art_id), "art id is unique across facilities: " + art_id)
			seen_art[art_id] = fid
		var both_art: Array = [fid + "_idle", fid + "_active"]
		for art_id in both_art:
			expect(seen_art.has(art_id), "%s exposes both idle and active art, missing %s" % [fid, art_id])
		# 1.2 收尾：数值已冻结为 FAC-01~06 基线，效果已接入运行时实体
		expect(bool(f.get("numbers_frozen", false)) == true, "%s numbers are frozen in the 1.2 baseline" % fid)
		expect(str(f.get("effect_state", "")) == "implemented", "%s effect is implemented in facility_sites_1_2" % fid)
		var interact := float(f.get("interact_seconds", -1.0))
		expect(interact >= 0.0, "%s interact_seconds is not negative" % fid)
		if kind == "interactive":
			expect(interact > 0.0, "%s interactive facility needs a positive interact time" % fid)
		else:
			expect(interact == 0.0, "%s %s has no hand interaction time" % [fid, kind])
		var hold: Dictionary = f.get("state_hold_seconds", {})
		for hold_state in hold.keys():
			expect(states.has(str(hold_state)), "%s state_hold_seconds key is a real state: %s" % [fid, str(hold_state)])
			expect(float(hold[hold_state]) > 0.0, "%s state_hold_seconds is positive: %s" % [fid, str(hold_state)])


func _test_audio_alignment() -> void:
	for id in EXPECTED_IDS:
		var fid := str(id)
		var f: Dictionary = Catalog.extraction_facility(fid)
		var audio: Dictionary = f.get("audio", {})
		for state in f.get("states", []):
			var key := str(audio.get(state, ""))
			expect(key != "", "%s/%s maps to an sfx key" % [fid, str(state)])
			var row := EntityFeedback.for_key(key)
			expect(not row.is_empty(), "%s/%s sfx key exists in entity_feedback: %s" % [fid, str(state), key])
			if row.is_empty():
				continue
			expect(str(row.get("category", "")) == "facility", "%s/%s sfx is filed under facility" % [fid, str(state)])
			expect(str(row.get("entity", "")) == fid, "%s/%s sfx points back at the same facility" % [fid, str(state)])
			expect(str(row.get("state", "")) == str(state), "%s/%s sfx carries the same state name" % [fid, str(state)])
			expect(bool(row.get("loop", true)) == false, "%s/%s facility sfx is one-shot, not a loop" % [fid, str(state)])
			expect(Main.SFX_PATHS.has(key), "%s/%s sfx key is registered in main.gd: %s" % [fid, str(state), key])


func _test_reverse_coverage() -> void:
	# 反向：entity_feedback 里所有 facility 类目的键都必须被目录用到，一条都不能剩
	var used: Dictionary = {}
	for id in EXPECTED_IDS:
		var f: Dictionary = Catalog.extraction_facility(str(id))
		var audio: Dictionary = f.get("audio", {})
		for state in audio.keys():
			used[str(audio[state])] = true
	var registered: Array = []
	for key in EntityFeedback.keys():
		var row := EntityFeedback.for_key(str(key))
		if str(row.get("category", "")) != "facility":
			continue
		registered.append(str(key))
		expect(used.has(str(key)), "facility sfx %s is wired into the catalog" % str(key))
	registered.sort()
	expect(registered.size() == 12, "entity_feedback holds twelve facility sfx, got %d" % registered.size())
	expect(used.size() == 12, "catalog consumes twelve facility sfx, got %d" % used.size())


func _test_no_leak_into_1_1() -> void:
	# 1.1 常规关卡会随机撒 Catalog.FACILITIES，撤离设施绝不能混进去
	expect(Catalog.FACILITIES.size() == 4, "the 1.1 facility table still holds four entries, got %d" % Catalog.FACILITIES.size())
	for id in EXPECTED_IDS:
		expect(not Catalog.FACILITIES.has(str(id)), "extraction facility does not leak into 1.1 FACILITIES: " + str(id))
