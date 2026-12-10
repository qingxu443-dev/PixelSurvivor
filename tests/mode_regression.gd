extends SceneTree

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("MODE REGRESSION FAILURE: " + label)

func _new_run(mode: String, hero: String, challenge: String = "breakout") -> void:
	game.set("mode_id", mode)
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", challenge)
	game.call("start_new_run")
	await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# Infinite mode advances only at five-minute boundaries and adds reinforcements.
	await _new_run("infinite", "phase")
	game.set("time", 301.0)
	game.call("update_mode_rules", 2.0)
	_expect((game.get("enemies") as Array).size() >= 1, "infinite stage two spawns elite reinforcement")
	_expect(float(game.get("spawn_timer")) == 0.0, "infinite stage transition accelerates next spawn")
	game.set("time", 601.0)
	game.call("update_mode_rules", 2.0)
	_expect((game.get("enemies") as Array).size() >= 2, "infinite stage three adds another reinforcement")

	# Standard survival schedules its boss at 20 minutes and ends at 30 minutes if undefeated.
	await _new_run("survival", "sniper")
	game.set("time", 1200.0)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "survival boss appears at 20-minute mark")
	_expect((game.get("enemies") as Array).any(func(enemy): return bool(enemy.get("boss", false))), "survival boss entity is present")
	game.set("time", 1800.0)
	game.call("update_mode_rules", 0.1)
	game.call("resolve_pending_run_end")
	_expect(bool(game.get("dead")) and not bool((game.get("run_result") as Dictionary).get("success", true)), "survival ends in failure at 30 minutes if boss remains alive")

	# Breakout challenge spawns its bounty boss after the kill target.
	await _new_run("challenge", "mage", "breakout")
	game.set("kills", 120)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "breakout spawns boss after 120 kills")
	_expect((game.get("enemies") as Array).any(func(enemy): return bool(enemy.get("boss", false))), "breakout boss entity is present")

	# Trial challenge advances five waves and unlocks the final core.
	await _new_run("challenge", "warden", "trial")
	for wave in range(1, 6):
		game.set("time", float(wave) * 90.0 + 0.1)
		game.call("update_mode_rules", 0.1)
		_expect(int(game.get("challenge_wave")) == wave, "trial reaches wave %d" % wave)
	_expect(bool(game.get("boss_spawned")), "trial spawns final boss after wave five")

	# Mechanical Legion is engineer-only and has a 12-minute timeout.
	await _new_run("challenge", "engineer", "machine")
	game.set("time", 720.0)
	game.call("update_mode_rules", 0.1)
	game.call("resolve_pending_run_end")
	_expect(bool(game.get("dead")), "mechanical challenge enforces 12-minute timeout")
	_expect(str((game.get("run_result") as Dictionary).get("reason", "")) == "挑战超时", "challenge timeout reason is recorded")

	if failures.is_empty():
		print("MODE REGRESSION PASS: infinite stages, survival boss/timer, breakout, trial waves, machine timeout")
		quit(0)
	else:
		push_error("MODE REGRESSION FAILED: %d checks" % failures.size())
		quit(1)
