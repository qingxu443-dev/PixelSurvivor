extends SceneTree

## batch 25：战斗边界与撤离结算审计。
## 目标不是“再跑一遍正常流程”，而是把玩家最容易把数值玩坏的地方逐一钉住：
## 冷却重置、同帧重复触发、伤害上限与叠乘、目标失效、死亡判定、极端构筑不发散，
## 以及新角色的范围伤害会不会污染撤离结算（多领奖 / 多扣资源 / 重复结算）。
## 另有一组真实 main.tscn 断言：伤害只按剩余生命结算、尸体不再吃伤害、Boss 击杀只记一次。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const LapplandBlades = preload("res://systems/lappland_blades.gd")
const ExtractionFlow = preload("res://systems/extraction_flow.gd")
const MissionGraph = preload("res://systems/mission_graph.gd")
const RunContext = preload("res://core/run_context.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("COMBAT BOUNDARY FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _all_nodes() -> Dictionary:
	var out := {}
	for node_id in HeroSpec.PESCHTA_NODE_TABLE.keys():
		out[str(node_id)] = true
	return out


func _all_peschta_evolutions() -> Dictionary:
	return {"unbroken_vow": true, "last_companion": true, "red_fruit_lure": true, "mistwood": true,
		"splintering_bough": true, "suffer_for_me": true, "threefold_rotation": true, "winter_hunt": true}


func _all_lappland_evolutions() -> Dictionary:
	return {"moonlit_combo": true, "breaking_point": true, "star_chase": true, "deep_fracture": true,
		"blood_echo_field": true, "silent_domain": true, "star_swarm": true, "eclipse_backlash": true,
		"blade_finale": true, "eternal_hunt": true}


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	_test_peschta_cooldowns()
	_test_peschta_caps()
	_test_lappland_cooldowns()
	_test_lappland_caps()
	_test_targeting()
	await _test_death_judgement()
	await _test_extreme_peschta()
	await _test_extreme_lappland()
	await _test_extraction_settlement()

	game.free()
	if failures.is_empty():
		print("COMBAT BOUNDARY REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("COMBAT BOUNDARY REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_peschta_cooldowns() -> void:
	var c := PeschtaCompanion.create(6.0, {}, {"suffer_for_me": true}, _all_nodes())
	# 替我受苦：25 点累计才触发，触发后 1 秒硬冷却。
	c["suffer_credit"] = 24.0
	expect(not PeschtaCompanion.try_suffer_counter(c), "suffer counter waits for the 25 point threshold")
	c["suffer_credit"] = 25.0
	expect(PeschtaCompanion.try_suffer_counter(c), "suffer counter fires at 25 points")
	c["suffer_credit"] = 25.0
	expect(not PeschtaCompanion.try_suffer_counter(c), "suffer counter cannot fire twice in the same second")
	PeschtaCompanion.tick_boosts(c, 0.99)
	expect(not PeschtaCompanion.try_suffer_counter(c), "suffer counter still on cooldown at 0.99s")
	PeschtaCompanion.tick_boosts(c, 0.02)
	expect(PeschtaCompanion.try_suffer_counter(c), "suffer counter recovers after the one second cooldown")
	# 白枝反击：0.5 秒。
	expect(PeschtaCompanion.vg_counter_ready(c), "vow counter starts ready")
	PeschtaCompanion.mark_vg_counter(c)
	expect(not PeschtaCompanion.vg_counter_ready(c), "vow counter enters cooldown")
	PeschtaCompanion.vg_counter_ready(c, 0.49)
	expect(not PeschtaCompanion.vg_counter_ready(c), "vow counter still cooling at 0.49s")
	expect(PeschtaCompanion.vg_counter_ready(c, 0.02), "vow counter recovers at 0.51s")
	# 碎枝：1 秒，且必须有进化。
	var plain := PeschtaCompanion.create(6.0, {}, {}, {})
	expect(not PeschtaCompanion.splinter_ready(plain), "splinter needs the evolution")
	var splinter := PeschtaCompanion.create(6.0, {}, {"splintering_bough": true}, {})
	expect(PeschtaCompanion.splinter_ready(splinter), "splinter starts ready")
	PeschtaCompanion.mark_splinter(splinter)
	expect(not PeschtaCompanion.splinter_ready(splinter), "splinter is limited to once per second")


func _test_peschta_caps() -> void:
	var c := PeschtaCompanion.create(6.0, {}, {"unbroken_vow": true, "threefold_rotation": true}, _all_nodes())
	var cap := float(c["max_hp"]) * PeschtaCompanion.TRANSFER_CAP_RATIO
	var absorbed_total := 0.0
	for i in 40:
		var hit := PeschtaCompanion.absorb_damage(c, 200.0, 1.0)
		absorbed_total += float(hit["to_companion"])
		expect(float(hit["to_companion"]) <= cap + 0.001, "single transfer stays under the 15 percent cap")
		expect(float(hit["to_companion"]) + float(hit["to_player"]) <= 200.0 + 0.001, "transfer never creates extra damage")
	expect(absorbed_total <= float(c["max_hp"]) + 0.001, "total absorbed damage cannot exceed companion HP")
	expect(float(c["hp"]) >= 0.0, "companion HP never goes negative")
	expect(bool(c["dormant"]), "the companion eventually goes dormant under sustained damage")
	var after := PeschtaCompanion.absorb_damage(c, 50.0, 1.0)
	expect(float(after["to_companion"]) == 0.0, "a dormant companion takes no further transfer")
	expect(float(after["to_player"]) == 50.0, "a dormant companion returns the full hit to the player")
	# 猎杀层数上限：5 + 荆棘猎手第 2 阶 1。用一具未休眠的伙伴，避免承伤测试的休眠状态干扰。
	var hunter := PeschtaCompanion.create(6.0, {}, {}, _all_nodes())
	hunter["form"] = PeschtaCompanion.FORM_HUNT
	for i in 30:
		PeschtaCompanion.register_hunt_hit(hunter)
	expect(int(hunter["hunt_stacks"]) == PeschtaCompanion.hunt_stack_cap(hunter), "hunt stacks stop at the cap")
	expect(int(hunter["hunt_stacks"]) == 6, "thorn hunt raises the cap to six")
	# 资源上限：无论加多少次都不能越过 100。
	for i in 50:
		PeschtaCompanion.add_resource(hunter, 30.0)
	expect(float(hunter["resource"]) <= PeschtaCompanion.resource_cap(hunter) + 0.001, "grudge resource is capped")
	expect(PeschtaCompanion.validate(hunter).is_empty(), "extreme companion state still validates")


func _test_lappland_cooldowns() -> void:
	var state := LapplandBlades.create({}, {"moonlit_combo": true, "breaking_point": true})
	for blade in state["blades"]:
		blade["hit_streak"] = 6
		blade["last_target"] = "t"
	var first := LapplandBlades.on_hit(state, 0, "t", false)
	expect(bool(first["moonlit_combo"]), "moonlit combo fires at six layers")
	var second := LapplandBlades.on_hit(state, 0, "t", false)
	expect(not bool(second["moonlit_combo"]), "moonlit combo cannot fire twice in the same second")
	var other := LapplandBlades.on_hit(state, 1, "t", false)
	expect(bool(other["moonlit_combo"]), "each blade keeps its own combo cooldown")
	LapplandBlades.tick(state, 1.99)
	state["blades"][0]["hit_streak"] = 6
	expect(not bool(LapplandBlades.on_hit(state, 0, "t", false)["moonlit_combo"]), "combo still locked at 1.99s")
	LapplandBlades.tick(state, 0.02)
	state["blades"][0]["hit_streak"] = 6
	expect(bool(LapplandBlades.on_hit(state, 0, "t", false)["moonlit_combo"]), "combo unlocks after two seconds")
	# 破碎临界：满层触发一次并清零，1.5 秒全局冷却。
	var bp_state := LapplandBlades.create({}, {"breaking_point": true})
	var blade: Dictionary = bp_state["blades"][0]
	blade["hit_streak"] = LapplandBlades.hit_streak_cap(bp_state) - 1
	blade["last_target"] = "x"
	var break_hit := LapplandBlades.on_hit(bp_state, 0, "x", false)
	expect(bool(break_hit["breaking_point"]), "breaking point fires on the capped hit")
	expect(int(bp_state["blades"][0]["hit_streak"]) == 0, "breaking point clears that blade's streak")
	bp_state["blades"][0]["hit_streak"] = LapplandBlades.hit_streak_cap(bp_state) - 1
	expect(not bool(LapplandBlades.on_hit(bp_state, 0, "x", false)["breaking_point"]), "breaking point is gated by its cooldown")
	LapplandBlades.tick(bp_state, 1.51)
	bp_state["blades"][0]["hit_streak"] = LapplandBlades.hit_streak_cap(bp_state) - 1
	expect(bool(LapplandBlades.on_hit(bp_state, 0, "x", false)["breaking_point"]), "breaking point recovers after 1.5s")


func _test_lappland_caps() -> void:
	var state := LapplandBlades.create({"blades": 10, "fracture": 10, "moon_trace": 10, "night_judgment": 10},
		{"eclipse_backlash": true, "blade_finale": true, "star_swarm": true, "eternal_hunt": true, "lingering_moon": true})
	# 单刃上限：满层 + 爆发也不能无限叠。
	var cap := LapplandBlades.hit_streak_cap(state)
	var blade: Dictionary = state["blades"][0]
	blade["hit_streak"] = cap
	blade["last_target"] = "boss"
	var bp := 12.0 * (1.0 + 0.12 * 9 + 0.2 * 2.0)
	var damage := LapplandBlades.blade_damage(state, bp, 0)
	# 上限公式：0.5 系数 × 攻击分支 10 级 × 刃痕 10 层；超过它说明有未受控的叠乘。
	var ceiling := bp * LapplandBlades.BLADE_COEFFICIENT * (1.0 + 0.12 * 10.0) * (1.0 + 0.12 * float(cap)) * 1.01
	expect(damage <= ceiling, "single blade damage at full streak stays inside its designed ceiling (%.2f <= %.2f)" % [damage, ceiling])
	# 月痕上限。
	for i in 500:
		LapplandBlades.on_hit(state, 1, "m%d" % i, false)
	expect(float(state["moon_trace"]) <= LapplandBlades.moon_trace_cap(state) + 0.001, "moon trace cannot overflow its cap")
	# 月蚀反噬总倍率上限 3.0×BP。
	state["burst_hits"] = 1000
	expect(is_equal_approx(LapplandBlades.backlash_damage(state, 10.0), 30.0), "eclipse backlash is capped at 3.0x BP")
	# 爆发收益上限 2.0。
	expect(LapplandBlades.burst_payout_multiplier(state) <= 2.0 + 0.0001, "burst payout multiplier is capped at 2.0")
	# 幻刃只能存在一枚。
	expect(LapplandBlades.spawn_phantom(state), "the first phantom spawns")
	expect(not LapplandBlades.spawn_phantom(state), "a second phantom is refused")
	LapplandBlades.tick(state, 4.1)
	var phantoms := 0
	for b in state["blades"]:
		if bool(b.get("phantom", false)): phantoms += 1
	expect(phantoms == 0, "the phantom expires instead of accumulating")
	expect(LapplandBlades.validate(state).is_empty(), "extreme blade state still validates")


func _test_targeting() -> void:
	var state := LapplandBlades.create({}, {})
	var assigned := LapplandBlades.assign_targets(state, ["a", "b", "c"], "boss")
	var all_focus := true
	for entry in assigned:
		if str(entry["target_id"]) != "boss": all_focus = false
	expect(all_focus, "manual focus sends all four blades at the same target")
	var auto := LapplandBlades.assign_targets(state, ["a", "b", "c"], "")
	var distinct := {}
	for entry in auto:
		distinct[str(entry["target_id"])] = true
	expect(distinct.size() == 3, "auto acquire spreads the four blades across available targets")

	# 真实 main：自动索敌优先级 Boss > 精英 > 普通，尸体与超距目标被排除。
	_boot("lappland")
	var p: Vector2 = game.get("pos")
	var enemies: Array = game.get("enemies")
	enemies.clear()
	enemies.append(_enemy(1, p + Vector2(40, 0), 100.0, false, false))
	enemies.append(_enemy(2, p + Vector2(120, 0), 100.0, true, false))
	enemies.append(_enemy(3, p + Vector2(200, 0), 100.0, false, true))
	enemies.append(_enemy(4, p + Vector2(10, 0), 0.0, false, false))
	enemies.append(_enemy(5, p + Vector2(900, 0), 100.0, false, false))
	var candidates: Array = game.call("_lappland_focus_candidates")
	expect(candidates.size() == 3, "dead and out-of-range enemies are not candidates")
	expect(int((candidates[0] as Dictionary)["uid"]) == 3, "the boss is the first auto target")
	expect(int((candidates[1] as Dictionary)["uid"]) == 2, "the elite comes before normal enemies")
	game.set("lappland_focus_id", "4")
	game.set("lappland_focus_manual", true)
	expect(not bool(game.call("_lappland_focus_valid")), "focus on a dead enemy is invalid")
	game.set("lappland_focus_id", "5")
	expect(not bool(game.call("_lappland_focus_valid")), "focus outside range is invalid")
	game.set("lappland_focus_id", "3")
	expect(bool(game.call("_lappland_focus_valid")), "a live in-range target is valid")


func _test_death_judgement() -> void:
	_boot("peschta")
	var enemies: Array = game.get("enemies")
	enemies.clear()
	var target := _enemy(77, game.get("pos"), 3.0, false, false)
	enemies.append(target)
	var before := float(game.get("run_damage_total"))
	var dealt := float(game.call("hit", target, 100.0, "test_burst"))
	expect(is_equal_approx(dealt, 3.0), "overkill only records the remaining HP")
	expect(float(game.get("run_damage_total")) - before == 3.0, "damage total counts exactly the dealt HP")
	var again := float(game.call("hit", target, 100.0, "test_burst"))
	expect(again == 0.0, "a dead enemy cannot be hit twice")
	expect(float(game.get("run_damage_total")) - before == 3.0, "a second hit on a corpse adds no damage")

	var boss := _enemy(88, game.get("pos"), 5.0, false, true)
	enemies.clear()
	enemies.append(boss)
	game.set("boss_started_at", 10.0)
	game.set("time", 15.0)
	game.set("boss_kill_time", -1.0)
	game.call("hit", boss, 999.0, "test_burst")
	expect(is_equal_approx(float(game.get("boss_kill_time")), 5.0), "boss kill time is recorded once")
	game.set("time", 30.0)
	game.call("hit", boss, 999.0, "test_burst")
	expect(is_equal_approx(float(game.get("boss_kill_time")), 5.0), "a second hit cannot rewrite boss kill time")

	# 玩家死亡：血量归零后 finish_run 必须落成失败。
	game.set("hp", 1)
	game.set("invincible", 0.0)
	game.call("hurt_player", 99, "test")
	expect(int(game.get("hp")) <= 0, "player HP reaches zero")
	await process_frame
	expect(bool(game.get("dead")), "player death finalises the run immediately")
	var run_result: Dictionary = game.get("run_result")
	expect(not bool(run_result.get("success", true)), "player death produces a failed run result")
	expect(str(run_result.get("reason_id", "")) == "player_dead", "player death records the player_dead reason")


func _test_extreme_peschta() -> void:
	_boot("peschta")
	var companion: Dictionary = game.get("peschta_companion")
	PeschtaCompanion.sync(companion, game.call("peschta_levels"), _all_peschta_evolutions(), _all_nodes())
	var base_power := float(game.call("power"))
	var max_hit := 0.0
	var resource_peak := 0.0
	for i in 600:
		PeschtaCompanion.tick_boosts(companion, 0.016)
		var hit := PeschtaCompanion.attack_damage(companion, base_power)
		max_hit = maxf(max_hit, hit)
		PeschtaCompanion.add_resource(companion, 1.0)
		resource_peak = maxf(resource_peak, float(companion["resource"]))
		companion["hunt_stacks"] = mini(int(companion["hunt_stacks"]) + 1, PeschtaCompanion.hunt_stack_cap(companion))
	expect(is_finite(max_hit) and max_hit > 0.0, "extreme peschta damage stays finite")
	expect(max_hit <= base_power * 3.0, "extreme peschta damage per hit stays bounded (%.2f)" % max_hit)
	expect(resource_peak <= PeschtaCompanion.resource_cap(companion) + 0.001, "extreme peschta resource stays capped")
	expect(int(companion["hunt_stacks"]) <= PeschtaCompanion.hunt_stack_cap(companion), "extreme hunt stacks stay capped")
	expect(PeschtaCompanion.validate(companion).is_empty(), "extreme peschta state stays valid after 600 ticks")


func _test_extreme_lappland() -> void:
	_boot("lappland")
	var state: Dictionary = game.get("lappland_state")
	LapplandBlades.sync(state, game.call("lappland_levels"), _all_lappland_evolutions())
	state["levels"] = {"blades": 10, "fracture": 10, "hunt_mark": 10, "dispersion": 10, "moon_trace": 10, "night_judgment": 10}
	var base_power := float(game.call("power"))
	var max_trace := 0.0
	var burst_count := 0
	for i in 600:
		for blade_id in LapplandBlades.BLADE_COUNT:
			LapplandBlades.on_hit(state, blade_id, "m%d" % (i % 4), false)
		if i % 50 == 0:
			LapplandBlades.on_kill(state, 0, true, true)
		if float(state["moon_trace"]) >= LapplandBlades.moon_trace_cap(state):
			if LapplandBlades.start_burst(state):
				burst_count += 1
		LapplandBlades.tick(state, 0.016)
		max_trace = maxf(max_trace, float(state["moon_trace"]))
		if burst_count > 0:
			state["burst_hits"] = int(state["burst_hits"]) + 1
	expect(max_trace <= LapplandBlades.moon_trace_cap(state) + 0.001, "extreme moon trace never overflows")
	expect(burst_count > 0, "extreme build can actually enter burst")
	expect(is_finite(LapplandBlades.backlash_damage(state, base_power)), "extreme backlash stays finite")
	expect(LapplandBlades.backlash_damage(state, base_power) <= base_power * 3.0 + 0.001, "extreme backlash stays capped")
	expect((state["blades"] as Array).size() == LapplandBlades.BLADE_COUNT,
		"extreme blade count returns to four after phantoms expire")
	expect(LapplandBlades.validate(state).is_empty(), "extreme lappland state stays valid after 600 ticks")


func _test_extraction_settlement() -> void:
	_boot("peschta", "extraction", "industrial")
	game.set("skills", _skills_for_extraction())
	game.call("peschta_skills", 0.016)
	var flow: Dictionary = game.get("extraction_flow")
	var mission: Dictionary = game.get("extraction_mission")
	expect(not flow.is_empty(), "extraction flow initialises with the new hero")
	expect(ExtractionFlow.validate(flow).is_empty(), "extraction flow validates with the new hero")
	var carried_before := int(game.get("extraction_high_value_carried"))
	# 新角色的范围伤害在撤离图里打一圈，不应产生资源或奖励。
	game.call("hurt_area", game.get("pos"), 90.0, 5.0, 0.0, 0.0, "peschta_red_fruit_burst")
	expect(int(game.get("extraction_high_value_carried")) == carried_before, "combat damage does not mint extraction resources")
	var ledger: Dictionary = game.get("extraction_ledger")
	expect((ledger.get("rewards", {}) as Dictionary).is_empty(), "no reward exists before the beacon resolves")

	game.set("pos", game.get("extraction_device_pos"))
	game.call("update_facilities", 0.016)
	game.call("open_facility")
	game.set("pos", game.get("extraction_pad_pos"))
	game.call("update_facilities", 0.016)
	game.call("open_facility")
	game.call("_update_extraction", 8.2)
	game.call("_update_extraction", 30.2)
	game.call("_update_extraction", 90.2)
	expect(bool(game.get("extraction_resolved")), "the extraction resolves once the countdown ends")
	ledger = game.get("extraction_ledger")
	expect((ledger.get("rewards", {}) as Dictionary).size() == 1, "exactly one extraction reward is claimed")
	var resolution: Dictionary = flow.get("resolution", {})
	expect(bool(resolution.get("success", false)), "the resolution records success")
	expect(bool(resolution.get("reward_claimed", true)), "the first resolution claims the reward")
	var repeat := ExtractionFlow.resolve(flow, ExtractionFlow.REASON_SUCCESS)
	expect(bool(repeat.get("repeat", false)), "a second resolve is flagged as a repeat")
	expect(not bool(repeat.get("reward_claimed", true)), "a repeat resolve never claims a second reward")
	expect((ledger.get("rewards", {}) as Dictionary).size() == 1, "the reward ledger still holds one entry")


func _skills_for_extraction() -> Dictionary:
	var out := {}
	for node_id in HeroSpec.PESCHTA_NODE_TABLE.keys():
		out[str(node_id)] = 1
	for branch in ["vow_guard", "lure_path", "thorn_hunt", "blood_echo", "nameless_vessel", "winter_finale"]:
		out[branch] = 3
	for evo_id in _all_peschta_evolutions().keys():
		out[evo_id] = 1
	return out


func _boot(hero: String, mode: String = "survival", map_id: String = "industrial") -> void:
	game.set("mode_id", mode)
	game.set("hero", hero)
	game.set("map_id", map_id)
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
	game.set("choose_delay", 0.0)
	game.set("skills", {})


func _enemy(uid: int, at: Vector2, hp: float, elite: bool, boss: bool) -> Dictionary:
	return {"uid": uid, "kind": "grunt", "hp": hp, "max_life": hp, "pos": at, "size": 12.0,
		"elite": elite, "boss": boss, "slow_time": 0.0, "slow": 0.0, "burn_time": 0.0,
		"combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0, "shield_time": 0.0,
		"shield_hp": 0.0, "blade_cd": 0.0, "rift_cd": 0.0}
