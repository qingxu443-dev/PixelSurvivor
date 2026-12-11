extends SceneTree

## 1.2 塞梅尔维斯重做（规格 §9 / §10-P0）数据层回归。
##
## 只验证可被 headless 证明的部分：唯一规则模块的数值表、六分支 Lv1-10
## 单调性、HP / Blood / H 三资源分离、共鸣公式与作用对象、恢复计划的
## 优先级与上限、术阵与终结爆发参数、文案不再把 Blood 写成治疗。
## 实战体感、Boss 击杀时间、领域覆盖率与真机表现不在本套范围内。

const SemRules = preload("res://systems/semmelweis_rules.gd")
const Data = preload("res://data.gd")
const SkillText = preload("res://data/skill_text.gd")

var failures: Array[String] = []
var checks := 0

func _expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("SEM REWORK FAILURE: " + label)

func _near(a: float, b: float, label: String, tol: float = 0.001) -> void:
	_expect(absf(a - b) <= tol, "%s (got %.4f, want %.4f)" % [label, a, b])

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_validation()
	_test_multiplier_table()
	_test_resource_separation()
	_test_low_hp_rule()
	_test_resonance()
	_test_blood_gains()
	_test_domain_window()
	_test_runes()
	_test_finale()
	_test_recovery_plan()
	_test_text_contract()
	_test_evolution_compare()
	_report()
	quit(0 if failures.is_empty() else 1)

func _test_validation() -> void:
	var problems := SemRules.validate()
	_expect(problems.is_empty(), "rules module self-validates: " + str(problems))

func _test_multiplier_table() -> void:
	var table: Array = SemRules.mult_table()
	_expect(table.size() == 10, "multiplier table covers Lv1-10")
	var expected := [1.00, 1.12, 1.24, 1.36, 1.68, 1.80, 1.92, 2.04, 2.16, 2.48]
	for index in range(10):
		_near(float(table[index]), float(expected[index]), "B(Lv%d)" % (index + 1))
	_near(SemRules.branch_mult(0, 1.0), 1.0, "Lv0 stays at base power")
	_near(SemRules.branch_mult(5, 2.0), 3.36, "branch multiplier scales the branch power")

func _test_resource_separation() -> void:
	# Blood 上限与开域成本是规则常量，治疗批注里不得出现产血路径。
	_near(SemRules.BLOOD_MAX, 100.0, "blood caps at 100")
	_expect(SemRules.can_open_domain(2.0, 100.0), "HP>=2 and 100 blood opens the domain")
	_expect(not SemRules.can_open_domain(1.0, 100.0), "HP=1 never opens the domain")
	_expect(not SemRules.can_open_domain(6.0, 99.0), "blood below 100 never opens the domain")
	_near(SemRules.DOMAIN_COST_HP, 1.0, "domain costs exactly 1 HP")

func _test_low_hp_rule() -> void:
	_expect(SemRules.is_low_hp(3.0, 6.0), "HP 3/6 is low HP")
	_expect(not SemRules.is_low_hp(4.0, 6.0), "HP 4/6 is not low HP")
	_expect(SemRules.is_low_hp(5.0, 12.0), "HP 5/12 is low HP after max HP growth")
	_near(SemRules.low_hp_multiplier(1, 3.0, 6.0, false), 1.02, "sacrifice Lv1 low HP bonus")
	_near(SemRules.low_hp_multiplier(2, 3.0, 6.0, false), 1.10, "sacrifice Lv2 low HP bonus")
	_near(SemRules.low_hp_multiplier(6, 3.0, 6.0, false), 1.22, "sacrifice Lv6 low HP bonus")
	_near(SemRules.low_hp_multiplier(10, 3.0, 6.0, false), 1.30, "sacrifice Lv10 low HP bonus")
	_near(SemRules.low_hp_multiplier(10, 3.0, 6.0, true), 1.50, "danger bloom caps at +50%")
	_near(SemRules.low_hp_multiplier(10, 6.0, 6.0, false), 1.0, "full HP gets no bonus")

func _test_resonance() -> void:
	_near(SemRules.resonance(0, 1.0, 6.0), 0.0, "resonance locked before spreading")
	_near(SemRules.resonance(1, 3.0, 6.0), 0.09, "Lv1 H=0.5 -> 0.18*0.5")
	_near(SemRules.resonance(1, 1.0, 6.0), 0.10, "Lv1 cap holds at 10%")
	_near(SemRules.resonance(4, 3.0, 6.0), 0.12, "Lv4 coefficient is 24%")
	_near(SemRules.resonance(4, 1.0, 6.0), 0.20, "Lv4 cap holds at 20%")
	_near(SemRules.resonance(8, 3.0, 6.0), 0.15, "Lv8 coefficient is 30%")
	_near(SemRules.resonance(9, 3.0, 6.0), 0.18, "Lv9 coefficient is 36%")
	_near(SemRules.resonance(10, 1.0, 6.0), 0.30, "Lv10 cap rises to 30%")
	_expect(SemRules.resonance_applies_to("bolt", 1), "resonance always feeds bolts")
	_expect(not SemRules.resonance_applies_to("rune", 7), "runes wait until Lv8")
	_expect(SemRules.resonance_applies_to("rune", 8), "runes inherit from Lv8")
	_expect(SemRules.resonance_applies_to("pool", 8), "pools inherit from Lv8")
	_expect(not SemRules.resonance_applies_to("pulse", 10), "domain pulse never inherits resonance")
	_expect(not SemRules.resonance_applies_to("finale", 10), "finale never inherits resonance")
	_near(SemRules.resonance_multiplier("bolt", 10, 1.0, 6.0), 1.30, "one full resonance multiplier")

func _test_blood_gains() -> void:
	_near(SemRules.hit_blood(0, false), 3.0, "base hit blood 3")
	_near(SemRules.hit_blood(1, false), 4.0, "circulation Lv1 hit blood 4")
	_near(SemRules.hit_blood(1, true), 6.0, "fast cycle adds 2 on hit")
	_near(SemRules.hit_cooldown(0, false), 0.60, "base hit cooldown 0.60")
	_near(SemRules.hit_cooldown(6, false), 0.52, "Lv6 cooldown 0.52")
	_near(SemRules.hit_cooldown(9, false), 0.46, "Lv9 cooldown 0.46")
	_near(SemRules.hit_cooldown(10, true), 0.50, "fast cycle pins cooldown at 0.50")
	_near(SemRules.kill_blood("normal", 0, false), 3.0, "normal kill 3")
	_near(SemRules.kill_blood("normal", 4, false), 4.0, "normal kill 4 at Lv4")
	_near(SemRules.kill_blood("normal", 8, false), 5.0, "normal kill 5 at Lv8")
	_near(SemRules.kill_blood("elite", 1, false), 10.0, "elite base 10")
	_near(SemRules.kill_blood("elite", 7, false), 14.0, "elite 14 at Lv7")
	_near(SemRules.kill_blood("elite", 7, true), 22.0, "precise bleed adds 8 before multiplier")
	_near(SemRules.kill_blood("boss", 5, false), 23.0, "boss 23 at Lv5")
	_near(SemRules.blood_gain("normal", 8, false, false), 5.0 * 1.40, "kill blood passes through the circulation multiplier")
	_near(SemRules.blood_multiplier(10), 1.50, "circulation Lv10 = +50% blood")
	_near(SemRules.residual_blood(0), 20.0, "domain close refunds at least 20")
	_near(SemRules.residual_blood(10), 24.0, "residual scales with kills")
	_near(SemRules.residual_blood(100), 32.0, "residual caps at 32")

func _test_domain_window() -> void:
	_near(SemRules.domain_duration(1), 8.5, "base duration 8.5s")
	_near(SemRules.domain_duration(5), 9.5, "Lv5 adds 1s")
	_near(SemRules.domain_duration(8), 10.5, "Lv8 adds another 1s")
	_near(SemRules.domain_duration(10), 11.5, "Lv10 reaches the 11.5s cap")
	_near(SemRules.pulse_interval(8), 1.0, "pulse interval 1.0")
	_near(SemRules.pulse_interval(9), 0.9, "Lv9 pulse interval 0.9")
	_near(SemRules.domain_radius(1, false, false), 145.0, "base radius 145")
	_near(SemRules.domain_radius(7, false, false), 145.0 * 1.24, "2/4/7 give +24% radius")
	_near(SemRules.domain_radius(7, true, false), 145.0 * 1.49, "broad rite adds 25%")
	_near(SemRules.domain_radius(7, false, true), 145.0 * 1.14, "high pulse trades 10% radius")
	_near(SemRules.pulse_damage(5, 1.0, false, false, 0, 6.0, 6.0, false), 0.44 * 1.68, "pulse damage uses B(n)")
	_near(SemRules.pulse_damage(5, 1.0, true, false, 0, 6.0, 6.0, false), 0.44 * 1.68 * 0.90, "broad rite reduces pulse damage")
	_near(SemRules.pulse_damage(10, 1.0, false, false, 10, 3.0, 6.0, false), 0.44 * 2.48 * 1.30, "pulse inherits low HP bonus")

func _test_runes() -> void:
	_near(SemRules.rune_radius(1, true), 38.0, "rune base radius 38")
	_near(SemRules.rune_radius(6, true), 38.0 * 1.20, "2/6 give +20% rune radius")
	_near(SemRules.rune_radius(6, false), 38.0 * 1.20 * 0.85, "outside domain shrinks runes")
	_near(SemRules.rune_interval(1, true), 1.2, "rune interval 1.2")
	_near(SemRules.rune_interval(4, true), 1.1, "Lv4 rune interval 1.1")
	_near(SemRules.rune_interval(7, true), 1.0, "Lv7 rune interval 1.0")
	_near(SemRules.rune_interval(7, false), 1.6, "outside domain runes are 1.6x slower")
	_near(SemRules.rune_damage(3, 1.0, true), 0.35 * 1.24, "rune damage uses B(n)")
	_near(SemRules.rune_damage(3, 1.0, false), 0.35 * 1.24 * 0.55, "outside rune damage 55%")
	_expect(SemRules.rune_cap(10, true) == 36, "in-domain cap 36 at Lv10")
	_expect(SemRules.rune_cap(9, true) == 30, "in-domain cap 30 at Lv9")
	_expect(SemRules.rune_cap(10, false) == 8, "outside cap fixed at 8")
	_near(SemRules.splash_radius(4, 3.0, 6.0), 30.0, "splash radius 30 before Lv5")
	_near(SemRules.splash_radius(5, 3.0, 6.0), 33.0, "Lv5 splash +10% at H>=30%")
	_near(SemRules.splash_radius(5, 5.0, 6.0), 30.0, "Lv5 splash needs H>=30%")
	_near(SemRules.splash_damage(100.0), 35.0, "splash is 35% of bolt damage")

func _test_finale() -> void:
	_near(SemRules.finale_radius(1), 150.0, "finale base radius 150")
	_near(SemRules.finale_radius(8), 172.5, "2/4/8 give +15% finale radius")
	_near(SemRules.finale_damage(5, 1.0, 0, 0, 6.0, 6.0, false), 2.15 * 1.68, "finale damage uses B(n)")
	_near(SemRules.finale_kill_bonus(6, 30), 0.0, "no kill bonus before Lv7")
	_near(SemRules.finale_kill_bonus(7, 10), 0.10, "Lv7 10 kills = +10%")
	_near(SemRules.finale_kill_bonus(9, 20), 0.20, "Lv9 20 kills = +20%")
	_near(SemRules.finale_kill_bonus(10, 30), 0.35, "Lv10 30 kills = +35%")
	_near(SemRules.finale_target_multiplier(5, true, false, 100.0, 100.0, false), 1.15, "Lv5 elite bonus")
	_near(SemRules.finale_target_multiplier(1, false, false, 40.0, 100.0, true), 1.35, "execution feast on low HP normal enemy")
	_near(SemRules.finale_target_multiplier(1, false, true, 40.0, 100.0, true), 1.10, "execution feast boss bonus stays 1.10")
	_near(SemRules.aftershock_radius(200.0), 140.0, "aftershock radius 70%")
	_near(SemRules.aftershock_damage(100.0), 45.0, "aftershock damage 45%")

func _test_recovery_plan() -> void:
	var base := SemRules.recovery_plan(1, 12, 0, false, false, false, false, false)
	_expect(int(base["heal"]) == 1, "12 kills heal 1 at Lv1")
	var short := SemRules.recovery_plan(1, 11, 0, false, false, false, false, false)
	_expect(int(short["heal"]) == 0 and int(short["blood_refund"]) == 0, "short of kills heals nothing at Lv1")
	var lv4 := SemRules.recovery_plan(4, 10, 0, false, false, false, false, false)
	_expect(int(lv4["heal"]) == 1 and int(lv4["need"]) == 10, "Lv4 needs 10 kills")
	var lv8 := SemRules.recovery_plan(8, 8, 0, false, false, false, false, false)
	_expect(int(lv8["heal"]) == 1 and int(lv8["need"]) == 8, "Lv8 needs 8 kills")
	var clean := SemRules.recovery_plan(5, 7, 0, true, false, false, false, false)
	_expect(int(clean["heal"]) == 1 and int(clean["need"]) == 7, "clean domain at Lv5 needs 7 kills")
	var pact := SemRules.recovery_plan(1, 0, 5, false, false, false, true, false)
	_expect(int(pact["heal"]) == 1, "blood pact guarantees one heal at 5 blast hits")
	var both := SemRules.recovery_plan(10, 20, 5, false, true, false, true, false)
	_expect(int(both["heal"]) == 2, "first Lv10 domain stacks to the 2 HP cap")
	var capped := SemRules.recovery_plan(10, 30, 5, false, true, true, true, false)
	_expect(int(capped["heal"]) == 1, "the Lv10 extra recovery fires once per run")
	var refund := SemRules.recovery_plan(7, 0, 0, false, false, false, false, false)
	_expect(int(refund["heal"]) == 0 and int(refund["blood_refund"]) == 1, "Lv7 refunds 1 blood when nothing healed")
	var bloom := SemRules.recovery_plan(10, 30, 5, true, true, false, true, true)
	_expect(int(bloom["heal"]) == 0 and int(bloom["blood_refund"]) == 0, "danger bloom cancels all recovery and refunds")

func _test_text_contract() -> void:
	var entry: Dictionary = Data.CHARACTERS["semmelweis"]
	var exclusive: Dictionary = entry["exclusive"]
	_expect(not str(exclusive["circulation"][1]).contains("回血"), "circulation text never says healing")
	_expect(str(exclusive["circulation"][1]).contains("Blood"), "circulation text names Blood")
	_expect(not str(exclusive["sacrifice"][1]).contains("回血需求"), "sacrifice text drops the heal wording")
	_expect(not str(entry["evolutions"]["circulation"]["evo_fast_cycle"][1]).contains("0.8"), "fast cycle text matches the 0.50s rule")
	_expect(str(entry["evolutions"]["circulation"]["evo_fast_cycle"][1]).contains("0.50"), "fast cycle text states 0.50s")
	_expect(str(exclusive["spreading"][1]).contains("共鸣"), "spreading text names the resonance system")
	_expect(str(exclusive["sacrifice"][1]).contains("50%"), "sacrifice text states the HP<=50% rule")
	for branch in ["coagulation", "red_domain", "circulation", "sacrifice", "spreading", "finale"]:
		for level in range(1, 10):
			var line := SkillText.delta(branch, level)
			_expect(line != "" and line != "已满级", "%s Lv%d has a real delta line" % [branch, level])
			_expect(not line.contains("回血"), "%s Lv%d text avoids heal wording" % [branch, level])
		_expect(SkillText.delta(branch, 10) == "已满级", "%s caps cleanly at Lv10" % branch)
		var summary := SkillText.summary(branch, 5)
		_expect(summary != "", "%s has a Lv5 summary" % branch)
	# 规则模块自身也必须是"单一来源"：同一等级重复调用结果一致。
	_expect(SemRules.level_effect("spreading", 8) == SemRules.level_effect("spreading", 8), "rule text is deterministic")

func _test_evolution_compare() -> void:
	for branch in SemRules.BRANCHES:
		var table: Dictionary = SemRules.EVOLUTIONS[branch]
		_expect(table.size() == 2, "%s has two evolution options" % branch)
		var compare := SemRules.evolution_compare(branch)
		for evo_id in table:
			var points := SemRules.evolution_points(branch, evo_id)
			_expect(points.size() >= 1 and points.size() <= 2, "%s/%s lists 1-2 points" % [branch, evo_id])
			_expect(compare.contains(str(table[evo_id]["name"])), "%s compare names %s" % [branch, evo_id])
	_expect(SemRules.evolution_points("spreading", "nope").is_empty(), "unknown evolution has no points")

func _report() -> void:
	var status := "PASS" if failures.is_empty() else "FAIL"
	print("SEM_REWORK %s: %d checks, %d failures" % [status, checks, failures.size()])
	for failure in failures:
		print("  - " + failure)
