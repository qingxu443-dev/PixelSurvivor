extends SceneTree

## 1.2 新角色数值平衡回归。
## 用仓库真实公式（power / bp / 攻速）复算九名角色的理论 DPS，
## 确保佩施塔与拉普兰德既不弱于既有七人下沿，也不超模；
## 并锁定关键系数，防止后续调参悄悄漂移。

const Balance = preload("res://systems/hero_balance_model.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO BALANCE 1.2 FAILURE: " + label)


func _print_table() -> void:
	# 打印理论 DPS 对照表，方便人工复核"新角色不偏弱"。
	var table := Balance.table()
	var ids: Array = table.keys()
	ids.sort()
	var band := Balance.existing_band("single_dps")
	print("  --- 1.2 balance table (level 1, no relics) ---")
	print("  existing band: single %.2f ~ %.2f (median %.2f)" % [float(band["min"]), float(band["max"]), float(band["median"])])
	for hero_id in ids:
		var row: Dictionary = table[hero_id]
		print("  %-12s single %6.2f  spread %6.2f  interval %.2fs  targets %d" % [
			str(hero_id), float(row["single_dps"]), float(row["spread_dps"]),
			float(row["interval"]), int(row["targets"])])


func _initialize() -> void:
	_test_formulas()
	_test_existing_band()
	_test_new_heroes_in_band()
	_test_scaling()
	if failures.is_empty():
		print("HERO BALANCE 1.2 REGRESSION PASS (%d assertions)" % assertions)
		_print_table()
		quit(0)
	else:
		print("HERO BALANCE 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_formulas() -> void:
	# 公式必须与 main.gd 保持一致：power 与 bp 的系数不能各自漂移。
	expect(is_equal_approx(Balance.power(0), 12.0), "level 0 power is the repository base")
	expect(is_equal_approx(Balance.power(5), 18.0), "five damage levels give +50%")
	expect(is_equal_approx(Balance.power(9), 18.0), "damage levels are capped at five")
	expect(is_equal_approx(Balance.bp(1, 0), 12.0), "level 1 branch equals raw power")
	expect(is_equal_approx(Balance.bp(2, 0), 13.44), "level 2 branch adds 12%")
	expect(is_equal_approx(Balance.bp(5, 0), 20.16), "level 5 branch adds the awakening step (12 x 1.68)")
	expect(not Balance.PLACEHOLDER, "balance numbers are frozen into the 1.2 baseline")
	expect(Balance.FREEZE_TAG != "", "balance model carries a freeze tag")


func _test_existing_band() -> void:
	var band := Balance.existing_band("single_dps")
	expect(int(band["count"]) == 7, "the band is computed from seven existing heroes")
	expect(float(band["min"]) < float(band["median"]), "the band has a spread")
	expect(float(band["median"]) < float(band["max"]), "the band has an upper end")
	# 与仓库公式对账：法师 1 级 12 伤害 / 0.65 秒 = 18.46。
	var mage := Balance.evaluate("mage")
	expect(is_equal_approx(float(mage["single_dps"]), 12.0 / 0.65), "mage dps matches the repository formula")
	var knight := Balance.evaluate("knight")
	expect(is_equal_approx(float(knight["single_dps"]), 12.0 * 2.2 / 0.82), "knight dps matches the repository formula")


func _test_new_heroes_in_band() -> void:
	expect(Balance.validate().is_empty(), "new heroes sit inside the existing band: " + str(Balance.validate()))
	var band := Balance.existing_band("single_dps")
	var spread_band := Balance.existing_band("spread_dps")
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var result := Balance.evaluate(hero_id)
		expect(not result.is_empty(), "%s has a balance model" % str(hero_id))
		expect(float(result["single_dps"]) >= float(band["min"]), "%s is not weaker than the weakest existing hero" % str(hero_id))
		expect(float(result["single_dps"]) <= float(band["max"]) * 1.35, "%s is not over-tuned" % str(hero_id))
		expect(float(result["spread_dps"]) >= float(spread_band["min"]), "%s clears groups at least as well as the weakest" % str(hero_id))
		expect(float(result["spread_dps"]) <= float(spread_band["max"]) * 1.35, "%s group damage is not over-tuned" % str(hero_id))
		expect(float(result["single_dps"]) >= float(band["median"]) * 0.75,
			"%s is not below three quarters of the existing median" % str(hero_id))


func _test_scaling() -> void:
	# 分支等级提升必须同步放大输出，觉醒节点（每 5 级）不能出现断档。
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var low := Balance.evaluate(hero_id, 1)
		var mid := Balance.evaluate(hero_id, 5)
		var high := Balance.evaluate(hero_id, 10)
		expect(float(mid["single_dps"]) > float(low["single_dps"]), "%s scales with branch level" % str(hero_id))
		expect(float(high["single_dps"]) > float(mid["single_dps"]), "%s keeps scaling past the awakening" % str(hero_id))
	# 通用伤害强化同样对两名新角色生效。
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var plain := Balance.evaluate(hero_id, 1, 0)
		var buffed := Balance.evaluate(hero_id, 1, 5)
		expect(float(buffed["single_dps"]) > float(plain["single_dps"]), "%s inherits the shared damage upgrade" % str(hero_id))
	# 拉普兰德的群刃解放必须是一次性爆发，不能常驻。
	var lappland := Balance.evaluate(HeroSpec.LAPPLAND_ID)
	expect(float(lappland["burst_dps"]) > float(lappland["single_dps"]), "the blade burst out-damages the normal rotation")
	expect(int(lappland["targets"]) == 4, "Lappland spreads across four blades")
	# 佩施塔的伙伴是独立输出来源，基础攻击单独看也不能太弱。
	var peschta := Balance.evaluate(HeroSpec.PESCHTA_ID)
	expect(float(peschta["base_dps"]) >= float(Balance.existing_band("single_dps")["min"]), "Peschta's blade alone clears the existing minimum")
	expect(float(peschta["companion_dps"]) > 0.0, "the companion contributes its own damage")
	expect(float(peschta["marked_dps"]) > float(peschta["base_dps"]), "marked targets take extra damage")
	# 关键平衡系数被锁定，防止后续调参悄悄漂移。
	var balance := HeroSpec.BALANCE
	expect(is_equal_approx(float(balance["peschta"]["attack_interval"]), 0.80), "Peschta attack interval is locked at 0.80s")
	expect(is_equal_approx(float(balance["peschta"]["attack_coefficient"]), 1.00), "Peschta blade coefficient is locked at 100%")
	expect(is_equal_approx(float(balance["lappland"]["blade_coefficient"]), 0.50), "Lappland blade coefficient is locked at 0.50")
	expect(is_equal_approx(float(balance["lappland"]["attack_interval"]), 1.35), "Lappland rotation interval is locked at 1.35s")
