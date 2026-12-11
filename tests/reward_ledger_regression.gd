extends SceneTree

## 1.2 WP9 — 奖励幂等、藏品无上限、10 秒护盾兜底与承伤顺序守卫。
## 已确认规则由用户裁决，本测试确保 1.2 新系统不背离它们。

const Ledger = preload("res://systems/reward_ledger.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("REWARD LEDGER FAILURE: " + label)


func _initialize() -> void:
	_test_validation()
	_test_dedupe()
	_test_relic_pool()
	_test_damage_order()
	_test_legacy_coexistence()
	if failures.is_empty():
		print("REWARD LEDGER REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("REWARD LEDGER REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_validation() -> void:
	var l := Ledger.create("run-wp9")
	expect(Ledger.validate(l).is_empty(), "ledger validates: " + str(Ledger.validate(l)))
	expect(Ledger.RELIC_CAP == -1, "relic holdings are explicitly uncapped")
	expect(Ledger.SHIELD_FALLBACK_SECONDS == 10.0, "fallback shield is exactly 10 seconds")
	expect(Ledger.DAMAGE_ORDER == ["shield", "temp_health", "health"], "confirmed damage order is shield > temp > health")
	expect(int(l["permanent_power"]) == 0, "no permanent power growth is introduced")
	var broken := Ledger.create("run-bad")
	broken["permanent_power"] = 5
	expect(not Ledger.validate(broken).is_empty(), "permanent power growth is rejected")
	var bad_shield := Ledger.create("run-bad2")
	(bad_shield["shields"] as Array).append({"type": "shield", "duration": 3.0})
	expect(not Ledger.validate(bad_shield).is_empty(), "wrong shield duration is rejected")


func _test_dedupe() -> void:
	var l := Ledger.create("run-idem")
	var first := Ledger.grant_relic(l, "overclock", "chest:0")
	expect(bool(first["granted"]), "first relic grant succeeds")
	expect((l["relics"] as Array).size() == 1, "one relic is held")
	var again := Ledger.grant_relic(l, "overclock", "chest:0")
	expect(not bool(again["granted"]) and bool(again["duplicate"]), "same reward id does not grant twice")
	expect((l["relics"] as Array).size() == 1, "no duplicate relic is added")
	expect((l["rewards"] as Dictionary).size() == 1, "ledger holds one composite entry")
	var other := Ledger.grant_relic(l, "prism", "chest:1")
	expect(bool(other["granted"]), "a different reward id grants normally")
	expect((l["rewards"] as Dictionary).size() == 2, "distinct reward ids coexist")
	expect(RewardSnapshot.is_claimed(l["rewards"], "run-idem", "chest:0"), "composite key is queryable")
	expect(not RewardSnapshot.is_claimed(l["rewards"], "run-idem", "chest:9"), "unclaimed key is absent")
	var l2 := Ledger.create("run-other")
	expect(Ledger.grant_relic(l2, "overclock", "chest:0")["granted"], "a different run_id is a separate ledger")
	expect(not RewardSnapshot.is_claimed(l2["rewards"], "run-idem", "chest:0"), "run_id is part of the dedupe key")
	expect(RewardSnapshot.is_claimed(l2["rewards"], "run-other", "chest:0"), "the second ledger keeps its own key")
	expect(Ledger.claim_reward(l, "extraction:success"), "generic reward claim succeeds")
	expect(not Ledger.claim_reward(l, "extraction:success"), "generic reward claim is idempotent")
	expect(Ledger.validate(l).is_empty(), "ledger still validates after claims")


func _test_relic_pool() -> void:
	var l := Ledger.create("run-pool")
	var pool: Array = ["pact", "shell", "phoenix", "overclock"]
	expect(Ledger.relic_candidates(l, pool).size() == 4, "full pool is offered initially")
	for i in range(30):
		Ledger.grant_relic(l, "stacked_%d" % i, "chest:stack:%d" % i)
	expect((l["relics"] as Array).size() == 30, "holdings grow past the 1.1 relic table without a cap")
	expect(Ledger.validate(l).is_empty(), "large holdings are valid")
	var exhausted := Ledger.create("run-exhaust")
	for relic in pool:
		Ledger.grant_relic(exhausted, str(relic), "chest:" + str(relic))
	expect(Ledger.relic_candidates(exhausted, pool).is_empty(), "no candidates remain when all relics are held")
	var offer := Ledger.offer_relic_choice(exhausted, pool)
	expect(str(offer["kind"]) == "shield", "empty pool falls back to a shield")
	expect(is_equal_approx(float((offer["shield"] as Dictionary)["duration"]), 10.0), "fallback shield lasts 10 seconds")
	expect((exhausted["shields"] as Array).size() == 1, "one fallback shield is recorded")
	expect(Ledger.validate(exhausted).is_empty(), "fallback keeps the ledger valid")


func _test_damage_order() -> void:
	var preview := Ledger.damage_preview({"shield": 10.0, "temp_health": 2, "health": 5}, 3.0)
	expect(preview["order"] == Ledger.DAMAGE_ORDER, "preview reports the confirmed order")
	expect(bool(preview["shield_consumed"]), "shield absorbs first")
	expect(is_equal_approx(float((preview["absorbed"] as Dictionary)["temp_health"]), 0.0), "temp health untouched while shield is up")
	expect(is_equal_approx(float((preview["absorbed"] as Dictionary)["health"]), 0.0), "health untouched while shield is up")
	var no_shield := Ledger.damage_preview({"shield": 0.0, "temp_health": 2, "health": 5}, 1.0)
	expect(is_equal_approx(float((no_shield["absorbed"] as Dictionary)["temp_health"]), 1.0), "temp health absorbs before health")
	expect(is_equal_approx(float((no_shield["absorbed"] as Dictionary)["health"]), 0.0), "health is protected by temp health")
	var lethal := Ledger.damage_preview({"shield": 0.0, "temp_health": 1, "health": 5}, 3.0)
	expect(is_equal_approx(float((lethal["absorbed"] as Dictionary)["temp_health"]), 1.0), "one temp heart is consumed")
	expect(is_equal_approx(float((lethal["absorbed"] as Dictionary)["health"]), 2.0), "remainder hits health")
	expect(int(preview["permanent_power_delta"]) == 0, "damage never creates permanent power")


func _test_legacy_coexistence() -> void:
	var l := Ledger.create("run-legacy")
	Ledger.grant_relic(l, "pact", "chest:0")
	var merged := Ledger.merge_legacy(l, {"hero_unlock:semmelweis": {"claimed": true}, "badge_breakout": {"claimed": true}})
	expect(merged == 2, "legacy single-key entries are imported")
	expect((l["legacy_rewards"] as Dictionary).size() == 2, "legacy ledger is separate")
	expect(not (l["rewards"] as Dictionary).has("hero_unlock:semmelweis"), "composite ledger is not polluted by legacy keys")
	expect((l["rewards"] as Dictionary).size() == 1, "composite entry survives the merge")
	expect(Ledger.merge_legacy(l, {"hero_unlock:semmelweis": {"claimed": true}}) == 0, "legacy merge is idempotent")
	expect(Ledger.validate(l).is_empty(), "mixed ledger validates")
