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
	_test_deep_trigger_fields()

	if failures.is_empty():
		print("RELICS 1.2 REGRESSION PASS (%d checks)" % (5))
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

## 8 件「深层触发点」藏品的字段完整性：确保 main.gd 接入时读取的键都存在。
func _test_deep_trigger_fields() -> void:
	var defs := Relics1_2.DEFINITIONS
	# decoy_beacon：主动部署诱饵，需要 taunt_radius / base_duration / per_run_limit。
	expect(float(defs["decoy_beacon"].get("taunt_radius", 0.0)) > 0.0, "decoy_beacon has taunt_radius")
	expect(float(defs["decoy_beacon"].get("base_duration", 0.0)) > 0.0, "decoy_beacon has base_duration")
	expect(int(defs["decoy_beacon"].get("per_run_limit", 0)) == 2, "decoy_beacon limited to 2 per run")
	# elite_tracker：HUD 方向提示，需要 base_seconds / internal_cooldown。
	expect(float(defs["elite_tracker"].get("base_seconds", 0.0)) > 0.0, "elite_tracker has base_seconds")
	expect(float(defs["elite_tracker"].get("internal_cooldown", 0.0)) > 0.0, "elite_tracker has internal_cooldown")
	# overload_fuse：一次性抵消，unique 规则 + per_run_limit=1。
	expect(str(defs["overload_fuse"].get("stack_rule", "")) == "unique", "overload_fuse is unique")
	expect(int(defs["overload_fuse"].get("per_run_limit", 0)) == 1, "overload_fuse limited to 1 per run")
	# signal_cracker：缩短守点时间，需要 first / max_shorten。
	expect(float(defs["signal_cracker"].get("first", 0.0)) > 0.0, "signal_cracker has first reduction")
	expect(float(defs["signal_cracker"].get("max_shorten", 0.0)) > 0.0, "signal_cracker has max_shorten cap")
	# breach_tool：缩短信标启动时间。
	expect(float(defs["breach_tool"].get("first", 0.0)) > 0.0, "breach_tool has first shorten")
	expect(float(defs["breach_tool"].get("max_shorten", 0.0)) > 0.0, "breach_tool has max_shorten cap")
	# anti_recon：降低敌人发现距离。
	expect(float(defs["anti_recon"].get("first", 0.0)) > 0.0, "anti_recon has first reduce")
	expect(float(defs["anti_recon"].get("max_reduce", 0.0)) > 0.0, "anti_recon has max_reduce cap")
	# backup_beacon / battle_recorder：一次性/被动，unique 或 passive。
	expect(str(defs["backup_beacon"].get("stack_rule", "")) == "unique", "backup_beacon is unique")
	expect(str(defs["battle_recorder"].get("stack_rule", "")) == "unique", "battle_recorder is unique")
