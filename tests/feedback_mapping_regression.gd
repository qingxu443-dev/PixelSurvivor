extends SceneTree

## 1.2 WP11 — 资源包接入回归：映射完整性、文件存在、导入设置、音频策略与视觉冗余。
## 复用 CI 的 5 项静态审计之外的检查，确保「素材真的接进来了」而不是只写了文档。

const Main = preload("res://main.gd")
const AudioMgr = preload("res://systems/audio_manager.gd")
const VfxLibrary = preload("res://systems/vfx_library.gd")
const Feedback = preload("res://core/extraction_feedback.gd")
const EntityFeedback = preload("res://core/entity_feedback.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("FEEDBACK MAPPING FAILURE: " + label)


func _initialize() -> void:
	_test_mapping_integrity()
	_test_asset_files()
	_test_import_settings()
	_test_audio_policies()
	_test_entity_feedback()
	_test_visual_redundancy()
	if failures.is_empty():
		print("FEEDBACK MAPPING REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("FEEDBACK MAPPING REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_mapping_integrity() -> void:
	expect(Feedback.validate().is_empty(), "feedback mapping validates: " + str(Feedback.validate()))
	var ids := Feedback.event_ids()
	expect(ids.size() >= 16, "all 1.2 feedback events are mapped, got %d" % ids.size())
	expect(Feedback.for_event("does_not_exist").is_empty(), "unknown event returns an empty mapping")
	var policies := Feedback.audio_registration()
	var new_keys: Array = []
	for key in policies:
		if bool(policies[key]["is_new"]):
			new_keys.append(key)
	new_keys.sort()
	expect(new_keys.size() == 8, "exactly eight new extraction sfx keys are registered, got %d" % new_keys.size())
	for key in new_keys:
		expect(Main.SFX_PATHS.has(key), "new key exists in main.gd SFX_PATHS: " + str(key))
		expect(str(Main.SFX_PATHS[key]).begins_with("res://assets/audio/sfx/extraction_"), "new key uses the 1.2 naming convention")
	for event_id in ids:
		var e := Feedback.for_event(event_id)
		expect(Main.SFX_PATHS.has(str(e["sfx"])), "event %s references a registered sfx key" % str(event_id))
	expect(Main.SFX_PATHS.has(Feedback.FALLBACK_SFX), "fallback sfx exists in SFX_PATHS")
	expect(Main.SFX_PATHS.size() == 55, "SFX_PATHS now holds 55 entries (25 + 30 entity sfx), got %d" % Main.SFX_PATHS.size())


func _test_asset_files() -> void:
	var vfx_ids: Array = VfxLibrary.ids()
	expect(vfx_ids.size() >= 19, "the 1.1 PVFX library is intact, got %d clips" % vfx_ids.size())
	var icons: Dictionary = {}
	for event_id in Feedback.event_ids():
		var e := Feedback.for_event(event_id)
		var sfx_path := str(Main.SFX_PATHS[e["sfx"]])
		expect(FileAccess.file_exists(sfx_path), "sfx file exists: " + sfx_path)
		var icon := str(e["icon"])
		icons[icon] = true
		expect(FileAccess.file_exists(icon), "icon file exists: " + icon)
		expect(vfx_ids.has(str(e["vfx"])), "event %s reuses an imported VFX clip: %s" % [str(event_id), str(e["vfx"])])
	expect(icons.size() == 3, "three new Kenney UI icons are referenced, got %d" % icons.size())
	for icon in icons:
		expect(FileAccess.file_exists(str(icon) + ".import"), "icon has a Godot import file: " + str(icon))
	for key in Feedback.audio_registration():
		if bool(Feedback.audio_registration()[key]["is_new"]):
			expect(FileAccess.file_exists(str(Main.SFX_PATHS[key]) + ".import"), "new sfx has an import file: " + str(key))


func _test_import_settings() -> void:
	for name in ["extraction_fail", "extraction_success", "extraction_warning"]:
		var path := "res://assets/ui/%s.png.import" % name
		var text := FileAccess.get_file_as_string(path)
		expect("compress/mode=0" in text, "%s is lossless" % name)
		expect("mipmaps/generate=false" in text, "%s has no mipmaps" % name)
		expect('importer="texture"' in text, "%s uses the texture importer" % name)


func _test_audio_policies() -> void:
	var mgr = AudioMgr.new()
	var policies := Feedback.audio_registration()
	for key in policies:
		var policy: Dictionary = policies[key]
		if not bool(policy["is_new"]):
			continue
		mgr.set_priority(key, int(policy["priority"]))
		mgr.set_throttle(key, float(policy["throttle"]))
		mgr.set_concurrency_limit(key, int(policy["concurrency"]))
		expect(mgr.priority_of(key) == int(policy["priority"]), "priority registered: " + str(key))
		expect(mgr.concurrency_limit(key) == int(policy["concurrency"]), "concurrency registered: " + str(key))
		expect(mgr.can_play(key, 1.0), "first play is allowed: " + str(key))
		if float(policy["throttle"]) > 0.0:
			expect(not mgr.can_play(key, 1.01), "cooldown blocks a rapid repeat: " + str(key))
			expect(mgr.can_play(key, 1.0 + float(policy["throttle"]) + 0.01), "cooldown expires: " + str(key))
	# 旧音效参数不得被 1.2 登记覆盖。
	expect(mgr.priority_of("ui_confirm") == 1, "UI sounds keep their lowest priority")
	expect(mgr.concurrency_limit("heal") == AudioMgr.MAX_CONCURRENT_PER_KEY, "legacy heal concurrency is untouched")
	expect(mgr.priority_of("unknown_key") == AudioMgr.PRIORITY_DEFAULT, "unknown key still uses the default priority")
	expect(mgr.priority_of("hurt") > mgr.priority_of("hit"), "legacy priority ordering is preserved")
	expect(mgr.priority_of("extraction_countdown_warn") > mgr.priority_of("extraction_countdown_tick"), "countdown warning outranks the tick")


func _test_entity_feedback() -> void:
	expect(EntityFeedback.validate().is_empty(), "entity feedback mapping validates: " + str(EntityFeedback.validate()))
	var keys: Array = EntityFeedback.keys()
	expect(keys.size() == 30, "30 entity sfx are registered, got %d" % keys.size())
	expect(EntityFeedback.by_category("facility").size() == 12, "twelve facility cues")
	expect(EntityFeedback.by_category("enemy").size() == 9, "nine enemy cues")
	expect(EntityFeedback.by_category("boss").size() == 6, "six boss cues")
	expect(EntityFeedback.by_category("world").size() == 3, "three world cues")
	var loops: Array = EntityFeedback.loop_keys()
	expect(loops == ["foe_drone_approach", "world_facility_hum"], "only the two ambience cues loop, got " + str(loops))
	# 实体键不得与撤离状态机键重名，否则两条反馈链会互相节流。
	var taken: Dictionary = Feedback.audio_registration()
	for key in keys:
		expect(not taken.has(key), "entity key does not collide with a state-machine key: " + str(key))
		var meta: Dictionary = EntityFeedback.for_key(key)
		expect(bool(meta["loop"]) == loops.has(key), "loop flag matches the loop key list: " + str(key))
		expect(Main.SFX_PATHS.has(key), "entity key exists in SFX_PATHS: " + str(key))
		var path := str(Main.SFX_PATHS.get(key, ""))
		expect(path == "res://assets/audio/sfx/%s.ogg" % str(key), "entity sfx file name mirrors its key: " + str(key))
		expect(FileAccess.file_exists(path), "entity sfx file exists: " + path)
		expect(FileAccess.file_exists(path + ".import"), "entity sfx has an import file: " + str(key))
	var policies: Dictionary = EntityFeedback.audio_registration()
	expect(policies.size() == 30, "entity audio policies cover all 30 keys")
	for key in policies:
		expect(str(policies[key]["bus"]) == EntityFeedback.BUS_SFX, "entity cue routes to the SFX bus: " + str(key))
		expect(str(policies[key]["integration"]) == EntityFeedback.INTEGRATION_STATE, "integration stays pending until WP3/WP4: " + str(key))
	# BGM：5 首全齐；撤离两层（探索 / 守点）必须在册且有文件。
	expect(Main.BGM_PATHS.size() == 5, "five bgm tracks are registered, got %d" % Main.BGM_PATHS.size())
	for bgm_id in ["title", "combat", "ending", "extraction", "extraction_hold"]:
		expect(Main.BGM_PATHS.has(bgm_id), "bgm id is registered: " + str(bgm_id))
		var bgm_path := str(Main.BGM_PATHS.get(bgm_id, ""))
		expect(FileAccess.file_exists(bgm_path), "bgm file exists: " + bgm_path)
		expect(FileAccess.file_exists(bgm_path + ".import"), "bgm has an import file: " + str(bgm_id))


func _test_visual_redundancy() -> void:
	var critical := 0
	for event_id in Feedback.event_ids():
		var e := Feedback.for_event(event_id)
		var visual: Dictionary = e["visual"]
		expect(str(visual["label"]) != "", "event %s always has a text label" % str(event_id))
		expect(Feedback.VISUAL_DANGERS.has(str(visual["danger"])), "event %s has a valid danger level" % str(event_id))
		if bool(e["critical"]):
			critical += 1
			expect(not ["none", "low"].has(str(visual["danger"])), "critical event %s has a real danger level" % str(event_id))
	expect(critical >= 8, "critical warnings are explicitly marked, got %d" % critical)
