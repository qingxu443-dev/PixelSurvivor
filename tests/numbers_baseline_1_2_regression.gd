extends SceneTree

## 1.2 收尾 —— 数值基线注册表回归（P0-02）。
##
## 这条测试只做一件事：让「文档里的数」和「代码里的数」不可能各说各话。
## 注册表说 36，代码里就得是 36；代码改了数却不改表，这里必然红。

const Numbers = preload("res://data/numbers_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("NUMBERS BASELINE FAILURE: " + label)


func _initialize() -> void:
	_test_shape()
	_test_live_values()
	_test_freeze_semantics()
	_test_no_unnamed_placeholder()
	if failures.is_empty():
		print("NUMBERS 1.2 BASELINE PASS (%d assertions, %d entries)" % [assertions, Numbers.ENTRIES.size()])
		quit(0)
	else:
		print("NUMBERS 1.2 BASELINE FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_shape() -> void:
	var problems := Numbers.validate()
	expect(problems.is_empty(), "registry validates: %s" % str(problems))
	expect(Numbers.FREEZE_TAG != "", "registry carries a freeze tag")
	expect(Numbers.ENTRIES.size() >= 30, "registry covers the main number groups, got %d" % Numbers.ENTRIES.size())
	for group in Numbers.REQUIRED_GROUPS:
		expect(Numbers.by_group(str(group)).size() > 0, "group %s is populated" % str(group))
	# ID 唯一且可查
	var ids := Numbers.ids()
	var seen: Dictionary = {}
	for id in ids:
		expect(not seen.has(str(id)), "id is unique: " + str(id))
		seen[str(id)] = true
		expect(not Numbers.by_id(str(id)).is_empty(), "id resolves: " + str(id))
	expect(Numbers.by_id("NOPE-99").is_empty(), "unknown id returns empty")


func _test_live_values() -> void:
	for entry in Numbers.ENTRIES:
		var row: Dictionary = entry
		var id := str(row["id"])
		if str(row.get("status", "")) == "documented":
			continue
		var live = Numbers.live_value(id)
		expect(live != null, "%s has a live hook" % id)
		if live == null:
			continue
		var delta := absf(float(live) - float(row["value"]))
		expect(delta <= 0.001, "%s registry %.4f matches code %.4f" % [id, float(row["value"]), float(live)])


func _test_freeze_semantics() -> void:
	# 基线已冻结，但平衡未实测：两个标记必须同时成立，不能只改一个
	expect(Numbers.BALANCE_VERIFIED == false, "baseline is frozen but balance is not verified")
	var ExtractionRules = preload("res://core/extraction_rules.gd")
	var BossProfiles = preload("res://systems/boss_profiles_1_2.gd")
	var ThreatBudget = preload("res://systems/threat_budget.gd")
	for module in [ExtractionRules, BossProfiles, ThreatBudget]:
		expect(not bool(module.PLACEHOLDER), "module %s no longer claims placeholder" % str(module))
		expect(str(module.FREEZE_TAG) == Numbers.FREEZE_TAG, "module %s shares the freeze tag" % str(module))


func _test_no_unnamed_placeholder() -> void:
	# 除「文档口径」类，任何 frozen_baseline 条目都必须有来源与影响面，防止出现无名数字
	for entry in Numbers.ENTRIES:
		var row: Dictionary = entry
		if str(row.get("status", "")) != "frozen_baseline":
			continue
		expect(str(row.get("source", "")).contains(".gd") or str(row.get("source", "")).contains("main.gd"),
			"%s names a code source" % str(row["id"]))
		expect(float(row.get("max", 0.0)) > float(row.get("min", 0.0)) or float(row.get("max", 0.0)) == float(row.get("min", 0.0)),
			"%s bounds are usable" % str(row["id"]))
