extends SceneTree

# 截图 UI 各界面，用来肉眼检查字号和溢出。
# 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/probes/ui_shot.gd

func _initialize() -> void:
	call_deferred("_run")


func _shot(tag: String) -> void:
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("UI SHOT %s: no image" % tag)
		return
	var path := "/workspace/ui_%s.png" % tag
	var err := img.save_png(path)
	print("UI SHOT %s %dx%d err=%d" % [tag, img.get_width(), img.get_height(), err])


func _run() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await _shot("menu")

	game.call("show_mode_select")
	await _shot("modes")

	game.set("mode_id", "survival")
	game.call("show_heroes")
	await _shot("heroes")

	game.call("show_hero_overview", "mage")
	await _shot("overview_mage")

	game.call("show_settings")
	await _shot("settings")

	# 局内 HUD
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	for i in range(30):
		game.set("choosing", false)
		await process_frame
	await _shot("hud")

	# 选卡
	game.call("level_up")
	game.set("choose_delay", 0.0)
	await _shot("levelup")

	quit(0)
