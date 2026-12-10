extends SceneTree

# 猩红循环数值探针。输出调参基准，不做断言，不接入 CI。
# 用法：godot --headless --path . --script res://tests/crimson_balance_probe.gd
#
# 回答三个问题：
#   1. 不同构筑水平下，60 秒内能对无脉之核造成多少伤害
#   2. 三处循环节点的跑图成本（纯移动，不交互）
#   3. 污染区从 2:30 起的累计伤害上限

const CHALLENGE := "crimson_circulation"
const MAP := "crimson_clinic"
const STEP := 0.05

var game: Node2D

func _initialize() -> void:
	call_deferred("_run")

func _new_run(skills: Dictionary, hp: int = 99) -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "challenge")
	game.set("challenge_id", CHALLENGE)
	game.set("hero", "semmelweis")
	game.set("map_id", MAP)
	game.set("difficulty_id", "normal")
	game.call("start_new_run")
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.set("skills", skills)
	game.set("max_hp", hp)
	game.set("hp", hp)

func _boss() -> Dictionary:
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)) and float(enemy.get("hp", 0.0)) > 0.0:
			return enemy
	return {}

func _strip_adds() -> void:
	var enemies: Array = game.get("enemies")
	for index in range(enemies.size() - 1, -1, -1):
		if not bool(enemies[index].get("boss", false)):
			enemies.remove_at(index)

func _advance(seconds: float, isolate_boss: bool = false) -> void:
	var steps := int(round(seconds / STEP))
	for _i in steps:
		# 站桩测试不关心升级与生存，弹卡会冻住主循环，伤害会打死玩家。
		# 两者都绕开，只保留输出测量。
		if bool(game.get("choosing")):
			game.set("choosing", false)
		game.call("_process", STEP)
		game.set("hp", 99)
		game.set("dead", false)
		game.set("xp", 0.0)
		# 场上有小怪时飞弹会就近打小怪，测不出对 Boss 的输出
		if isolate_boss:
			_strip_adds()

# 把时间推到 Boss 出场，清掉小怪，然后原地站桩输出 seconds 秒。
# 玩家不移动意味着这是"完全不躲、也不会被打断"的上限值。
# 每步检测 Boss 是否已经倒下，好把"提前击杀"换算成真实 TTK 与剩余窗口。
func _boss_dps(label: String, skills: Dictionary, seconds: float = 60.0) -> void:
	await _new_run(skills)
	game.set("time", 240.0)
	_advance(1.0)
	_strip_adds()
	var boss := _boss()
	if boss.is_empty():
		print("%-22s BOSS NOT SPAWNED" % label)
		return
	var start_hp := float(boss.get("hp", 0.0))
	var start_time := float(game.get("time"))
	var elapsed := 0.0
	var killed_at := -1.0
	var steps := int(round(seconds / STEP))
	for _i in steps:
		if bool(game.get("choosing")):
			game.set("choosing", false)
		game.call("_process", STEP)
		game.set("hp", 99)
		game.set("dead", false)
		game.set("xp", 0.0)
		_strip_adds()
		elapsed += STEP
		if _boss().is_empty():
			killed_at = elapsed
			break
	var end_boss := _boss()
	var end_hp := float(end_boss.get("hp", 0.0)) if not end_boss.is_empty() else 0.0
	var dealt := start_hp - end_hp
	var spent := killed_at if killed_at > 0.0 else maxf(float(game.get("time")) - start_time, 0.001)
	var dps := dealt / spent
	var tail: String = "boss left %d" % int(end_hp)
	if killed_at > 0.0:
		tail = "KILLED at %.1fs · 窗口余量 %.0f%%" % [killed_at, (seconds - killed_at) / seconds * 100.0]
	print("%-22s dealt %6.0f / %6.0f in %4.1fs → %5.1f dps   %s" % [
		label, dealt, start_hp, spent, dps, tail
	])

# 三节点跑图成本：从出生点依次走到三个节点的纯移动时间，不含交互。
func _node_travel() -> void:
	await _new_run({})
	var runner = game.get("crimson_runner")
	if runner == null:
		print("runner missing")
		return
	var positions: Array = []
	for node in runner.nodes:
		positions.append(Vector2(node.pos))
	var origin: Vector2 = Vector2(game.get("pos"))
	var speed := 110.0
	var order: Array = []
	var cursor := origin
	var remaining := positions.duplicate()
	while not remaining.is_empty():
		var best_index := 0
		var best_distance := INF
		for index in range(remaining.size()):
			var distance: float = cursor.distance_to(remaining[index])
			if distance < best_distance:
				best_distance = distance
				best_index = index
		order.append(remaining[best_index])
		cursor = remaining[best_index]
		remaining.remove_at(best_index)
	var total := 0.0
	var cursor2 := origin
	var legs: Array[String] = []
	for point in order:
		var leg: float = cursor2.distance_to(point)
		total += leg
		legs.append("%.0fpx" % leg)
		cursor2 = point
	print("节点跑图  起点(%.0f,%.0f) → %s = %.0fpx ≈ %.1fs @110px/s" % [
		origin.x, origin.y, " → ".join(legs), total, total / speed
	])
	# 每个点还要按住 0.75 秒、花 20 血
	var interact := 3 * 0.75
	print("激活成本  3 × 20 血 = 60 血 · 交互 %.2fs · 合计约 %.1fs" % [interact, total / speed + interact])

# 污染：2:30 起每 18 秒一轮，站在圈里不吃宽限的最坏情况伤害。
func _contamination() -> void:
	var start := 150.0
	var interval := 18.0
	var active := 4.0
	var tick := 1.5
	var grace := 0.5
	var per_zone := int(floor(maxf(active - grace, 0.0) / tick)) + 1
	var before_boss := int(floor((240.0 - start) / interval))
	var after_boss := int(floor((300.0 - 240.0) / interval))
	print("污染窗口  2:30 起每 %.0fs 一轮，每轮持续 %.0fs，tick %.1fs → 站满一轮 %d 点" % [interval, active, tick, per_zone])
	print("污染总量  Boss 前 %d 轮 + Boss 后约 %d 轮 → 全程站满最多 %d 点伤害" % [
		before_boss, after_boss, (before_boss + after_boss) * per_zone
	])
	print("评级门槛  银章 ≤8 点 → 允许站满约 %d 轮；金章 ≤4 点 → 最多 %d 轮" % [
		int(floor(8.0 / per_zone)), int(floor(4.0 / per_zone))
	])

func _run() -> void:
	print("=== 猩红循环数值探针（普通难度，玩家站桩不躲）===")
	print()
	await _node_travel()
	print()
	await _contamination()
	print()
	print("--- 60 秒 Boss 输出上限（不躲技能、不被打断）---")
	await _boss_dps("裸装 lv0", {})
	await _boss_dps("通用满 damage", {"damage": 5})
	await _boss_dps("通用满 + 分支 3 级", {"damage": 5, "cc_blood_return": 3, "cc_domain_resonance": 3, "cc_rune_proliferation": 3})
	await _boss_dps("满构筑 分支 10 级", {"damage": 5, "cc_blood_return": 10, "cc_domain_resonance": 10, "cc_rune_proliferation": 10})
	print()
	print("--- 方案 A：池内保留凝血飞弹后的可达构筑 ---")
	await _boss_dps("凝血 5", {"damage": 5, "coagulation": 5})
	await _boss_dps("凝血 7 + 辅助 3", {"damage": 5, "coagulation": 7, "cc_blood_return": 3, "cc_domain_resonance": 3, "cc_rune_proliferation": 3})
	await _boss_dps("凝血 10 + 辅助 3", {"damage": 5, "coagulation": 10, "cc_blood_return": 3, "cc_domain_resonance": 3, "cc_rune_proliferation": 3})
	await _boss_dps("满：凝血10+双生+深层", {"damage": 5, "coagulation": 10, "evo_twin_clot": true, "evo_deep_clot": true, "cc_blood_return": 3, "cc_domain_resonance": 3, "cc_rune_proliferation": 3})
	print()
	print("--- 对照：如果保留塞梅尔维斯本体分支（挑战池不替换）---")
	await _boss_dps("本体 凝血 10", {"damage": 5, "coagulation": 10})
	await _boss_dps("本体 凝血10+双生", {"damage": 5, "coagulation": 10, "evo_twin_clot": true})
	await _boss_dps("本体 满 凝血+双生+深层", {"damage": 5, "coagulation": 10, "evo_twin_clot": true, "evo_deep_clot": true})
	print()
	print("注：站桩等于放弃走位，真实对局要扣掉躲污染与切节点的时间，实际输出会低于上表。")
	quit(0)
