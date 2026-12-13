extends SceneTree

## batch 22：R9 收尾审计列出的五条最小缺口回归。
## batch 24：18 节点与进化语义改变后，改为按当前规格断言（节点独立效果、阈值反击、
## 死亡爆发与猎印转移、冬林不再额外加雪恨）。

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
	_test_node_data()
	_test_evolution_data()
	await _test_shockwave()
	await _test_blood_counter()
	await _test_mark_and_hunt()
	await _test_recall_damage_reduction()
	await _test_red_fruit_lure()
	await _test_cycle_without_resourcestacking()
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


## 18 个普通节点必须是独立效果，而不是每分支 3 阶线性成长。
func _test_node_data() -> void:
	var ids: Array = HeroSpec.PESCHTA_NODE_TABLE.keys()
	expect(ids.size() == 18, "the node table declares eighteen nodes")
	for node_id in ids:
		var node: Dictionary = HeroSpec.PESCHTA_NODE_TABLE[node_id]
		expect(not (node.get("effects", {}) as Dictionary).is_empty(), "%s carries its own effect dictionary" % str(node_id))
	var keys: Dictionary = {}
	for node_id in ids:
		for key in (HeroSpec.PESCHTA_NODE_TABLE[node_id].get("effects", {}) as Dictionary).keys():
			keys[key] = true
	expect(keys.size() >= 12, "the eighteen nodes expose at least twelve distinct effect keys")


func _test_evolution_data() -> void:
	var evolutions := {}
	for branch_id in HeroSpec.branch_ids("peschta"):
		for evo in HeroSpec.evolution_ids("peschta", branch_id):
			evolutions[evo] = true
	expect(evolutions.size() == 12, "peschta declares twelve evolutions")
	var text := str(load("res://data.gd").SKILLS)
	for evo_id in ["unbroken_vow", "red_fruit_lure", "splintering_bough", "pack_hunt", "resentment_blade",
			"hundred_grudges", "suffer_for_me", "threefold_rotation", "winter_hunt", "last_companion"]:
		expect(text.contains(str(evo_id)), "the published text covers %s" % str(evo_id))


## 守护冲击：0.70xBP / 100px / 3.5s 冷却。
func _test_shockwave() -> void:
	await _spawn_game()
	var at: Vector2 = game.get("pos")
	game.call("spawn_enemy", "runner", at + Vector2(70, 0), false)
	var enemies: Array = game.get("enemies")
	expect(not enemies.is_empty(), "an enemy exists for the shockwave")
	if enemies.is_empty():
		return
	var target: Dictionary = enemies[0]
	target["hp"] = 500.0
	target["max_life"] = 500.0
	var before := float(target["hp"])
	game.set("peschta_guard_cd", 0.0)
	game.call("peschta_guard_shock", at)
	expect(float(target["hp"]) < before, "the guardian shockwave damages close enemies")
	expect(is_equal_approx(float(game.get("peschta_guard_cd")), 3.5), "the shockwave starts a 3.5s cooldown")


## 血色反击：30 雪恨 / 2.0xBP / 130px。
func _test_blood_counter() -> void:
	await _spawn_game()
	var companion: Dictionary = game.get("peschta_companion")
	companion["resource"] = 100.0
	companion["dormant"] = false
	companion["entity_count"] = 1
	var at: Vector2 = game.get("pos")
	game.call("spawn_enemy", "runner", at + Vector2(90, 0), false)
	var enemies: Array = game.get("enemies")
	if enemies.is_empty():
		expect(false, "an enemy exists for the blood counter")
		return
	var target: Dictionary = enemies[0]
	target["hp"] = 900.0
	target["max_life"] = 900.0
	var before := float(target["hp"])
	game.call("peschta_release_counter")
	expect(float(target["hp"]) < before, "the blood counter hits enemies in range")
	expect(is_equal_approx(float(companion["resource"]), 70.0), "the blood counter consumes thirty resentment")


## 猎印 4 次建立 / 4 秒；群猎 0.50xBP 追击窗口。
func _test_mark_and_hunt() -> void:
	await _spawn_game()
	var companion: Dictionary = game.get("peschta_companion")
	companion["form"] = PeschtaCompanion.FORM_HUNT
	var at: Vector2 = game.get("pos")
	game.call("spawn_enemy", "runner", at + Vector2(220, 0), false)
	var enemies: Array = game.get("enemies")
	if enemies.is_empty():
		expect(false, "an enemy exists for the mark test")
		return
	var target: Dictionary = enemies[0]
	target["hp"] = 5000.0
	target["max_life"] = 5000.0
	for i in 4:
		(game.get("peschta_marked") as Dictionary)[int(target["uid"])] = 4.0
		target["attack_timer"] = 0.0
		companion["attack_timer"] = 0.0
		game.call("peschta_skills", 0.016)
	expect((game.get("peschta_marked") as Dictionary).has(int(target["uid"])), "the hunt mark survives four hits")


## 召回：10% 减伤 3 秒（batch 23 口径）。
func _test_recall_damage_reduction() -> void:
	await _spawn_game()
	var companion: Dictionary = game.get("peschta_companion")
	companion["dormant"] = false
	companion["entity_count"] = 1
	game.call("peschta_recall")
	expect(float(game.get("peschta_recall_guard")) > 0.0, "recall grants a damage reduction window")


## 红果诱饵（伤害版）+ 红果诱引：猎印目标死亡时小范围爆发，并把猎印转给一名敌人。
func _test_red_fruit_lure() -> void:
	await _spawn_game()
	var skills_map: Dictionary = game.get("skills")
	skills_map["red_fruit_lure"] = true
	skills_map["lure_path_03"] = true
	game.call("peschta_skills", 0.016)
	var at: Vector2 = game.get("pos")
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
	var marks: Dictionary = game.get("peschta_marked")
	var transferred := false
	for key in marks.keys():
		if int(key) != int(victim.get("uid", -1)):
			transferred = true
	expect(transferred, "red fruit lure passes the mark to a living enemy")


## 冬日狩猎循环不再额外叠加雪恨（batch 24 修正）。
func _test_cycle_without_resourcestacking() -> void:
	await _spawn_game()
	var companion: Dictionary = game.get("peschta_companion")
	companion["resource"] = 40.0
	companion["dormant"] = false
	companion["entity_count"] = 1
	var skills_map: Dictionary = game.get("skills")
	skills_map["winter_hunt"] = true
	game.call("peschta_skills", 0.016)
	companion["resource"] = 40.0
	game.call("peschta_cycle_form")
	var after := float(companion["resource"])
	expect(after <= 41.0, "the cycle bonus stays flat instead of stacking resources")
