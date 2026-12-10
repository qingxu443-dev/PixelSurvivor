extends SceneTree

# 实战取景：跑一局，把命中/暴击/死亡特效放在真实敌人身上，确认它们贴着
# 敌人画，而不是飘在旁边。排列展示只能证明素材能播，证明不了对位。
#
# 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x360 \
#        --script res://tests/probes/vfx_combat_shot.gd

const OUT := "/workspace/vfx_combat.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "breakout")
	game.set("hero", "mage")
	game.call("start_new_run")

	# 让敌人刷出来并走位，但别让角色把血掉光。
	var guard := 0
	while (game.get("enemies") as Array).size() < 5 and guard < 3000:
		guard += 1
		game.set("choosing", false)
		game.set("hp", 6)
		await process_frame
	var enemies: Array = game.get("enemies")
	if enemies.is_empty():
		print("VFX COMBAT: no enemies spawned")
		quit(1)
		return

	# 停住世界再取景：不清场的话，截图前这几帧里角色还会继续开火、敌人
	# 继续走位，等真的拍下来时敌人已经不在刚才那个坐标上了。
	game.set("choosing", false)
	game.set("paused", true)

	var ids := ["hit_spark", "crit_hit", "death_poof", "block_guard", "lock_on_reticle"]
	var player_pos := Vector2(game.get("pos"))
	enemies.sort_custom(func(a, b): return player_pos.distance_to(a.pos) < player_pos.distance_to(b.pos))
	var placed := 0
	for e in enemies:
		if placed >= ids.size():
			break
		var at := Vector2(e.pos)
		# 只取视野内的目标，否则特效生成后立刻被裁剪逻辑丢掉。
		if at.distance_to(player_pos) > 300.0:
			continue
		game.call("vfx_play", ids[placed], at, 0.55 if placed < 2 else 0.85, 1.0)
		print("VFX COMBAT: %-18s at %s  enemy=%s" % [ids[placed], at, e.get("kind", "?")])
		placed += 1
	if placed == 0:
		print("VFX COMBAT: no enemy within 300px of the player")

	# 推到中点再截，否则停在前几帧的空画面上。
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			entry["life"] = float(entry.get("total", 1.0)) * 0.45
	game.set("choosing", false)
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var img := root.get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var err := img.save_png(OUT)
	print("VFX COMBAT: %s err=%d" % [OUT, err])
	quit(0 if err == OK else 1)
