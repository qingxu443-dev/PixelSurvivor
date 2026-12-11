extends SceneTree

## 1.2 WP7 — 威胁预算回归（预案 §29.2 / §91.3）。
## 口径：预算是"还能不能再放人"的账本，不改任何既有数值；
## 未挂预算的调度器必须与 1.1 行为一致（由 encounter_director_regression 既有断言保证）。

const ThreatBudget = preload("res://systems/threat_budget.gd")
const Director = preload("res://systems/encounter_director.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("THREAT BUDGET FAILURE: " + label)


func _initialize() -> void:
	_schema_and_fields()
	_phase_caps_and_pressure()
	_spend_and_release()
	_role_caps_and_elite_cap()
	_respite_and_idle()
	_director_integration()
	_determinism()

	if failures.is_empty():
		print("THREAT BUDGET REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("THREAT BUDGET REGRESSION FAILED (%d/%d)" % [failures.size(), assertions])
		for failure in failures:
			print("  - " + failure)
		quit(1)


func _schema_and_fields() -> void:
	var budget := ThreatBudget.create("extraction:city", "normal")
	expect((ThreatBudget.validate(budget) as Array).is_empty(), "fresh budget validates: " + str(ThreatBudget.validate(budget)))
	for key in ["threat_budget", "spawn_window", "max_alive_count", "role_caps", "elite_budget", "hazard_budget", "reinforcement_budget", "cooldown_between_waves", "difficulty_profile"]:
		expect((budget["fields"] as Dictionary).has(key), "field from 91.3 present: " + key)
	expect(str(budget["encounter_id"]) == "extraction:city", "encounter_id is carried")
	var broken := ThreatBudget.create("")
	expect(not (ThreatBudget.validate(broken) as Array).is_empty(), "empty encounter_id is rejected")
	var overridden := ThreatBudget.create("x", "normal", {"max_alive_count": 4})
	expect(int(overridden["fields"]["max_alive_count"]) == 4, "overrides reach the field table")


func _phase_caps_and_pressure() -> void:
	var budget := ThreatBudget.create("extraction:industrial", "normal")
	var explore := ThreatBudget.cap(budget, "explore")
	var hold := ThreatBudget.cap(budget, "hold")
	var countdown := ThreatBudget.cap(budget, "countdown")
	expect(explore < hold, "hold budget exceeds explore")
	expect(hold < countdown, "countdown budget exceeds hold")
	expect(ThreatBudget.cap(budget, "resolved") == 0.0, "resolved phase has no budget")
	var before := ThreatBudget.cap(budget, "hold")
	ThreatBudget.add_pressure(budget, "mission")
	var after := ThreatBudget.cap(budget, "hold")
	expect(after > before, "mission pressure raises the cap")
	# 同一来源受自身 cap 约束，不能无限叠加。
	for _i in range(20):
		ThreatBudget.add_pressure(budget, "mission")
	var capped := ThreatBudget.cap(budget, "hold")
	expect(capped - before <= float(ThreatBudget.PRESSURE_SOURCES["mission"]["cap"]) + 0.001, "single source is capped")
	# 硬上限不可越过。
	var extreme := ThreatBudget.create("x", "extreme")
	for source in ThreatBudget.PRESSURE_SOURCES.keys():
		for _j in range(20):
			ThreatBudget.add_pressure(extreme, str(source))
	expect(ThreatBudget.cap(extreme, "countdown") <= float(extreme["fields"]["threat_budget"]), "cap never exceeds threat_budget")
	expect(ThreatBudget.available(budget, "resolved") == 0.0, "no budget in resolved phase")


func _spend_and_release() -> void:
	var budget := ThreatBudget.create("x", "normal")
	var start := ThreatBudget.available(budget, "explore")
	expect(start > 0.0, "explore starts with budget")
	expect(ThreatBudget.can_spawn(budget, "explore", "chase", false), "first chase spawn is affordable")
	ThreatBudget.commit(budget, "chase", false)
	expect(ThreatBudget.available(budget, "explore") < start, "spending reduces available budget")
	var spent := float(budget["spent"])
	ThreatBudget.release(budget, "chase", false)
	expect(float(budget["spent"]) < spent, "release frees budget")
	# 预算被抽干后不能再放人：这是 §29.2「预算耗尽优先停止新增威胁」。
	var tight := ThreatBudget.create("x", "normal", {"threat_budget": 2.0})
	while ThreatBudget.can_spawn(tight, "explore", "hold", false):
		ThreatBudget.commit(tight, "hold", false)
	expect(not ThreatBudget.can_spawn(tight, "explore", "hold", false), "exhausted budget blocks further spawns")
	expect(ThreatBudget.available(tight, "explore") < 2.0, "exhausted budget has almost nothing left")


func _role_caps_and_elite_cap() -> void:
	var budget := ThreatBudget.create("x", "normal")
	ThreatBudget.tick(budget, 0.0, 0, {})
	expect(ThreatBudget.can_spawn(budget, "hold", "chase", false), "chase allowed under cap")
	var cap_chase := int((budget["fields"]["role_caps"] as Dictionary)["chase"])
	ThreatBudget.tick(budget, 0.0, cap_chase, {"chase": cap_chase})
	expect(not ThreatBudget.can_spawn(budget, "hold", "chase", false), "role_caps blocks overfull chase")
	expect(ThreatBudget.can_spawn(budget, "hold", "signal", false), "other roles still allowed")
	# 精英上限。
	ThreatBudget.tick(budget, 0.0, 1, {"elite": 1, "chase": 1})
	expect(not ThreatBudget.can_spawn(budget, "hold", "chase", true), "elite_alive_cap blocks a second elite")
	# 同屏硬上限。
	var small := ThreatBudget.create("x", "normal", {"max_alive_count": 3})
	ThreatBudget.tick(small, 0.0, 3, {"chase": 3})
	expect(not ThreatBudget.can_spawn(small, "countdown", "signal", false), "max_alive_count blocks spawns")
	# 精英比普通贵：同一份预算，精英占的额度更大。
	expect(ThreatBudget.cost("chase", true) > ThreatBudget.cost("chase", false), "elite costs more budget than a grunt")


func _respite_and_idle() -> void:
	var budget := ThreatBudget.create("x", "normal")
	ThreatBudget.commit(budget, "hold", false)
	var spent := float(budget["spent"])
	ThreatBudget.tick(budget, 1.0, 0, {})
	expect(float(budget["spent"]) < spent, "tick regenerates budget")
	var before_respite := float(budget["spent"])
	ThreatBudget.grant_respite(budget)
	ThreatBudget.tick(budget, 1.0, 0, {})
	var plain := spent - before_respite
	var with_respite := before_respite - float(budget["spent"])
	expect(with_respite > plain, "respite regenerates faster than the base rate")
	ThreatBudget.tick(budget, 10.0, 0, {})
	expect(float(budget["respite_left"]) == 0.0, "respite expires")
	expect(float(budget["spent"]) >= 0.0, "budget never goes negative")
	# 长时间空场不会把 spent 归零成无穷大负值，也不会出现负数。
	ThreatBudget.tick(budget, 1000.0, 0, {})
	expect(float(budget["spent"]) == 0.0, "long idle floors budget at zero")


func _director_integration() -> void:
	var plain := Director.create("run-a", 4242)
	var budgets := Director.create("run-a", 4242)
	Director.attach_budget(budgets, ThreatBudget.create("extraction:test", "normal", {"threat_budget": 3.0}))
	expect((Director.validate(budgets) as Array).is_empty(), "director validates with a budget attached")
	var plain_wave := Director.spawn_wave(plain, "hold", [], [], 12, 12)
	var budget_wave := Director.spawn_wave(budgets, "hold", [], [], 12, 12)
	expect(budget_wave.size() <= plain_wave.size(), "budget never spawns more than the unbudgeted director")
	expect(budget_wave.size() < plain_wave.size(), "a 3.0 budget trims the hold wave")
	var exhausted := (budgets["budget"] as Dictionary)
	expect(float(exhausted["spent"]) <= 3.0 + 0.001, "director spends within the budget")
	# 预算耗尽后继续请求也不增员，并把"预算耗尽"记进事件。
	var again := Director.spawn_wave(budgets, "hold", [], [], 12, 12)
	expect(again.is_empty(), "exhausted budget spawns nothing on the next request")
	expect((budgets["events"] as Array).has("budget_exhausted"), "exhaustion is recorded as an event")
	expect((exhausted["events"] as Array).has("spend:chase") or not (exhausted["events"] as Array).is_empty(), "budget records what it spent")
	# 未挂预算的调度器行为不变：事件里不能出现预算事件。
	expect(not (plain["events"] as Array).has("budget_exhausted"), "plain director never reports budget events")
	expect((plain["budget"] as Dictionary).is_empty(), "plain director has no budget attached")


func _determinism() -> void:
	var a := Director.create("run-b", 9091)
	var b := Director.create("run-b", 9091)
	for each in [a, b]:
		Director.attach_budget(each, ThreatBudget.create("extraction:det", "hard"))
	var wave_a: Array = Director.spawn_wave(a, "beacon", [], [], 10, 10)
	var wave_b: Array = Director.spawn_wave(b, "beacon", [], [], 10, 10)
	expect(wave_a.size() == wave_b.size(), "same seed same budget -> same wave size")
	var same := true
	for index in range(wave_a.size()):
		if str(wave_a[index]["variant"]) != str(wave_b[index]["variant"]):
			same = false
	expect(same, "same seed same budget -> same enemy variants")
	expect(is_equal_approx(float((a["budget"] as Dictionary)["spent"]), float((b["budget"] as Dictionary)["spent"])), "same seed same budget -> same spend")
