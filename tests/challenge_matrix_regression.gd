extends SceneTree

## CH-002 / CH-005 / CH-006 / CH-007 coverage: every challenge outcome path,
## the mechanical core at 9:00, the breakout 119/120/121 kill boundary and the
## trial wave counts (3/4/5/6/7). These are the acceptance items the 1.0 design
## listed as unproven, so each assertion maps to a numbered row.
##
## Kills go through hit() + on_kill() rather than writing `kills` directly, so
## the timestamp and victory paths are exercised the same way gameplay does.

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("CHALLENGE MATRIX FAILURE: " + label)

func _new_run(hero: String, challenge: String, map_id: String = "industrial") -> void:
	game.set("mode_id", "challenge")
	game.set("hero", hero)
	game.set("map_id", map_id)
	game.set("difficulty_id", "normal")
	game.set("challenge_id", challenge)
	game.call("start_new_run")
	await process_frame

func _boss() -> Dictionary:
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)):
			return enemy
	return {}

func _boss_count() -> int:
	return (game.get("enemies") as Array).filter(func(enemy): return bool(enemy.get("boss", false))).size()

func _elite_count() -> int:
	return (game.get("enemies") as Array).filter(func(enemy): return bool(enemy.get("elite", false)) and not bool(enemy.get("boss", false))).size()

## Spawns one runner and kills it through the real damage path.
func _kill_one() -> void:
	game.call("spawn_enemy", "runner", Vector2(120, 120))
	var enemies: Array = game.get("enemies")
	if enemies.is_empty():
		return
	var victim: Dictionary = enemies[-1]
	game.call("hit", victim, 99999.0, "mage_bullet", false, false)
	game.call("on_kill", victim)

func _kill_boss() -> void:
	var boss := _boss()
	if boss.is_empty():
		return
	game.call("hit", boss, 99999.0, "mage_bullet", false, false)
	# Victory is resolved inside cleanup(), which sweeps dead enemies each frame.
	game.call("cleanup", 0.016)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# CH-006: 119 kills must not spawn the bounty boss, the 120th must, and a
	# 121st must not stack a second one.
	await _new_run("mage", "breakout")
	game.set("kills", 118)
	_kill_one()
	_expect(int(game.get("kills")) == 119, "breakout kill counter reaches 119")
	game.call("update_mode_rules", 0.1)
	_expect(not bool(game.get("boss_spawned")), "breakout holds the boss at 119 kills")
	_expect(float(game.get("breakout_kill_time")) < 0.0, "no 120-kill timestamp before the target")
	_kill_one()
	_expect(int(game.get("kills")) == 120, "breakout kill counter reaches 120")
	_expect(float(game.get("breakout_kill_time")) >= 0.0, "breakout records the 120-kill timestamp")
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "breakout spawns the boss at 120 kills")
	_expect(_boss_count() == 1, "breakout spawns exactly one bounty boss")
	_kill_one()
	game.call("update_mode_rules", 0.1)
	_expect(_boss_count() == 1, "breakout never stacks a second boss past the target")

	# Breakout victory path: killing the boss resolves the run as a success.
	_kill_boss()
	game.call("resolve_pending_run_end")
	var breakout_result: Dictionary = game.get("run_result")
	_expect(bool(breakout_result.get("success", false)), "breakout boss kill resolves a win")
	_expect(str(breakout_result.get("reason_id", "")) == "cleared", "breakout win records reason_id cleared")

	# CH-007: trial waves spawn 3/4/5/6/7 elites and the boss only after wave five.
	await _new_run("warden", "trial")
	var expected_counts := [3, 4, 5, 6, 7]
	for wave in range(1, 6):
		var before := _elite_count()
		game.set("time", float(wave) * 90.0 + 0.1)
		game.call("update_mode_rules", 0.1)
		var added := _elite_count() - before
		_expect(int(game.get("challenge_wave")) == wave, "trial reaches wave %d" % wave)
		_expect(added == int(expected_counts[wave - 1]), "trial wave %d spawns %d elites (got %d)" % [wave, int(expected_counts[wave - 1]), added])
		if wave < 5:
			_expect(not bool(game.get("boss_spawned")), "trial wave %d does not spawn the final boss early" % wave)
	_expect(bool(game.get("boss_spawned")), "trial spawns the final boss after wave five")

	# CH-005: the mechanical core appears at 9:00, not at 12:00, and killing it wins.
	await _new_run("engineer", "machine")
	game.set("time", 539.0)
	game.call("update_mode_rules", 0.1)
	_expect(not bool(game.get("boss_spawned")), "machine core is absent at 8:59")
	game.set("time", 540.0)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "machine core appears at 9:00")
	_expect(not _boss().is_empty(), "machine core entity exists")
	_kill_boss()
	game.call("resolve_pending_run_end")
	var machine_result: Dictionary = game.get("run_result")
	_expect(bool(machine_result.get("success", false)), "killing the mechanical core wins the challenge")

	# Machine still loses on the 12:00 timeout when the core survives. The
	# design names this case boss_alive_at_deadline, not a bare time expiry.
	await _new_run("engineer", "machine")
	game.set("time", 540.0)
	game.call("update_mode_rules", 0.1)
	game.set("time", 720.0)
	game.call("update_mode_rules", 0.1)
	game.call("resolve_pending_run_end")
	var machine_timeout: Dictionary = game.get("run_result")
	_expect(not bool(machine_timeout.get("success", true)), "machine times out at 12:00 with the core alive")
	_expect(str(machine_timeout.get("reason_id", "")) == "boss_alive_at_deadline", "machine timeout with a live core maps to boss_alive_at_deadline")

	# Phase dodge: the hunter appears at 6:30 and the 9:00 deadline ends the run.
	await _new_run("phase", "phase_dodge", "rift")
	game.set("time", 389.0)
	game.call("update_mode_rules", 0.1)
	_expect(not bool(game.get("boss_spawned")), "phase hunter is absent at 6:29")
	game.set("time", 390.0)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "phase hunter appears at 6:30")
	_kill_boss()
	game.call("resolve_pending_run_end")
	_expect(bool((game.get("run_result") as Dictionary).get("success", false)), "killing the rift hunter wins phase dodge")

	# Flame calamity: Ember Heart appears at 7:00 and stays locked at 1 HP while
	# any seed survives; the 10:00 deadline fails the run.
	await _new_run("mage", "flame_calamity", "wastes")
	game.set("time", 419.0)
	game.call("update_mode_rules", 0.1)
	_expect(not bool(game.get("boss_spawned")), "ember heart is absent at 6:59")
	game.set("time", 420.0)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "ember heart appears at 7:00")
	var flame_boss := _boss()
	game.call("hit", flame_boss, 99999.0, "mage_bullet", false, false)
	_expect(is_equal_approx(float(flame_boss.get("hp", 0.0)), 1.0), "ember heart is locked at 1 HP while seeds survive")
	game.set("time", 600.0)
	game.call("update_mode_rules", 0.1)
	game.call("resolve_pending_run_end")
	_expect(not bool((game.get("run_result") as Dictionary).get("success", true)), "flame calamity fails at 10:00 with seeds intact")

	# CH-002 same-frame arbitration: a timeout cannot be overwritten by a later
	# victory, but a later death does override an earlier victory.
	await _new_run("mage", "breakout")
	game.call("finish_run", true, "终局目标已击败")
	game.call("finish_run", false, "挑战超时")
	game.call("resolve_pending_run_end")
	_expect(not bool((game.get("run_result") as Dictionary).get("success", true)), "timeout outranks a same-frame victory")
	_expect(str((game.get("run_result") as Dictionary).get("reason_id", "")) == "time_expired", "same-frame timeout keeps reason_id time_expired")

	await _new_run("mage", "breakout")
	game.call("finish_run", true, "终局目标已击败")
	game.set("hp", 0)
	game.call("finish_run", true, "终局目标已击败")
	game.call("resolve_pending_run_end")
	_expect(not bool((game.get("run_result") as Dictionary).get("success", true)), "death outranks a same-frame victory")
	_expect(str((game.get("run_result") as Dictionary).get("reason_id", "")) == "player_dead", "same-frame death maps to reason_id player_dead")

	# Voluntary exit is the lowest priority and never masks a real outcome.
	await _new_run("mage", "breakout")
	game.call("finish_run", false, "主动撤离")
	game.call("resolve_pending_run_end")
	_expect(str((game.get("run_result") as Dictionary).get("reason_id", "")) == "aborted_by_player", "voluntary exit maps to reason_id aborted_by_player")

	if failures.is_empty():
		print("CHALLENGE MATRIX PASS: outcomes, same-frame arbitration, breakout 119/120/121, trial waves 3/4/5/6/7, machine core at 9:00, phase 6:30, flame 7:00")
		quit(0)
	else:
		push_error("CHALLENGE MATRIX FAILED: %d checks" % failures.size())
		quit(1)
