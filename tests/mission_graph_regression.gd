extends SceneTree

## 1.2 WP5 — 任务图、交互状态机与软锁保护回归（MIS-001~004）。

const MissionGraph = preload("res://systems/mission_graph.gd")
const RunContext = preload("res://core/run_context.gd")
const RunConfig = preload("res://core/run_config.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("MISSION FAILURE: " + label)


func _sample() -> Dictionary:
	return MissionGraph.create([
		{"id": "scan", "label": "扫描终端", "kind": MissionGraph.KIND_MAIN,
			"requires": [], "interaction_id": "terminal", "reward_id": "mission:scan"},
		{"id": "power", "label": "恢复供电", "kind": MissionGraph.KIND_OPTIONAL,
			"requires": ["scan"], "interaction_id": "generator", "reward_id": "mission:power"},
		{"id": "backup", "label": "备用信标", "kind": MissionGraph.KIND_FALLBACK,
			"requires": [], "interaction_id": "beacon", "reward_id": "mission:backup"},
	])


func _initialize() -> void:
	var graph := _sample()
	expect(MissionGraph.validate(graph).is_empty(), "sample mission graph validates: " + str(MissionGraph.validate(graph)))
	expect(str(graph["active_id"]) == "scan", "main objective becomes active first")
	expect(str(graph["fallback_id"]) == "backup", "fallback objective is registered")
	expect(MissionGraph.available(graph) == ["scan"], "only the unlocked objective is actionable")
	expect(not MissionGraph.main_done(graph), "main objective starts incomplete")

	var cfg := RunConfig.create("survival", "industrial", "normal", "", "mage", 555)
	var ctx := RunContext.create(cfg)
	# MIS-001: 依赖未满足的节点不能提前推进。
	expect(not MissionGraph.interact(graph, "power", ctx), "dependent objective cannot be completed early")
	# 备用目标未启用时不可用。
	expect(not MissionGraph.interact(graph, "backup", ctx), "fallback is locked until soft-lock is detected")
	expect(MissionGraph.interact(graph, "scan", ctx), "main objective interaction succeeds")
	expect(MissionGraph.main_done(graph), "main objective completed")
	# MIS-002: 重复交互不重复领奖。
	expect(not MissionGraph.interact(graph, "scan", ctx), "repeat interaction is rejected")
	expect(int(MissionGraph.node_for(graph, "scan")["repeat_count"]) == 1, "completion counted once")
	expect(int(graph["interaction_count"]) == 1, "interaction counter is not duplicated")
	var key := RewardSnapshot.dedupe_key(str(cfg["run_id"]), "mission:scan")
	expect((ctx["claimed_reward_keys"] as Array).has(key), "composite reward key written to RunContext")
	expect((ctx["claimed_reward_keys"] as Array).size() == 1, "exactly one reward claimed")
	expect(MissionGraph.available(graph) == ["power"], "dependent objective unlocks after prerequisite")

	expect(MissionGraph.interact(graph, "power", ctx), "dependent objective interaction succeeds")
	expect(MissionGraph.summary(graph)["done"] == 2, "summary counts completed objectives")

	# MIS-003: 主任务失败且无可用节点时启用备用目标。
	var blocked := _sample()
	expect(MissionGraph.fail(blocked, "scan"), "main objective can fail")
	expect(MissionGraph.fail(blocked, "power"), "dependent objective can fail")
	expect(MissionGraph.available(blocked).is_empty(), "no actionable objective remains")
	expect(not MissionGraph.detect_soft_lock(blocked).is_empty(), "soft-lock is detected")
	expect(MissionGraph.activate_fallback(blocked), "fallback activates")
	expect(bool(blocked["fallback_used"]), "fallback flag is set")
	expect(MissionGraph.available(blocked) == ["backup"], "fallback becomes actionable")
	expect(MissionGraph.interact(blocked, "backup", ctx), "fallback objective can be completed")
	expect(not MissionGraph.detect_soft_lock(blocked).is_empty() or MissionGraph.main_done(blocked) == false, "main objective still incomplete after fallback")

	# MIS-004: 图结构校验要挡住坏数据。
	var no_main := MissionGraph.create([
		{"id": "x", "kind": MissionGraph.KIND_OPTIONAL, "requires": []},
	])
	expect(not MissionGraph.validate(no_main).is_empty(), "graph without a main objective is rejected")
	var cyclic := MissionGraph.create([
		{"id": "a", "kind": MissionGraph.KIND_MAIN, "requires": ["b"]},
		{"id": "b", "kind": MissionGraph.KIND_OPTIONAL, "requires": ["a"]},
		{"id": "f", "kind": MissionGraph.KIND_FALLBACK, "requires": []},
	])
	expect(not MissionGraph.validate(cyclic).is_empty(), "dependency cycle is rejected")
	var bad_dep := MissionGraph.create([
		{"id": "a", "kind": MissionGraph.KIND_MAIN, "requires": ["ghost"]},
		{"id": "f", "kind": MissionGraph.KIND_FALLBACK, "requires": []},
	])
	expect(not MissionGraph.validate(bad_dep).is_empty(), "unknown dependency is rejected")
	var dup_reward := MissionGraph.create([
		{"id": "a", "kind": MissionGraph.KIND_MAIN, "reward_id": "same"},
		{"id": "b", "kind": MissionGraph.KIND_OPTIONAL, "reward_id": "same"},
		{"id": "f", "kind": MissionGraph.KIND_FALLBACK, "reward_id": "other"},
	])
	expect(not MissionGraph.validate(dup_reward).is_empty(), "duplicate reward id is rejected")
	expect(MissionGraph.node_for(graph, "ghost").is_empty(), "unknown node returns empty")
	expect(not MissionGraph.interact(graph, "ghost", ctx), "unknown interaction is rejected")
	expect(MissionGraph.create([])["nodes"].is_empty(), "empty graph is safe")
	expect(not MissionGraph.validate(MissionGraph.create([])).is_empty(), "empty graph fails validation")

	if failures.is_empty():
		print("MISSION GRAPH REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("MISSION GRAPH REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
