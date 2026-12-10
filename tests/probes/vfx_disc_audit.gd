extends SceneTree

## 大面积纯色自查：把各类"地面提示"效果同时摆到玩家周围截一张图。
## 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/probes/vfx_disc_audit.gd
##
## 只看一件事：这些半径 40~120 px 的效果里，还有没有"边缘硬切、整块不透明"
## 的实心圆。判定面积不改，改的只是衰减。

const OUT_PATH := "/workspace/vfx_disc_audit.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("map_id", "wastes")
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	for _i in 40:
		game.set("choosing", false)
		await process_frame
	# 未解锁角色会让 start_new_run 跳到挑战详情页；这里只要战斗画面。
	var overlay: Control = game.get("overlay")
	if overlay != null:
		overlay.visible = false
	game.set("hp", 99)
	game.set("max_hp", 99)

	# 停掉逻辑，只留绘制：否则一帧之后这些效果就自己衰减完或开始结算伤害。
	game.set_process(false)
	game.set_physics_process(false)

	var base: Vector2 = game.get("pos")

	# 火海 —— 法师 burn / 火焰挑战都用它，半径 32~62。
	var zones: Array = []
	for i in 3:
		zones.append({
			"pos": base + Vector2(-150.0 + 60.0 * i, -110.0), "radius": 56.0 + 6.0 * i,
			"amount": 0.0, "life": 2.4, "tick": 99.0, "slow": 0.0, "pull": 0.0,
			"color": Color("ff5a1f"), "source_id": "mage_burn",
		})
	game.set("zones", zones)

	# 血池 —— 塞梅尔维斯 evo_blood_pool，半径约 56。
	var pools: Array = []
	for i in 2:
		pools.append({
			"pos": base + Vector2(95.0 + 105.0 * i, -105.0), "time": 1.4, "tick": 99.0,
			"radius": 58.0, "amount": 0.0, "hits": {},
		})
	game.set("sem_pools", pools)

	# 延迟爆炸区（引爆态）—— 半径 46~50，原来是 35% 不透明实心。
	var delayed: Array = []
	for i in 2:
		delayed.append({
			"pos": base + Vector2(-140.0 + 270.0 * i, 120.0), "radius": 50.0,
			"warn": 1.0, "warn_total": 1.0, "damage": 0, "life": 0.4,
			"color": "b07cff", "detonated": true,
		})
	game.set("delayed_zones", delayed)

	# 地图危险区 —— 半径 62，active 态。
	game.set("map_hazards", [{"pos": base + Vector2(-260.0, 10.0), "radius": 62.0, "warning": 1.4, "life": 2.2, "active": true}])

	# 实心爆闪（爆炸覆盖面）—— 半径 110。
	var fx: Array = []
	fx.append({"type": "flash", "pos": base + Vector2(255.0, 15.0), "radius": 110.0, "life": 0.32, "total": 0.32, "color": Color(1.0, 0.55, 0.2)})
	game.set("fx", fx)

	game.queue_redraw()

	# 再推进两帧让所有 draw 走完（canvas 绘制在帧末）。
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT_PATH)
	print("VFX DISC AUDIT SHOT: %s" % OUT_PATH)
	quit()
