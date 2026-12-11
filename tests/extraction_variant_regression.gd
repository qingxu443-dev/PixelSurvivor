extends SceneTree

## 1.2 撤离规则变体挑战回归：零物资 / 高危回收 / 信号静默。

const ModeRegistry = preload("res://core/mode_registry.gd")

var failures: Array[String] = []

func expect(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)
		push_error("EXTRACTION VARIANT FAILURE: " + label)

func _initialize() -> void:
	_test_registry()
	_test_rating_conditions()

	if failures.is_empty():
		print("EXTRACTION VARIANT REGRESSION PASS (2 checks)")
		quit(0)
	else:
		push_error("EXTRACTION VARIANT REGRESSION FAILED: %d checks" % failures.size())
		quit(1)

func _test_registry() -> void:
	for challenge_id in ["zero_supply", "high_risk_recovery", "signal_silence"]:
		expect(ModeRegistry.CHALLENGES.has(challenge_id), "%s is registered" % challenge_id)
		var entry: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		expect(bool(entry.get("extraction_variant", false)), "%s is marked as an extraction variant" % challenge_id)
		expect(str(entry.get("variant", "")) != "", "%s declares its variant rule" % challenge_id)
		expect(bool(entry.get("available", true)), "%s is available" % challenge_id)
	# 变体不限制角色、不固定地图。
	expect(str(ModeRegistry.CHALLENGES["zero_supply"].get("hero_id", "")) == "", "zero supply is free-hero")
	expect(not bool(ModeRegistry.CHALLENGES["zero_supply"].get("map_fixed", false)), "zero supply has selectable map")

func _test_rating_conditions() -> void:
	# 三个变体的评级配置必须完整（bronze/silver/gold 三层）。
	for challenge_id in ["zero_supply", "high_risk_recovery", "signal_silence"]:
		var tiers: Dictionary = ModeRegistry.rating_tiers(challenge_id)
		for tier in ["bronze", "silver", "gold"]:
			expect(tiers.has(tier), "%s has %s tier" % [challenge_id, tier])
	# 高危回收的银/金评级引用高价值物资与精英击杀指标。
	var gold: Array = ModeRegistry.rating_tiers("high_risk_recovery").get("gold", [])
	var metric_keys: Array = []
	for cond in gold:
		metric_keys.append(str(cond.get("m", "")))
	expect(metric_keys.has("high_value_carried"), "high risk gold references high value carried")
	expect(metric_keys.has("elite_kills"), "high risk gold references elite kills")
