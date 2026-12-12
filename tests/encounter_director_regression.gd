extends SceneTree

## 1.2 WP7 — 敌人调度确定性、守点区保护、Boss 弱点阶段与猎印边界回归。
## 全部配置为 PLACEHOLDER，本测试只验证结构不变式，不冻结任何数值。

const Director = preload("res://systems/encounter_director.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("ENCOUNTER FAILURE: " + label)


func _cells(spawns: Array) -> Array:
	var out: Array = []
	for s in spawns:
		out.append(s["cell"])
	return out


func _initialize() -> void:
	_test_validation_and_pressure()
	_test_determinism()
	_test_hold_area_protection()
	_test_caps_and_cooldown()
	_test_boss_phases()
	_test_mark_boundaries()
	_test_dispose()
	if failures.is_empty():
		print("ENCOUNTER DIRECTOR REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("ENCOUNTER DIRECTOR REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_validation_and_pressure() -> void:
	var d := Director.create("run-wp7", 20261211)
	expect(Director.validate(d).is_empty(), "director validates: " + str(Director.validate(d)))
	var broken := Director.create("", -1, {"max_wave_count": 1, "elite_chance": 2.0})
	expect(not Director.validate(broken).is_empty(), "invalid config is rejected")
	expect(Director.pressure("explore") < Director.pressure("beacon"), "beacon pressure exceeds explore")
	expect(Director.pressure("beacon") < Director.pressure("hold"), "hold pressure exceeds beacon")
	expect(Director.pressure("hold") < Director.pressure("countdown"), "countdown pressure peaks")
	expect(Director.pressure("resolved") == 0.0, "resolved phase has no pressure")
	expect(Director.pressure("unknown") == 0.0, "unknown phase has no pressure")
	expect(not Director.PLACEHOLDER, "encounter numbers are frozen into the 1.2 baseline")
	expect(Director.FREEZE_TAG != "", "encounter director carries a freeze tag")
	expect(Director.ELITE_ARCHETYPES.size() == 3, "three 1.2 elite archetypes are declared")


func _test_determinism() -> void:
	var a := Director.create("run-det", 777)
	var b := Director.create("run-det", 777)
	var c := Director.create("run-det", 778)
	var hold: Array = [[5, 5]]
	var occ: Array = [[0, 0]]
	var wa: Array = []
	var wb: Array = []
	var wc: Array = []
	for phase in ["explore", "objective", "beacon", "hold", "countdown"]:
		wa.append_array(Director.spawn_wave(a, phase, occ, hold, 12, 12))
		wb.append_array(Director.spawn_wave(b, phase, occ, hold, 12, 12))
		wc.append_array(Director.spawn_wave(c, phase, occ, hold, 12, 12))
	expect(wa.size() > 0, "waves are produced")
	expect(str(wa) == str(wb), "same seed and inputs produce identical waves")
	expect(str(wa) != str(wc), "different seed produces different waves")
	expect(int(a["rng_state"]) == int(b["rng_state"]), "rng state stays deterministic")
	var ids: Dictionary = {}
	var unique := true
	for s in wa:
		if ids.has(s["id"]):
			unique = false
		ids[s["id"]] = true
	expect(unique, "spawn ids are unique across waves")


func _test_hold_area_protection() -> void:
	var d := Director.create("run-hold", 42, {"max_concurrent": 100})
	var hold: Array = [[3, 3], [4, 3], [3, 4], [4, 4]]
	var occupied: Array = [[0, 0], [1, 1]]
	var spawns := Director.spawn_wave(d, "hold", occupied, hold, 6, 6)
	expect(not spawns.is_empty(), "hold-phase wave is produced")
	var safe := true
	for cell in _cells(spawns):
		if hold.has(cell) or occupied.has(cell):
			safe = false
		if int(cell[0]) < 0 or int(cell[0]) >= 6 or int(cell[1]) < 0 or int(cell[1]) >= 6:
			safe = false
	expect(safe, "no spawn lands in the hold area, occupied cells, or outside the grid")
	expect(Director.spawn_wave(d, "resolved", occupied, hold, 6, 6).is_empty(), "resolved phase spawns nothing")
	expect(Director.spawn_wave(d, "hold", occupied, hold, 0, 0).is_empty(), "zero-size grid spawns nothing")


func _test_caps_and_cooldown() -> void:
	var d := Director.create("run-cap", 5, {"base_wave_count": 4, "max_wave_count": 5, "elite_chance": 1.0, "elite_cooldown_waves": 2, "max_concurrent": 12})
	var first := Director.spawn_wave(d, "beacon", [], [], 10, 10)
	expect(first.size() <= 5, "wave count respects max_wave_count")
	expect(str(first[0]["kind"]) != "grunt", "elite appears when chance is certain")
	expect(Director.ELITE_ARCHETYPES.has(first[0]["kind"]), "elite kind is a declared archetype")
	var second := Director.spawn_wave(d, "beacon", [], [], 10, 10)
	var second_elite := false
	for s in second:
		if str(s["kind"]) != "grunt":
			second_elite = true
	expect(not second_elite, "elite cooldown prevents a second elite immediately")
	var d2 := Director.create("run-cap2", 9, {"max_concurrent": 3, "base_wave_count": 5, "max_wave_count": 8})
	var total := 0
	for i in range(4):
		total += Director.spawn_wave(d2, "countdown", [], [], 10, 10).size()
	expect(total == 3, "concurrent cap stops further spawns, got %d" % total)
	Director.despawn(d2, 2)
	expect(Director.spawn_wave(d2, "countdown", [], [], 10, 10).size() == 2, "despawn frees capacity")


func _test_boss_phases() -> void:
	var d := Director.create("run-boss", 11, {"boss_hp": 100.0, "boss_expose_seconds": 2.0})
	Director.spawn_boss(d)
	Director.spawn_boss(d)
	var boss: Dictionary = d["boss"]
	expect(float(boss["hp"]) == 100.0, "boss starts at configured hp")
	expect(str(boss["phase"]) == Director.BOSS_PHASE_DORMANT, "boss begins dormant")
	expect(Director.update(d, 0.5).has("boss_approach"), "update moves boss into approach")
	var armored := Director.apply_boss_damage(d, 30.0, false)
	expect(not bool(armored["applied"]), "boss is armored outside weakpoint windows")
	expect(float(boss["hp"]) == 100.0, "no damage leaks through armor")
	expect(Director.expose_weakpoint(d), "weakpoint can be opened")
	expect(str(boss["phase"]) == Director.BOSS_PHASE_EXPOSED, "boss enters exposed phase")
	var hit := Director.apply_boss_damage(d, 30.0, false)
	expect(bool(hit["applied"]) and is_equal_approx(float(hit["damage"]), 30.0), "exposed boss takes damage")
	expect(Director.update(d, 5.0).has("boss_weakpoint_closed"), "weakpoint closes after the window")
	expect(str(boss["phase"]) == Director.BOSS_PHASE_APPROACH, "boss returns to approach")
	var enraged := Director.apply_boss_damage(d, 45.0, true)
	expect(bool(enraged["applied"]), "explicit weakpoint hit still lands outside the window")
	expect(str(boss["phase"]) == Director.BOSS_PHASE_ENRAGED, "low hp triggers enrage")
	var killed := Director.apply_boss_damage(d, 999.0, false)
	expect(bool(killed["applied"]) and is_equal_approx(float(killed["damage"]), 25.0), "damage is clamped to remaining hp")
	expect(str(boss["phase"]) == Director.BOSS_PHASE_DEFEATED, "boss reaches defeated")
	expect(not Director.apply_boss_damage(d, 10.0, true)["applied"], "defeated boss ignores further damage")
	expect(not Director.expose_weakpoint(d), "defeated boss cannot be re-exposed")
	var events := Director.drain_events(d)
	expect(events.has("boss_defeated") and events.has("boss_armored"), "boss events are emitted for audio/VFX layers")
	expect(Director.drain_events(d).is_empty(), "events drain once")


func _test_mark_boundaries() -> void:
	var d := Director.create("run-mark", 3)
	Director.spawn_boss(d)
	var boss_mark := Director.apply_mark(d, "boss")
	expect(bool(boss_mark["marked"]), "boss can be marked")
	expect(not bool(boss_mark["redirects_aggro"]), "boss mark never redirects aggro")
	expect(str(d["boss"]["aggro_owner"]) == "script", "boss aggro stays owned by its phase script")
	var jammer := Director.apply_mark(d, "signal_jammer")
	expect(not bool(jammer["marked"]), "signal jammer resists marks")
	var breaker := Director.apply_mark(d, "hold_breaker")
	expect(bool(breaker["marked"]), "hold breaker can be marked")
	expect(bool(breaker["redirects_aggro"]), "partial lure resistance still allows a lure")
	expect(is_equal_approx(float(breaker["lure_effectiveness"]), 0.75), "partial resistance weakens the lure")
	var hunter := Director.apply_mark(d, "path_hunter")
	expect(bool(hunter["marked"]) and bool(hunter["redirects_aggro"]), "path hunter can be lured")
	expect(is_equal_approx(float(hunter["lure_effectiveness"]), 1.0), "no resistance means a full-strength lure")
	var grunt := Director.apply_mark(d, "grunt")
	expect(bool(grunt["marked"]), "normal enemy can be marked")
	expect(is_equal_approx(float(boss_mark["lure_effectiveness"]), 0.0), "boss lure effectiveness is zero")


func _test_dispose() -> void:
	var d := Director.create("run-dispose", 100)
	Director.spawn_boss(d)
	Director.spawn_wave(d, "hold", [], [], 8, 8)
	Director.dispose(d)
	expect(bool(d["disposed"]), "director is marked disposed")
	expect((d["boss"] as Dictionary).is_empty(), "boss state is cleared")
	expect(int(d["active_count"]) == 0, "enemy count is cleared")
	expect((d["events"] as Array).is_empty(), "temporary events are cleared")
	expect(Director.spawn_wave(d, "countdown", [], [], 8, 8).is_empty(), "disposed director spawns nothing")
