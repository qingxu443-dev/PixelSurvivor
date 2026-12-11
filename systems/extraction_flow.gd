extends RefCounted

## 1.2 WP6 — 限时撤离状态机、反馈数据与结算快照。
## 数值全部来自 core/extraction_rules.gd 的占位配置（PLACEHOLDER=true），
## 未冻结前不得作为最终平衡值。纯数据层，不创建 Node、不绘制、不改 main.gd。

const RunContext = preload("res://core/run_context.gd")
const ExtractionRules = preload("res://core/extraction_rules.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")
const MissionGraph = preload("res://systems/mission_graph.gd")

const SCHEMA_VERSION := 1
const REASON_SUCCESS := "extraction_complete"
const REASON_TIMEOUT := "extraction_timeout"
const REASON_DEATH := "player_death"
const REASON_ABORT := "run_aborted"


static func create(ctx: Dictionary, rules: Dictionary, mission: Dictionary) -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"ctx": ctx,
		"rules": rules,
		"mission": mission,
		"player_in_hold": false,
		"signal_available": false,
		"beacon_started": false,
		"interrupt_count": 0,
		"resolution": {},
		"hud_dirty": true,
	}


static func validate(flow: Dictionary) -> Array:
	var problems: Array = []
	if int(flow.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if not (flow.get("ctx", {}) is Dictionary):
		problems.append("ctx is not a dictionary")
	if not (flow.get("mission", {}) is Dictionary):
		problems.append("mission is not a dictionary")
	problems.append_array(RunContext.validate(flow.get("ctx", {})))
	problems.append_array(ExtractionRules.validate(flow.get("rules", {})))
	problems.append_array(MissionGraph.validate(flow.get("mission", {})))
	return problems


## 主任务与撤离点开放条件分层：未完成主任务时不允许启动信标，
## 除非规则显式允许提前撤离（两项规则互斥，ExtractionRules.validate 会拒绝同时开启）。
static func can_start_beacon(flow: Dictionary) -> bool:
	var ctx: Dictionary = flow["ctx"]
	if str(ctx.get("phase", "")) != RunContext.PHASE_OBJECTIVE:
		return false
	if bool(ctx.get("resolved", false)):
		return false
	if not bool(flow.get("signal_available", false)):
		return false
	var rules: Dictionary = flow["rules"]
	if bool(rules.get("allow_early_extraction", false)):
		return true
	return MissionGraph.main_done(flow["mission"])


static func start_beacon(flow: Dictionary) -> bool:
	if not can_start_beacon(flow):
		return false
	var ctx: Dictionary = flow["ctx"]
	if not RunContext.transition(ctx, RunContext.PHASE_BEACON):
		return false
	flow["beacon_started"] = true
	ctx["beacon_progress"] = 0.0
	flow["hud_dirty"] = true
	return true


static func interrupt_beacon(flow: Dictionary) -> bool:
	var ctx: Dictionary = flow["ctx"]
	if str(ctx.get("phase", "")) != RunContext.PHASE_BEACON:
		return false
	var rules: Dictionary = flow["rules"]
	if bool(rules.get("beacon_interrupt_resets_progress", false)):
		ctx["beacon_progress"] = 0.0
	ctx["interrupt_count"] = int(ctx.get("interrupt_count", 0)) + 1
	flow["interrupt_count"] = int(ctx["interrupt_count"])
	flow["hud_dirty"] = true
	return RunContext.transition(ctx, RunContext.PHASE_OBJECTIVE)


## 每帧推进。返回本帧发生的事件列表，供 HUD/音频层消费，不在本层播放声音。
static func update(flow: Dictionary, delta: float) -> Array:
	var events: Array = []
	var ctx: Dictionary = flow["ctx"]
	if bool(ctx.get("resolved", false)) or delta <= 0.0:
		return events
	var rules: Dictionary = flow["rules"]
	ctx["phase_elapsed"] = float(ctx.get("phase_elapsed", 0.0)) + delta
	match str(ctx.get("phase", "")):
		RunContext.PHASE_BEACON:
			if not bool(flow.get("player_in_hold", false)):
				events.append("beacon_paused")
			else:
				var span := float(rules.get("beacon_seconds", 1.0))
				ctx["beacon_progress"] = minf(float(ctx.get("beacon_progress", 0.0)) + delta, span)
				if float(ctx["beacon_progress"]) >= span and RunContext.transition(ctx, RunContext.PHASE_HOLD):
					events.append("beacon_complete")
		RunContext.PHASE_HOLD:
			if bool(flow.get("player_in_hold", false)):
				var span := float(rules.get("hold_seconds", 1.0))
				ctx["hold_progress"] = minf(float(ctx.get("hold_progress", 0.0)) + delta, span)
			else:
				events.append("hold_interrupted")
			if float(ctx.get("hold_progress", 0.0)) >= float(rules.get("hold_seconds", 1.0)):
				if RunContext.transition(ctx, RunContext.PHASE_COUNTDOWN):
					ctx["countdown_remaining"] = float(rules.get("countdown_seconds", 1.0))
					events.append("countdown_started")
		RunContext.PHASE_COUNTDOWN:
			ctx["countdown_remaining"] = maxf(float(ctx.get("countdown_remaining", 0.0)) - delta, 0.0)
			if float(ctx["countdown_remaining"]) <= 0.0:
				events.append("countdown_expired")
	if not events.is_empty():
		flow["hud_dirty"] = true
	return events


static func set_player_in_hold(flow: Dictionary, value: bool) -> void:
	if bool(flow.get("player_in_hold", false)) != value:
		flow["hud_dirty"] = true
	flow["player_in_hold"] = value


static func set_signal_available(flow: Dictionary, value: bool) -> void:
	flow["signal_available"] = value
	flow["hud_dirty"] = true


## 结算：成功 / 超时 / 死亡 / 主动放弃。重复结算幂等，不重复发奖。
static func resolve(flow: Dictionary, outcome: String) -> Dictionary:
	var ctx: Dictionary = flow["ctx"]
	if bool(ctx.get("resolved", false)):
		# 幂等重入：返回首次结算事实，但明确标记本次没有新的领奖动作，
		# 避免调用方把首次的 reward_claimed=true 误当成第二次发奖依据。
		var first: Dictionary = (flow.get("resolution", {}) as Dictionary).duplicate(true)
		first["reward_claimed"] = false
		first["repeat"] = true
		first["requested_reason_id"] = outcome
		return first
	var success := outcome == REASON_SUCCESS
	var rules: Dictionary = flow["rules"]
	var run_id := str(ctx.get("run_id", ""))
	var reward_id := "%s:%s" % [str(rules.get("reward_id_prefix", "extraction")), outcome]
	var snapshot := RewardSnapshot.create(run_id, reward_id, {
		"success": success,
		"reason_id": outcome,
		"interrupt_count": int(flow.get("interrupt_count", 0)),
		"mission": MissionGraph.summary(flow["mission"]),
	})
	var ledger := {"rewards": {}}
	var claimed := false
	if success:
		claimed = RewardSnapshot.claim(ledger["rewards"], snapshot)
		if claimed:
			RunContext.claim_reward(ctx, str(snapshot["dedupe_key"]))
	RunContext.transition(ctx, RunContext.PHASE_RESOLVED)
	ctx["reason_id"] = outcome
	var resolution := {
		"schema_version": SCHEMA_VERSION,
		"run_id": run_id,
		"success": success,
		"reason_id": outcome,
		"reward_snapshot": snapshot,
		"reward_claimed": claimed,
		"repeat": false,
		"mission": MissionGraph.summary(flow["mission"]),
		"interrupt_count": int(flow.get("interrupt_count", 0)),
		"time_in_flow": float(ctx.get("phase_elapsed", 0.0)),
	}
	flow["resolution"] = resolution.duplicate(true)
	flow["hud_dirty"] = true
	return resolution


## HUD 只读视图：阶段、进度、文本、危险等级。关键预警必须有视觉冗余，
## 本层只提供数据，不决定只用声音表达。
static func hud_state(flow: Dictionary) -> Dictionary:
	var ctx: Dictionary = flow["ctx"]
	var rules: Dictionary = flow["rules"]
	var phase := str(ctx.get("phase", RunContext.PHASE_LOBBY))
	var progress := 0.0
	var label := ""
	var danger := "none"
	match phase:
		RunContext.PHASE_EXPLORE:
			label = "探索 · 寻找任务设备"
		RunContext.PHASE_OBJECTIVE:
			label = "任务 · 完成主目标以开放撤离"
			danger = "low"
		RunContext.PHASE_BEACON:
			progress = float(ctx.get("beacon_progress", 0.0)) / maxf(float(rules.get("beacon_seconds", 1.0)), 0.001)
			label = "信标启动中 · 保持在范围内"
			danger = "medium"
		RunContext.PHASE_HOLD:
			progress = float(ctx.get("hold_progress", 0.0)) / maxf(float(rules.get("hold_seconds", 1.0)), 0.001)
			label = "守点中 · 不得离开撤离区"
			danger = "high"
		RunContext.PHASE_COUNTDOWN:
			progress = 1.0 - float(ctx.get("countdown_remaining", 0.0)) / maxf(float(rules.get("countdown_seconds", 1.0)), 0.001)
			label = "全局撤离倒计时"
			danger = "critical"
		RunContext.PHASE_RESOLVED:
			label = "结算"
			progress = 1.0
	return {
		"phase": phase,
		"label": label,
		"progress": clampf(progress, 0.0, 1.0),
		"danger": danger,
		"player_in_hold": bool(flow.get("player_in_hold", false)),
		"signal_available": bool(flow.get("signal_available", false)),
		"can_start_beacon": can_start_beacon(flow),
		"interrupt_count": int(flow.get("interrupt_count", 0)),
		"countdown_remaining": float(ctx.get("countdown_remaining", 0.0)),
		"resolved": bool(ctx.get("resolved", false)),
	}
