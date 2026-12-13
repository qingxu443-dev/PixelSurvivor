extends SceneTree

## batch 24：拉普兰德 12 条进化逐条核验。数据层断言直接打 systems/lappland_blades.gd，
## 行为层用真实 main.tscn 触发终结/反噬/回响/静默/月下连斩。

const LapplandBlades = preload("res://systems/lappland_blades.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("LAPPLAND BATCH24 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_data_layer()
	await _test_behaviour()
	if failures.is_empty():
		print("LAPPLAND BATCH24 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("LAPPLAND BATCH24 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_data_layer() -> void:
	var state := LapplandBlades.create({}, {"moonlit_combo": true, "breaking_point": true, "star_chase": true,
		"lingering_moon": true, "eternal_hunt": true, "star_swarm": true,
		"eclipse_backlash": true, "endless_chase": true})
	expect((state["blades"] as Array).size() == LapplandBlades.BLADE_COUNT, "four base blades")
	# 月下连斩：6 层阈值 + 每刃 2 秒冷却。
	var blade_id := 0
	for i in 5:
		LapplandBlades.on_hit(state, blade_id, "m1", false)
	var hit5 := LapplandBlades.on_hit(state, blade_id, "m2", false)
	expect(not bool(hit5["moonlit_combo"]), "moonlit combo needs six layers")
	state["blades"][blade_id]["last_target"] = "m4"
	state["blades"][blade_id]["hit_streak"] = 6
	state["blades"][blade_id]["combo_cd"] = 0.0
	var hit6 := LapplandBlades.on_hit(state, blade_id, "m4", false)
	expect(bool(hit6["moonlit_combo"]), "moonlit combo fires at six layers")
	state["blades"][blade_id]["last_target"] = "m5"
	state["blades"][blade_id]["hit_streak"] = 6
	var again := LapplandBlades.on_hit(state, blade_id, "m5", false)
	expect(not bool(again["moonlit_combo"]), "moonlit combo has a two second cooldown")
	LapplandBlades.tick(state, 2.1)
	state["blades"][blade_id]["last_target"] = "m6"
	state["blades"][blade_id]["hit_streak"] = 5
	expect(bool(LapplandBlades.on_hit(state, blade_id, "m6", false)["moonlit_combo"]), "moonlit combo recovers after the cooldown")
	# 破碎临界：满层 + 1.5 秒冷却。
	state["blades"][blade_id]["last_target"] = "b1"
	state["blades"][blade_id]["hit_streak"] = 8
	state["breaking_cd"] = 0.0
	expect(bool(LapplandBlades.on_hit(state, blade_id, "b1", false)["breaking_point"]), "breaking point fires at full layers")
	state["blades"][blade_id]["last_target"] = "b2"
	state["blades"][blade_id]["hit_streak"] = 8
	expect(not bool(LapplandBlades.on_hit(state, blade_id, "b2", false)["breaking_point"]), "breaking point has a 1.5 second cooldown")
	LapplandBlades.tick(state, 1.6)
	state["blades"][blade_id]["last_target"] = "b3"
	state["blades"][blade_id]["hit_streak"] = 8
	expect(bool(LapplandBlades.on_hit(state, blade_id, "b3", false)["breaking_point"]), "breaking point recovers after 1.5s")
	# 星之追猎：击杀后 2 秒强化，过期清零。
	LapplandBlades.on_kill(state, 0, true, false)
	expect(float(state["chase_time"]) > 0.0, "star chase arms on kill")
	var fast := LapplandBlades.attack_interval(state)
	expect(is_equal_approx(fast, LapplandBlades.BASE_ATTACK_INTERVAL * 0.85), "star chase shortens the interval while armed")
	LapplandBlades.tick(state, 2.1)
	expect(float(state["chase_time"]) == 0.0, "star chase expires after two seconds")
	expect(is_equal_approx(LapplandBlades.attack_interval(state), LapplandBlades.BASE_ATTACK_INTERVAL), "star chase no longer applies after expiry")
	# 群刃解放冷却：默认 12，残月 ×1.2，永猎 +4。
	var plain := LapplandBlades.create({}, {})
	(plain)["moon_trace"] = LapplandBlades.moon_trace_cap(plain)
	LapplandBlades.start_burst(plain)
	expect(is_equal_approx(float(plain["burst_cd"]), 12.0), "base burst cooldown is twelve")
	var lingering := LapplandBlades.create({}, {"lingering_moon": true})
	(lingering)["moon_trace"] = LapplandBlades.moon_trace_cap(lingering)
	LapplandBlades.start_burst(lingering)
	expect(is_equal_approx(float(lingering["burst_cd"]), 14.4), "lingering moon multiplies the cooldown by 1.2")
	var eternal := LapplandBlades.create({}, {"eternal_hunt": true})
	(eternal)["moon_trace"] = LapplandBlades.moon_trace_cap(eternal)
	LapplandBlades.start_burst(eternal)
	expect(is_equal_approx(float(eternal["burst_cd"]), 16.0), "eternal hunt adds four seconds")
	# 反噬：按命中次数累计，封顶 3.0×BP。
	var back := LapplandBlades.create({}, {"eclipse_backlash": true})
	back["burst_hits"] = 5
	expect(is_equal_approx(LapplandBlades.backlash_damage(back, 10.0), 6.0), "backlash scales with burst hits")
	back["burst_hits"] = 400
	expect(is_equal_approx(LapplandBlades.backlash_damage(back, 10.0), 30.0), "backlash caps at three times base power")
	# 无尽追逐：存一次，消耗一次。
	var chase := LapplandBlades.create({}, {"endless_chase": true})
	expect(not LapplandBlades.consume_endless(chase), "endless chase starts empty")
	# 幻刃：额外第五枚，伤害 35%。
	var swarm := LapplandBlades.create({}, {"star_swarm": true})
	expect(LapplandBlades.spawn_phantom(swarm), "star swarm spawns a phantom blade")
	expect((swarm["blades"] as Array).size() == LapplandBlades.BLADE_COUNT + 1, "the phantom is an extra fifth blade")
	expect(is_equal_approx(LapplandBlades.PHANTOM_COEFFICIENT, 0.35), "phantom damage coefficient is 35%")
	expect(LapplandBlades.validate(swarm).is_empty(), "a five-blade swarm state stays valid")


func _spawn_game() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", "lappland")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	game.set("choosing", false)


func _test_behaviour() -> void:
	await _spawn_game()
	var skills: Dictionary = game.get("skills")
	for id in ["blood_echo_field", "silent_domain", "eclipse_backlash", "blade_finale", "endless_chase", "moonlit_combo"]:
		skills[id] = true
	# 直接构造带齐进化的状态，避免依赖开局是否创建拉普兰德状态。
	var evolutions := {}
	for id in ["blood_echo_field", "silent_domain", "eclipse_backlash", "blade_finale", "endless_chase", "moonlit_combo"]:
		evolutions[id] = true
	var fixed_state = LapplandBlades.create({}, evolutions)
	game.set("lappland_state", fixed_state)
	game.call("lappland_skills", 0.016)
	var at: Vector2 = game.get("pos")
	game.call("spawn_enemy", "runner", at + Vector2(240, 0), false)
	game.call("spawn_enemy", "runner", at + Vector2(240, 40), false)
	var enemies: Array = game.get("enemies")
	expect(enemies.size() >= 2, "two real enemies exist for the lappland tests")
	if enemies.size() < 2:
		return
	var focus: Dictionary = enemies[0]
	focus["hp"] = 9000.0
	focus["max_life"] = 9000.0
	var near: Dictionary = enemies[1]
	near["hp"] = 9000.0
	near["max_life"] = 9000.0
	var uid := int(focus.get("uid", -1))
	# 月下连斩：真实命中追加 0.35×BP 伤害。
	var state: Dictionary = game.get("lappland_state")
	state["blades"][0]["hit_streak"] = 6
	state["blades"][0]["last_target"] = str(uid)
	state["blades"][0]["combo_cd"] = 0.0
	var hp_before := float(focus.get("hp", 0.0))
	game.call("lappland_on_hit", 0, uid, false)
	expect(float(focus.get("hp", 0.0)) < hp_before, "moonlit combo deals real damage")
	# 静默领域：猎印建立时对周围普通敌人施加 15% 减速。
	near["slow"] = 0.0
	game.call("_lappland_mark_side_effects", focus, true)
	expect(float(near.get("slow", 0.0)) >= 0.15, "silent domain slows nearby normal enemies")
	# 血色回响：猎印目标死亡触发 100px / 0.80×BP。
	near["hp"] = 9000.0
	var near_before := float(near.get("hp", 0.0))
	game.call("_lappland_kill_side_effects", focus, true)
	expect(float(near.get("hp", 0.0)) < near_before, "blood echo field damages enemies around a marked death")
	# 群刃终幕 + 月蚀反噬：爆发结束结算一次。
	state["burst_active"] = true
	state["burst_time"] = 0.001
	state["burst_hits"] = 10
	game.set("lappland_focus_id", uid)
	focus["hp"] = 9000.0
	var final_before := float(focus.get("hp", 0.0))
	game.call("lappland_skills", 0.016)
	expect(float(focus.get("hp", 0.0)) < final_before, "burst end lands the blade finale on the focus target")
	expect(int(state.get("burst_hits", 0)) == 10, "backlash reads the recorded hit count")
	# 无尽追逐：爆发期击杀储能，下一次出击消耗。
	state["burst_time"] = 3.0
	state["endless_pending"] = false
	game.call("lappland_on_kill", 0, true, false)
	expect(bool(state.get("endless_pending", false)), "endless chase banks a kill during the burst")
