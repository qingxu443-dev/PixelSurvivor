extends SceneTree

# 烈焰挑战里术士的清群能力探针。输出调参基准，不做断言，不接入 CI。
# 用法：godot --headless --path . --script res://tests/probes/flame_mage_clear.gd
#
# 背景：挑战池替换角色表，术士本体的弹幕分支不在池里时 lv("bullet") 恒为 0，
# 普攻永远只有 1 发火球 —— 这是"术士在专属挑战里体现不出对群特化"的根因。
# 这个探针把 24 个 12 血木桩摆成一圈，量 12 秒内清掉几个。
#
# 木桩用 spawn_fixed_entity 生成：不移动、不攻击、不算精英，只用来吃伤害。

const STEP := 0.05

var game: Node2D


func _initialize() -> void:
	call_deferred("_run")


func _new_run(skills: Dictionary) -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	# 旧实例 queue_free 之后还要一帧才真正离开树；这三帧也让 _ready 的
	# show_main_menu 走完，否则 start_new_run 可能落在一半初始化的状态上。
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


## 一圈木桩。半径 120 保证火球一出膛就打得到，扇形散布才有区别。
## 挑战自身的 3 个灾厄火种也是 fixed 实体，所以统计必须按 uid 认人，
## 不能数"还有几个 fixed" —— 那样会把火种算进存活数，清掉数变成负数。
func _place_dummies(count: int) -> Array:
	var uids: Array = []
	var center: Vector2 = game.get("pos")
	for i in count:
		var at := center + Vector2.from_angle(TAU * float(i) / float(count)) * 120.0
		var dummy: Dictionary = game.call("spawn_fixed_entity", "grunt", at, 12.0)
		if dummy.is_empty():
			continue
		dummy["hp"] = 24.0
		dummy["max_life"] = 24.0
		uids.append(int(dummy.get("uid", -1)))
	return uids


func _clear_non_dummies() -> void:
	# 挑战自身的刷怪会污染测量，每步只留 fixed 木桩。
	var enemies: Array = game.get("enemies")
	for index in range(enemies.size() - 1, -1, -1):
		if not bool(enemies[index].get("fixed", false)):
			enemies.remove_at(index)


func _run_clear(label: String, skills: Dictionary, seconds: float = 12.0) -> void:
	await _new_run(skills)
	var uids := _place_dummies(24)
	var total_hp := 0.0
	for enemy in game.get("enemies"):
		if uids.has(int(enemy.get("uid", -2))):
			total_hp += float(enemy.get("hp", 0.0))
	var steps := int(round(seconds / STEP))
	var elapsed := seconds
	for step_index in steps:
		if bool(game.get("choosing")):
			game.set("choosing", false)
			game.set("xp", 0.0)
		game.call("_process", STEP)
		_clear_non_dummies()
		game.set("hp", 99)
		game.set("dead", false)
		game.set("xp", 0.0)
		# 12 秒窗口在弹幕 3 就已经清空，全表饱和成 24/24 看不出强弱差别。
		# 清空即停，用"清完耗时"当指标：越短越强，各等级才有区分度。
		if _alive_count(uids) == 0:
			elapsed = float(step_index + 1) * STEP
			break
	var alive := _alive_count(uids)
	var remaining := 0.0
	for enemy in game.get("enemies"):
		if uids.has(int(enemy.get("uid", -2))) and float(enemy.get("hp", 0.0)) > 0.0:
			remaining += float(enemy.get("hp", 0.0))
	var cleared := 24 - alive
	var dealt := total_hp - remaining
	if cleared >= 24:
		print("%-26s 清完 24/24  用时 %5.2f 秒  %.0f DPS" % [label, elapsed, dealt / maxf(elapsed, STEP)])
	else:
		print("%-26s 清掉 %2d/24  伤害 %5.0f  %.0f DPS" % [label, cleared, dealt, dealt / seconds])


func _alive_count(uids: Array) -> int:
	var alive := 0
	for enemy in game.get("enemies"):
		if uids.has(int(enemy.get("uid", -2))) and float(enemy.get("hp", 0.0)) > 0.0:
			alive += 1
	return alive


func _run() -> void:
	print("=== 烈焰挑战 · 术士清群（24 个 24 血木桩，12 秒，站桩自动瞄准）===")
	await _run_clear("裸装（无分支）", {})
	await _run_clear("弹幕 3", {"bullet": 3})
	await _run_clear("弹幕 5", {"bullet": 5})
	await _run_clear("弹幕 7", {"bullet": 7})
	await _run_clear("弹幕 10", {"bullet": 10})
	await _run_clear("弹幕 10 + 贯穿", {"bullet": 10, "evo_pierce": true})
	await _run_clear("弹幕 10 + 新星", {"bullet": 10, "evo_nova": true})
	await _run_clear("弹幕 5 + 燎原 5", {"bullet": 5, "fc_spread": 5, "fc_ember": 3, "fc_core": 3})
	print("注：真实对局里玩家会走位、木桩会移动，实战清群低于上表。")
	quit(0)
