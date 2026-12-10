extends SceneTree

# 血红之域脉冲与法师爆炸的视觉验证：确认冲击波是环、不是一整块纯色。
# 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --script res://tests/probes/fx_ring_shot.gd

func _initialize() -> void:
	call_deferred("_run")


func _shot(tag: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("FX SHOT %s: no image" % tag)
		return
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := "/workspace/fx_%s.png" % tag
	print("FX SHOT %s err=%d" % [path, img.save_png(path)])


func _boot(hero_id: String) -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", hero_id)
	game.call("start_new_run")
	return game


## 把每个特效推到指定进度（0 = 刚出现，1 = 快消失）。
func _seek(game: Node2D, ratio: float) -> void:
	for entry in game.get("fx"):
		if entry.has("total"):
			entry["life"] = float(entry["total"]) * (1.0 - ratio)
	game.queue_redraw()


func _run() -> void:
	# 1. 血红之域：三连脉冲，取扩张中段。
	var sem := _boot("semmelweis")
	for i in range(20):
		sem.set("choosing", false)
		await process_frame
	sem.set("sem_domain_time", 8.0)
	sem.set("sem_domain_total", 8.0)
	sem.call("_sem_domain_pulse_hit")
	await process_frame
	_seek(sem, 0.35)
	await _shot("domain")
	sem.queue_free()
	await process_frame

	# 2. 法师爆炸：爆炸点放在角色右侧，同时能看到火球贴图与冲击环。
	var mage := _boot("mage")
	for i in range(20):
		mage.set("choosing", false)
		await process_frame
	var at: Vector2 = mage.get("pos") + Vector2(72, 0)
	mage.call("explode", at, "mage_explosion")
	await process_frame
	_seek(mage, 0.35)
	await _shot("mage_explode")
	mage.queue_free()
	await process_frame

	quit(0)
