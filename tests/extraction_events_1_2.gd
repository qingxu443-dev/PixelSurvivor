extends SceneTree

## batch 27：撤离随机事件池（预案 §20.4）回归。
##
## 钉住四件事：
##  1. 每局抽 2～3 个，且同 seed 同结果（复盘可复现）；
##  2. 每个事件一局最多一次，事件之间有冷却，不会同帧叠两个；
##  3. 事件表五条齐全，权重随地图/难度变化；
##  4. 临时电力故障在设施层是可抢修、可超时、互斥的真实状态。

const Catalog = preload("res://data/content_catalog.gd")
const ExtractionEvents = preload("res://systems/extraction_events_1_2.gd")
const FacilitySites = preload("res://systems/facility_sites_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("EXTRACTION EVENTS FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_catalog()
	_test_plan()
	_test_timeline()
	_test_weights()
	_test_fault()
	print("EXTRACTION EVENTS: assertions=%d failures=%d" % [assertions, failures.size()])
	if failures.is_empty():
		print("EXTRACTION EVENTS: ALL PASS")
		quit(0)
	else:
		for item in failures:
			print(" - " + item)
		quit(1)


func _test_catalog() -> void:
	expect(Catalog.EXTRACTION_EVENTS.size() == 5, "撤离事件池必须是 5 条")
	for id in ["supply_cache", "power_fault", "elite_patrol", "distress_signal", "extraction_delay"]:
		expect(Catalog.EXTRACTION_EVENTS.has(id), "缺少事件 " + id)
	for id in Catalog.EXTRACTION_EVENTS.keys():
		var entry: Dictionary = Catalog.EXTRACTION_EVENTS[id]
		for key in ["name", "kind", "warning", "duration", "cooldown", "effect", "reward", "failure", "weight"]:
			expect(entry.has(key), "%s 缺少字段 %s" % [str(id), key])
		expect(float(entry.get("duration", 0.0)) > 0.0, "%s 时长必须为正" % str(id))
		expect(float(entry.get("cooldown", 0.0)) >= ExtractionEvents.MIN_GAP, "%s 冷却不得低于全局最小间隔" % str(id))
		expect((entry.get("weight", {}) as Dictionary).size() >= 2, "%s 必须同时给两张地图权重" % str(id))
	# 1.1 生存事件池不被污染
	expect(Catalog.EVENTS.size() == 5, "1.1 EVENTS 仍必须是 5 条")


func _test_plan() -> void:
	for seed_value in range(1, 61):
		var picked := ExtractionEvents.plan(seed_value, "city", "normal")
		expect(picked.size() >= 2 and picked.size() <= 3, "每局必须抽 2～3 个事件")
		var unique := {}
		for id in picked:
			unique[str(id)] = true
			expect(Catalog.EXTRACTION_EVENTS.has(str(id)), "抽到了不存在的事件 " + str(id))
		expect(unique.size() == picked.size(), "同一局不得重复抽同一事件")
		# 同 seed 同结果
		var again := ExtractionEvents.plan(seed_value, "city", "normal")
		expect(again == picked, "同 seed 必须复现同一组事件")
	# 指定数量
	expect(ExtractionEvents.plan(7, "industrial", "normal", 2).size() == 2, "指定 2 个时必须正好 2 个")
	expect(ExtractionEvents.plan(7, "industrial", "normal", 3).size() == 3, "指定 3 个时必须正好 3 个")


func _test_timeline() -> void:
	var state := ExtractionEvents.create(424242, "industrial", "normal")
	expect(not state.is_empty(), "调度状态不能为空")
	var queue: Array = state["queue"]
	expect(queue.size() >= 2 and queue.size() <= 3, "时间轴队列 2～3 个")
	# 第一个事件不能在 FIRST_DELAY 之前开始
	var started := {}
	var elapsed := 0.0
	for i in range(1, 1200):
		var step := 0.5
		elapsed += step
		var out := ExtractionEvents.update(state, step)
		if out.has("start"):
			started[str(out["start"])] = elapsed
			expect(elapsed >= ExtractionEvents.FIRST_DELAY, "第一个事件不得早于 %.0f 秒" % ExtractionEvents.FIRST_DELAY)
			# 同一时刻只有一个活动事件
			var second := ExtractionEvents.update(state, 0.5)
			expect(not second.has("start"), "活动事件期间不得再开第二个")
			ExtractionEvents.finish(state, "success")
		if ExtractionEvents.is_done(state):
			break
	expect(started.size() == queue.size(), "时间轴必须把队列里的事件全部放出")
	# 冷却检查：两次开始的间隔 >= MIN_GAP
	var times: Array = started.values()
	times.sort()
	for i in range(1, times.size()):
		expect(float(times[i]) - float(times[i - 1]) >= ExtractionEvents.MIN_GAP, "事件间隔不得小于最小冷却")
	# 复盘日志条数与触发数一致
	expect(ExtractionEvents.summary(state).size() == queue.size(), "复盘日志必须记录每个事件")


func _test_weights() -> void:
	# 城区偏巡逻/救援，工业区偏电力/撤离压力：用 400 个 seed 抽样比较占比。
	var city_patrol := 0
	var industrial_power := 0
	var total := 400
	for seed_value in range(1, total + 1):
		if ExtractionEvents.plan(seed_value, "city", "normal").has("elite_patrol"):
			city_patrol += 1
		if ExtractionEvents.plan(seed_value, "industrial", "normal").has("power_fault"):
			industrial_power += 1
	expect(city_patrol > 0, "城区抽样必须能抽到精英巡逻队")
	expect(industrial_power > 0, "工业区抽样必须能抽到临时电力故障")
	expect(ExtractionEvents.weight_for("power_fault", "industrial") > ExtractionEvents.weight_for("power_fault", "city"), "电力故障应偏工业区")
	expect(ExtractionEvents.weight_for("elite_patrol", "city") > ExtractionEvents.weight_for("elite_patrol", "industrial"), "巡逻队应偏城区")
	expect(ExtractionEvents.weight_for("elite_patrol", "city", "hard") > ExtractionEvents.weight_for("elite_patrol", "city", "easy"), "高难度应提高压力事件权重")


func _test_fault() -> void:
	var sites: Array = FacilitySites.build({}, "industrial")
	var index := FacilitySites.find(sites, "power_node")
	expect(index >= 0, "工业区必须有电力节点")
	var site: Dictionary = sites[index]
	expect(FacilitySites.apply_fault(sites, index, 10.0), "电力节点应可被断电")
	expect(FacilitySites.faulted(sites, index), "断电标记必须生效")
	expect(not FacilitySites.apply_fault(sites, index, 10.0), "同一设施不得重复断电")
	# 抢修引导：4 秒完成，产出 fault_repair，不消耗设施次数
	var begin := FacilitySites.begin_channel(sites, index, site["pos"])
	expect(bool(begin.get("ok", false)), "断电设施必须可以抢修")
	expect(str(begin.get("reason", "")) == "fault_repair", "断电交互语义必须是抢修")
	var repaired := false
	for i in range(12):
		var out := FacilitySites.tick(sites, site["pos"], 0.5)
		for event in (out.get("events", []) as Array):
			if str((event as Dictionary).get("kind", "")) == "fault_repair":
				repaired = true
	expect(repaired, "4 秒抢修必须产出 fault_repair")
	expect(not FacilitySites.faulted(sites, index), "抢修后必须恢复")
	expect(not bool(site.get("used", false)), "抢修不得消耗设施使用次数")
	# 超时自动恢复：产出 fault_timeout
	var second := FacilitySites.find(sites, "alarm_tower")
	expect(FacilitySites.apply_fault(sites, second, 2.0), "警报塔应可被断电")
	var timed_out := false
	for i in range(10):
		var out2 := FacilitySites.tick(sites, (sites[second] as Dictionary)["pos"], 0.5)
		for event in (out2.get("events", []) as Array):
			if str((event as Dictionary).get("kind", "")) == "fault_timeout":
				timed_out = true
	expect(timed_out, "断电超时必须产出 fault_timeout")
	expect(not FacilitySites.faulted(sites, second), "超时后必须自动恢复")
