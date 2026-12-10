extends SceneTree

const SCENARIOS: Array[Dictionary] = [
	{"mode": "survival", "hero": "mage", "challenge": "breakout"},
	{"mode": "survival", "hero": "sniper", "challenge": "breakout"},
	{"mode": "survival", "hero": "engineer", "challenge": "breakout"},
	{"mode": "survival", "hero": "warden", "challenge": "breakout"},
	{"mode": "survival", "hero": "knight", "challenge": "breakout"},
	{"mode": "survival", "hero": "phase", "challenge": "breakout"},
	{"mode": "infinite", "hero": "phase", "challenge": "breakout"},
	{"mode": "challenge", "hero": "mage", "challenge": "breakout"},
	{"mode": "challenge", "hero": "warden", "challenge": "trial"},
	{"mode": "challenge", "hero": "engineer", "challenge": "machine"},
]

func _initialize() -> void:
	call_deferred("_run_smoke")

func _run_smoke() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	for scenario in SCENARIOS:
		game.set("mode_id", str(scenario.mode))
		game.set("map_id", "industrial")
		game.set("difficulty_id", "normal")
		game.set("challenge_id", str(scenario.challenge))
		game.set("hero", str(scenario.hero))
		game.call("start_new_run")
		for frame_index in range(180):
			await process_frame
		if str(game.get("hero")) != str(scenario.hero):
			push_error("runtime smoke selected hero mismatch: " + str(scenario.hero))
			quit(1)
			return
		if float(game.get("time")) <= 0.0:
			push_error("runtime smoke clock did not advance: " + str(scenario))
			quit(1)
			return
		var spawned_enemies: Array = game.get("enemies")
		if spawned_enemies.is_empty():
			push_error("runtime smoke did not spawn enemies: " + str(scenario))
			quit(1)
			return
	print("RUNTIME SMOKE PASS: %d scenarios" % SCENARIOS.size())
	quit(0)
