extends RefCounted

## 1.2 WP7 — 局内威胁预算（预案 §29.2 / §91.3）。
##
## 目的：敌人压力由一个账本统一支出，而不是「撤离波次」和「区域事件」各刷各的。
## 每个阶段有基础预算，主任务、警报设施、玩家滞留、高风险区域按来源加成，
## 刷怪按预算与职责上限（role_caps）决定能放几只；预算耗尽时只停止新增威胁。
##
## 所有数值均为 PLACEHOLDER：预案明确「预算值必须实测，不在本节虚构固定数值」，
## 这里给的是结构与可验证口径，不是冻结值。

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false

## §91.3 要求的字段骨架。
const FIELDS := {
	"threat_budget": 36.0,        # 单次遭遇的硬上限
	"spawn_window": 2.4,          # 两次刷怪之间的窗口（秒）
	"max_alive_count": 24,        # 同屏硬上限
	"role_caps": {"chase": 14, "signal": 6, "hold": 8},
	"elite_budget": 6.0,          # 单只精英占用的预算
	"elite_alive_cap": 1,         # 同屏精英上限
	"hazard_budget": 4.0,         # 危险区/事件占用，独立上限，不在刷怪预算里扣
	"reinforcement_budget": 6.0,  # 增援/召唤占用，独立上限
	"cooldown_between_waves": 1.2,
	"difficulty_profile": "normal",
}

const PHASE_BUDGET := {
	"explore": 7.0,
	"objective": 11.0,
	"beacon": 16.0,
	"hold": 22.0,
	"countdown": 28.0,
	"resolved": 0.0,
}

const ROLE_COST := {"chase": 1.0, "signal": 1.5, "hold": 2.0}

## 每类压力来源的加分与上限：单个来源不能无限叠加（§91.3「各自的预算上限」）。
const PRESSURE_SOURCES := {
	"mission": {"step": 2.5, "cap": 5.0},
	"alarm": {"step": 1.5, "cap": 4.0},
	"dwell": {"step": 1.0, "cap": 3.0},
	"high_risk": {"step": 1.5, "cap": 4.0},
	"boss": {"step": 3.0, "cap": 6.0},
}

const DIFFICULTY_SCALE := {"normal": 1.0, "hard": 1.15, "extreme": 1.3}

## 预算恢复：基础恢复保证「挂机也能缓慢回升」，但不是永久归零，只是一直有压力。
const REGEN_PER_SECOND := 0.45
const RESPITE_PER_SECOND := 1.6
const RESPITE_SECONDS := 4.0


static func create(encounter_id: String, difficulty_profile: String = "normal", overrides: Dictionary = {}) -> Dictionary:
	var fields := FIELDS.duplicate(true)
	for key in overrides.keys():
		if fields.has(key):
			fields[key] = overrides[key]
	return {
		"schema_version": SCHEMA_VERSION,
		"encounter_id": encounter_id,
		"fields": fields,
		"difficulty_profile": difficulty_profile,
		"difficulty_scale": float(DIFFICULTY_SCALE.get(difficulty_profile, 1.0)),
		"spent": 0.0,
		"bonus": {},
		"respite_left": 0.0,
		"alive_total": 0,
		"alive_roles": {},
		"events": [],
	}


static func validate(d: Dictionary) -> Array:
	var problems: Array = []
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if str(d.get("encounter_id", "")) == "":
		problems.append("encounter_id is empty")
	var fields: Dictionary = d.get("fields", {})
	for key in FIELDS.keys():
		if not fields.has(key):
			problems.append("missing field " + str(key))
	if float(fields.get("threat_budget", 0.0)) <= 0.0:
		problems.append("threat_budget must be positive")
	if int(fields.get("max_alive_count", 0)) <= 0:
		problems.append("max_alive_count must be positive")
	var caps: Dictionary = fields.get("role_caps", {})
	if caps.is_empty():
		problems.append("role_caps is empty")
	for role in caps.keys():
		if float(caps[role]) < 0.0:
			problems.append("role cap negative: " + str(role))
	return problems


static func phase_budget(phase: String) -> float:
	return float(PHASE_BUDGET.get(phase, 0.0))


## 当前阶段的可支配上限：阶段基础 × 难度系数 + 各来源加成，且不超过硬上限。
static func cap(d: Dictionary, phase: String) -> float:
	var fields: Dictionary = d["fields"]
	var base := phase_budget(phase)
	# 结算/收尾阶段没有基础预算，压力加成也不该把它重新点起来。
	if base <= 0.0:
		return 0.0
	base *= float(d.get("difficulty_scale", 1.0))
	return minf(base + bonus(d), float(fields["threat_budget"]))


static func bonus(d: Dictionary) -> float:
	var total := 0.0
	for source in (d.get("bonus", {}) as Dictionary).values():
		total += float(source)
	return total


static func available(d: Dictionary, phase: String) -> float:
	return maxf(cap(d, phase) - float(d.get("spent", 0.0)), 0.0)


## 某个来源加分；同一来源受自身 cap 约束，返回实际加上的量。
static func add_pressure(d: Dictionary, source: String, amount: float = -1.0) -> float:
	if not PRESSURE_SOURCES.has(source):
		return 0.0
	var spec: Dictionary = PRESSURE_SOURCES[source]
	var step := float(spec["step"]) if amount < 0.0 else amount
	var bonus_map: Dictionary = d["bonus"]
	var current := float(bonus_map.get(source, 0.0))
	var applied: float = maxf(minf(float(spec["cap"]) - current, step), 0.0)
	if applied > 0.0:
		bonus_map[source] = current + applied
		d["bonus"] = bonus_map
		(d["events"] as Array).append("pressure:" + source)
	return applied


## 快速清理后的喘息：短期加速回收预算，但不改上限。
static func grant_respite(d: Dictionary, seconds: float = RESPITE_SECONDS) -> void:
	d["respite_left"] = maxf(float(d.get("respite_left", 0.0)), seconds)


## 每帧推进：回收预算、结算喘息、刷新存活统计。
static func tick(d: Dictionary, delta: float, alive_total: int = -1, alive_roles: Dictionary = {}) -> void:
	if alive_total >= 0:
		d["alive_total"] = alive_total
		d["alive_roles"] = alive_roles.duplicate(true)
	if delta <= 0.0:
		return
	var rate := REGEN_PER_SECOND
	var respite := float(d.get("respite_left", 0.0))
	if respite > 0.0:
		rate += RESPITE_PER_SECOND
		d["respite_left"] = maxf(respite - delta, 0.0)
	d["spent"] = maxf(float(d.get("spent", 0.0)) - rate * delta, 0.0)


static func cost(role: String, elite: bool) -> float:
	if elite:
		return float(FIELDS["elite_budget"])
	return float(ROLE_COST.get(role, 1.0))


## 能不能再放一只：预算、职责上限、同屏上限、精英上限四道闸一起看。
static func can_spawn(d: Dictionary, phase: String, role: String, elite: bool) -> bool:
	if phase_budget(phase) <= 0.0:
		return false
	var fields: Dictionary = d["fields"]
	if int(d.get("alive_total", 0)) >= int(fields["max_alive_count"]):
		return false
	var alive_roles: Dictionary = d.get("alive_roles", {})
	if elite and int(alive_roles.get("elite", 0)) >= int(fields["elite_alive_cap"]):
		return false
	var caps: Dictionary = fields["role_caps"]
	if caps.has(role) and int(alive_roles.get(role, 0)) >= int(caps[role]):
		return false
	return available(d, phase) >= cost(role, elite)


static func commit(d: Dictionary, role: String, elite: bool) -> void:
	d["spent"] = float(d.get("spent", 0.0)) + cost(role, elite)
	(d["events"] as Array).append("spend:" + role + (":elite" if elite else ""))


static func release(d: Dictionary, role: String, elite: bool) -> void:
	d["spent"] = maxf(float(d.get("spent", 0.0)) - cost(role, elite), 0.0)


## 给 HUD / 日志用的一眼快照。
static func snapshot(d: Dictionary, phase: String) -> Dictionary:
	return {
		"encounter_id": str(d.get("encounter_id", "")),
		"phase": phase,
		"cap": cap(d, phase),
		"spent": float(d.get("spent", 0.0)),
		"available": available(d, phase),
		"bonus": bonus(d),
		"alive_total": int(d.get("alive_total", 0)),
		"respite": float(d.get("respite_left", 0.0)),
	}


static func drain_events(d: Dictionary) -> Array:
	var out: Array = (d["events"] as Array).duplicate()
	(d["events"] as Array).clear()
	return out
