extends RefCounted

## 1.2 WP6 —— 撤离模式随机事件调度（预案 §20.4）。
##
## 这一段只负责「抽哪几个、什么时候开始、结束后冷却多久」，
## 事件的实际效果（刷怪、开箱、断电、延迟撤离）由 main.gd 应用。
## 拆开的原因：
##  1. 调度是纯逻辑，可以在无场景的测试里跑满一局时间轴；
##  2. 效果层依赖真实世界状态，测试需要另建场景，不能混在同一份断言里。
##
## 约束来自预案原文：
##  - 每局抽 2～3 个，权重受地图和难度影响；
##  - 每个事件一局最多一次（触发上限）；
##  - 两个事件之间必须有冷却，不允许同一区域连续叠高压事件；
##  - 每个事件有开始提示、进行状态、成功、失败、超时。

const Catalog = preload("res://data/content_catalog.gd")

const SCHEMA_VERSION := 1
const DRAW_MIN := 2
const DRAW_MAX := 3
## 第一个事件的最早时间：给玩家留出理解任务与补给的时间。
const FIRST_DELAY := 100.0
## 两个事件之间的最小间隔；事件自身的 cooldown 更长时以事件为准。
const MIN_GAP := 70.0
## 调度抖动上限（秒），让同一 seed 的不同局节奏不完全一样，但仍可复现。
const JITTER := 20.0

## 难度权重修正：高难度更偏向压力事件，低难度更偏向资源事件。
const DIFFICULTY_WEIGHTS := {
	"easy": {"supply_cache": 1.4, "power_fault": 1.2, "elite_patrol": 0.7, "distress_signal": 0.7, "extraction_delay": 0.8},
	"normal": {},
	"hard": {"supply_cache": 0.9, "power_fault": 1.0, "elite_patrol": 1.3, "distress_signal": 1.2, "extraction_delay": 1.3},
	"nightmare": {"supply_cache": 0.8, "power_fault": 1.0, "elite_patrol": 1.5, "distress_signal": 1.4, "extraction_delay": 1.5},
}


static func event_ids() -> Array:
	return Catalog.EXTRACTION_EVENTS.keys()


static func data(id: String) -> Dictionary:
	return (Catalog.EXTRACTION_EVENTS.get(id, {}) as Dictionary).duplicate(true)


static func weight_for(id: String, map_id: String, difficulty_id: String = "normal") -> float:
	var entry: Dictionary = Catalog.EXTRACTION_EVENTS.get(id, {})
	if entry.is_empty():
		return 0.0
	var by_map: Dictionary = entry.get("weight", {})
	var base := float(by_map.get(map_id, by_map.get("industrial", 1.0)))
	var mods: Dictionary = DIFFICULTY_WEIGHTS.get(difficulty_id, {})
	return maxf(0.0, base * float(mods.get(id, 1.0)))


## 确定性抽样：同一个 seed + 地图 + 难度永远得到同一组事件。
## 返回 2～3 个不重复的事件 ID（按抽取顺序）。
static func plan(seed_value: int, map_id: String, difficulty_id: String = "normal", count: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wanted := count
	if wanted <= 0:
		wanted = rng.randi_range(DRAW_MIN, DRAW_MAX)
	var pool: Array = []
	for id in event_ids():
		if weight_for(str(id), map_id, difficulty_id) > 0.0:
			pool.append(str(id))
	var picked: Array = []
	while picked.size() < wanted and not pool.is_empty():
		var total := 0.0
		for id in pool:
			total += weight_for(str(id), map_id, difficulty_id)
		if total <= 0.0:
			break
		var roll := rng.randf() * total
		var chosen := str(pool[pool.size() - 1])
		for id in pool:
			roll -= weight_for(str(id), map_id, difficulty_id)
			if roll <= 0.0:
				chosen = str(id)
				break
		picked.append(chosen)
		pool.erase(chosen)
	return picked


## 建一局的调度状态。`queue` 已按 seed 抽好，之后只按时间轴推进。
static func create(seed_value: int, map_id: String, difficulty_id: String = "normal") -> Dictionary:
	var queue := plan(seed_value, map_id, difficulty_id)
	return {
		"schema_version": SCHEMA_VERSION,
		"seed": seed_value,
		"map_id": map_id,
		"difficulty": difficulty_id,
		"queue": queue,
		"index": -1,
		"elapsed": 0.0,
		"next_at": FIRST_DELAY + _jitter(seed_value, 0),
		"active": false,
		"fired": 0,
		"log": [],
	}


## 推进时间轴。返回 {"start": id} 表示现在应该开始这个事件；
## 其余帧返回空字典。active 期间不再推进，保证同一时刻只有一个事件。
static func update(state: Dictionary, delta: float) -> Dictionary:
	if state.is_empty() or bool(state.get("active", false)):
		return {}
	state["elapsed"] = float(state.get("elapsed", 0.0)) + maxf(delta, 0.0)
	var queue: Array = state.get("queue", [])
	var next_index := int(state.get("index", -1)) + 1
	if next_index >= queue.size():
		return {}
	if float(state["elapsed"]) < float(state.get("next_at", FIRST_DELAY)):
		return {}
	state["index"] = next_index
	state["active"] = true
	state["fired"] = int(state.get("fired", 0)) + 1
	return {"start": str(queue[next_index])}


## 结束当前事件。outcome 取 success / failure / timeout，只用于记录与复盘。
static func finish(state: Dictionary, outcome: String) -> Dictionary:
	if state.is_empty() or not bool(state.get("active", false)):
		return {}
	var queue: Array = state.get("queue", [])
	var index := int(state.get("index", -1))
	var id := str(queue[index]) if index >= 0 and index < queue.size() else ""
	var entry := {
		"id": id,
		"outcome": outcome,
		"at": float(state.get("elapsed", 0.0)),
	}
	(state["log"] as Array).append(entry)
	state["active"] = false
	var cooldown := float(data(id).get("cooldown", MIN_GAP))
	state["next_at"] = float(state["elapsed"]) + maxf(cooldown, MIN_GAP) + _jitter(int(state.get("seed", 0)), index + 1)
	return entry


static func is_done(state: Dictionary) -> bool:
	var queue: Array = state.get("queue", [])
	return int(state.get("index", -1)) + 1 >= queue.size() and not bool(state.get("active", false))


## 当前应该显示的事件 ID；没有活动事件时返回空串。
static func active_id(state: Dictionary) -> String:
	if state.is_empty() or not bool(state.get("active", false)):
		return ""
	var queue: Array = state.get("queue", [])
	var index := int(state.get("index", -1))
	if index < 0 or index >= queue.size():
		return ""
	return str(queue[index])


## 本局已触发的事件序列（复盘用）。
static func summary(state: Dictionary) -> Array:
	return (state.get("log", []) as Array).duplicate(true)


static func _jitter(seed_value: int, salt: int) -> float:
	# 纯整数散列，不依赖全局 randi()，保证复盘时同 seed 同结果。
	var mixed := absi(seed_value * 1103515245 + (salt + 1) * 12345) % 1000
	return (float(mixed) / 1000.0) * JITTER
