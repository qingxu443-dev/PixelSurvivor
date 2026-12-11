extends SceneTree

const Runner = preload("res://challenges/crimson_circulation_runner.gd")
const Modes = preload("res://core/mode_registry.gd")

var game: Node2D
var runner
var failures: Array[String] = []

func expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("CRIMSON CIRCULATION FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "challenge")
	game.set("challenge_id", "crimson_circulation")
	game.set("hero", "semmelweis")
	game.set("map_id", "crimson_clinic")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	runner = game.get("crimson_runner")
	expect(runner != null, "trial creates an isolated runner")
	if runner == null:
		_finish()
		return

	expect(runner.nodes.size() == 3, "three deterministic circulation nodes are created")
	expect(runner.active_node_count() == 0, "all nodes begin dormant")
	expect(float(game.get("sem_blood")) == 0.0, "trial uses the existing Semmelweis blood pool")
	var config: Dictionary = Modes.CHALLENGES.get("crimson_circulation", {})
	expect(float(config.get("time", 0.0)) == 330.0, "challenge has a fixed 330-second timer")
	expect(float(config.get("boss_at", 0.0)) == 200.0, "Pulseless Core is scheduled with more than two minutes remaining")
	expect(str(config.get("hero_id", "")) == "semmelweis" and bool(config.get("map_fixed", false)), "challenge forces Semmelweis and a fixed map")
	var crimson_pool: Dictionary = game.call("active_skill_data")
	expect(crimson_pool.get("exclusive", {}).has("cc_blood_return"), "challenge loads its isolated Semmelweis upgrade pool")
	# The pool replaces the character table. Without the bolt branch inside it,
	# lv("coagulation") stays 0 for the whole run and the boss cannot be killed
	# inside its 60-second window (docs/CRIMSON_BALANCE_BASELINE.md).
	expect(crimson_pool.get("exclusive", {}).has("coagulation"), "challenge pool keeps the bolt branch so boss damage is reachable")
	var bolt_evolutions: Dictionary = crimson_pool.get("evolutions", {}).get("coagulation", {})
	expect(bolt_evolutions.has("evo_twin_clot"), "twin clot stays selectable inside the trial")
	expect(bolt_evolutions.has("evo_deep_clot"), "deep clot stays selectable inside the trial")
	game.set("skills", {})
	var bolt_base: float = float(game.call("bp", "coagulation"))
	game.set("skills", {"coagulation": 10})
	var bolt_max: float = float(game.call("bp", "coagulation"))
	expect(bolt_max > bolt_base * 2.0, "bolt power scales with the branch now exposed by the pool")
	game.set("skills", {})
	# The pool names its damage branch, so the offer screen must keep a slot for
	# it every level until it maxes out. Four branches at two slots would
	# otherwise dilute it to roughly one offer every other level.
	game.set("choosing", false)
	game.set("choose_delay", 0.0)
	var focus_offered := 0
	for _i in 3:
		game.set("xp", 999.0)
		game.call("level_up")
		if (game.get("cards") as Array).any(func(card): return str(card.get("id", "")) == "coagulation"):
			focus_offered += 1
	game.set("choosing", false)
	game.set("xp", 0.0)
	game.set("skills", {})
	expect(focus_offered == 3, "damage branch is offered on every level-up while it is below max")
	game.set("mode_id", "survival")
	var normal_pool: Dictionary = game.call("active_skill_data")
	expect(not normal_pool.get("exclusive", {}).has("cc_blood_return"), "challenge-only upgrades do not leak into survival")
	game.set("mode_id", "challenge")
	expect(int(game.call("_run_end_priority", false, "玩家阵亡")) > int(game.call("_run_end_priority", false, "挑战超时")), "death outranks timeout in same-frame arbitration")
	expect(int(game.call("_run_end_priority", false, "挑战超时")) > int(game.call("_run_end_priority", true, "Boss defeated")), "timeout outranks a later same-frame victory event")
	expect(int(game.call("_run_end_priority", true, "Boss defeated")) > int(game.call("_run_end_priority", false, "主动撤离")), "valid victory outranks voluntary exit")

	# First activation costs 12 and completes only after the hold duration.
	game.set("skills", {"cc_blood_return_mending":1})
	game.set("pos", Vector2(800, 336))
	game.set("sem_blood", 11.0)
	game.set_meta("cc_interact_required", true)
	expect(not runner.has_interactable_node(), "node action is unavailable when blood is below its cost")
	runner.update(0.8)
	expect(float(runner.nodes[0].progress) == 0.0, "insufficient blood cannot build node interaction progress")
	game.set("sem_blood", 12.0)
	game.set_meta("cc_interact_pressed", false)
	expect(runner.has_interactable_node(), "touch affordance detects a nearby affordable dormant node")
	runner.update(0.2)
	expect(float(runner.nodes[0].progress) == 0.0, "mobile node interaction does not start without holding the action button")
	game.set_meta("cc_interact_pressed", true)
	runner.update(0.4)
	game.set("run_damage_taken", 1)
	game.set("pos", Vector2(900, 336))
	runner.update(0.1)
	game.set_meta("cc_interact_pressed", false)
	expect(float(runner.nodes[0].progress) == 0.0, "taking a hit cancels the node interaction hold")
	game.set("pos", Vector2(800, 336))
	game.set_meta("cc_interact_pressed", true)
	runner.update(0.52)
	expect(not bool(runner.nodes[0].active), "node does not activate before 0.6 seconds")
	expect(float(game.get("sem_blood")) == 12.0, "blood is not deducted before interaction completes")
	runner.update(0.12)
	expect(bool(runner.nodes[0].active), "node activates after the interaction hold")
	expect(float(game.get("sem_blood")) == 0.0, "first activation costs exactly 12 blood")
	game.set_meta("cc_interact_required", false)
	game.set_meta("cc_interact_pressed", false)
	expect(absf(float(runner.adjust_blood_gain(2.0)) - 2.0) < 0.01, "heart-node multiplier rounds small blood gains down")
	expect(absf(float(runner.adjust_blood_gain(10.0)) - 11.0) < 0.01, "heart-node multiplier applies rounded 15% to valid gains")
	var node_attacker_one := {"uid":9101,"hp":20.0,"pos":Vector2(800,500),"boss":false,"elite":false}
	var node_attacker_two := {"uid":9102,"hp":20.0,"pos":Vector2(800,520),"boss":false,"elite":false}
	var node_attacker_three := {"uid":9103,"hp":20.0,"pos":Vector2(800,540),"boss":false,"elite":false}
	(game.get("enemies") as Array).append_array([node_attacker_one, node_attacker_two, node_attacker_three])
	expect(runner.target_position_for_enemy(node_attacker_one) == Vector2(runner.nodes[0].pos), "ordinary enemies can be assigned to an active node")
	expect(runner.target_position_for_enemy(node_attacker_two) == Vector2(runner.nodes[0].pos), "node pressure allows a small group to attack each node")
	expect(runner.target_position_for_enemy(node_attacker_three).x < 0.0, "node targeting caps assignments to two enemies per node")

	# Active nodes can be attacked, then become recoverable after the disable timer.
	var enemy := {"uid":901,"hp":20.0,"max_life":20.0,"pos":Vector2(800,336),"boss":false,"elite":false}
	(game.get("enemies") as Array).append(enemy)
	runner.update(1.6)
	expect(int(runner.nodes[0].integrity) == 2, "an enemy damages an active node once per cooldown")
	runner.update(0.5)
	expect(int(runner.nodes[0].integrity) == 2, "node attacker cooldown prevents rapid repeated damage")
	runner.update(1.0)
	expect(int(runner.nodes[0].integrity) == 1, "node attacker can damage again after its cooldown")
	runner.update(1.5)
	expect(not bool(runner.nodes[0].active) and float(runner.nodes[0].disabled) > 0.0, "zero node integrity disables the node for recovery")
	runner.update(8.1)
	expect(float(runner.nodes[0].disabled) <= 0.0 and int(runner.nodes[0].integrity) == 3, "disabled node restores full integrity after eight seconds")
	game.set("pos", Vector2(800, 336))
	game.set("sem_blood", 8.0)
	runner.update(0.75)
	expect(bool(runner.nodes[0].active) and float(game.get("sem_blood")) == 0.0, "a broken node can be repaired for exactly 8 blood")

	# Activate the second node through the same proximity/hold path.
	game.set("pos", Vector2(400, 780))
	game.set("sem_blood", 20.0)
	runner.update(0.75)
	expect(bool(runner.nodes[1].active), "second node activates through the normal interaction")
	expect(absf(float(runner.mending_fraction) - 0.36) < 0.01, "node mending accumulates 3% max HP per first activation")

	# Two active nodes enable a capped scripted blood return.
	runner.blood_return_timer = 0.01
	game.set("sem_blood", 0.0)
	runner.update(0.02)
	expect(float(game.get("sem_blood")) == 3.0, "two active nodes return 3 blood")
	expect(float(runner.blood_returned) == 3.0, "blood return is tracked against the per-run cap")
	game.set("pos", Vector2(1200, 780))
	game.set("sem_blood", 20.0)
	game.set("hp", 4)
	runner.update(0.75)
	expect(bool(runner.nodes[2].active), "third node activates through the normal interaction")
	expect(int(game.get("hp")) == 5, "node mending rounds its accumulated fractional healing once")
	runner.blood_returned = 34.0
	runner.blood_return_timer = 0.01
	game.set("sem_blood", 0.0)
	runner.update(0.02)
	expect(float(runner.blood_returned) == 36.0, "node blood return stops at the 36-point run cap")

	# Domain clears a current contamination zone once, not future cycles.
	game.set("pos", Vector2(800,600))
	game.set("sem_domain_time", 2.0)
	runner.hazards = [{"id":1,"pos":Vector2(800,600),"warning":0.0,"active":3.0,"cleansed":false}]
	runner.cleanse_with_domain()
	expect(bool(runner.hazards[0].cleansed), "Blood Domain cleanses an active contamination zone")
	expect(int(runner.domain_cleanses) == 1, "a zone is counted as cleansed once")
	runner.hazards = [{"id":2,"pos":Vector2(800,600),"warning":0.0,"active":5.0,"cleansed":false}]
	runner.hazard_grace = 0.0
	runner.hazard_damage_accum = 0.0
	runner.contamination_damage = 0
	runner._apply_contamination_damage(0.5)
	expect(runner.contamination_damage == 0, "contamination grants its half-second entry grace")
	runner._apply_contamination_damage(2.5)
	expect(runner.contamination_damage == 1, "contamination deals one damage event after the grace and interval")

	# Stage announcements and hazard rotation are driven by elapsed run time.
	game.set("time", 70.0)
	runner.update(0.016)
	expect(int(runner.announced_stage) == 1, "the 03:50 phase transition is announced")
	# Deterministic hazard schedule starts at 2:30 elapsed.
	game.set("time", 210.0)
	runner.hazard_cycle_timer = 0.0
	runner.hazards.clear()
	runner.update(0.016)
	expect(runner.hazards.size() == 1, "contamination begins at 210 seconds")
	expect(float(runner.hazards[0].warning) > 0.0, "contamination has a visible warning phase")
	var deterministic_runner = Runner.new()
	deterministic_runner.setup(game)
	deterministic_runner.update(0.016)
	expect(deterministic_runner.hazards.size() == 1 and deterministic_runner.hazards[0].pos == runner.hazards[0].pos, "same run seed produces the same contamination sector")
	deterministic_runner.clear()

	# The challenge boss is recognized by its dedicated identity and telegraphs.
	game.set("time", 200.0)
	game.call("spawn_boss")
	var boss: Dictionary = {}
	for candidate in game.get("enemies"):
		if bool(candidate.get("boss", false)):
			boss = candidate
			break
	expect(not boss.is_empty() and str(boss.get("boss_name", "")) == "无脉之核", "the challenge spawns Pulseless Core")
	runner.boss_attack_timer = 0.0
	runner.update(0.016)
	expect(not runner.boss_attacks.is_empty(), "Pulseless Core schedules a telegraphed attack")
	var sever_target_index := -1
	if not runner.boss_attacks.is_empty():
		expect(float(runner.boss_attacks[0].warning) > 0.0, "boss attack begins with a warning window")
		sever_target_index = int(runner.boss_attacks[0].get("node_index", -1))
		if sever_target_index >= 0:
			expect(bool(runner.nodes[sever_target_index].get("active", false)), "Vessel Sever does not disable its node during the warning")
	runner.update(1.0)
	var disabled_nodes: Array = runner.nodes.filter(func(node): return float(node.get("disabled", 0.0)) > 0.0)
	expect(not disabled_nodes.is_empty(), "Vessel Sever temporarily disables its targeted node")
	if not disabled_nodes.is_empty():
		var disabled_node: Dictionary = disabled_nodes[0]
		runner.update(5.1)
		expect(float(disabled_node.get("disabled", 0.0)) <= 0.0, "severed node returns after its disable timer")
		game.set("pos", Vector2(disabled_node.pos))
		game.set("sem_blood", 15.0)
		runner.update(0.75)
		expect(bool(disabled_node.get("active", false)), "disabled node can be reactivated at the 8 blood repair cost")

	# Three active nodes improve the first Reverse Circulation cast.
	for node in runner.nodes:
		node["active"] = true
	runner.boss_attack_sequence = 2
	runner.boss_attack_timer = 0.0
	runner.update(0.016)
	expect(int(runner.boss_reverse_cast_uid) >= 0, "Reverse Circulation begins a cast")
	expect(absf(float(runner.boss_reverse_cast_timer) - 2.4) < 0.01, "three nodes extend the first Reverse Circulation warning")
	expect(absf(float(runner.boss_reverse_shield_ratio) - 0.068) < 0.001, "three nodes weaken the first Reverse Circulation shield")
	game.call("hit", boss, 1.0, "sem_bolt")
	expect(int(runner.boss_reverse_cast_uid) == -1, "a real Semmelweis hit through the shared damage pipeline interrupts Reverse Circulation")
	expect(float(boss.get("shield_hp", 0.0)) <= 0.0, "an interrupted Reverse Circulation cast does not grant its shield")
	# Blood Surge is a distinct warned area attack. Isolate the scheduler from
	# the preceding cast and prior telegraphs so this checks the attack contract,
	# not residual state from the first two attacks.
	game.set("dead", false)
	runner.boss_reverse_cast_uid = -1
	runner.boss_attacks.clear()
	runner.boss_attack_sequence = 1
	runner.boss_attack_timer = 0.0
	runner.update(0.016)
	var surge_found := false
	for attack in runner.boss_attacks:
		if str(attack.get("kind", "")) == "surge":
			surge_found = true
			expect(absf(float(attack.get("warning", 0.0)) - 1.1) < 0.01, "Blood Surge has its own 1.1-second warning")
	expect(surge_found, "Pulseless Core schedules Blood Surge separately from Vessel Sever")
	if not runner.boss_attacks.is_empty():
		var surge_attack: Dictionary = runner.boss_attacks[0]
		game.set("pos", Vector2(surge_attack.pos))
		game.set("hp", 20)
		game.set("invincible", 0.0)
		runner.update(1.0)
		expect(int(game.get("hp")) == 20, "Blood Surge cannot damage the player during its warning window")
		runner.update(0.2)
		expect(int(game.get("hp")) < 20, "Blood Surge applies damage after its warning expires")
	runner.boss_attacks.clear()

	expect(int(runner.boss_interrupts) == 1, "interrupt is counted exactly once")
	expect(int(runner.boss_reverse_cast_uid) == -1, "interrupted cast is cancelled")

	game.set("skills", {"cc_domain_resonance":1, "cc_domain_expansion":1})
	game.set("sem_domain_time", 2.0)
	var resonance_target := {"uid":9201,"hp":100.0,"pos":Vector2(runner.nodes[0].pos)}
	expect(absf(runner.damage_multiplier(resonance_target, "sem_domain_pulse") - 1.15) < 0.001, "Domain Resonance boosts pulses near active nodes")
	runner.on_domain_pulse_hit(3)
	expect(absf(runner.consume_pulse_expansion() - 1.15) < 0.001, "three pulse hits arm one expanded next pulse")
	expect(absf(runner.consume_pulse_expansion() - 1.0) < 0.001, "expanded pulse cannot stack or repeat without a new trigger")
	expect(absf(runner.domain_duration_bonus() - 1.0) < 0.001, "left vessel extends Blood Domain by one second")
	expect(absf(runner.rune_radius_multiplier() - 1.15) < 0.001, "right vessel expands rune radius by fifteen percent")
	# Branch roots enforce cooldowns, exclusions and bounded rune creation.
	game.set("skills", {"cc_blood_return":1})
	game.set("sem_domain_time", 0.0)
	game.set("sem_blood", 10.0)
	game.set_meta("cc_blood_return_cd", 0.0)
	runner.on_kill({"uid":9301,"hp":0.0,"elite":false,"boss":false})
	expect(absf(float(game.get_meta("cc_blood_return_cd")) - 2.0) < 0.01, "Blood Return starts a two-second internal cooldown")
	runner.on_kill({"uid":9302,"hp":0.0,"elite":true,"boss":false})
	expect(absf(float(game.get_meta("cc_blood_return_cd")) - 2.0) < 0.01, "Blood Return excludes elite kills")
	game.set_meta("cc_blood_return_cd", 0.0)
	game.set("sem_domain_time", 1.0)
	runner.on_kill({"uid":9303,"hp":0.0,"elite":false,"boss":false})
	expect(absf(float(game.get_meta("cc_blood_return_cd")) - 0.0) < 0.01, "Blood Return is suppressed during Blood Domain")
	game.set("sem_domain_time", 0.0)
	game.set("skills", {"cc_rune_proliferation":1})
	game.set_meta("cc_runes", [])
	game.set_meta("cc_rune_cooldowns", {})
	for bolt_index in range(160):
		runner.on_bolt_landed({"uid":9400 + bolt_index,"pos":Vector2(100 + bolt_index, 100)})
	var generated_runes: Array = game.get_meta("cc_runes", [])
	expect(generated_runes.size() > 0 and generated_runes.size() <= 8, "Rune Proliferation creates temporary runes within the eight-rune cap")
	var same_target_uid := 9901
	game.set_meta("cc_rune_cooldowns", {str(same_target_uid):1.5})
	runner.on_bolt_landed({"uid":same_target_uid,"pos":Vector2(200,200)})
	expect((game.get_meta("cc_runes") as Array).size() == generated_runes.size(), "rune target cooldown prevents immediate duplicate rolls")
	game.set("skills", {"cc_rune_chain":1})
	game.set_meta("cc_runes", [{"uid":1,"pos":Vector2(100,100),"time":2.0,"tick":5.0},{"uid":2,"pos":Vector2(150,100),"time":2.0,"tick":5.0}])
	runner.rune_chain_cooldown = 0.0
	runner.update_runes(0.016)
	expect(absf(runner.rune_chain_cooldown - 4.0) < 0.01, "two nearby runes trigger one chain burst with a four-second cooldown")
	var metrics: Dictionary = runner.metrics()
	expect(metrics.has("crimson_nodes_activated") and metrics.has("crimson_boss_interrupts"), "challenge metrics expose stable keys")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("CRIMSON CIRCULATION REGRESSION PASS")
		quit(0)
	else:
		print("CRIMSON CIRCULATION REGRESSION FAILED: %d" % failures.size())
		quit(1)
