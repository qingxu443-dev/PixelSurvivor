extends SceneTree

## 1.2 WP6 — 撤离流程完整单局循环、异常路径与幂等结算回归。
## 所有时长来自 PLACEHOLDER 配置，本测试只验证状态机与结算逻辑，不冻结数值。

const RunContext = preload("res://core/run_context.gd")
const RunConfig = preload("res://core/run_config.gd")
const ExtractionRules = preload("res://core/extraction_rules.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")
const MissionGraph = preload("res://systems/mission_graph.gd")
const ExtractionFlow = preload("res://systems/extraction_flow.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("EXTRACTION FAILURE: " + label)


func _mission() -> Dictionary:
	return MissionGraph.create([
		{"id": "main", "label": "启动信标", "kind": MissionGraph.KIND_MAIN,
			"requires": [], "interaction_id": "terminal", "reward_id": "mission:main"},
		{"id": "backup", "label": "备用信标", "kind": MissionGraph.KIND_FALLBACK,
			"requires": [], "interaction_id": "beacon", "reward_id": "mission:backup"},
	])


func _flow(rules: Dictionary = {}) -> Dictionary:
	var cfg := RunConfig.create("extraction", "industrial", "normal", "", "mage", 20261211)
	var ctx := RunContext.create(cfg)
	return ExtractionFlow.create(ctx, ExtractionRules.with_overrides(rules), _mission())


func _initialize() -> void:
	_test_full_success_loop()
	_test_interrupt_and_pause()
	_test_timeout_and_failure()
	_test_hud_and_guards()
	if failures.is_empty():
		print("EXTRACTION FLOW REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("EXTRACTION FLOW REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_full_success_loop() -> void:
	var flow := _flow({"beacon_seconds": 2.0, "hold_seconds": 3.0, "countdown_seconds": 4.0})
	expect(ExtractionFlow.validate(flow).is_empty(), "flow validates: " + str(ExtractionFlow.validate(flow)))
	var ctx: Dictionary = flow["ctx"]
	expect(str(ctx["phase"]) == RunContext.PHASE_EXPLORE, "flow starts in explore")

	# 分层条件：主任务未完成 / 信号未就绪都不能启动信标。
	ExtractionFlow.set_signal_available(flow, true)
	expect(not ExtractionFlow.can_start_beacon(flow), "wrong phase blocks beacon")
	expect(RunContext.transition(ctx, RunContext.PHASE_OBJECTIVE), "enter objective phase")
	expect(not ExtractionFlow.can_start_beacon(flow), "unfinished main objective blocks beacon")
	expect(MissionGraph.interact(flow["mission"], "main", ctx), "main objective completed")
	expect(ExtractionFlow.can_start_beacon(flow), "completed objective opens extraction")
	expect(ExtractionFlow.start_beacon(flow), "beacon starts")
	expect(str(ctx["phase"]) == RunContext.PHASE_BEACON, "phase is beacon")
	expect(not ExtractionFlow.start_beacon(flow), "beacon cannot be started twice")

	ExtractionFlow.set_player_in_hold(flow, true)
	var events := ExtractionFlow.update(flow, 3.0)
	expect(events.has("beacon_complete"), "beacon completes after the configured window")
	expect(str(ctx["phase"]) == RunContext.PHASE_HOLD, "phase moved to hold")
	events = ExtractionFlow.update(flow, 4.0)
	expect(events.has("countdown_started"), "hold completion opens the global countdown")
	expect(str(ctx["phase"]) == RunContext.PHASE_COUNTDOWN, "phase is countdown")
	expect(float(ctx["countdown_remaining"]) > 0.0, "countdown has remaining time")

	var resolution := ExtractionFlow.resolve(flow, ExtractionFlow.REASON_SUCCESS)
	expect(bool(resolution["success"]), "successful extraction resolution")
	expect(bool(resolution["reward_claimed"]), "reward claimed once")
	expect(str(resolution["reason_id"]) == ExtractionFlow.REASON_SUCCESS, "reason id recorded")
	expect(str(ctx["phase"]) == RunContext.PHASE_RESOLVED, "context resolved")
	expect(bool(ctx["resolved"]), "resolved flag set")
	var snapshot: Dictionary = resolution["reward_snapshot"]
	expect(RewardSnapshot.validate(snapshot).is_empty(), "reward snapshot validates")
	expect((ctx["claimed_reward_keys"] as Array).has(str(snapshot["dedupe_key"])), "composite key stored in RunContext")
	expect(RunContext.validate(ctx).is_empty(), "resolved RunContext still validates")

	# 幂等：重复结算不重复发奖。
	var again := ExtractionFlow.resolve(flow, ExtractionFlow.REASON_TIMEOUT)
	expect(bool(again["success"]), "repeat resolution returns the first result")
	expect(not bool(again["reward_claimed"]), "repeat resolution does not claim a second reward")
	expect(str(ctx["reason_id"]) == ExtractionFlow.REASON_SUCCESS, "first outcome wins")


func _test_interrupt_and_pause() -> void:
	var flow := _flow({"beacon_seconds": 2.0, "hold_seconds": 2.0, "countdown_seconds": 2.0})
	var ctx: Dictionary = flow["ctx"]
	RunContext.transition(ctx, RunContext.PHASE_OBJECTIVE)
	ExtractionFlow.set_signal_available(flow, true)
	MissionGraph.interact(flow["mission"], "main", ctx)
	ExtractionFlow.start_beacon(flow)
	ExtractionFlow.set_player_in_hold(flow, false)
	var events := ExtractionFlow.update(flow, 5.0)
	expect(events.has("beacon_paused"), "leaving hold area pauses beacon progress")
	expect(float(ctx["beacon_progress"]) == 0.0, "no progress accrues outside the hold area")
	expect(str(ctx["phase"]) == RunContext.PHASE_BEACON, "paused flow stays in beacon")
	expect(ExtractionFlow.interrupt_beacon(flow), "beacon interruption succeeds")
	expect(str(ctx["phase"]) == RunContext.PHASE_OBJECTIVE, "interrupt falls back to objective")
	expect(int(ctx["interrupt_count"]) == 1, "interruption counted")
	expect(not ExtractionFlow.interrupt_beacon(flow), "interrupt outside beacon is rejected")
	expect(ExtractionFlow.start_beacon(flow), "beacon can be restarted after interruption")

	var hold_flow := _flow({"beacon_seconds": 1.0, "hold_seconds": 3.0, "countdown_seconds": 2.0})
	var hold_ctx: Dictionary = hold_flow["ctx"]
	RunContext.transition(hold_ctx, RunContext.PHASE_OBJECTIVE)
	ExtractionFlow.set_signal_available(hold_flow, true)
	MissionGraph.interact(hold_flow["mission"], "main", hold_ctx)
	ExtractionFlow.start_beacon(hold_flow)
	ExtractionFlow.set_player_in_hold(hold_flow, true)
	ExtractionFlow.update(hold_flow, 1.0)
	expect(str(hold_ctx["phase"]) == RunContext.PHASE_HOLD, "reached hold phase")
	ExtractionFlow.set_player_in_hold(hold_flow, false)
	var hold_events := ExtractionFlow.update(hold_flow, 1.0)
	expect(hold_events.has("hold_interrupted"), "leaving hold area emits an interruption event")
	expect(float(hold_ctx["hold_progress"]) == 0.0, "hold progress does not advance outside the area")


func _test_timeout_and_failure() -> void:
	var flow := _flow({"beacon_seconds": 1.0, "hold_seconds": 1.0, "countdown_seconds": 2.0})
	var ctx: Dictionary = flow["ctx"]
	RunContext.transition(ctx, RunContext.PHASE_OBJECTIVE)
	ExtractionFlow.set_signal_available(flow, true)
	MissionGraph.interact(flow["mission"], "main", ctx)
	ExtractionFlow.start_beacon(flow)
	ExtractionFlow.set_player_in_hold(flow, true)
	ExtractionFlow.update(flow, 1.0)
	ExtractionFlow.update(flow, 1.0)
	expect(str(ctx["phase"]) == RunContext.PHASE_COUNTDOWN, "reached countdown for timeout case")
	var events := ExtractionFlow.update(flow, 3.0)
	expect(events.has("countdown_expired"), "countdown expiration emits an event")
	var timeout := ExtractionFlow.resolve(flow, ExtractionFlow.REASON_TIMEOUT)
	expect(not bool(timeout["success"]), "timeout is a failure")
	expect(not bool(timeout["reward_claimed"]), "failed run grants no reward")
	expect(bool(ctx["resolved"]), "failed run is resolved")

	var death := _flow()
	var death_result := ExtractionFlow.resolve(death, ExtractionFlow.REASON_DEATH)
	expect(not bool(death_result["success"]), "death is a failure")
	expect(str(death_result["reason_id"]) == ExtractionFlow.REASON_DEATH, "death reason recorded")
	var death_ctx: Dictionary = death["ctx"]
	expect(str(death_ctx["phase"]) == RunContext.PHASE_RESOLVED, "death resolves directly from any phase")
	expect(not ExtractionFlow.can_start_beacon(death), "resolved flow cannot start a beacon")

	var abort := _flow()
	var abort_result := ExtractionFlow.resolve(abort, ExtractionFlow.REASON_ABORT)
	expect(not bool(abort_result["success"]), "abort is a failure")
	expect(ExtractionFlow.update(abort, 10.0).is_empty(), "resolved flow ignores further updates")


func _test_hud_and_guards() -> void:
	var flow := _flow({"beacon_seconds": 2.0, "hold_seconds": 2.0, "countdown_seconds": 4.0})
	var hud := ExtractionFlow.hud_state(flow)
	expect(str(hud["phase"]) == RunContext.PHASE_EXPLORE, "HUD reports explore phase")
	expect(str(hud["label"]) != "", "HUD always supplies a text label (not audio-only)")
	expect(str(hud["danger"]) == "none", "explore has no danger level")
	expect(float(hud["progress"]) >= 0.0 and float(hud["progress"]) <= 1.0, "progress is clamped")
	var ctx: Dictionary = flow["ctx"]
	RunContext.transition(ctx, RunContext.PHASE_OBJECTIVE)
	ExtractionFlow.set_signal_available(flow, true)
	MissionGraph.interact(flow["mission"], "main", ctx)
	ExtractionFlow.start_beacon(flow)
	ExtractionFlow.set_player_in_hold(flow, true)
	ExtractionFlow.update(flow, 1.0)
	hud = ExtractionFlow.hud_state(flow)
	expect(str(hud["phase"]) == RunContext.PHASE_BEACON, "HUD follows beacon phase")
	expect(is_equal_approx(float(hud["progress"]), 0.5), "beacon progress is reported as a ratio")
	expect(str(hud["danger"]) == "medium", "beacon phase carries a danger level")
	expect(bool(hud["player_in_hold"]), "HUD reports hold-area presence")

	# 提前撤离与主任务强制条件互斥，规则层会拒绝。
	var contradictory := ExtractionRules.with_overrides({"allow_early_extraction": true})
	contradictory["require_main_objective_for_extraction"] = true
	expect(not ExtractionRules.validate(contradictory).is_empty(), "contradictory extraction rules are rejected")
	var early := _flow({"allow_early_extraction": true, "require_main_objective_for_extraction": false})
	var early_ctx: Dictionary = early["ctx"]
	RunContext.transition(early_ctx, RunContext.PHASE_OBJECTIVE)
	ExtractionFlow.set_signal_available(early, true)
	expect(ExtractionFlow.can_start_beacon(early), "explicit early-extraction rules allow skipping the main objective")
	var no_signal := _flow()
	RunContext.transition(no_signal["ctx"], RunContext.PHASE_OBJECTIVE)
	MissionGraph.interact(no_signal["mission"], "main", no_signal["ctx"])
	expect(not ExtractionFlow.can_start_beacon(no_signal), "missing signal still blocks beacon")

	if failures.is_empty():
		return
