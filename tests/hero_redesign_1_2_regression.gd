extends SceneTree

## 1.2 角色重设计 R1–R6 回归。
## 覆盖：承伤原子结算（形态/上限/守恒/雪恨）、形态轮转与共鸣周期、
## 四刃独立时钟、刃痕上限与换目标清零、猎印 4 次建立、月痕来源、
## 升级候选 3 专属 + 2 通用、拉普兰德取消 10 级上限。

const LapplandBlades = preload("res://systems/lappland_blades.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO REDESIGN FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_absorb_units()
	_test_absorb_form_gate()
	_test_absorb_cap_and_resource()
	_test_cycle_and_resonance_period()
	await _test_blade_clock()
	_test_blade_streak_rules()
	_test_mark_rules()
	_test_moon_trace_rules()
	_test_upgrade_offer_shape()
	_test_lappland_level_cap()

	if failures.is_empty():
		print("HERO REDESIGN REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO REDESIGN REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


## R1：整数血量 + 承伤额度，1 点伤害要两下才真正转移 1 点。
func _test_absorb_units() -> void:
	var c := PeschtaCompanion.create(6.0, {}, {})
	var hp_before := float(c["hp"])
	var first := PeschtaCompanion.absorb_player_damage(c, 1, 1.0)
	expect(int(first["to_player"]) == 1, "a 1-point hit is not split on the first swing")
	expect(float(first["to_companion"]) == 0.0, "the first swing does not damage the companion")
	expect(is_equal_approx(float(c["hp"]), hp_before), "companion HP stays intact on the first swing")
	var second := PeschtaCompanion.absorb_player_damage(c, 1, 1.0)
	expect(int(second["to_player"]) == 0, "the second swing is fully absorbed")
	expect(float(second["to_companion"]) > 0.0, "the second swing actually costs companion HP")
	expect(float(c["hp"]) < hp_before, "companion HP drops after the transfer")


## R1：只有守誓形态可以承伤。
func _test_absorb_form_gate() -> void:
	for form in [PeschtaCompanion.FORM_LURE, PeschtaCompanion.FORM_HUNT]:
		var c := PeschtaCompanion.create(6.0, {}, {})
		c["form"] = form
		var hp_before := float(c["hp"])
		var result := PeschtaCompanion.absorb_player_damage(c, 3, 1.0)
		expect(int(result["to_player"]) == 3, "%s form takes no transfer" % form)
		expect(float(result["to_companion"]) == 0.0, "%s form leaves companion untouched" % form)
		expect(is_equal_approx(float(c["hp"]), hp_before), "%s form keeps companion HP" % form)


## R1：单次上限 15%，雪恨按实际承接量而不是移走量。
func _test_absorb_cap_and_resource() -> void:
	var c := PeschtaCompanion.create(6.0, {}, {})
	var cap := float(c["max_hp"]) * PeschtaCompanion.TRANSFER_CAP_RATIO
	var hit := PeschtaCompanion.absorb_player_damage(c, 12, 1.0)
	expect(float(hit["to_companion"]) <= cap + 0.001, "a huge hit is capped at 15% of companion max HP")
	var resource := float(c["resource"])
	expect(is_equal_approx(resource, float(hit["to_companion"]) * float(PeschtaCompanion.RESOURCE_PER_100_DAMAGE) / 100.0),
		"snow hatred uses the damage actually taken by the companion")
	# 有减伤时，玩家承担与伙伴承伤之和不应凭空蒸发（差额留在承伤额度里）。
	var c2 := PeschtaCompanion.create(6.0, {}, {})
	c2["evolutions"] = {"unbroken_vow": true}
	PeschtaCompanion.absorb_player_damage(c2, 2, 1.0)
	PeschtaCompanion.absorb_player_damage(c2, 2, 1.0)
	var companion_loss := float(c2["max_hp"]) - float(c2["hp"])
	var credit := float(c2["guard_credit"])
	expect(companion_loss > 0.0, "the companion still takes damage under reduction")
	expect(companion_loss + credit <= 4.05, "reduction is banked in the credit instead of vanishing")


## R2：6 秒轮转，完整一圈才算一次循环。
func _test_cycle_and_resonance_period() -> void:
	expect(is_equal_approx(PeschtaCompanion.CYCLE_SECONDS, 6.0), "the form rotation period is 6 seconds")
	var c := PeschtaCompanion.create(6.0, {}, {})
	var forms: Array = []
	forms.append(str(c["form"]))
	for i in 3:
		PeschtaCompanion.auto_cycle(c)
		forms.append(str(c["form"]))
	expect(forms[0] == PeschtaCompanion.FORM_GUARD, "the rotation starts in the guard form")
	expect(forms[1] == PeschtaCompanion.FORM_LURE, "guard rotates into lure")
	expect(forms[2] == PeschtaCompanion.FORM_HUNT, "lure rotates into hunt")
	expect(forms[3] == PeschtaCompanion.FORM_GUARD, "hunt rotates back into guard")
	expect(int(c["completed_cycles"]) == 1, "one full lap counts exactly one completed cycle")


## R3：每刃各自计时，一刃出手不重置其他刃。
func _test_blade_clock() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	_boot()
	var state: Dictionary = game.get("lappland_state")
	for blade in state["blades"]:
		blade["timer"] = 0.0 if int(blade["blade_id"]) == 0 else 1.20
	game.set("shots", [])
	game.call("_lappland_blade_clock", 0.05)
	var shots: Array = game.get("shots")
	expect(shots.size() == 1, "only the ready blade fires")
	expect(int(shots[0].get("blade_id", -1)) == 0, "the fired shot belongs to the ready blade")
	var timers: Array = state["blades"].map(func(b): return float(b["timer"]))
	expect(is_equal_approx(timers[0], LapplandBlades.attack_interval(state)), "the fired blade resets its own timer")
	expect(is_equal_approx(float(timers[1]), 1.15), "other blades keep counting down undisturbed")
	# 玩家完全不攻击，刃也会继续出手。
	game.set("shots", [])
	for blade in state["blades"]:
		blade["timer"] = 0.0
	game.call("lappland_skills", 0.05)
	expect((game.get("shots") as Array).size() == 4, "all four blades fire on their own clock")


## R4：刃痕 8 层上限、换目标清零、击杀继承 50%。
func _test_blade_streak_rules() -> void:
	var state := LapplandBlades.create({}, {})
	var unit := 0
	for i in 12:
		unit = int(LapplandBlades.on_hit(state, 0, "77", false)["streak"])
	expect(unit == 8, "streak stops at 8 without deep fracture")
	var switched := LapplandBlades.on_hit(state, 0, "88", false)
	expect(int(switched["streak"]) == 1, "switching target clears the streak")
	var inherited := LapplandBlades.create({}, {})
	for i in 6:
		LapplandBlades.on_hit(inherited, 0, "55", false)
	LapplandBlades.on_kill(inherited, 0, false, false)
	var after_kill := LapplandBlades.on_hit(inherited, 0, "66", false)
	expect(int(after_kill["streak"]) == 4, "a kill hands 50% of the streak to the next target")
	var deep := LapplandBlades.create({}, {"deep_fracture": true})
	expect(LapplandBlades.hit_streak_cap(deep) == 10, "deep fracture raises the cap to 10")


## R4：猎印由 4 次有效命中建立，持续 4 秒。
func _test_mark_rules() -> void:
	var state := LapplandBlades.create({}, {})
	for i in 3:
		LapplandBlades.on_hit(state, 0, "42", false)
	expect(not LapplandBlades.is_marked(state, "42"), "three hits are not enough for a hunt mark")
	LapplandBlades.on_hit(state, 0, "42", false)
	expect(LapplandBlades.is_marked(state, "42"), "the fourth hit establishes the hunt mark")
	expect(is_equal_approx(LapplandBlades.mark_duration(state, "42"), 4.0), "the mark lasts 4 seconds")
	expect(is_equal_approx(LapplandBlades.mark_bonus(state), 0.10), "the mark grants +10% damage")


## R4：月痕来源 + 爆发期间暂停获取。
func _test_moon_trace_rules() -> void:
	var state := LapplandBlades.create({}, {})
	LapplandBlades.on_hit(state, 0, "1", false)
	expect(is_equal_approx(float(state["moon_trace"]), 1.0), "a hit grants 1 moon trace")
	LapplandBlades.on_kill(state, 0, true, false)
	expect(is_equal_approx(float(state["moon_trace"]), 4.0), "a marked kill grants +3")
	LapplandBlades.on_kill(state, 1, false, true)
	expect(is_equal_approx(float(state["moon_trace"]), 9.0), "an elite kill grants +5")
	var burst := LapplandBlades.create({}, {})
	burst["moon_trace"] = 100.0
	LapplandBlades.start_burst(burst)
	var before := float(burst["moon_trace"])
	LapplandBlades.on_hit(burst, 1, "2", false)
	expect(is_equal_approx(float(burst["moon_trace"]), before), "moon trace is frozen during the burst")


## R5：3 专属 + 2 通用。
func _test_upgrade_offer_shape() -> void:
	game.set("xp", 99999.0)
	game.call("level_up")
	var cards: Array = game.get("cards")
	var exclusive := 0
	var common := 0
	for card in cards:
		var tag := str(card.get("tag", ""))
		if tag == "通用强化":
			common += 1
		elif tag != "资源补给":
			exclusive += 1
	expect(cards.size() == 5, "the upgrade screen always shows five cards")
	expect(exclusive == 3, "three exclusive candidates are offered")
	expect(common == 2, "two common candidates are offered")


## R6：拉普兰德没有 10 级上限，其他角色仍保留。
func _test_lappland_level_cap() -> void:
	game.set("hero", "lappland")
	expect(int(game.call("_branch_level_cap")) == 999, "lappland branches have no level cap")
	game.set("hero", "mage")
	expect(int(game.call("_branch_level_cap")) == 10, "legacy heroes keep their level cap")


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
	var p: Vector2 = game.get("pos")
	enemies.append({"uid": 501, "kind": "grunt", "hp": 100.0, "max_life": 100.0, "pos": p + Vector2(120, 0),
		"size": 12.0, "elite": false, "boss": false, "slow_time": 0.0, "slow": 0.0,
		"burn_time": 0.0, "combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0, "stun": 0.0,
		"shield_time": 0.0, "shield_hp": 0.0, "blade_cd": 0.0, "rift_cd": 0.0})
