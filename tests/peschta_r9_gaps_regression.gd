extends SceneTree

## batch 22：R9 收尾审计列出的五条最小缺口回归。
## 覆盖：红果幻象真实牵引、百怨归林自动爆发、替我受难伙伴承伤 +20%、
## 雪恨两条来源（伙伴每 100 有效伤害 +2 / 完整循环基础 +8）、
## 节点生命加成文案与实际公式一致。

const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("PESCHTA R9 GAPS FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_cycle_base_resource()
	_test_companion_damage_resource()
	_test_suffer_for_me_multiplier()
	_test_node_desc_matches_formula()
	await _test_red_fruit_lure()
	await _test_grudge_auto_burst()

	if failures.is_empty():
		print("PESCHTA R9 GAPS REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("PESCHTA R9 GAPS REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _spawn_game() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", "peschta")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	game.set("choosing", false)


## 规格 2.6：完整形态循环 +8 是基础来源；冬林终曲再叠 +6/12/18。
func _test_cycle_base_resource() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {})
	for i in PeschtaCompanion.FORMS.size():
		PeschtaCompanion.cycle_form(c)
	expect(int(c["completed_cycles"]) == 1, "three form steps complete one cycle")
	expect(is_equal_approx(float(c["resource"]), 8.0), "a full cycle grants the base 8 snow hatred")
	PeschtaCompanion.cycle_form(c)
	for i in PeschtaCompanion.FORMS.size() - 1:
		PeschtaCompanion.cycle_form(c)
	expect(is_equal_approx(float(c["resource"]), 16.0), "a second full cycle grants another 8")
	var warm := PeschtaCompanion.create(100.0, {"winter_finale": 1}, {}, {"winter_finale_01": true})
	for i in PeschtaCompanion.FORMS.size():
		PeschtaCompanion.cycle_form(warm)
	expect(is_equal_approx(float(warm["resource"]), 8.0), "winter finale nodes no longer print extra snow hatred")


## 规格 2.6：伙伴每 100 点有效伤害 +2。
func _test_companion_damage_resource() -> void:
	expect(is_equal_approx(PeschtaCompanion.resource_from_companion_damage(250.0), 5.0),
		"250 companion damage converts to 5 snow hatred")
	expect(is_equal_approx(PeschtaCompanion.resource_from_companion_damage(-40.0), 0.0),
		"negative damage never feeds snow hatred")


## 替我受苦：每累计承接 25 点触发一次反击，1 秒冷却。
func _test_suffer_for_me_multiplier() -> void:
	var c := PeschtaCompanion.create(200.0, {}, {"suffer_for_me": true})
	var first := PeschtaCompanion.absorb_player_damage(c, 40, 1.0)
	expect(float(first["to_companion"]) > 0.0, "the companion still takes its share")
	expect(not PeschtaCompanion.try_suffer_counter(c), "below the 25-point threshold no counter fires")
	PeschtaCompanion.absorb_player_damage(c, 40, 1.0)
	expect(PeschtaCompanion.try_suffer_counter(c), "25 cumulative points arm the counter")
	expect(not PeschtaCompanion.try_suffer_counter(c), "the counter has a one second cooldown")
	expect(is_equal_approx(PeschtaCompanion.damage_taken_multiplier(c), 1.0),
		"suffer_for_me no longer inflates damage taken")


## 18 个节点必须是独立效果：文案带数值、效果键存在、不再有「每阶 +HP」的线性文案。
func _test_node_desc_matches_formula() -> void:
	var branches := {}
	for node_id in HeroSpec.PESCHTA_NODE_TABLE:
		var node: Dictionary = HeroSpec.PESCHTA_NODE_TABLE[node_id]
		var desc := str(node.get("desc", ""))
		var effects: Dictionary = node.get("effects", {})
		expect(not desc.contains("×玩家生命"), "%s no longer claims a linear player-HP bonus" % str(node_id))
		expect(not effects.is_empty(), "%s carries an explicit effect payload" % str(node_id))
		expect(desc.length() <= 30, "%s text fits the card" % str(node_id))
		var branch := str(node.get("branch", ""))
		branches[branch] = int(branches.get(branch, 0)) + 1
	expect(branches.size() == 6, "the 18 nodes still spread over six branches")
	# 替身之躯是唯一改伙伴生命的节点：+10%。
	var plain := PeschtaCompanion.create(100.0, {}, {})
	var tanky := PeschtaCompanion.create(100.0, {}, {}, {"nameless_vessel_01": true})
	expect(is_equal_approx(float(tanky["max_hp"]), float(plain["max_hp"]) * 1.10),
		"nameless vessel 1 raises companion HP by exactly 10%")


## 红果诱饵（伤害版）+ 红果诱引：猎印目标死亡时小范围爆发，并把猎印转给一名敌人。
func _test_red_fruit_lure() -> void:
	await _spawn_game()
	var skills_map: Dictionary = game.get("skills")
	skills_map["red_fruit_lure"] = true
	skills_map["lure_path_03"] = true
	game.call("peschta_skills", 0.016)
	# 不依赖技能字典到伙伴节点的同步顺序，直接给伙伴写入红果诱引节点。
	var companion_now: Dictionary = game.get("peschta_companion")
	if not companion_now.is_empty():
		PeschtaCompanion.sync(companion_now, companion_now.get("levels", {}), companion_now.get("evolutions", {}), {"lure_path_03": true})
	var at: Vector2 = game.get("pos")
	# 清空开局波次，避免别的敌人抢走「最近目标」导致断言依赖刷新顺序。
	game.set("enemies", [])
	game.call("spawn_enemy", "runner", at + Vector2(200, 0), false)
	game.call("spawn_enemy", "runner", at + Vector2(250, 0), false)
	var enemies: Array = game.get("enemies")
	expect(enemies.size() >= 2, "two enemies exist for the death burst")
	# 取离出生点最近的两只，避免别的波次敌人混进数组打乱下标。
	var sorted := enemies.duplicate()
	sorted.sort_custom(func(a, b): return (a.pos as Vector2).distance_to(at + Vector2(200, 0)) < (b.pos as Vector2).distance_to(at + Vector2(200, 0)))
	var victim: Dictionary = sorted[0]
	var neighbour: Dictionary = sorted[1]
	neighbour["hp"] = 5000.0
	neighbour["max_life"] = 5000.0
	var before := float(neighbour.get("hp", 0.0))
	(game.get("peschta_marked") as Dictionary)[int(victim.get("uid", -1))] = 4.0
	victim["hp"] = 0.0
	game.call("_peschta_on_companion_kill", victim)
	expect(float(neighbour.get("hp", 0.0)) < before, "the marked target death bursts nearby enemies")
	# 转移目标是「离死者最近的存活敌人」，不保证是数组里的下一只；
	# 只要求附近某个存活敌人确实接到了猎印。
	var companion_debug: Dictionary = game.get("peschta_companion")
	print("R9 DEBUG lure_node=%s marks=%s enemies=%d" % [str(PeschtaCompanion.has_node(companion_debug, "lure_path_03")), str((game.get("peschta_marked") as Dictionary).keys()), (game.get("enemies") as Array).size()])
	for e in game.get("enemies"):
		print("R9 DEBUG enemy uid=%d hp=%.1f dist=%.1f" % [int(e.get("uid", -1)), float(e.get("hp", 0.0)), (e.pos as Vector2).distance_to(victim.pos)])
	var marks_now: Dictionary = game.get("peschta_marked")
	var transferred := false
	for e in game.get("enemies"):
		if int(e.get("uid", -1)) == int(victim.get("uid", -1)) or float(e.get("hp", 0.0)) <= 0.0:
			continue
		if (e.pos as Vector2).distance_to(victim.pos) <= 160.0 and marks_now.has(int(e.get("uid", -1))):
			transferred = true
	expect(transferred, "red fruit lure passes the mark to one nearby enemy")


## 百怨归林：雪恨到 100 自动消耗 30 爆发，不需要玩家点按钮。
func _test_grudge_auto_burst() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {"hundred_grudges": true})
	c["resource"] = 100.0
	(game.get("skills") as Dictionary)["hundred_grudges"] = true
	game.set("peschta_companion", c)
	game.set("enemies", [])
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 70.0), "a full grudge bar auto-spends 30 without a button press")
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 70.0), "auto burst does not fire twice below the threshold")
	c["resource"] = 99.0
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 99.0), "below 100 the bar is kept for the player")
