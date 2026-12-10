extends SceneTree

const SaveManager = preload("res://systems/save_manager.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")

var game: Node2D
var failures: Array[String] = []

func expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("CRIMSON FULL FLOW FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	SaveManager.write_protected = true
	game.set("profile", SaveManager.defaults())
	game.set("mode_id", "challenge")
	game.set("challenge_id", "crimson_circulation")
	game.set("hero", "semmelweis")
	game.set("map_id", "crimson_clinic")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.set("hp", 9999)
	game.set("max_hp", 9999)
	game.set("xp", 0)
	game.set("xp_need", 999999)
	game.set("time", 239.0)
	game.set("enemies", [])
	game.call("_process", 1.0)
	var boss_found := false
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)) and str(enemy.get("boss_name", "")) == "无脉之核":
			boss_found = true
			break
	expect(boss_found, "the real challenge update loop spawns Pulseless Core at 04:00 elapsed")
	expect(float(game.get("time")) >= 240.0, "challenge clock advances during active simulation")

	game.set("time", 299.0)
	game.call("_process", 1.0)
	var result: Dictionary = game.get("run_result")
	expect(bool(game.get("dead")), "timeout finalizes the run")
	expect(not bool(result.get("success", true)), "timeout result is a failure")
	expect(str(result.get("reason", "")) == "挑战超时", "timeout uses the canonical failure reason")
	expect(not HeroUnlocks.is_unlocked(game.get("profile"), "semmelweis"), "timeout cannot unlock Semmelweis")

	var death_game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(death_game)
	await process_frame
	SaveManager.write_protected = true
	death_game.set("profile", SaveManager.defaults())
	death_game.set("mode_id", "challenge")
	death_game.set("challenge_id", "crimson_circulation")
	death_game.set("hero", "semmelweis")
	death_game.set("map_id", "crimson_clinic")
	death_game.set("difficulty_id", "normal")
	death_game.call("start_new_run")
	death_game.call("_finalize_run", false, "玩家阵亡")
	expect(not HeroUnlocks.is_unlocked(death_game.get("profile"), "semmelweis"), "death cannot unlock Semmelweis")

	SaveManager.write_protected = false
	if failures.is_empty():
		print("CRIMSON FULL FLOW REGRESSION PASS")
		quit(0)
	else:
		print("CRIMSON FULL FLOW REGRESSION FAILED: %d" % failures.size())
		quit(1)
