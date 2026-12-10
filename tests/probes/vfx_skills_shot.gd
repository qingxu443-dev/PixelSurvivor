extends SceneTree

## 一次性的取景探针，不进 CI。
##
## 目的只有一个：确认带 angle 的特效真的朝瞄准方向转。所以四个旋转类的
## 东西摆在四个对角，angle 就是它到玩家的方向角 —— 画对了它们应当像
## 四条放射状的手臂，而不是四个都朝右。

const OUT_PATH := "/workspace/vfx_skills.png"

const RADIAL := [
	["greatsword_sweep", 1.35],
	["railgun_shot", 0.6],
	["blink_dash", 0.9],
	["fire_cast", 0.55],
]

const STATIC := [
	["fire_cast", 0.55],
	["arcane_cast", 0.55],
	["muzzle_flash", 0.9],
	["gravity_well", 1.0],
	["blood_nova", 1.0],
	["plasma_impact", 0.9],
	["fireball_impact", 0.7],
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _shot()
	quit()


func _shot() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("difficulty_id", "normal")
	game.set("hero", "knight")
	game.call("start_new_run")
	await process_frame
	game.set("choosing", false)
	game.set("paused", true)
	game.set("enemies", [])

	var base := Vector2(320, 180)
	game.set("pos", base)

	# 四个旋转类，沿四个象限放射，angle = 它相对玩家的方向。
	for i in RADIAL.size():
		var spec: Array = RADIAL[i]
		var dir := Vector2.from_angle(TAU * float(i) / 4.0 + PI * 0.25)
		game.call("vfx_play", spec[0], base + dir * 78.0, spec[1], 1.0, 1.0, Color.WHITE, dir.angle())

	# 一排不旋转的，摆在下方，确认尺寸与位置。
	for i in STATIC.size():
		var spec: Array = STATIC[i]
		var col := i % 4
		var row := int(i / 4)
		game.call("vfx_play", spec[0], base + Vector2((col - 1.5) * 74.0, 96.0 + row * 62.0), spec[1], 1.0, 1.0)

	# 推到动画中点再截：headless/xvfb 下每帧 delta 不固定，等帧数不可靠。
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			entry["life"] = float(entry.get("total", 1.0)) * 0.5

	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT_PATH)
	print("VFX SKILLS SHOT: %s" % ProjectSettings.globalize_path(OUT_PATH))
