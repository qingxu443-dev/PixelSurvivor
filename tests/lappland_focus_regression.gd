extends SceneTree

## 1.2 拉普兰德手动集火回归。
## 覆盖：候选排序（首领 > 精英 > 距离近）、按钮循环、手动优先级、
## 触屏点选的屏幕→世界换算、目标失效后回到自动集火。

const LapplandBlades = preload("res://systems/lappland_blades.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("LAPPLAND FOCUS FAILURE: " + label)


func _enemy(uid: int, at: Vector2, elite: bool = false, boss: bool = false) -> Dictionary:
	return {"uid": uid, "kind": "grunt", "hp": 100.0, "max_life": 100.0, "pos": at,
		"size": 12.0, "elite": elite, "boss": boss, "slow_time": 0.0, "slow": 0.0,
		"burn_time": 0.0, "combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0,
		"shield_time": 0.0, "shield_hp": 0.0, "blade_cd": 0.0, "rift_cd": 0.0}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	_boot()
	_test_candidate_order()
	_test_cycle_button()
	_test_tap_to_focus()
	_test_manual_priority()
	_test_focus_release()
	_test_weakpoint_priority()

	game.free()
	if failures.is_empty():
		print("LAPPLAND FOCUS REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("LAPPLAND FOCUS REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _boot() -> void:
	game.set("mode_id", "survival")
	game.set("hero", "lappland")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	game.set("choosing", false)
	var enemies: Array = game.get("enemies")
	enemies.clear()


## 把四刃的独立计时器清零，模拟「冷却刚好就绪」。
func _ready_blades() -> void:
	var state: Dictionary = game.get("lappland_state")
	for blade in state.get("blades", []):
		blade["timer"] = 0.0


func _test_candidate_order() -> void:
	var enemies: Array = game.get("enemies")
	var player_pos: Vector2 = game.get("pos")
	enemies.append(_enemy(101, player_pos + Vector2(120, 0)))
	enemies.append(_enemy(102, player_pos + Vector2(200, 0), true))
	enemies.append(_enemy(103, player_pos + Vector2(320, 0), false, true))
	var candidates: Array = game.call("_lappland_focus_candidates")
	expect(candidates.size() == 3, "all three targets are candidates")
	expect(int((candidates[0] as Dictionary)["uid"]) == 103, "the boss is the first candidate")
	expect(int((candidates[1] as Dictionary)["uid"]) == 102, "the elite is the second candidate")
	expect(int((candidates[2] as Dictionary)["uid"]) == 101, "the ordinary enemy comes last")
	# 射程外的目标不进入候选。
	enemies.append(_enemy(104, player_pos + Vector2(900, 0)))
	expect(game.call("_lappland_focus_candidates").size() == 3, "targets beyond the focus range are excluded")


func _test_cycle_button() -> void:
	game.set("lappland_focus_id", "")
	game.set("lappland_focus_manual", false)
	game.call("lappland_cycle_focus")
	expect(bool(game.get("lappland_focus_manual")), "the cycle button switches to manual focus")
	expect(str(game.get("lappland_focus_id")) == "103", "the first cycle selects the boss")
	game.call("lappland_cycle_focus")
	expect(str(game.get("lappland_focus_id")) == "102", "the second cycle selects the elite")
	game.call("lappland_cycle_focus")
	expect(str(game.get("lappland_focus_id")) == "101", "the third cycle selects the ordinary enemy")
	game.call("lappland_cycle_focus")
	expect(str(game.get("lappland_focus_id")) == "", "cycling past the last candidate returns to automatic focus")
	expect(not bool(game.get("lappland_focus_manual")), "returning to automatic focus clears the manual flag")


func _test_tap_to_focus() -> void:
	game.set("lappland_focus_id", "")
	game.set("lappland_focus_manual", false)
	var enemies: Array = game.get("enemies")
	var target: Dictionary = {}
	for e in enemies:
		if int(e.get("uid", -1)) == 101:
			target = e
	var world_pos: Vector2 = target["pos"]
	# 屏幕 → 世界换算必须与相机变换一致，否则点选会指错目标。
	var canvas: Transform2D = game.get_viewport().get_canvas_transform()
	var screen_pos: Vector2 = canvas * world_pos
	expect(screen_pos != Vector2.ZERO, "the enemy maps to a real screen position")
	var hit := bool(game.call("_lappland_focus_at_screen", screen_pos))
	expect(hit, "tapping an enemy on screen selects it")
	expect(str(game.get("lappland_focus_id")) == "101", "the tapped enemy becomes the focus target")
	expect(bool(game.get("lappland_focus_manual")), "the tap marks the focus as manual")
	# 点在空地上不改变集火目标。
	game.set("lappland_focus_id", "103")
	var missed := bool(game.call("_lappland_focus_at_screen", screen_pos + Vector2(900, 900)))
	expect(not missed, "tapping empty ground does not select anything")
	expect(str(game.get("lappland_focus_id")) == "103", "an empty tap keeps the previous focus")


func _test_manual_priority() -> void:
	game.set("lappland_focus_id", "101")
	game.set("lappland_focus_manual", true)
	var enemies: Array = game.get("enemies")
	# 自动集火本会挑首领，但手动指定必须优先生效。
	game.call("lappland_skills", 0.016)
	expect(str(game.get("lappland_focus_id")) == "101", "a manual focus survives the automatic pass")
	# 四刃确实飞向手动指定的目标（R3 后由各刃自己的计时器出手）。
	game.set("shots", [])
	_ready_blades()
	game.call("lappland_skills", 0.05)
	var shots: Array = game.get("shots")
	var blade_targets: Array = []
	for s in shots:
		if str(s.get("source_id", "")) == "lappland_blade":
			blade_targets.append(int(s.get("target_uid", -1)))
	expect(blade_targets.size() == 4, "four blades are fired")
	var all_manual := true
	for uid in blade_targets:
		if int(uid) != 101:
			all_manual = false
	expect(all_manual, "every blade is sent to the manually focused target")


func _test_focus_release() -> void:
	game.set("lappland_focus_id", "101")
	game.set("lappland_focus_manual", true)
	var enemies: Array = game.get("enemies")
	for e in enemies:
		if int(e.get("uid", -1)) == 101:
			e["hp"] = 0.0
	game.call("lappland_skills", 0.016)
	expect(not bool(game.get("lappland_focus_manual")), "a dead target releases the manual focus")
	expect(str(game.get("lappland_focus_id")) != "101", "the dead target is no longer focused")
	expect(str(game.get("lappland_focus_id")) == "103", "the automatic pass falls back to the boss")
	# 目标离开射程后同样要释放。
	game.set("lappland_focus_id", "102")
	game.set("lappland_focus_manual", true)
	for e in enemies:
		if int(e.get("uid", -1)) == 102:
			e["pos"] = Vector2(game.get("pos").x + 1500.0, game.get("pos").y)
	game.call("lappland_skills", 0.016)
	expect(not bool(game.get("lappland_focus_manual")), "a target leaving the range releases the manual focus")


func _test_weakpoint_priority() -> void:
	# 集火目标是带弱点节点的首领时，刃应瞄准最近的存活弱点节点，
	# 先解除装甲再打本体，而不是直接飞向首领中心。
	var enemies: Array = game.get("enemies")
	enemies.clear()
	var player_pos: Vector2 = game.get("pos")
	var boss := _enemy(201, player_pos + Vector2(300, 0), false, true)
	boss["weak_node_hps"] = [90.0, 90.0]
	boss["weak_nodes"] = 2
	enemies.append(boss)
	game.set("lappland_focus_id", "201")
	game.set("lappland_focus_manual", true)
	# 直接验证瞄准辅助：给定带弱点的 boss，返回的应是弱点节点位置而非 boss 中心。
	var aim: Vector2 = game.call("_weak_node_aim", boss, player_pos)
	expect(aim.distance_to(boss["pos"]) > 40.0, "weak-point aiming offsets from the boss body")
	expect(aim.distance_to(player_pos) > 0.0, "weak-point aim point is a real position")
	# 没有弱点节点时，瞄准点回退到 boss 中心。
	var bare_boss := _enemy(202, player_pos + Vector2(300, 0), false, true)
	bare_boss["weak_node_hps"] = []
	bare_boss["weak_nodes"] = 0
	var bare_aim: Vector2 = game.call("_weak_node_aim", bare_boss, player_pos)
	expect(bare_aim.distance_to(bare_boss["pos"]) < 0.001, "no weak nodes falls back to the boss body")
	# 刃实际飞向弱点节点：四刃的飞行方向不应再是「直指 boss 中心」。
	game.set("shots", [])
	_ready_blades()
	game.call("lappland_skills", 0.05)
	var shots: Array = game.get("shots")
	var weakpoint_shot := false
	for s in shots:
		if str(s.get("source_id", "")) == "lappland_blade":
			var vel: Vector2 = s["vel"]
			if vel.normalized().dot((aim - player_pos).normalized()) > 0.9:
				weakpoint_shot = true
	expect(weakpoint_shot, "at least one blade flies toward the weak point, not the boss centre")
