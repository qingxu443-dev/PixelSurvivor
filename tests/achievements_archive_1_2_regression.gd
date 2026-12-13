extends SceneTree

## 1.2 成就扩展 + 局外战区档案回归。

const Achievements1_2 = preload("res://systems/achievements_1_2.gd")
const WarArchive = preload("res://systems/war_archive.gd")

var failures: Array[String] = []

func expect(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)
		push_error("ACHIEVEMENT/ARCHIVE 1.2 FAILURE: " + label)

func _initialize() -> void:
	_test_achievement_definitions()
	_test_achievement_idempotency()
	_test_boss_finisher_achievements()
	_test_archive_record()

	if failures.is_empty():
		print("ACHIEVEMENT/ARCHIVE 1.2 REGRESSION PASS (4 checks)")
		quit(0)
	else:
		push_error("ACHIEVEMENT/ARCHIVE 1.2 REGRESSION FAILED: %d checks" % failures.size())
		quit(1)

func _test_achievement_definitions() -> void:
	expect(Achievements1_2.validate_definitions().is_empty(), "achievement definitions are valid")
	expect(Achievements1_2.DEFINITIONS.size() >= 19, "at least 19 achievements defined (8 base + 11 1.2)")
	# §9.2 隐藏成就：至少 3 项标记 hidden，未解锁前不展示名称。
	var hidden := 0
	for id in Achievements1_2.DEFINITIONS:
		if bool(Achievements1_2.DEFINITIONS[id].get("hidden", false)):
			hidden += 1
	expect(hidden >= 3, "at least three hidden achievements are defined")

func _test_achievement_idempotency() -> void:
	var profile := {"achievements": [], "stats": {"runs": 1, "wins": 1, "kills": 150, "max_level": 12, "elite_kills": 3, "boss_kills": 1, "heroes_used": []}, "codex": {"extraction_wins": 1}}
	# 撤离成功 + 高价值回收 + 精英清理。
	var result := {"success": true, "mode_id": "extraction", "challenge_id": "", "map_id": "industrial", "kills": 150, "time": 300.0, "elite_kills": 6, "high_value_carried": true, "main_done": true}
	var new_ach := Achievements1_2.evaluate(profile, result)
	expect(new_ach.has("first_extraction"), "first extraction achievement unlocks")
	expect(new_ach.has("high_value_recovery"), "high value recovery achievement unlocks")
	expect(new_ach.has("elite_cleanup"), "elite cleanup achievement unlocks")
	# 幂等：已解锁的不再重复返回。
	profile["achievements"] = new_ach
	var again := Achievements1_2.evaluate(profile, result)
	expect(not again.has("first_extraction"), "already-unlocked achievement is not re-returned")

func _test_boss_finisher_achievements() -> void:
	expect(Achievements1_2.DEFINITIONS.has("furnace_overseer_kill"), "监管者终结 achievement is defined")
	expect(Achievements1_2.DEFINITIONS.has("warden_zero_kill"), "零号终结 achievement is defined")
	expect(str(Achievements1_2.DEFINITIONS["furnace_overseer_kill"].get("name", "")) == "监管者终结", "furnace finisher name matches spec")
	expect(str(Achievements1_2.DEFINITIONS["warden_zero_kill"].get("group", "")) == "战斗", "boss finishers live in 战斗 group")
	var profile := {"achievements": [], "stats": {"runs": 3, "boss_kills": 2, "bosses_defeated": {"furnace_overseer": 1, "warden_zero_ai": 0}}}
	var unlocked := Achievements1_2.evaluate(profile, {})
	expect(unlocked.has("furnace_overseer_kill"), "furnace overseer kill unlocks 监管者终结")
	expect(not unlocked.has("warden_zero_kill"), "warden zero stays locked until defeated")
	profile["stats"]["bosses_defeated"]["warden_zero_ai"] = 1
	var unlocked2 := Achievements1_2.evaluate(profile, {})
	expect(unlocked2.has("warden_zero_kill"), "warden zero kill unlocks 零号终结")
	profile["achievements"] = unlocked2
	expect(Achievements1_2.evaluate(profile, {}).is_empty(), "boss finishers are not re-returned once unlocked")
	# 没有 bosses_defeated 表的旧档案不应崩，也不应误解锁。
	var legacy := {"achievements": [], "stats": {"boss_kills": 5}}
	expect(not Achievements1_2.evaluate(legacy, {}).has("furnace_overseer_kill"), "legacy profile without boss ledger does not unlock")


func _test_archive_record() -> void:
	var profile := {}
	WarArchive.record(profile, {"success": true, "mode_id": "extraction", "challenge_id": "", "map_id": "industrial", "hero": "mage", "time": 300.0, "kills": 80, "elite_kills": 3, "boss_kills": 0, "resources_carried": 2, "main_done": true, "side_done": false})
	var archive: Dictionary = profile.get("war_archive", {})
	expect(int(archive.get("extraction_success", 0)) == 1, "archive records one successful extraction")
	expect(int(archive.get("total_entries", 0)) == 1, "archive records one entry")
	expect(float(archive.get("map_best", {}).get("industrial", 0.0)) == 300.0, "archive records map best time")
	expect(WarArchive.hero_extraction_rate(profile, "mage") == 1.0, "mage has 100% extraction rate")
	# §10：最高单局回收必须单独记录，并保留那一局的地图/角色/时间。
	WarArchive.record(profile, {"success": true, "mode_id": "extraction", "map_id": "city", "hero": "warden", "time": 260.0, "kills": 40, "resources_carried": 5})
	var best_archive: Dictionary = profile.get("war_archive", {})
	expect(int(best_archive.get("resources_best", 0)) == 5, "archive records best single-run recovery")
	expect(int(best_archive.get("resources_total", 0)) == 7, "archive keeps cumulative recovery")
	var best_run: Dictionary = best_archive.get("resources_best_run", {})
	expect(str(best_run.get("map", "")) == "city" and str(best_run.get("hero", "")) == "warden", "best run keeps map and hero")
	# 低回收局不得覆盖最高纪录。
	WarArchive.record(profile, {"success": false, "mode_id": "extraction", "map_id": "industrial", "hero": "mage", "time": 120.0, "resources_carried": 1})
	expect(int(profile["war_archive"].get("resources_best", 0)) == 5, "lower recovery does not overwrite best")
	# 历史摘要设上限，超出淘汰最旧。
	for i in range(WarArchive.HISTORY_LIMIT + 5):
		WarArchive.record(profile, {"success": false, "mode_id": "survival", "map_id": "industrial", "hero": "mage", "time": 100.0, "kills": 10})
	var history: Array = profile["war_archive"].get("history", [])
	expect(history.size() <= WarArchive.HISTORY_LIMIT, "history is capped and prunes oldest entries")
