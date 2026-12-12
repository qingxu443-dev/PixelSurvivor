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
	_test_rarity_weights()
	_test_weighted_pick()

	if failures.is_empty():
		print("RELICS 1.2 REGRESSION PASS (%d checks)" % (7))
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

func _test_rarity_weights() -> void:
	expect(Relics1_2.validate_weights().is_empty(), "rarity/weight table is complete and shares sum to 100")
	var shares: Dictionary = Relics1_2.RARITY_SHARE
	expect(float(shares["common"]) == 60.0, "common share is 60%")
	expect(float(shares["rare"]) == 27.0, "rare share is 27%")
	expect(float(shares["epic"]) == 10.0, "epic share is 10%")
	expect(float(shares["legendary"]) == 3.0, "legendary share is 3%")
	expect(Relics1_2.rarity_of("battle_recorder") == "legendary", "battle_recorder is legendary")
	expect(Relics1_2.base_weight("magnet_collector") > Relics1_2.base_weight("emergency_armor"), "common outweighs epic")
	# 模式修正：撤离专属在撤离模式加权，通用件在挑战模式降权。
	expect(Relics1_2.mode_weight_modifier("backup_beacon", "extraction") > 1.0, "extraction-exclusive gains weight in extraction")
	expect(Relics1_2.mode_weight_modifier("magnet_collector", "challenge") < 1.0, "universal relic loses weight in challenge")
	expect(Relics1_2.mode_weight_modifier("magnet_collector", "extraction") == 1.0, "universal relic keeps base weight in extraction")
	expect(Relics1_2.mode_weight_modifier("blood_vial", "extraction") == 1.0, "legacy relic has neutral weight")

func _test_weighted_pick() -> void:
	var pool: Array = Relics1_2.DEFINITIONS.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260112
	var result := Relics1_2.weighted_pick(pool, "extraction", 3, rng)
	var picks: Array = result.get("picks", [])
	expect(picks.size() == 3, "weighted pick returns requested count")
	expect(not bool(result.get("fallback", true)), "normal pool does not fall back")
	var unique := {}
	for id in picks:
		unique[str(id)] = true
	expect(unique.size() == picks.size(), "weighted pick never repeats an id")
	# 稀有度分布：抽样 4000 次，common 应显著多于 legendary。
	var hits := {"common": 0, "rare": 0, "epic": 0, "legendary": 0}
	var probe := RandomNumberGenerator.new()
	probe.seed = 7
	for i in range(4000):
		var one := Relics1_2.weighted_pick(pool, "extraction", 1, probe)
		for id in one.get("picks", []):
			var r := Relics1_2.rarity_of(str(id))
			hits[r] = int(hits[r]) + 1
	expect(int(hits["common"]) > int(hits["legendary"]) * 4, "common relics appear far more often than legendary")
	expect(int(hits["legendary"]) > 0, "legendary relics still appear")
	# 全排除：权重池为空，返回 fallback 供调用方兜底。
	var excluded := Relics1_2.weighted_pick(pool, "extraction", 3, probe, pool)
	expect(bool(excluded.get("fallback", false)), "empty candidate pool reports fallback")
	expect((excluded.get("picks", []) as Array).is_empty(), "fallback returns no picks")