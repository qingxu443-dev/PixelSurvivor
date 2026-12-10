extends SceneTree

# 单个高血量木桩测纯 DPS，排查"叠了进化反而更慢"这类反直觉读数。
# 用法：godot --headless --path . --script res://tests/probes/single_target_dps.gd

const STEP := 0.05
var game: Node2D


func _initialize() -> void:
	call_deferred("_run")


func _new_run(skills: Dictionary) -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	for _i in 3:
		await process_frame
	game.set("mode_id", "challenge")
	game.set("challenge_id", "flame_calamity")
	game.set("hero", "mage")
	game.set("map_id", "wastes")
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	for _i in 2:
		await process_frame
	if bool(game.get("choosing")):
		game.set("choosing", false)
	game.set_process(false)
	game.set_physics_process(false)
	game.set("skills", skills)
	game.set("max_hp", 99)
	game.set("hp", 99)


func _run_dps(label: String, skills: Dictionary, seconds: float = 10.0) -> void:
	await _new_run(skills)
	var center: Vector2 = game.get("pos")
	var dummy: Dictionary = game.call("spawn_fixed_entity", "grunt", center + Vector2(90, 0), 12.0)
	dummy["hp"] = 100000.0
	dummy["max_life"] = 100000.0
	var uid := int(dummy.get("uid", -1))
	var steps := int(round(seconds / STEP))
	for _i in steps:
		if bool(game.get("choosing")):
			game.set("choosing", false)
			game.set("xp", 0.0)
		game.call("_process", STEP)
		var enemies: Array = game.get("enemies")
		for index in range(enemies.size() - 1, -1, -1):
			if not bool(enemies[index].get("fixed", false)):
				enemies.remove_at(index)
		game.set("hp", 99)
		game.set("dead", false)
		game.set("xp", 0.0)
	var dealt := 0.0
	for enemy in game.get("enemies"):
		if int(enemy.get("uid", -2)) == uid:
			dealt = 100000.0 - float(enemy.get("hp", 0.0))
	print("%-28s 伤害 %8.0f  %.1f DPS" % [label, dealt, dealt / seconds])


func _run() -> void:
	print("=== 法师单桩纯 DPS（木桩 90 px，10 秒）===")
	await _run_dps("弹幕 10", {"bullet": 10})
	await _run_dps("弹幕 10 + 贯穿", {"bullet": 10, "evo_pierce": true})
	await _run_dps("弹幕 10 + 新星", {"bullet": 10, "evo_nova": true})
	quit(0)
