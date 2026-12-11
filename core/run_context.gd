extends RefCounted

## 1.2 WP1 — 单局运行时上下文（RunContext）数据契约。
## 纯数据层：不持有 Node 引用、不读写存档、不启动计时器、不修改 main.gd。
## 所有时长与数量均为「初始占位值」，待 DEC-01~15 冻结，不得当作最终数值。

const SCHEMA_VERSION := 1

const PHASE_LOBBY := "lobby"
const PHASE_EXPLORE := "explore"
const PHASE_OBJECTIVE := "objective"
const PHASE_BEACON := "beacon"
const PHASE_HOLD := "hold"
const PHASE_COUNTDOWN := "countdown"
const PHASE_RESOLVED := "resolved"

const PHASE_ORDER: Array = [
	PHASE_LOBBY, PHASE_EXPLORE, PHASE_OBJECTIVE,
	PHASE_BEACON, PHASE_HOLD, PHASE_COUNTDOWN, PHASE_RESOLVED,
]

const NUMERIC_KEYS: Array = [
	"phase_elapsed", "beacon_progress", "hold_progress", "countdown_remaining",
]
const INTEGER_KEYS: Array = ["schema_version", "seed", "interrupt_count"]
const ARRAY_KEYS: Array = [
	"objectives", "extraction_points", "claimed_reward_keys", "temporary_modifiers",
]


static func defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": "",
		"mode_id": "",
		"map_id": "",
		"challenge_id": "",
		"hero_id": "",
		"seed": 0,
		"phase": PHASE_LOBBY,
		"phase_elapsed": 0.0,
		"objectives": [],
		"active_objective_id": "",
		"fallback_objective_id": "",
		"extraction_points": [],
		"active_extraction_id": "",
		"beacon_progress": 0.0,
		"hold_progress": 0.0,
		"countdown_remaining": 0.0,
		"interrupt_count": 0,
		"claimed_reward_keys": [],
		"temporary_modifiers": [],
		"resolved": false,
		"reason_id": "",
	}


## 从 core/run_config.gd 的 create() 结果构造。只读取既有字段，不改动原字典。
static func create(run_config: Dictionary) -> Dictionary:
	var ctx := defaults()
	for key in ["run_id", "mode_id", "map_id", "challenge_id", "hero_id", "seed"]:
		if run_config.has(key):
			ctx[key] = run_config[key]
	ctx["seed"] = int(ctx["seed"])
	ctx["phase"] = PHASE_EXPLORE
	return ctx


## 旧档、损坏数据、跨版本数据一律安全回退到默认值，不允许脏字段进入玩法循环。
static func sanitize(raw: Variant) -> Dictionary:
	var ctx := defaults()
	if not (raw is Dictionary):
		return ctx
	var src: Dictionary = raw
	for key in ctx.keys():
		if src.has(key) and _type_matches(str(key), src[key]):
			ctx[key] = src[key]
	for key in NUMERIC_KEYS:
		ctx[key] = maxf(float(ctx[key]), 0.0)
	for key in INTEGER_KEYS:
		ctx[key] = int(ctx[key])
	ctx["schema_version"] = SCHEMA_VERSION
	ctx["interrupt_count"] = maxi(int(ctx["interrupt_count"]), 0)
	if not PHASE_ORDER.has(str(ctx["phase"])):
		ctx["phase"] = PHASE_LOBBY
	if not (ctx["resolved"] is bool):
		ctx["resolved"] = false
	return ctx


static func _type_matches(key: String, value: Variant) -> bool:
	if NUMERIC_KEYS.has(key) or INTEGER_KEYS.has(key):
		return value is int or value is float
	if ARRAY_KEYS.has(key):
		return value is Array
	if key == "resolved":
		return value is bool
	return value is String


static func phase_index(phase: String) -> int:
	return PHASE_ORDER.find(phase)


## 合法转换：顺序推进、异常直接结算、信标中断/任务失败回退。
## 禁止已结算状态复活，禁止跳阶段，禁止倒退回 lobby。
static func can_transition(from: String, to: String) -> bool:
	var a := phase_index(from)
	var b := phase_index(to)
	if a < 0 or b < 0 or a == b or from == PHASE_RESOLVED:
		return false
	if b == a + 1 or to == PHASE_RESOLVED:
		return true
	if to == PHASE_EXPLORE and a > phase_index(PHASE_EXPLORE):
		return true
	if to == PHASE_OBJECTIVE and a > phase_index(PHASE_OBJECTIVE):
		return true
	return false


static func transition(ctx: Dictionary, to: String) -> bool:
	if not can_transition(str(ctx.get("phase", PHASE_LOBBY)), to):
		return false
	ctx["phase"] = to
	ctx["phase_elapsed"] = 0.0
	if to == PHASE_RESOLVED:
		ctx["resolved"] = true
	return true


static func claim_reward(ctx: Dictionary, dedupe_key: String) -> bool:
	if dedupe_key == "":
		return false
	var claimed: Array = ctx.get("claimed_reward_keys", [])
	if claimed.has(dedupe_key):
		return false
	claimed.append(dedupe_key)
	ctx["claimed_reward_keys"] = claimed
	return true


static func validate(ctx: Dictionary) -> Array:
	var problems: Array = []
	if int(ctx.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if str(ctx.get("run_id", "")) == "":
		problems.append("run_id is empty")
	if not PHASE_ORDER.has(str(ctx.get("phase", ""))):
		problems.append("unknown phase")
	for key in NUMERIC_KEYS:
		if float(ctx.get(key, -1.0)) < 0.0:
			problems.append("%s is negative" % str(key))
	if int(ctx.get("interrupt_count", -1)) < 0:
		problems.append("interrupt_count is negative")
	var active := str(ctx.get("active_objective_id", ""))
	if active != "" and not _has_objective(ctx, active):
		problems.append("active objective is not declared")
	var fallback := str(ctx.get("fallback_objective_id", ""))
	if fallback != "" and not _has_objective(ctx, fallback):
		problems.append("fallback objective is not declared")
	var extraction := str(ctx.get("active_extraction_id", ""))
	if extraction != "" and not _has_extraction(ctx, extraction):
		problems.append("active extraction point is not declared")
	if bool(ctx.get("resolved", false)) and str(ctx.get("phase", "")) != PHASE_RESOLVED:
		problems.append("resolved flag disagrees with phase")
	return problems


static func _has_objective(ctx: Dictionary, objective_id: String) -> bool:
	for item in ctx.get("objectives", []):
		if item is Dictionary and str(item.get("id", "")) == objective_id:
			return true
	return false


static func _has_extraction(ctx: Dictionary, point_id: String) -> bool:
	for item in ctx.get("extraction_points", []):
		if item is Dictionary and str(item.get("id", "")) == point_id:
			return true
	return false
