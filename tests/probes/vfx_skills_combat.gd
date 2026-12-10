extends SceneTree

## 实战取景：不摆拍，让游戏自己跑，等第一次开火+命中出现时抓一帧。
##
## 为什么不用摆拍：排列图能证明"贴图能画、方向能转"，但证明不了
## "在真实战斗里会出现"。这个探针把敌人塞到玩家身边，等 attack() 自己
## 开火，然后检查那一帧里同时有施法和命中。

const OUT_PATH := "/workspace/vfx_skills_combat.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	await process_frame
	game.set("choosing", false)

	# 玩家不会死，也不会因为升级弹卡停火，这样能稳定跑到开火那一刻。
	game.set("hp", 99)
	game.set("max_hp", 99)
	game.set("xp_bank", 0.0)

	# 围一圈敌人，都在视野内但不在脚下，保证火球有目标、命中点可见。
	var base: Vector2 = game.get("pos")
	var foes: Array = []
	for i in 6:
		var dir := Vector2.from_angle(TAU * float(i) / 6.0 + 0.3)
		foes.append(_foe(i + 1, base + dir * 62.0))
	game.set("enemies", foes)

	var frames := 0
	while frames < 240:
		await process_frame
		frames += 1
		# 一旦屏幕上同时有施法贴图和命中贴图，就是最能说明问题的一帧。
		var cast := false
		var impact := false
		for entry in game.get("fx"):
			var id := str(entry.get("id", ""))
			if id == "fire_cast":
				cast = true
			elif id == "fireball_impact" or id == "hit_spark":
				impact = true
		if cast and impact:
			break

	var seen: Array = []
	for entry in game.get("fx"):
		var id := str(entry.get("id", ""))
		if id != "" and not seen.has(id):
			seen.append(id)
	print("VFX COMBAT IDS: %s  (frame %d)" % [str(seen), frames])

	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT_PATH)
	print("VFX COMBAT SHOT: %s" % OUT_PATH)
	quit()


func _foe(uid: int, at: Vector2) -> Dictionary:
	return {
		"uid": uid, "kind": "grunt", "pos": at,
		"hp": 400.0, "max_life": 400.0, "elite": false, "speed": 0.0, "size": 12.0,
		"blade_cd": 0.0, "seen": true, "aim": Vector2.ZERO, "timer": 0.0, "state": 0,
		"slow": 0.0, "slow_time": 0.0, "slow_source": "", "stun": 0.0, "stun_source": "",
		"elite_type": "", "boss": false, "boss_phase": 1, "boss_timer": 2.0,
		"shield_time": 0.0, "shield_hp": 0.0, "devoured_xp": 0, "burn_time": 0.0,
		"combo_cd": 0.0, "orbit_cd": 0.0, "prism_cd": 0.0, "rift_cd": 0.0,
		"electro_cd": 0.0, "stasis_cd": 0.0, "maintenance_stamp": -99.0,
		"hunt_echo_cd": 0.0, "cooperative_mark_time": 0.0, "cooperative_mark_cd": 0.0,
		"taunt_pos": Vector2.ZERO, "taunt_uid": "", "taunt_time": 0.0, "taunt_attack_cd": 0.0,
	}
