extends SceneTree

# 把十种精灵特效摆到玩家周围截一张图，用来肉眼确认位置、缩放和像素对齐。
# 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/probes/vfx_screenshot.gd

# aoe_circle_warn 不在里面：那张图是 96x64 的椭圆，像斜视角地面的投影，
# 而这个游戏是俯视、按圆判定伤害。硬接会让玩家按椭圆估安全区，所以不接。
const IDS := [
	"hit_spark", "crit_hit", "death_poof", "block_guard",
	"level_up", "xp_orb_absorb", "heal_plus", "lock_unlock",
	"lock_on_reticle",
]

# 与 main.gd 里实际使用的缩放一致，截图才有参考价值。
const SCALES := [0.5, 0.55, 0.9, 0.7, 0.75, 0.5, 0.6, 0.75, 0.85]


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
	for i in range(40):
		game.set("choosing", false)
		await process_frame

	# 围着玩家排一圈，中心留空，这样能确认角色本身没被特效盖住。
	# 速度放慢到 0.25 倍，截图时都停在前几帧。
	var base: Vector2 = game.get("pos")
	for i in IDS.size():
		var at: Vector2
		if i < 8:
			at = base + Vector2.from_angle(TAU * float(i) / 8.0) * 108.0
		else:
			at = base + Vector2(0, -72)
		game.call("vfx_play", IDS[i], at, SCALES[i], 1.0)

	# 直接把每个条目推到播放中点，比"等若干帧"更可靠：headless 下每帧的 delta
	# 不是 1/60，等帧数会把截图停在动画最开头那几张空帧上。
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			# life 是"剩余时间"，推到中点即 elapsed = total/2。注意 total 已经
			# 除过倍速，所以这里必须用同一个 total，不能拿素材原始时长去算。
			entry["life"] = float(entry.get("total", 1.0)) * 0.5
	game.set("choosing", false)
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("VFX SHOT: no image")
		quit(1)
		return
	# 3 倍最近邻放大，方便看清像素。
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var path := "/workspace/vfx_screenshot.png"
	var err := img.save_png(path)
	print("VFX SHOT: %s -> %s (%dx%d, err=%d)" % [path, "ok" if err == OK else "failed", img.get_width(), img.get_height(), err])
	quit(0 if err == OK else 1)
