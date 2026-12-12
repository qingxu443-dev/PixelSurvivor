extends SceneTree

## 1.2 WP5 —— 六类撤离设施运行时实体的回归（P1-02）。
##
## 目录测试只管「表对齐」；这条测试管「实体活着」：落位、靠近、引导、失败、
## 区域进出、出口上线、重复触发保护、清理。全部在无渲染的 headless 下跑，
## 所以绘制只做冒烟（不崩、不越界），画面本身留给真机验收。

const Catalog = preload("res://data/content_catalog.gd")
const FacilitySites = preload("res://systems/facility_sites_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("FACILITY SITES FAILURE: " + label)


func _initialize() -> void:
	_test_profiles()
	_test_build()
	_test_proximity()
	_test_channel_success()
	_test_channel_interrupt()
	_test_alarm_failure()
	_test_jam_zone()
	_test_transfer_point()
	_test_reset()
	if failures.is_empty():
		print("FACILITY SITES 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("FACILITY SITES 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _fake_map() -> Dictionary:
	return {
		"spawn": Vector2(320, 320),
		"facility_spots": [Vector2(500, 400), Vector2(700, 260), Vector2(880, 640), Vector2(420, 760)],
	}


func _test_profiles() -> void:
	var problems := FacilitySites.validate()
	expect(problems.is_empty(), "profiles validate against the catalog: %s" % str(problems))
	expect(FacilitySites.PLACEHOLDER == false, "facility numbers are frozen, not placeholders")
	expect(FacilitySites.FREEZE_TAG != "", "facility sites carry a freeze tag")
	expect(FacilitySites.kinds().size() == 6, "six runtime profiles, got %d" % FacilitySites.kinds().size())
	for kind in FacilitySites.kinds():
		var prof := FacilitySites.profile(str(kind))
		expect(str(prof.get("status", "")) == "frozen", "%s profile is frozen" % str(kind))
		expect(str(prof.get("art", "")) != "", "%s has a render profile" % str(kind))


func _test_build() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	expect(sites.size() == 6, "build places six sites, got %d" % sites.size())
	var seen: Dictionary = {}
	for site in sites:
		var kind := str((site as Dictionary).get("kind", ""))
		expect(not seen.has(kind), "site kind is unique: " + kind)
		seen[kind] = true
		expect((site as Dictionary)["pos"] != Vector2.ZERO, "%s has a real position" % kind)
		expect(str((site as Dictionary).get("state", "")) == str(Catalog.extraction_facility(kind).get("default_state", "")), "%s starts in its default state" % kind)
	# 布局点数少于六个时，补位不能落在同一个点上
	var thin := FacilitySites.build({"spawn": Vector2(320, 320), "facility_spots": []}, "city")
	expect(thin.size() == 6, "build still places six sites without layout spots")
	var unique_positions: Dictionary = {}
	for site in thin:
		unique_positions[str((site as Dictionary)["pos"])] = true
	expect(unique_positions.size() == 6, "fallback positions are distinct, got %d" % unique_positions.size())


func _test_proximity() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "power_node")
	expect(index >= 0, "power node exists")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	expect(FacilitySites.nearest_interactive(sites, at) == index, "standing on a facility selects it")
	expect(FacilitySites.nearest_interactive(sites, at + Vector2(400, 0)) == -1, "standing far away selects nothing")
	# 区域型与出口型不参与按键交互
	var jam_index := FacilitySites.find(sites, "jam_zone")
	var jam_pos: Vector2 = (sites[jam_index] as Dictionary)["pos"]
	expect(FacilitySites.nearest_interactive(sites, jam_pos) != jam_index, "zone facilities have no hand interaction")


func _test_channel_success() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "power_node")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	var started := FacilitySites.begin_channel(sites, index, at)
	expect(bool(started.get("ok", false)), "channel starts on an untouched facility")
	expect(str(started.get("audio", "")) != "", "channel start plays a facility sound")
	var total := float((sites[index] as Dictionary).get("channel_total", 0.0))
	expect(FacilitySites.tick(sites, at, total * 0.5)["events"].is_empty(), "halfway through there is no effect yet")
	var out := FacilitySites.tick(sites, at, total)
	var kinds: Array = []
	for event in (out["events"] as Array):
		kinds.append(str((event as Dictionary).get("kind", "")))
	expect(kinds.has("beacon_scale"), "power node emits a beacon scale event, got %s" % str(kinds))
	expect(not (out["audio"] as Array).is_empty(), "completion plays the done sound")
	expect(bool((sites[index] as Dictionary).get("used", false)), "completed facility is marked used")
	# 重复触发保护：同一设施不能二次生效
	var again := FacilitySites.begin_channel(sites, index, at)
	expect(not bool(again.get("ok", true)), "used facility refuses a second channel")
	expect(str(again.get("reason", "")) == "used", "second channel reports used, got %s" % str(again.get("reason", "")))
	# 每个可交互设施都要产出自己的效果，不能只有电力节点能通
	var expectations := {
		"furnace_valve": "burn_zone",
		"alarm_tower": "spawn_block",
		"surveillance_terminal": "reveal",
	}
	for kind in expectations.keys():
		var fresh := FacilitySites.build(_fake_map(), "industrial")
		var i := FacilitySites.find(fresh, str(kind))
		var pos: Vector2 = (fresh[i] as Dictionary)["pos"]
		FacilitySites.begin_channel(fresh, i, pos)
		var result := FacilitySites.tick(fresh, pos, float((fresh[i] as Dictionary)["channel_total"]))
		var produced: Array = []
		for event in (result["events"] as Array):
			produced.append(str((event as Dictionary)["kind"]))
		expect(produced.has(str(expectations[kind])), "%s produces %s, got %s" % [str(kind), str(expectations[kind]), str(produced)])


func _test_channel_interrupt() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "surveillance_terminal")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	FacilitySites.begin_channel(sites, index, at)
	# 走开 → 中断，且不消耗次数
	FacilitySites.tick(sites, at + Vector2(300, 0), 0.2)
	expect(not bool((sites[index] as Dictionary).get("channeling", true)), "leaving the radius cancels the channel")
	expect(not bool((sites[index] as Dictionary).get("used", true)), "cancelled channel keeps the facility unused")
	expect(float((sites[index] as Dictionary).get("channel", -1.0)) == 0.0, "cancelled channel resets progress")


func _test_alarm_failure() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "alarm_tower")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	FacilitySites.begin_channel(sites, index, at)
	FacilitySites.cancel_channel(sites, index, "hurt")
	expect(str((sites[index] as Dictionary).get("state", "")) == "alarm", "being hit mid-channel trips the alarm")
	expect(bool((sites[index] as Dictionary).get("failed", false)), "tripped alarm is recorded as a failure")
	expect(bool((sites[index] as Dictionary).get("used", true)), "tripped alarm consumes the interaction")


func _test_jam_zone() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "jam_zone")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	expect(not FacilitySites.zone_covers(sites, "jam_zone", at + Vector2(600, 0)), "outside the zone means no cover")
	var enter := FacilitySites.tick(sites, at, 0.2)
	var enter_audio: Array = enter["audio"] as Array
	expect(not enter_audio.is_empty(), "entering the jam zone plays a sound")
	expect(str((sites[index] as Dictionary).get("state", "")) == "entered", "zone state flips to entered")
	expect(FacilitySites.zone_covers(sites, "jam_zone", at), "inside the zone means covered")
	var leave := FacilitySites.tick(sites, at + Vector2(800, 0), 0.2)
	expect(not (leave["audio"] as Array).is_empty(), "leaving the jam zone plays a sound")
	expect(str((sites[index] as Dictionary).get("state", "")) == "left", "zone state flips back to left")


func _test_transfer_point() -> void:
	var sites := FacilitySites.build(_fake_map(), "city")
	var index := FacilitySites.find(sites, "transfer_point")
	expect(not FacilitySites.transfer_online(sites), "transfer point starts offline")
	(sites[index] as Dictionary)["state"] = "online"
	expect(FacilitySites.transfer_online(sites), "transfer point reports online")
	var out := FacilitySites.tick(sites, Vector2(320, 320), 0.1)
	var bonus := 0.0
	for event in (out["events"] as Array):
		if str((event as Dictionary).get("kind", "")) == "transfer_online":
			bonus = float((event as Dictionary).get("countdown_bonus", 0.0))
	expect(bonus > 0.0, "online transfer point grants a countdown bonus")
	var second := FacilitySites.tick(sites, Vector2(320, 320), 0.1)
	var repeats := 0
	for event in (second["events"] as Array):
		if str((event as Dictionary).get("kind", "")) == "transfer_online":
			repeats += 1
	expect(repeats == 0, "the countdown bonus is granted once, not every frame")


func _test_reset() -> void:
	var sites := FacilitySites.build(_fake_map(), "industrial")
	var index := FacilitySites.find(sites, "power_node")
	var at: Vector2 = (sites[index] as Dictionary)["pos"]
	FacilitySites.begin_channel(sites, index, at)
	FacilitySites.reset(sites)
	expect(not bool((sites[index] as Dictionary).get("channeling", true)), "reset clears channeling state")
	expect(float((sites[index] as Dictionary).get("channel", -1.0)) == 0.0, "reset clears channel progress")
