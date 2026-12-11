extends SceneTree

## 1.2 关卡简报回归。
## 校验：每个模式与挑战都有可查的简报（目标 / 失败 / 机制 / 引导），
## 且简报里写的数字与真实运行器常量一致，防止文案与实现漂移。

const Briefing = preload("res://core/challenge_briefing.gd")
const ModeRegistry = preload("res://core/mode_registry.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const CrimsonRunner = preload("res://challenges/crimson_circulation_runner.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("CHALLENGE BRIEFING FAILURE: " + label)


func _initialize() -> void:
	_test_every_mode_has_briefing()
	_test_every_challenge_has_briefing()
	_test_crimson_numbers_match_runner()
	_test_extraction_briefing()
	_test_upcoming_challenges()
	if failures.is_empty():
		print("CHALLENGE BRIEFING REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("CHALLENGE BRIEFING REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_every_mode_has_briefing() -> void:
	for mode_id in ModeRegistry.MODES:
		var brief := Briefing.briefing_for(mode_id, "")
		expect(not brief.is_empty(), "mode %s has a briefing" % str(mode_id))
		if brief.is_empty():
			continue
		expect(str(brief.get("title", "")) != "", "mode %s briefing has a title" % str(mode_id))
		expect(str(brief.get("objective", "")) != "", "mode %s briefing states the objective" % str(mode_id))
		expect((brief.get("mechanics", []) as Array).size() >= 2, "mode %s briefing explains the mechanics" % str(mode_id))
		expect((brief.get("guidance", []) as Array).size() >= 2, "mode %s briefing gives actionable guidance" % str(mode_id))
		var text := Briefing.text_for(mode_id, "")
		expect(text.contains("通关目标") and text.contains("操作引导"), "mode %s briefing text is rendered" % str(mode_id))


func _test_every_challenge_has_briefing() -> void:
	for challenge_id in ModeRegistry.CHALLENGES:
		var brief := Briefing.briefing_for("challenge", challenge_id)
		expect(not brief.is_empty(), "challenge %s has a briefing" % str(challenge_id))
		if brief.is_empty():
			continue
		expect(str(brief.get("objective", "")) != "", "challenge %s states the objective" % str(challenge_id))
		expect(str(brief.get("failure", "")) != "", "challenge %s states the failure condition" % str(challenge_id))
		expect((brief.get("mechanics", []) as Array).size() >= 3, "challenge %s explains at least three mechanics" % str(challenge_id))
		expect((brief.get("guidance", []) as Array).size() >= 2, "challenge %s gives at least two guidance tips" % str(challenge_id))
		var text := Briefing.text_for("challenge", challenge_id)
		expect(text.contains("机制详解") and text.contains("失败条件"), "challenge %s briefing text is rendered" % str(challenge_id))


func _test_crimson_numbers_match_runner() -> void:
	# 简报里的数值必须等于运行器真实常量，否则玩家会被文案误导。
	expect(is_equal_approx(CrimsonRunner.NODE_COST, float(Briefing.CRIMSON["node_cost"])), "briefing node cost matches the runner")
	expect(is_equal_approx(CrimsonRunner.NODE_REPAIR_COST, float(Briefing.CRIMSON["repair_cost"])), "briefing repair cost matches the runner")
	expect(is_equal_approx(CrimsonRunner.NODE_INTERACTION_TIME, float(Briefing.CRIMSON["hold_seconds"])), "briefing hold time matches the runner")
	expect(is_equal_approx(CrimsonRunner.BLOOD_RETURN_INTERVAL, float(Briefing.CRIMSON["return_interval"])), "briefing return interval matches the runner")
	expect(is_equal_approx(CrimsonRunner.BLOOD_RETURN_AMOUNT, float(Briefing.CRIMSON["return_amount"])), "briefing return amount matches the runner")
	expect(is_equal_approx(CrimsonRunner.BLOOD_RETURN_CAP, float(Briefing.CRIMSON["return_cap"])), "briefing return cap matches the runner")
	expect(is_equal_approx(CrimsonRunner.HAZARD_START, float(Briefing.CRIMSON["hazard_start"])), "briefing hazard start matches the runner")
	var config: Dictionary = ModeRegistry.CHALLENGES["crimson_circulation"]
	expect(is_equal_approx(float(config.get("time", 0.0)), float(Briefing.CRIMSON["time"])), "briefing timer matches the challenge config")
	expect(is_equal_approx(float(config.get("boss_at", 0.0)), float(Briefing.CRIMSON["boss_at"])), "briefing boss time matches the challenge config")
	# 难度必须真的被调平过，不能回到当初那组劝退数值。
	expect(float(CrimsonRunner.NODE_COST) <= 12.0, "node activation cost is not above 12 blood")
	expect(float(CrimsonRunner.NODE_REPAIR_COST) <= 8.0, "node repair cost is not above 8 blood")
	expect(float(CrimsonRunner.HAZARD_START) >= 210.0, "contamination does not start before 3:30")
	expect(float(config.get("time", 0.0)) >= 330.0, "the trial is at least 5:30 long")
	expect(float(config.get("boss_at", 0.0)) <= 200.0, "the boss arrives with at least two minutes to spare")


func _test_extraction_briefing() -> void:
	var brief := Briefing.briefing_for("extraction", "")
	expect(not brief.is_empty(), "the extraction mode has a briefing")
	expect((brief.get("mechanics", []) as Array).size() >= 5, "the extraction briefing covers the whole loop")
	var text := Briefing.text_for("extraction", "")
	expect(text.contains("信标") and text.contains("守点") and text.contains("倒计时"), "extraction briefing names the three stages")
	expect(text.contains("撤离区范围内永远不会刷怪"), "extraction briefing states the safe-zone rule")


func _test_upcoming_challenges() -> void:
	var briefs := Briefing.upcoming_challenge_briefings()
	expect(briefs.size() == 2, "both new hero challenges have briefings")
	var ids: Array = []
	for brief in briefs:
		ids.append(str(brief["challenge_id"]))
		expect(str(brief["objective"]) != "", "upcoming challenge %s states the objective" % str(brief["challenge_id"]))
		expect((brief["mechanics"] as Array).size() >= 4, "upcoming challenge %s explains the mechanics" % str(brief["challenge_id"]))
		expect((brief["guidance"] as Array).size() >= 3, "upcoming challenge %s gives guidance" % str(brief["challenge_id"]))
		expect(not bool(brief["available"]), "upcoming challenges are not marked as playable yet")
	expect(ids.has(HeroSpec.CHALLENGE_WINTER_RETURN), "winter return briefing exists")
	expect(ids.has(HeroSpec.CHALLENGE_MOONHUNT), "moon hunt briefing exists")
	var texts := Briefing.upcoming_texts()
	expect(texts.size() == 2, "both upcoming briefings render as text")
	for entry in texts:
		expect(str(entry["text"]).contains("操作引导"), "upcoming briefing text includes guidance")
