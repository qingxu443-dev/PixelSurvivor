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
	var warm := PeschtaCompanion.create(100.0, {"winter_finale": 3}, {})
	for i in PeschtaCompanion.FORMS.size():
		PeschtaCompanion.cycle_form(warm)
	expect(is_equal_approx(float(warm["resource"]), 26.0), "winter finale tier 3 adds 18 on top of the base 8")


## 规格 2.6：伙伴每 100 点有效伤害 +2。
func _test_companion_damage_resource() -> void:
	expect(is_equal_approx(PeschtaCompanion.resource_from_companion_damage(250.0), 5.0),
		"250 companion damage converts to 5 snow hatred")
	expect(is_equal_approx(PeschtaCompanion.resource_from_companion_damage(-40.0), 0.0),
		"negative damage never feeds snow hatred")


## 替我受难：伙伴自身承伤 +20%，玩家承担部分不变。
func _test_suffer_for_me_multiplier() -> void:
	var plain := PeschtaCompanion.create(200.0, {}, {})
	var boosted := PeschtaCompanion.create(200.0, {}, {"suffer_for_me": true})
	var a := PeschtaCompanion.damage_companion(plain, 100.0)
	var b := PeschtaCompanion.damage_companion(boosted, 100.0)
	expect(is_equal_approx(float(b["applied"]), float(a["applied"]) * 1.2),
		"damage_companion applies +20% when suffer_for_me is taken")
	expect(is_equal_approx(PeschtaCompanion.damage_taken_multiplier(boosted), 1.2),
		"damage multiplier is exposed for callers")
	# 额外测试吸收路径：玩家承担不变，伙伴多掉 20%。
	var p1 := PeschtaCompanion.create(200.0, {}, {})
	var p2 := PeschtaCompanion.create(200.0, {}, {"suffer_for_me": true})
	var r1 := PeschtaCompanion.absorb_player_damage(p1, 40, 1.0)
	var r2 := PeschtaCompanion.absorb_player_damage(p2, 40, 1.0)
	expect(int(r1["to_player"]) == int(r2["to_player"]), "the player keeps paying the same share")
	expect(is_equal_approx(float(r2["to_companion"]), float(r1["to_companion"]) * 1.2),
		"companion damage taken rises by 20% on the absorb path")


## 节点文案必须与 create() 的 max_hp 公式一致。
func _test_node_desc_matches_formula() -> void:
	for pair in [[1, "0.15"], [2, "0.30"], [3, "0.45"]]:
		var tier := int(pair[0])
		var node := HeroSpec.node_data("vow_guard_0%d" % tier)
		var desc := str(node.get("desc", ""))
		expect(desc.contains("+%s×玩家生命" % str(pair[1])), "vow_guard tier %d states the real player-HP ratio" % tier)
		var nameless := HeroSpec.node_data("nameless_vessel_0%d" % tier)
		var ndesc := str(nameless.get("desc", ""))
		expect(ndesc.contains("玩家生命"), "nameless_vessel tier %d states the player-HP ratio" % tier)
	for seed_hp in [100.0, 260.0]:
		var base := PeschtaCompanion.create(seed_hp, {}, {})
		var tier3 := PeschtaCompanion.create(seed_hp, {"vow_guard": 3}, {})
		var ratio := float(tier3["max_hp"]) / float(base["max_hp"])
		expect(ratio < 1.26, "three vow_guard tiers stay near the documented +25% companion HP")
		expect(ratio > 1.24, "three vow_guard tiers do not fall short of the documented +25%")


## 红果幻象：2 秒内把诱饵点附近的普通敌人牵过去。
func _test_red_fruit_lure() -> void:
	await _spawn_game()
	game.set("peschta_companion", PeschtaCompanion.create(100.0, {}, {}))
	var near := {"hp": 30.0, "pos": (game.get("pos") as Vector2) + Vector2(70, 0),
		"uid": 101, "boss": false, "elite": false, "slow": 0.0, "slow_time": 0.0}
	var far := {"hp": 30.0, "pos": (game.get("pos") as Vector2) + Vector2(900, 0),
		"uid": 102, "boss": false, "elite": false, "slow": 0.0, "slow_time": 0.0}
	game.set("enemies", [near, far])
	(game.get("skills") as Dictionary)["red_fruit_lure"] = true
	game.call("_peschta_apply_lure")
	expect(float(game.get("peschta_red_fruit_time")) > 0.0, "red fruit illusion is armed on lure")
	expect(float(near.get("taunt_time", 0.0)) == 0.0, "taunt is applied by the per-frame pull, not on cast")
	game.call("_peschta_update_red_fruit", 0.2)
	expect(float(near.get("taunt_time", 0.0)) > 0.0, "enemy inside the illusion gets pulled")
	expect((near.get("taunt_pos", Vector2.ZERO) as Vector2).is_equal_approx(game.get("peschta_red_fruit_pos")),
		"the pull target is the fruit position")
	expect(float(far.get("taunt_time", 0.0)) == 0.0, "enemies far away are not pulled")
	game.call("_peschta_update_red_fruit", 2.0)
	expect(is_equal_approx(float(game.get("peschta_red_fruit_time")), 0.0), "the illusion expires after 2 seconds")
	var boss := {"hp": 300.0, "pos": (game.get("pos") as Vector2) + Vector2(40, 0),
		"uid": 103, "boss": true, "elite": false, "slow": 0.0, "slow_time": 0.0}
	game.set("enemies", [boss])
	game.call("_peschta_apply_lure")
	game.call("_peschta_update_red_fruit", 0.2)
	expect(float(boss.get("taunt_time", 0.0)) == 0.0, "bosses ignore the red fruit illusion")


## 百怨归林：雪恨到 100 自动消耗 30 爆发，不需要玩家点按钮。
func _test_grudge_auto_burst() -> void:
	var c := PeschtaCompanion.create(100.0, {}, {"hundred_grudges": true})
	c["resource"] = 100.0
	game.set("peschta_companion", c)
	game.set("enemies", [])
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 70.0), "a full grudge bar auto-spends 30 without a button press")
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 70.0), "auto burst does not fire twice below the threshold")
	c["resource"] = 99.0
	game.call("peschta_skills", 0.016)
	expect(is_equal_approx(float(c["resource"]), 99.0), "below 100 the bar is kept for the player")
