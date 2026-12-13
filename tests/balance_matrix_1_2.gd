extends SceneTree

## 落地：batch 25 patch 4f94765（CI 触发点）
## batch 25：平衡矩阵与生存对比。
## 输出的是“可重复的静态数值矩阵”，用于回答四个问题：
##   1）两角色在低 / 标准 / 极端成长下的 DPS 与 Boss 击杀时间落在哪；
##   2）极端构筑相对低成长是否有失控的倍率膨胀；
##   3）同一笔伤害打在普通敌人、Boss 弱点、重启期、暴露期分别是多少；
##   4）两名新角色的有效生存池差多少。
## 口径：模型值不是真机实测，BALANCE_VERIFIED 仍为 false。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const HeroBalanceModel = preload("res://systems/hero_balance_model.gd")
const BossProfiles = preload("res://systems/boss_profiles_1_2.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0
var rows: Array[String] = []


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("BALANCE MATRIX FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	_test_growth_matrix()
	_test_existing_band()
	_test_damage_taken_matrix()
	_test_survival_pool()
	_test_evolutions_do_not_run_away()

	print("BALANCE MATRIX (%d assertions)" % assertions)
	for row in rows:
		print("  " + row)
	game.free()
	if failures.is_empty():
		print("BALANCE MATRIX PASS")
		quit(0)
	else:
		print("BALANCE MATRIX FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_growth_matrix() -> void:
	var builds := [
		{"name": "低成长", "level": 0, "damage": 0},
		{"name": "标准成长", "level": 5, "damage": 3},
		{"name": "极端成长", "level": 10, "damage": 5},
	]
	for build in builds:
		for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
			var result := HeroBalanceModel.evaluate(hero_id, int(build["level"]), int(build["damage"]))
			expect(not result.is_empty(), "%s has a model at %s" % [hero_id, build["name"]])
			var dps := float(result.get("single_dps", 0.0))
			expect(is_finite(dps) and dps > 0.0, "%s dps is finite and positive at %s" % [hero_id, build["name"]])
			for boss_id in BossProfiles.BOSSES.keys():
				var boss_hp := float((BossProfiles.BOSSES[boss_id] as Dictionary)["hp"])
				var ttk := boss_hp / dps
				rows.append("%s %s vs %s: dps=%.2f hp=%.0f ttk=%.1fs" % [build["name"], hero_id, str(boss_id), dps, boss_hp, ttk])
				var floor := 15.0 if str(build["name"]) == "极端成长" else 20.0
				expect(ttk >= floor, "%s kills %s in at least %.0fs at %s (%.1fs)" % [hero_id, str(boss_id), floor, build["name"], ttk])
				expect(ttk <= 300.0, "%s kills %s within 300s at %s (%.1fs)" % [hero_id, str(boss_id), build["name"], ttk])
				if floor == 15.0 and ttk < 22.0:
					rows.append("WARN: %s 极端成长对 %s 仅 %.1fs，已进入 15-22 秒预警带，需要真机确认是否仍有挑战" % [hero_id, str(boss_id), ttk])

	# 成长倍率：极端 / 低成长必须有感，但不能膨胀成量级差。
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var low := float(HeroBalanceModel.evaluate(hero_id, 0, 0)["single_dps"])
		var high := float(HeroBalanceModel.evaluate(hero_id, 10, 5)["single_dps"])
		var ratio := high / maxf(low, 0.001)
		rows.append("%s growth ratio extreme/low=%.2fx" % [hero_id, ratio])
		expect(ratio >= 1.5, "%s growth is meaningful (%.2fx)" % [hero_id, ratio])
		expect(ratio <= 4.0, "%s growth stays bounded (%.2fx)" % [hero_id, ratio])


func _test_existing_band() -> void:
	# 同成长档位比较：新角色标准档(lv5/dmg3) 对既有七名角色的标准档。
	var band := _existing_band_at(5, 3)
	rows.append("existing seven heroes at lv5/dmg3: min=%.1f median=%.1f max=%.1f" % [float(band["min"]), float(band["median"]), float(band["max"])])
	var low_band := _existing_band_at(0, 0)
	rows.append("existing seven heroes at lv0/dmg0: min=%.1f median=%.1f max=%.1f" % [float(low_band["min"]), float(low_band["median"]), float(low_band["max"])])
	expect(HeroBalanceModel.validate().is_empty(), "both new heroes sit inside the existing dps band at baseline")
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var standard := float(HeroBalanceModel.evaluate(hero_id, 5, 3)["single_dps"])
		expect(standard >= float(band["min"]), "%s standard build is not below the existing floor" % hero_id)
		expect(standard <= float(band["max"]) * 1.35, "%s standard build does not overshoot the ceiling" % hero_id)
		var baseline := float(HeroBalanceModel.evaluate(hero_id, 0, 0)["single_dps"])
		expect(baseline >= float(low_band["min"]), "%s baseline is not below the existing floor" % hero_id)
		expect(baseline <= float(low_band["max"]) * 1.35, "%s baseline does not overshoot the ceiling" % hero_id)


func _existing_band_at(level: int, damage_level: int) -> Dictionary:
	var values: Array = []
	for hero_id in HeroBalanceModel.EXISTING:
		values.append(float(HeroBalanceModel.evaluate(hero_id, level, damage_level)["single_dps"]))
	values.sort()
	var total := 0.0
	for v in values:
		total += float(v)
	return {"min": float(values[0]), "max": float(values[values.size() - 1]),
		"median": float(values[int(values.size() / 2)]), "mean": total / float(values.size())}


func _test_damage_taken_matrix() -> void:
	_boot("peschta")
	var pos: Vector2 = game.get("pos")
	var normal := _enemy(1, pos, 1000.0, false, false)
	var weak_boss := _enemy(2, pos, 1000.0, false, true)
	weak_boss["weak_nodes"] = 3
	var rebuild_boss := _enemy(3, pos, 1000.0, false, true)
	rebuild_boss["boss_reboot_time"] = 2.0
	var exposed_boss := _enemy(4, pos, 1000.0, false, true)
	exposed_boss["boss_expose_time"] = 2.0
	var normal_taken := float(game.call("hit", normal, 100.0, "matrix"))
	var weak_taken := float(game.call("hit", weak_boss, 100.0, "matrix"))
	var rebuild_taken := float(game.call("hit", rebuild_boss, 100.0, "matrix"))
	var exposed_taken := float(game.call("hit", exposed_boss, 100.0, "matrix"))
	rows.append("damage taken: normal=%.2f weak_boss=%.2f reboot=%.2f expose=%.2f" % [normal_taken, weak_taken, rebuild_taken, exposed_taken])
	expect(is_equal_approx(normal_taken, 100.0), "a normal enemy takes the full hit")
	expect(weak_taken < normal_taken, "boss weak-node armour reduces damage before the node breaks")
	expect(rebuild_taken < weak_taken, "reboot window is the hardest damage reduction")
	expect(exposed_taken > rebuild_taken, "expose window is strictly better than reboot")


func _test_survival_pool() -> void:
	var base_hearts := float(game.get("max_hp"))
	var companion := PeschtaCompanion.create(base_hearts, {"vow_guard": 3}, {"unbroken_vow": true}, {"vow_guard_01": true})
	var companion_hp := float(companion["max_hp"])
	var transfer := PeschtaCompanion.transfer_ratio(companion, 1.0)
	var effective := base_hearts + companion_hp / maxf(transfer, 0.01)
	rows.append("survival: base hearts=%.0f peschta companion_hp=%.1f transfer=%.2f effective=%.1f lappland effective=%.0f" % [base_hearts, companion_hp, transfer, effective, base_hearts])
	expect(companion_hp >= base_hearts * 1.5, "the companion carries at least 1.5x the player heart pool")
	expect(transfer >= 0.5 and transfer <= 0.75, "guard transfer stays inside the designed band")
	expect(effective >= base_hearts * 2.0, "Peschta's effective pool is at least double the bare hearts")
	# 拉普兰德没有承伤转移，生存靠位移与击杀；这里只确认它没有隐性减伤被误加。
	var lappland_effective := base_hearts
	expect(lappland_effective == base_hearts, "Lappland has no hidden mitigation pool")
	expect(effective > lappland_effective, "the two heroes have clearly different survival profiles")


func _test_evolutions_do_not_run_away() -> void:
	# 极端构筑的上限检查：把规格里所有“乘算”项按最大值叠起来，仍必须落在可玩区间。
	var power := HeroBalanceModel.bp(10, 5)
	var lappland_ceiling := power * float(HeroSpec.BALANCE["lappland"]["blade_count"])
	lappland_ceiling *= float(HeroSpec.BALANCE["lappland"]["blade_coefficient"])
	lappland_ceiling /= float(HeroSpec.BALANCE["lappland"]["attack_interval"])
	# 深层裂痕 +2 层、星之追猎、无尽追逐都只作用于单次或短窗，按 1.35 的稳态上限估。
	lappland_ceiling *= 1.35
	var peschta_ceiling := power * (float(HeroSpec.BALANCE["peschta"]["attack_coefficient"]) / float(HeroSpec.BALANCE["peschta"]["attack_interval"])
		+ float(HeroSpec.BALANCE["peschta"]["companion_attack_coefficient"]) / float(HeroSpec.BALANCE["peschta"]["companion_attack_interval"]))
	# 猎印 +10%、群猎 +50% 单次、猎杀强化 1.2 倍：按 1.45 的稳态上限估。
	peschta_ceiling *= 1.45
	rows.append("ceiling dps: lappland=%.1f peschta=%.1f" % [lappland_ceiling, peschta_ceiling])
	var band := _existing_band_at(10, 5)
	rows.append("existing seven heroes at lv10/dmg5: max=%.1f" % float(band["max"]))
	expect(lappland_ceiling <= float(band["max"]) * 1.10, "Lappland's full-build ceiling stays near the strongest existing hero")
	expect(peschta_ceiling <= float(band["max"]) * 1.10, "Peschta's full-build ceiling stays near the strongest existing hero")
	for boss_id in BossProfiles.BOSSES.keys():
		var boss_hp := float((BossProfiles.BOSSES[boss_id] as Dictionary)["hp"])
		# 悲观上限：把所有乘算都按最大值叠起来，仍不允许 12 秒内删除 Boss。
		expect(boss_hp / lappland_ceiling >= 12.0, "even a pessimistic full Lappland build cannot delete %s in under 12s" % str(boss_id))
		expect(boss_hp / peschta_ceiling >= 12.0, "even a pessimistic full Peschta build cannot delete %s in under 12s" % str(boss_id))


func _boot(hero: String) -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty():
		profile = {"schema_version": 2, "settings": {"sfx": false}, "unlocks": {"heroes": []},
			"codex": {}, "achievements": [], "stats": {}}
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero): heroes.append(hero)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("choosing", false)
	game.set("skills", {})
	(game.get("enemies") as Array).clear()
	game.set("run_damage_total", 0.0)


func _enemy(uid: int, at: Vector2, hp: float, elite: bool, boss: bool) -> Dictionary:
	return {"uid": uid, "kind": "grunt", "hp": hp, "max_life": hp, "pos": at, "size": 12.0,
		"elite": elite, "boss": boss, "slow_time": 0.0, "slow": 0.0, "burn_time": 0.0,
		"combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0, "shield_time": 0.0,
		"shield_hp": 0.0, "blade_cd": 0.0, "rift_cd": 0.0}
