extends SceneTree

const SaveManager = preload("res://systems/save_manager.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")

var game: Node2D
var failures: Array[String] = []

func expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("SEMMELWEIS UNLOCK FLOW FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	# Isolate this integration test from any local profile and avoid writing to it.
	SaveManager.write_protected = true
	game.set("profile", SaveManager.defaults())
	game.set("mode_id", "survival")
	game.set("challenge_id", "")
	game.set("hero", "semmelweis")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	expect(str(game.get("mode_id")) == "challenge", "locked Semmelweis is redirected away from survival")
	expect(str(game.get("challenge_id")) == "crimson_circulation", "locked Semmelweis redirects to the dedicated trial")
	expect(not HeroUnlocks.is_unlocked(game.get("profile"), "semmelweis"), "redirect does not grant permanent unlock")

	game.set("mode_id", "challenge")
	game.set("challenge_id", "crimson_circulation")
	game.set("hero", "semmelweis")
	game.set("map_id", "crimson_clinic")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	expect(str(game.get("run_config").get("challenge_id", "")) == "crimson_circulation", "exact challenge context can start the trial")
	expect(str(game.get("run_config").get("hero_id", "")) == "semmelweis", "trial forces Semmelweis")
	expect(not HeroUnlocks.is_unlocked(game.get("profile"), "semmelweis"), "entering the trial does not unlock the hero")
	SaveManager.write_protected = false
	if failures.is_empty():
		print("SEMMELWEIS UNLOCK FLOW REGRESSION PASS")
		quit(0)
	else:
		print("SEMMELWEIS UNLOCK FLOW REGRESSION FAILED: %d" % failures.size())
		quit(1)
