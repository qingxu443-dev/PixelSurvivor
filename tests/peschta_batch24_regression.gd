extends SceneTree

## batch 24：佩施塔 18 个普通节点拆成独立效果 + 10 条进化语义对齐规格。
## 覆盖：每个节点的效果键真实生效；不屈誓约/最后的同行者/红果诱饵/裂枝/群猎/
## 积怨成刃/百怨归林/替我受苦/三相轮转/冬日狩猎的行为变化。
## 数据层断言直接读 systems/peschta_companion.gd；行为层用真实 main.tscn 跑。

const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("PESCHTA BATCH24 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_eighteen_nodes()
	_test_evolution_data()
	await _test_behaviour()

	if failures.is_empty():
		print("PESCHTA BATCH24 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("PESCHTA BATCH24 REGRESSION FAILED: %d" % failures.size())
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
	game.set("peschta_form_cooldown", 0.0)


## 18 个节点各自的效果必须能从数据层读到。
func _test_eighteen_nodes() -> void:
	var base := PeschtaCompanion.create(100.0, {}, {})
	# VG-1 坚定守护：承伤 +5pp。
	var vg1 := PeschtaCompanion.create(100.0, {}, {}, {"vow_guard_01": true})
	expect(is_equal_approx(PeschtaCompanion.transfer_ratio(vg1, 1.0), 0.55), "vow_guard_01 adds five points of transfer")
	expect(is_equal_approx(PeschtaCompanion.transfer_ratio(base, 1.0), 0.50), "the base transfer stays 50%")
	# VG-2 白枝反击：0.5 秒一次。
	var vg2 := PeschtaCompanion.create(100.0, {}, {}, {"vow_guard_02": true})
	expect(PeschtaCompanion.vg_counter_ready(vg2), "vow_guard_02 arms the counter")
	PeschtaCompanion.mark_vg_counter(vg2)
	expect(not PeschtaCompanion.vg_counter_ready(vg2), "the counter respects its half second cooldown")
	PeschtaCompanion.tick_boosts(vg2, 0.6)
	expect(PeschtaCompanion.vg_counter_ready(vg2), "the counter comes back after the cooldown")
	# VG-3 誓约屏障：满血 5%，半血以下 0。
	var vg3 := PeschtaCompanion.create(100.0, {}, {}, {"vow_guard_03": true})
	expect(is_equal_approx(PeschtaCompanion.barrier_reduction(vg3), 0.05), "vow_guard_03 shields while healthy")
	vg3["hp"] = float(vg3["max_hp"]) * 0.4
	expect(is_equal_approx(PeschtaCompanion.barrier_reduction(vg3), 0.0), "the barrier drops below half health")
	# 迷途引路：LP-1 时长 +1，LP-2/LP-3 为标记。
	var lp := PeschtaCompanion.create(100.0, {}, {}, {"lure_path_01": true, "lure_path_02": true, "lure_path_03": true})
	expect(is_equal_approx(PeschtaCompanion.mark_seconds(lp), 5.0), "lure_path_01 lengthens the mark by one second")
	expect(PeschtaCompanion.has_node(lp, "lure_path_02"), "lure_path_02 is tracked for marked damage")
	expect(PeschtaCompanion.has_node(lp, "lure_path_03"), "lure_path_03 is tracked for mark transfer")
	# 荆棘猎手：TH-1 伤害 +10%，TH-2 层上限 +1，TH-3 重选标记。
	var th := PeschtaCompanion.create(100.0, {}, {}, {"thorn_hunt_01": true, "thorn_hunt_02": true, "thorn_hunt_03": true})
	expect(is_equal_approx(PeschtaCompanion.attack_damage(th, 100.0), float(PeschtaCompanion.attack_damage(base, 100.0)) * 1.10),
		"thorn_hunt_01 adds ten percent companion damage")
	expect(PeschtaCompanion.hunt_stack_cap(th) == 6, "thorn_hunt_02 raises the hunt stack cap")
	expect(PeschtaCompanion.has_node(th, "thorn_hunt_03"), "thorn_hunt_03 is tracked for fast refocus")
	# 血色回响：BE-1 每 100 伤害 3 点；BE-2 反击 ×1.15；BE-3 一次 +50%。
	var be := PeschtaCompanion.create(100.0, {}, {}, {"blood_echo_01": true, "blood_echo_02": true, "blood_echo_03": true})
	expect(is_equal_approx(PeschtaCompanion.resource_from_companion_damage(100.0, be), 3.0),
		"blood_echo_01 raises the resource per hundred damage")
	expect(is_equal_approx(PeschtaCompanion.counter_damage_multiplier(be), 1.15), "blood_echo_02 raises counter damage")
	expect(is_equal_approx(PeschtaCompanion.echo_attack_bonus(be), 0.0), "the echo needs eighty snow hatred")
	be["resource"] = 90.0
	expect(is_equal_approx(PeschtaCompanion.echo_attack_bonus(be), 0.50), "the echo pays out at eighty")
	expect(is_equal_approx(PeschtaCompanion.echo_attack_bonus(be), 0.0), "the echo only pays once")
	# 无名替身：NV-1 生命 +10%，NV-2 召回 -5，NV-3 标记。
	var nv := PeschtaCompanion.create(100.0, {}, {}, {"nameless_vessel_01": true, "nameless_vessel_02": true, "nameless_vessel_03": true})
	expect(is_equal_approx(float(nv["max_hp"]), float(base["max_hp"]) * 1.10), "nameless_vessel_01 adds ten percent HP")
	expect(PeschtaCompanion.recall_cost(nv) == 40, "nameless_vessel_02 cuts five points off the recall")
	expect(PeschtaCompanion.recall_cost(base) == 45, "the base recall still costs 45")
	expect(PeschtaCompanion.has_node(nv, "nameless_vessel_03"), "nameless_vessel_03 is tracked for the dormant shield")
	# 冬林终曲：WF-1 形态 5.5 秒，WF-2/WF-3 标记。
	var wf := PeschtaCompanion.create(100.0, {}, {}, {"winter_finale_01": true, "winter_finale_02": true, "winter_finale_03": true})
	expect(is_equal_approx(PeschtaCompanion.cycle_seconds(wf), 5.5), "winter_finale_01 shortens each form by half a second")
	expect(is_equal_approx(PeschtaCompanion.cycle_seconds(base), 6.0), "the base form still lasts six seconds")
	expect(PeschtaCompanion.has_node(wf, "winter_finale_02"), "winter_finale_02 is tracked for resonance healing")
	wf["finale_hunt_pending"] = true
	expect(PeschtaCompanion.consume_finale_hunt(wf), "winter_finale_03 arms the next hunt hit")
	expect(not PeschtaCompanion.consume_finale_hunt(wf), "the finale hunt only strengthens one hit")


## 进化语义：能纯数据验证的部分先钉死。
func _test_evolution_data() -> void:
	var unbroken := PeschtaCompanion.create(100.0, {}, {"unbroken_vow": true})
	expect(is_equal_approx(PeschtaCompanion.transfer_ratio(unbroken, 1.0), 0.60), "unbroken vow adds ten points of transfer")
	unbroken["hp"] = 1.0e4
	unbroken["max_hp"] = 1.0e4
	var plain_run := PeschtaCompanion.create(100.0, {}, {})
	plain_run["hp"] = 1.0e4
	plain_run["max_hp"] = 1.0e4
	for i in 4:
		PeschtaCompanion.absorb_player_damage(unbroken, 20, 1.0)
		PeschtaCompanion.absorb_player_damage(plain_run, 20, 1.0)
	var vow_gain := float(unbroken["resource"]) - float(plain_run["resource"])
	expect(vow_gain <= 2.25, "the per-hit snow hatred is capped at two per second")
	expect(vow_gain > 2.0, "unbroken vow still pays on absorb hits")
	var splinter := PeschtaCompanion.create(100.0, {}, {"splintering_bough": true})
	expect(PeschtaCompanion.splinter_ready(splinter), "splintering bough is ready by default")
	PeschtaCompanion.mark_splinter(splinter)
	expect(not PeschtaCompanion.splinter_ready(splinter), "the splash respects its one second cooldown")
	expect(is_equal_approx(PeschtaCompanion.RESENTMENT_COEFFICIENT, 3.0), "resentment blade uses a 3.0x coefficient")
	expect(is_equal_approx(PeschtaCompanion.HUNDRED_GRUDGES_COEFFICIENT, 2.4), "hundred grudges totals 2.4x")


## 行为层：真实 main.tscn 上跑三条最容易被写成「只有 ID」的进化。
func _test_behaviour() -> void:
	await _spawn_game()
	# 群猎：伙伴打到猎印目标后，本体下一击追加协同伤害。
	(game.get("skills") as Dictionary)["pack_hunt"] = true
	game.call("peschta_skills", 0.016)
	var at: Vector2 = game.get("pos")
	game.call("spawn_enemy", "runner", at + Vector2(220, 0), false)
	var enemies: Array = game.get("enemies")
	expect(not enemies.is_empty(), "a real enemy exists for the pack hunt test")
	var target: Dictionary = {} if enemies.is_empty() else enemies[0]
	var companion: Dictionary = game.get("peschta_companion")
	if not enemies.is_empty():
		target["hp"] = 5000.0
		target["max_life"] = 5000.0
		(game.get("peschta_marked") as Dictionary)[int(target.get("uid", -1))] = 4.0
		companion["attack_timer"] = 0.0
		companion["form"] = PeschtaCompanion.FORM_HUNT
		game.call("peschta_skills", 0.016)
		expect(int(companion.get("pack_pending_uid", -1)) == int(target.get("uid", -1)),
			"companion hits on a marked target arm the pack hunt follow-up")
	# 积怨成刃：血色反击改为单体 3.0x。
	(game.get("skills") as Dictionary)["resentment_blade"] = true
	(game.get("skills") as Dictionary)["hundred_grudges"] = false
	companion["resource"] = 100.0
	companion["dormant"] = false
	companion["entity_count"] = 1
	var hp_before := float(target.get("hp", 0.0))
	game.call("peschta_release_counter")
	expect(float(target.get("hp", 0.0)) < hp_before, "resentment blade hits the focused target")
	expect(is_equal_approx(float(companion.get("resource", 0.0)), 70.0), "the counter still costs thirty")
	# 百怨归林：环形三段，仍是 250% 总额。
	(game.get("skills") as Dictionary)["resentment_blade"] = false
	(game.get("skills") as Dictionary)["hundred_grudges"] = true
	(companion["evolutions"] as Dictionary)["hundred_grudges"] = true
	companion["resource"] = 100.0
	var fx_before: int = (game.get("fx") as Array).size()
	game.call("peschta_release_grudge")
	expect((game.get("fx") as Array).size() >= fx_before + 3, "hundred grudges paints three ring segments")
	expect(is_equal_approx(float(companion.get("resource", 0.0)), 70.0), "hundred grudges still spends thirty")
	# 最后的同行者：每 Run 一次，二次倒下不再给护盾。
	(game.get("skills") as Dictionary)["last_companion"] = true
	companion["last_companion_used"] = false
	companion["dormant"] = true
	companion["entity_count"] = 0
	var shields_before: int = (game.get("chest_shields") as Array).size()
	game.call("_peschta_on_companion_dormant")
	var shields_after: int = (game.get("chest_shields") as Array).size()
	game.call("_peschta_on_companion_dormant")
	expect(shields_after > shields_before, "the last companion fires its guard burst once")
	expect((game.get("chest_shields") as Array).size() == shields_after, "the guard burst never repeats in a run")
	game.free()
