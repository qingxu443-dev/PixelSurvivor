extends SceneTree

const SaveManager = preload("res://systems/save_manager.gd")
const MainScript = preload("res://main.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const RecordStore = preload("res://systems/record_store.gd")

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
	var crimson_sound_paths: Dictionary = MainScript.SFX_PATHS
	expect(crimson_sound_paths.has("crimson_node") and crimson_sound_paths.has("crimson_warning") and crimson_sound_paths.has("crimson_boss") and crimson_sound_paths.has("crimson_unlock"), "challenge-specific sound cue resources are registered")
	var crimson_sounds: Dictionary = game.get("sfx_streams")
	if DisplayServer.get_name() == "headless":
		expect(crimson_sounds.is_empty(), "headless regression skips audio stream loading")
	else:
		expect(crimson_sounds.has("crimson_node") and crimson_sounds.has("crimson_warning") and crimson_sounds.has("crimson_boss") and crimson_sounds.has("crimson_unlock"), "challenge-specific sound cue streams are loaded")
	game.set("mode_id", "challenge")
	game.set("challenge_id", "crimson_circulation")
	game.set("hero", "semmelweis")
	game.set("map_id", "crimson_clinic")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	await process_frame
	var initial_challenge_time := float(game.get("time"))
	game.set("choosing", true)
	game.call("_process", 1.0)
	expect(absf(float(game.get("time")) - initial_challenge_time) < 0.01, "challenge timer freezes while an upgrade choice is open")
	game.set("choosing", false)
	game.set("paused", true)
	game.call("_process", 1.0)
	expect(absf(float(game.get("time")) - initial_challenge_time) < 0.01, "challenge timer freezes while paused")
	game.set("paused", false)
	var touch_press := InputEventScreenTouch.new()
	touch_press.index = 42
	touch_press.pressed = true
	touch_press.position = game.call("_crimson_interact_rect").get_center()
	game.call("_input", touch_press)
	expect(bool(game.get_meta("cc_interact_pressed", false)), "touching the on-screen node action button holds interaction")
	var touch_release := InputEventScreenTouch.new()
	touch_release.index = 42
	touch_release.pressed = false
	touch_release.position = touch_press.position
	game.call("_input", touch_release)
	expect(not bool(game.get_meta("cc_interact_pressed", false)), "releasing the on-screen action button cancels interaction")
	var viewport: Viewport = game.get_viewport()
	var original_viewport_size: Vector2 = viewport.size
	for test_size in [Vector2(360, 640), Vector2(640, 360), Vector2(1280, 720)]:
		viewport.size = test_size
		await process_frame
		var action_rect: Rect2 = game.call("_crimson_interact_rect")
		var hud_control: Control = game.get("hud")
		expect(action_rect.position.x >= 0.0 and action_rect.position.y >= 0.0 and action_rect.end.x <= hud_control.size.x + 1.0 and action_rect.end.y <= hud_control.size.y + 1.0, "touch action button remains inside viewport at %s" % str(test_size))
		var aim_center: Vector2 = game.call("stick_center")
		var aim_bounds := Rect2(aim_center - Vector2(58, 58), Vector2(116, 116))
		expect(not action_rect.intersects(aim_bounds), "touch action button does not overlap aim stick at %s" % str(test_size))
		var move_right_edge: float = hud_control.size.x * 0.5
		expect(action_rect.position.x >= move_right_edge - 1.0, "touch action button stays clear of left movement region at %s" % str(test_size))
	viewport.size = original_viewport_size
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

	var exit_game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(exit_game)
	await process_frame
	SaveManager.write_protected = true
	exit_game.set("profile", SaveManager.defaults())
	exit_game.set("mode_id", "challenge")
	exit_game.set("challenge_id", "crimson_circulation")
	exit_game.set("hero", "semmelweis")
	exit_game.set("map_id", "crimson_clinic")
	exit_game.set("difficulty_id", "normal")
	exit_game.call("start_new_run")
	exit_game.call("_finalize_run", false, "主动撤离")
	expect(not HeroUnlocks.is_unlocked(exit_game.get("profile"), "semmelweis"), "voluntary extraction cannot unlock Semmelweis")
	expect(not bool(exit_game.get("run_result").get("success", true)), "voluntary extraction finalizes as a failed run")

	# A real boss-death path must persist the clear record even when profile
	# writes are blocked; startup can then recover the unlock from that record.
	var clear_game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(clear_game)
	await process_frame
	clear_game.set("profile", SaveManager.defaults())
	clear_game.set("mode_id", "challenge")
	clear_game.set("challenge_id", "crimson_circulation")
	clear_game.set("hero", "semmelweis")
	clear_game.set("map_id", "crimson_clinic")
	clear_game.set("difficulty_id", "normal")
	clear_game.call("start_new_run")
	SaveManager.write_protected = false
	var profile_tmp_absolute := ProjectSettings.globalize_path(SaveManager.PATH + ".tmp")
	if DirAccess.dir_exists_absolute(profile_tmp_absolute):
		DirAccess.remove_absolute(profile_tmp_absolute)
	elif FileAccess.file_exists(SaveManager.PATH + ".tmp"):
		DirAccess.remove_absolute(profile_tmp_absolute)
	var temp_dir_result := DirAccess.make_dir_recursive_absolute(profile_tmp_absolute)
	expect(temp_dir_result == OK, "test can create a blocking temp-path directory to inject a real write failure")
	clear_game.set_process(false)
	clear_game.set_physics_process(false)
	clear_game.set("hp", 9999)
	clear_game.set("max_hp", 9999)
	clear_game.set("xp", 0)
	clear_game.set("xp_need", 999999)
	clear_game.set("spawn_timer", 9999.0)
	clear_game.set("ring_timer", 9999.0)
	clear_game.set("event_timer", 9999.0)
	var clear_boss: Dictionary = {}
	for second in range(299):
		clear_game.call("_process", 1.0)
		for enemy in clear_game.get("enemies"):
			if bool(enemy.get("boss", false)) and str(enemy.get("boss_name", "")) == "无脉之核":
				clear_boss = enemy
				clear_boss["hp"] = 1000000.0
				clear_boss["max_life"] = 1000000.0
				break
	expect(absf(float(clear_game.get("time")) - 299.0) < 0.01, "successful scenario advances the real game loop for 4:59")
	expect(not clear_boss.is_empty(), "successful-clear scenario uses the real boss spawn")
	if not clear_boss.is_empty():
		clear_boss["hp"] = 0.0
		clear_game.call("cleanup", 0.016)
		clear_game.call("resolve_pending_run_end")
	expect(bool(clear_game.get("run_result").get("success", false)), "defeating Pulseless Core finalizes a successful challenge")
	expect(clear_game.get("crimson_runner") == null, "successful finalization releases the challenge runner")
	expect(not clear_game.has_meta("cc_runes") and not clear_game.has_meta("cc_interact_pressed"), "successful finalization clears temporary rune and touch state")
	expect(not HeroUnlocks.is_unlocked(clear_game.get("profile"), "semmelweis"), "profile write failure does not report an unsaved unlock")
	var persisted_records: Dictionary = RecordStore.load_all()
	expect(HeroUnlocks.has_successful_trial_record(persisted_records), "durable successful challenge record supports unlock recovery")
	var retry_cards: Array = clear_game.get("cards")
	var retry_card_found := false
	for card in retry_cards:
		if str(card.get("id", "")) == "retry_semmelweis_unlock":
			retry_card_found = true
	expect(retry_card_found, "failed profile save exposes an explicit unlock retry action")
	clear_game.call("choose", {"id":"retry_semmelweis_unlock"})
	expect(not HeroUnlocks.is_unlocked(clear_game.get("profile"), "semmelweis"), "retry action cannot bypass a real filesystem write failure")
	DirAccess.remove_absolute(profile_tmp_absolute)
	clear_game.call("choose", {"id":"retry_semmelweis_unlock"})
	expect(HeroUnlocks.is_unlocked(clear_game.get("profile"), "semmelweis"), "retry action grants the unlock after profile storage recovers")
	expect(float(clear_game.get("crimson_unlock_flash")) > 0.0, "successful durable unlock triggers the visual reveal")

	# Remove the just-written profile to verify the next-launch recovery path
	# from the durable challenge record independently of the retry button.
	var profile_absolute := ProjectSettings.globalize_path(SaveManager.PATH)
	if FileAccess.file_exists(SaveManager.PATH):
		DirAccess.remove_absolute(profile_absolute)
	var recovery_game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(recovery_game)
	await process_frame
	expect(HeroUnlocks.is_unlocked(recovery_game.get("profile"), "semmelweis"), "startup recovers the unlock from a successful durable challenge record")
	SaveManager.write_protected = false
	if failures.is_empty():
		print("CRIMSON FULL FLOW REGRESSION PASS")
		quit(0)
	else:
		print("CRIMSON FULL FLOW REGRESSION FAILED: %d" % failures.size())
		quit(1)
