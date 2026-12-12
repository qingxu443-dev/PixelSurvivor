extends SceneTree

## batch 23：规格里剩余可做机制的回归。
## 覆盖：迷雾林 15%/5%、Boss 只吃标记不吃减速；伙伴优先索敌迷雾目标；
## 守护冲击 3.5 秒一次并挂守誓仇敌；长存之影召回减伤；
## 血色反击 30 / 猎杀强化 25；升级动态权重；觉醒卡面系数。

const PeschtaCompanion = preload("res://systems/peschta_companion.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("PESCHTA BATCH23 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_mistwood_values()
	_test_mist_target_priority()
	await _test_guard_shock()
	_test_recall_shield()
	_test_hunt_boost()
	_test_blood_counter()
	_test_draft_weights()
	_test_awakening_note()

	if failures.is_empty():
		print("PESCHTA BATCH23 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("PESCHTA BATCH23 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _spawn_game() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", "peschta")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	game.set("choosing", false)


func _enemy(uid: int, offset: Vector2, extra: Dictionary = {}) -> Dictionary:
	var e := {"hp": 60.0, "pos": (game.get("pos") as Vector2) + offset, "uid": uid,
		"boss": false, "elite": false, "slow": 0.0, "slow_time": 0.0}
	e.merge(extra, true)
	return e


## 迷雾林：普通 15%、精英 5%、Boss 不减速，但三者都吃猎印。
func _test_mistwood_values() -> void:
	await _spawn_game()
	game.set("peschta_companion", PeschtaCompanion.create(100.0, {}, {}))
	(game.get("skills") as Dictionary)["mistwood"] = true
	var normal := _enemy(201, Vector2(60, 0))
	var elite := _enemy(202, Vector2(0, 60), {"elite": true})
	var boss := _enemy(203, Vector2(-60, 0), {"boss": true})
	game.set("enemies", [normal, elite, boss])
	game.call("_peschta_apply_lure")
	expect(is_equal_approx(float(normal.get("slow", -1.0)), 0.15), "mist slows normal enemies by 15%")
	expect(is_equal_approx(float(elite.get("slow", -1.0)), 0.05), "mist slows elites by 5%")
	expect(float(boss.get("slow_time", 0.0)) == 0.0, "the boss is never slowed by mist")
	expect(float(normal.get("mist_time", 0.0)) > 0.0, "misted enemies carry a mist timer")
	var marks: Dictionary = game.get("peschta_marked")
	for uid in [201, 202, 203]:
		expect(marks.has(uid), "enemy %d still takes the hunt mark (boss included)" % uid)
	game.set("enemies", [])


func _test_mist_target_priority() -> void:
	game.set("peschta_marked", {})
	var misted := _enemy(301, Vector2(200, 0), {"mist_time": 2.0})
	var closer := _enemy(302, Vector2(150, 0))
	game.set("enemies", [closer, misted])
	var target: Dictionary = game.call("_peschta_companion_target", game.get("pos"))
	expect(int(target.get("uid", -1)) == 301, "the companion prefers a misted enemy inside reach")
	game.set("enemies", [])


## 守护冲击：单价 0.70×BP、半径 100 px、命中挂守誓仇敌，且不是每帧触发。
func _test_guard_shock() -> void:
	var companion := PeschtaCompanion.create(100.0, {}, {})
	companion["form"] = PeschtaCompanion.FORM_GUARD
	game.set("peschta_companion", companion)
	game.call("spawn_enemy", "runner", (game.get("pos") as Vector2) + Vector2(0, 420))
	var near: Dictionary = (game.get("enemies") as Array)[-1]
	near["pos"] = Vector2((game.get("peschta_companion") as Dictionary).get("pos", game.get("pos"))) + Vector2(0, 40)
	near["hp"] = 5000.0
	near["max_life"] = 5000.0
	game.call("spawn_enemy", "runner", (game.get("pos") as Vector2) + Vector2(420, 0))
	var far: Dictionary = (game.get("enemies") as Array)[-1]
	far["pos"] = Vector2((game.get("peschta_companion") as Dictionary).get("pos", game.get("pos"))) + Vector2(400, 0)
	far["hp"] = 5000.0
	far["max_life"] = 5000.0
	var timers: Dictionary = game.get("timers")
	timers["peschta_guard_shock"] = 0.0
	var hp_before := float(near["hp"])
	game.call("peschta_skills", 0.016)
	expect(float(near["hp"]) < hp_before, "a ready guard shock actually hits nearby enemies")
	expect(float(near.get("vow_enemy_time", 0.0)) > 0.0, "shocked enemies get the vow-enemy mark")
	expect(float(far.get("vow_enemy_time", 0.0)) == 0.0, "enemies outside 100 px are untouched")
	var hp_mid := float(near["hp"])
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(near["hp"]), hp_mid), "the shock does not fire every frame")
	game.set("enemies", [])


## 长存之影：召回后 3 秒受伤 -20%，到期恢复。
func _test_recall_shield() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {"enduring_shadow": true})
	c["dormant"] = true
	c["entity_count"] = 0
	c["hp"] = 0.0
	c["resource"] = 100.0
	expect(PeschtaCompanion.recall(c), "the companion can be recalled when dormant with enough snow hatred")
	expect(is_equal_approx(float(c.get("recall_shield_time", 0.0)), 3.0), "recall arms a 3 second shield")
	expect(is_equal_approx(PeschtaCompanion.damage_taken_multiplier(c), 0.8), "the shield cuts damage taken by 20%")
	var hit := PeschtaCompanion.damage_companion(c, 100.0)
	expect(is_equal_approx(float(hit["applied"]), 80.0), "damage_companion respects the recall shield")
	PeschtaCompanion.tick_boosts(c, 3.1)
	expect(is_equal_approx(PeschtaCompanion.damage_taken_multiplier(c), 1.0), "the shield expires after 3 seconds")
	var plain := PeschtaCompanion.create(100.0, {}, {})
	plain["dormant"] = true
	plain["entity_count"] = 0
	plain["hp"] = 0.0
	plain["resource"] = 100.0
	PeschtaCompanion.recall(plain)
	expect(float(plain.get("recall_shield_time", 0.0)) == 0.0, "without enduring shadow there is no shield")


## 猎杀强化：25 雪恨换 4 秒 +35% 攻速 / +20% 伤害；到期恢复。
func _test_hunt_boost() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {})
	c["resource"] = 40.0
	var base_interval := PeschtaCompanion.attack_interval(c)
	var base_damage := PeschtaCompanion.attack_damage(c, 100.0)
	expect(PeschtaCompanion.try_hunt_boost(c), "hunt boost can be bought at 25 snow hatred")
	expect(is_equal_approx(float(c["resource"]), 15.0), "hunt boost spends exactly 25")
	expect(is_equal_approx(PeschtaCompanion.attack_interval(c), base_interval / 1.35), "boost shortens the attack interval by 35%")
	expect(is_equal_approx(PeschtaCompanion.attack_damage(c, 100.0), base_damage * 1.2), "boost raises companion damage by 20%")
	PeschtaCompanion.tick_boosts(c, 4.1)
	expect(is_equal_approx(PeschtaCompanion.attack_interval(c), base_interval), "the boost expires after 4 seconds")
	c["resource"] = 24.0
	expect(not PeschtaCompanion.try_hunt_boost(c), "below 25 snow hatred nothing is spent")


## 血色反击：30 雪恨，2.0×BP，资源不足不扣。
func _test_blood_counter() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {})
	c["resource"] = 45.0
	expect(PeschtaCompanion.try_blood_counter(c), "blood counter can be cast at 30 snow hatred")
	expect(is_equal_approx(float(c["resource"]), 15.0), "blood counter spends exactly 30")
	expect(not PeschtaCompanion.try_blood_counter(c), "blood counter fails below 30 and keeps the resource")
	expect(is_equal_approx(float(c["resource"]), 15.0), "a failed counter costs nothing")
	expect(is_equal_approx(float(PeschtaCompanion.COUNTER_COEFFICIENT), 2.0), "counter multiplier stays at 2.0 BP")


## 动态权重：基础 100、投入 +8/级（上限 32）、近期重复 ×0.65、连续缺席 ×1.20、地板生效。
func _test_draft_weights() -> void:
	game.set("draft_history", [])
	game.set("skills", {})
	var base: float = game.call("_branch_weight", "blades")
	expect(is_equal_approx(base, 100.0), "an untouched branch starts at the base weight")
	game.set("skills", {"blades": 3})
	expect(is_equal_approx(float(game.call("_branch_weight", "blades")), 124.0), "levels add 8 weight each, capped at +32")
	game.set("draft_history", [["blades"], []])
	expect(float(game.call("_branch_weight", "blades")) < 124.0, "recent repeats are penalised")
	game.set("draft_history", [[], [], []])
	expect(float(game.call("_branch_weight", "blades")) > 124.0, "three silent drafts raise the weight")
	game.set("draft_history", [["blades"], ["blades"], ["blades"], ["blades"], ["blades"], ["blades"]])
	expect(float(game.call("_branch_weight", "blades")) >= 20.0, "the weight floor keeps branches draftable")
	game.set("skills", {})
	game.set("draft_history", [])
	var order: Array = game.call("_weighted_branch_order", ["blades", "fracture"], "fracture")
	expect(str(order[0]) == "fracture", "the focus branch is offered first")
	expect(order.size() == 2, "weighted ordering keeps every legal branch")


## 觉醒卡注：拉普兰德写明 +0.2×BP，其他角色不加。
func _test_awakening_note() -> void:
	game.set("hero", "lappland")
	expect(str(game.call("_awakening_note")).contains("+0.2×BP"), "Lappland awakening cards state the real coefficient")
	game.set("hero", "peschta")
	expect(str(game.call("_awakening_note")) == "", "other heroes keep the plain awakening tag")
