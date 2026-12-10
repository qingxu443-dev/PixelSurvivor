extends SceneTree

const Runner = preload("res://challenges/crimson_circulation_runner.gd")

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

	# First activation costs 20 and completes only after the hold duration.
	game.set("pos", Vector2(800, 336))
	game.set("sem_blood", 20.0)
	runner.update(0.74)
	expect(not bool(runner.nodes[0].active), "node does not activate before 0.75 seconds")
	expect(float(game.get("sem_blood")) == 20.0, "blood is not deducted before interaction completes")
	runner.update(0.02)
	expect(bool(runner.nodes[0].active), "node activates after the interaction hold")
	expect(float(game.get("sem_blood")) == 0.0, "first activation costs exactly 20 blood")

	# Active nodes can be attacked, then become recoverable after the disable timer.
	var enemy := {"uid":901,"hp":20.0,"max_life":20.0,"pos":Vector2(800,336),"boss":false,"elite":false}
	(game.get("enemies") as Array).append(enemy)
	runner.update(1.6)
	expect(int(runner.nodes[0].integrity) == 2, "an enemy damages an active node once per cooldown")

	# Two active nodes enable a capped scripted blood return.
	runner.nodes[1]["active"] = true
	runner.blood_return_timer = 0.01
	game.set("sem_blood", 0.0)
	runner.update(0.02)
	expect(float(game.get("sem_blood")) == 2.0, "two active nodes return 2 blood")
	expect(float(runner.blood_returned) == 2.0, "blood return is tracked against the per-run cap")

	# Domain clears a current contamination zone once, not future cycles.
	game.set("pos", Vector2(800,600))
	game.set("sem_domain_time", 2.0)
	runner.hazards = [{"id":1,"pos":Vector2(800,600),"warning":0.0,"active":3.0,"cleansed":false}]
	runner.cleanse_with_domain()
	expect(bool(runner.hazards[0].cleansed), "Blood Domain cleanses an active contamination zone")
	expect(int(runner.domain_cleanses) == 1, "a zone is counted as cleansed once")

	# Deterministic hazard schedule starts at 2:30 elapsed.
	game.set("time", 150.0)
	runner.hazard_cycle_timer = 0.0
	runner.hazards.clear()
	runner.update(0.016)
	expect(runner.hazards.size() == 1, "contamination begins at 150 seconds")
	expect(float(runner.hazards[0].warning) > 0.0, "contamination has a visible warning phase")

	# The challenge boss is recognized by its dedicated identity and telegraphs.
	game.set("time", 240.0)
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
	if not runner.boss_attacks.is_empty():
		expect(float(runner.boss_attacks[0].warning) > 0.0, "boss attack begins with a warning window")

	# A valid Semmelweis hit interrupts Reverse Circulation.
	runner.boss_attack_sequence = 2
	runner.boss_attack_timer = 0.0
	runner.update(0.016)
	expect(int(runner.boss_reverse_cast_uid) >= 0, "Reverse Circulation begins a cast")
	runner.interrupt_boss_cast(boss)
	expect(int(runner.boss_interrupts) == 1, "interrupt is counted exactly once")
	expect(int(runner.boss_reverse_cast_uid) == -1, "interrupted cast is cancelled")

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
