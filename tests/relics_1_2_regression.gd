extends SceneTree

## 1.2 藏品扩展回归：18 件新增藏品的定义完整性、模式过滤与池规则。

const Relics1_2 = preload("res://systems/relics_1_2.gd")
const Data = preload("res://data.gd")

var failures: Array[String] = []

func expect(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)
		push_error("RELICS 1.2 FAILURE: " + label)

func _initialize() -> void:
	_test_definition_integrity()
	_test_category_split()
	_test_mode_filtering()
	_test_unique_exhaustion()

	if failures.is_empty():
		print("RELICS 1.2 REGRESSION PASS (%d checks)" % (4))
		quit(0)
	else:
		push_error("RELICS 1.2 REGRESSION FAILED: %d checks" % failures.size())
		quit(1)

func _test_definition_integrity() -> void:
	var problems := Relics1_2.validate_definitions()
	expect(problems.is_empty(), "all 18 relic definitions are structurally valid")
	expect(Relics1_2.DEFINITIONS.size() == 18, "exactly 18 relics are defined")
	expect(Data.RELICS.size() == 31, "31 relics total (13 base + 18 1.2)")

func _test_category_split() -> void:
	var counts := Relics1_2.category_counts()
	expect(int(counts["all"]) == 12, "12 non-extraction-exclusive (8 universal + 4 dual-mode)")
	expect(int(counts["extraction"]) == 6, "6 extraction-exclusive relics")

func _test_mode_filtering() -> void:
	# 撤离专属只在撤离模式出现；通用/双模式在所有模式出现。
	expect(not Relics1_2.allowed_in_mode("backup_battery", "survival", ""), "backup battery is NOT allowed in survival (extraction-only)")
	expect(Relics1_2.allowed_in_mode("backup_battery", "extraction", ""), "backup battery allowed in extraction")
	expect(Relics1_2.allowed_in_mode("overclock_chip", "survival", ""), "universal relic allowed in survival")
	expect(Relics1_2.allowed_in_mode("emergency_armor", "challenge", "breakout"), "dual-mode relic allowed in challenge")
	# 撤离专属不进经典挑战。
	expect(not Relics1_2.allowed_in_mode("signal_cracker", "challenge", "breakout"), "signal cracker excluded from classic challenge")

func _test_unique_exhaustion() -> void:
	expect(Relics1_2.can_repeat("emergency_stim", true, 0.0) == false, "unique relic cannot repeat once held")
	expect(Relics1_2.can_repeat("emergency_stim", false, 0.0) == true, "unique relic can be acquired when not held")
	expect(Relics1_2.can_repeat("backup_battery", true, 0.12), "additive relic below cap can repeat")
	expect(Relics1_2.can_repeat("backup_battery", true, 0.20) == false, "additive relic at cap cannot repeat")
