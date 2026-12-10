extends SceneTree

## Flame Calamity level contract:
##   - combustible node graph sizes by difficulty
##   - four-state node machine and capped spread
##   - three timed seeds, permanent destruction, guard layers
##   - Ember Heart 1-HP lock and unlock
##   - cleanup leaves nothing behind

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("FLAME CALAMITY FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _start(hero: String, difficulty: String) -> void:
	game.set("mode_id", "challenge")
	game.set("hero", hero)
	game.set("map_id", "wastes")
	game.set("difficulty_id", difficulty)
	game.set("challenge_id", "flame_calamity")
	game.call("start_new_run")
	await process_frame

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	await _start("mage", "normal")
	var runner = game.get("flame_runner")
	_expect(runner != null, "flame runner is created for mage on flame_calamity")
	_expect(int(game.get("map_id")) == 0 or str(game.get("map_id")) == "wastes", "map is fixed to wastes")
	if runner == null:
		_finish()
		return

	# --- graph size and seed count -------------------------------------------
	_expect(runner.nodes.size() == 9, "normal difficulty builds 9 combustible nodes")
	_expect(runner.seeds.size() == 3, "three fire seeds spawn")
	var seed_entities := (game.get("enemies") as Array).filter(func(e): return bool(e.get("seed", false)))
	_expect(seed_entities.size() == 3, "seeds exist as fixed entities in the enemy list")
	_expect(seed_entities.all(func(e): return float(e.get("max_life", 0.0)) > 500.0), "seed durability is on the 900-1300 scale")

	# --- third seed stays closed before 5:00 ---------------------------------
	game.set("time", 10.0)
	runner.update(0.1)
	var third = runner.seeds[2]
	_expect(float(third.open_at) == 300.0, "third seed opens at 5:00")
	var third_entity = seed_entities.filter(func(e): return int(e.get("seed_index", -1)) == 2)
	_expect(third_entity.size() == 1 and bool(third_entity[0].get("invulnerable", false)), "third seed is invulnerable before it opens")

	# --- node state machine --------------------------------------------------
	runner.ignite_node(0)
	_expect(int(runner.nodes[0].status) == 1, "igniting a node starts the 1.2s pre-burn warning")
	runner.update(1.3)
	_expect(int(runner.nodes[0].status) == 2, "pre-burn promotes to burning after the warning")
	runner.update(6.1)
	_expect(int(runner.nodes[0].status) == 3, "burning decays to ember after 6 seconds")
	runner.update(3.1)
	_expect(int(runner.nodes[0].status) == 0, "ember clears back to idle")

	# --- spread is capped ----------------------------------------------------
	# Park the player out of every node and give headroom so the environment
	# tick cannot end the run while the spread loop is exercised.
	game.set("pos", Vector2(20.0, 20.0))
	game.set("hp", 99)
	for index in 6:
		runner.ignite_node(index)
	for step in 40:
		runner.update(3.05)
	var burning: int = runner.nodes.filter(func(n): return int(n.status) == 2).size()
	_expect(burning <= 5, "burning nodes never exceed the cap of 5 (got %d)" % burning)

	# --- seed destruction drives guard layers --------------------------------
	_expect(runner.seeds_destroyed() == 0, "no seed destroyed at start")
	_expect(is_equal_approx(runner.boss_damage_multiplier(), 0.55), "three surviving seeds give 45% reduction")
	var before_alive := (game.get("enemies") as Array).filter(func(e): return bool(e.get("seed", false)) and float(e.get("hp", 0.0)) > 0.0)
	_expect(before_alive.size() == 3, "seed entities remain alive before damage")
	var seed_zero = before_alive.filter(func(e): return int(e.get("seed_index", -1)) == 0)[0]
	game.call("on_kill", seed_zero)
	_expect(runner.seeds_destroyed() == 1, "destroying a seed increments the counter")
	_expect(is_equal_approx(runner.boss_damage_multiplier(), 0.70), "one destroyed seed removes one guard layer")
	_expect(int(game.get("kills")) == 0, "destroying a seed does not count as a kill")

	# --- boss lock -----------------------------------------------------------
	game.set("time", 421.0)
	game.call("update_mode_rules", 0.1)
	_expect(bool(game.get("boss_spawned")), "Ember Heart spawns at 7:00")
	var boss = (game.get("enemies") as Array).filter(func(e): return bool(e.get("boss", false)))
	_expect(boss.size() == 1, "exactly one Ember Heart exists")
	if boss.size() == 1:
		_expect(is_equal_approx(float(boss[0].get("max_life", 0.0)), 2000.0), "Ember Heart base life is 2000 on normal")
		game.call("hit", boss[0], 99999.0, "mage_bullet", false, false)
		_expect(float(boss[0].get("hp", 0.0)) >= 1.0, "Ember Heart cannot die while seeds survive")

	# --- unlock after all seeds die ------------------------------------------
	for remaining in [1, 2]:
		var alive := (game.get("enemies") as Array).filter(func(e): return bool(e.get("seed", false)) and float(e.get("hp", 0.0)) > 0.0 and int(e.get("seed_index", -1)) == remaining)
		if alive.size() == 1:
			game.call("on_kill", alive[0])
	_expect(runner.all_seeds_destroyed(), "all three seeds can be destroyed")
	_expect(is_equal_approx(runner.boss_damage_multiplier(), 1.0), "no guard remains after every seed is destroyed")
	if boss.size() == 1:
		_expect(float(boss[0].get("hp", 0.0)) <= 1.0, "Ember Heart stayed at 1 HP after the lock")
		game.call("hit", boss[0], 50.0, "mage_bullet", false, false)
		_expect(float(boss[0].get("hp", 0.0)) <= 0.0, "Ember Heart dies once the lock is released")

	# --- cleanup -------------------------------------------------------------
	game.set("challenge_id", "breakout")
	game.set("hero", "mage")
	game.set("mode_id", "challenge")
	game.call("start_new_run")
	await process_frame
	_expect(game.get("flame_runner") == null, "leaving the challenge clears the runner")
	_expect((game.get("enemies") as Array).filter(func(e): return bool(e.get("seed", false))).is_empty(), "no seed entities leak into another run")

	# --- difficulty scales node count ----------------------------------------
	await _start("mage", "extreme")
	var extreme_runner = game.get("flame_runner")
	_expect(extreme_runner != null and extreme_runner.nodes.size() == 13, "extreme difficulty builds 13 nodes")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("FLAME CALAMITY PASS: graph, states, spread cap, seeds, guard layers, boss lock, cleanup")
		quit(0)
	else:
		print("FLAME CALAMITY FAIL: %d checks" % failures.size())
		quit(1)
