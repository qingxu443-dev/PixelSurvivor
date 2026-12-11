extends SceneTree

## 游戏内取景：七个角色各截两格（待机 / 攻击中），走真实的 sprite() 渲染路径。
## 这个探针回答的是"贴图切片、缩放和帧选择在游戏里对不对"，不是"好看不好看"。
## 输出：/workspace/hero_anim_ingame.png

const OUT := "/workspace/hero_anim_ingame.png"
const HEROES := ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis"]
const CELL := 112


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	await process_frame
	game.set("choosing", false)
	game.set("hp", 99)
	game.set("max_hp", 99)
	# 场上不放敌人，角色才会停在原地不乱跑，aim_dir 也返回零向量不会自动开火。
	game.set("enemies", [])

	var vp := root.get_viewport()
	var out := Image.create(CELL * 2 + 18, (CELL + 6) * HEROES.size() + 6, false, Image.FORMAT_RGBA8)
	out.fill(Color("0b0d22"))
	for r in HEROES.size():
		game.set("hero", str(HEROES[r]))
		for state in 2:
			game.set("hero_cast_time", 0.2 if state == 1 else 0.0)
			game.set("hero_skill_time", 0.2 if state == 1 else 0.0)
			game.set("hero_hit_time", 0.0)
			game.set("move_stick", Vector2.ZERO)
			for _i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var src: Image = vp.get_texture().get_image()
			var cx := int(src.get_width() / 2.0)
			var cy := int(src.get_height() / 2.0)
			var crop := Image.create(56, 56, false, Image.FORMAT_RGBA8)
			crop.blit_rect(src, Rect2i(cx - 28, cy - 28, 56, 56), Vector2i.ZERO)
			crop.resize(CELL, CELL, Image.INTERPOLATE_NEAREST)
			out.blit_rect(crop, Rect2i(0, 0, CELL, CELL), Vector2i(6 + state * (CELL + 6), 6 + r * (CELL + 6)))
	out.save_png(OUT)
	print("HERO INGAME -> ", OUT)
	quit()
