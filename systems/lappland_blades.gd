extends RefCounted

## 1.2 拉普兰德：四枚浮游刃的目标分配、刃痕、猎印、月痕与群刃解放（纯数据层）。
##
## 规则来源：预案 101.3 / 101.8 / 101.9：
##   - 四枚刃是固定数量，不通过普通升级复制；
##   - 半自动：刃自动索敌，玩家可手动指定集火目标；
##   - 刃痕、猎印、分支 BP、通用伤害强化与遗物增伤使用同一套属性顺序；
##   - 幻刃不产生月痕、刃痕与猎印；Boss 不因猎印改变阶段。
## 本文件不创建 Node、不绘制；main.gd 负责生成弹体与结算伤害。

const BLADE_COUNT := 4
const BLADE_COEFFICIENT := 0.50
const BURST_COEFFICIENT := 0.62
const BASE_ATTACK_INTERVAL := 1.35
const BURST_ATTACK_INTERVAL := 1.05
const HIT_STREAK_STEP := 0.05
const HIT_STREAK_CAP_BASE := 3
const MARK_BASE_CHANCE := 0.10
const MARK_BASE_SECONDS := 3.0
const MOON_TRACE_BASE_CAP := 100.0
const MOON_TRACE_PER_KILL := 6.0
const MOON_TRACE_PER_HIT := 1.0
const FOCUS_RANGE := 600.0


static func create(levels: Dictionary = {}, evolutions: Dictionary = {}) -> Dictionary:
	var lv := {
		"blades": int(levels.get("blades", 0)),
		"fracture": int(levels.get("fracture", 0)),
		"hunt_mark": int(levels.get("hunt_mark", 0)),
		"dispersion": int(levels.get("dispersion", 0)),
		"moon_trace": int(levels.get("moon_trace", 0)),
		"night_judgment": int(levels.get("night_judgment", 0)),
	}
	var evo := {
		"moonlit_combo": bool(evolutions.get("moonlit_combo", false)),
		"star_chase": bool(evolutions.get("star_chase", false)),
		"deep_fracture": bool(evolutions.get("deep_fracture", false)),
		"breaking_point": bool(evolutions.get("breaking_point", false)),
		"blood_echo_field": bool(evolutions.get("blood_echo_field", false)),
		"silent_domain": bool(evolutions.get("silent_domain", false)),
		"star_swarm": bool(evolutions.get("star_swarm", false)),
		"endless_chase": bool(evolutions.get("endless_chase", false)),
		"eclipse_backlash": bool(evolutions.get("eclipse_backlash", false)),
		"lingering_moon": bool(evolutions.get("lingering_moon", false)),
		"blade_finale": bool(evolutions.get("blade_finale", false)),
		"eternal_hunt": bool(evolutions.get("eternal_hunt", false)),
	}
	var blades: Array = []
	for i in range(BLADE_COUNT):
		blades.append({
			"blade_id": i,
			"target_id": "",
			"hit_streak": 0,
			"timer": 0.0,
			"phantom": false,
		})
	return {
		"schema_version": 1,
		"blades": blades,
		"focus_id": "",
		"marks": {},
		"moon_trace": 0.0,
		"moon_trace_cap": MOON_TRACE_BASE_CAP + 10.0 * float(lv["moon_trace"]),
		"burst_time": 0.0,
		"burst_cd": 0.0,
		"phantom_time": 0.0,
		"chase_bonus": 0,
		"levels": lv,
		"evolutions": evo,
		"events": [],
	}


## 月痕上限：随月蚀循环等级动态提高。
static func moon_trace_cap(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	return MOON_TRACE_BASE_CAP + 10.0 * float(int(levels.get("moon_trace", 0)))


static func validate(state: Dictionary) -> Array:
	var problems: Array = []
	var blades: Array = state.get("blades", [])
	if blades.size() != BLADE_COUNT:
		problems.append("Lappland must have exactly four blades")
	var ids: Dictionary = {}
	for blade in blades:
		var id := int(blade.get("blade_id", -1))
		if id < 0 or id >= BLADE_COUNT or ids.has(id):
			problems.append("unstable or duplicate blade id")
		ids[id] = true
	if float(state.get("moon_trace", 0.0)) < 0.0 or float(state.get("moon_trace", 0.0)) > moon_trace_cap(state) + 0.001:
		problems.append("moon trace out of range")
	return problems


## 半自动目标分配：有集火指令时四刃打同一个目标，否则按序轮转自动索敌。
static func assign_targets(state: Dictionary, candidates: Array, focus_id: String) -> Array:
	var blades: Array = state.get("blades", [])
	var out: Array = []
	if blades.size() != BLADE_COUNT:
		return out
	var pool: Array = candidates.duplicate()
	var focus := focus_id
	if focus != "" and not pool.has(focus):
		pool.insert(0, focus)
	for blade in blades:
		var target := ""
		if focus != "":
			target = focus
		elif not pool.is_empty():
			target = str(pool[int(blade["blade_id"]) % pool.size()])
		blade["target_id"] = target
		out.append({
			"blade_id": int(blade["blade_id"]),
			"target_id": target,
			"source": "manual_focus" if focus != "" else "auto_acquire",
		})
	state["focus_id"] = focus
	return out


## 每枚刃的出手节奏。爆发期间间隔更短、伤害更高。
static func attack_interval(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	var burst := float(state.get("burst_time", 0.0)) > 0.0
	var base := BURST_ATTACK_INTERVAL if burst else BASE_ATTACK_INTERVAL
	var speed := 1.0 - 0.04 * float(int(levels.get("blades", 0)))
	if bool((state.get("evolutions", {}) as Dictionary).get("star_chase", false)) and int(state.get("chase_bonus", 0)) > 0:
		speed *= 0.85
	return maxf(0.4, base * speed)


## 单刃伤害：BP × 系数，刃痕满层再加成，爆发期间换成爆发系数。
static func blade_damage(state: Dictionary, base_power: float) -> float:
	var levels: Dictionary = state.get("levels", {})
	var burst := float(state.get("burst_time", 0.0)) > 0.0
	var coefficient := BURST_COEFFICIENT if burst else BLADE_COEFFICIENT
	var damage := base_power * coefficient * (1.0 + 0.12 * float(int(levels.get("blades", 0))))
	var streak_cap := HIT_STREAK_CAP_BASE + int(int(levels.get("fracture", 0)))
	for blade in state.get("blades", []):
		if bool(blade.get("phantom", false)):
			continue
		streak_cap = maxi(streak_cap, int(blade.get("hit_streak", 0)))
	if bool((state.get("evolutions", {}) as Dictionary).get("deep_fracture", false)):
		damage *= 1.0 + 0.08 * float(maxi(streak_cap - HIT_STREAK_CAP_BASE, 0))
	return damage * (1.0 + HIT_STREAK_STEP * float(streak_cap))


## 命中结算：叠刃痕、判定猎印、累积月痕。
static func on_hit(state: Dictionary, blade_id: int, target_id: String, is_boss: bool = false) -> Dictionary:
	var result := {"streak": 0, "marked": false, "moon_trace": 0.0, "breaking_point": false, "moonlit_combo": false}
	var levels: Dictionary = state.get("levels", {})
	var evo: Dictionary = state.get("evolutions", {})
	var blades: Array = state.get("blades", [])
	for blade in blades:
		if int(blade.get("blade_id", -1)) != blade_id:
			continue
		if bool(blade.get("phantom", false)):
			# 幻刃不产生月痕、刃痕与猎印。
			return result
		blade["hit_streak"] = int(blade.get("hit_streak", 0)) + 1
		result["streak"] = int(blade["hit_streak"])
		break
	var trace_gain := MOON_TRACE_PER_HIT * (1.0 + 0.1 * float(int(levels.get("moon_trace", 0))))
	if bool(evo.get("moonlit_combo", false)) and int(result["streak"]) >= HIT_STREAK_CAP_BASE + int(int(levels.get("fracture", 0))):
		result["moonlit_combo"] = true
	if bool(evo.get("breaking_point", false)) and int(result["streak"]) >= HIT_STREAK_CAP_BASE + int(int(levels.get("fracture", 0))):
		result["breaking_point"] = true
		for blade in blades:
			if int(blade.get("blade_id", -1)) == blade_id:
				blade["hit_streak"] = 0
	# 猎印：Boss 可以被标记，但不改变它的阶段脚本。
	var chance := MARK_BASE_CHANCE + 0.03 * float(int(levels.get("hunt_mark", 0)))
	if float(state.get("burst_time", 0.0)) > 0.0:
		chance += 0.05
	if randf() < chance:
		state["marks"] = state.get("marks", {})
		(state["marks"] as Dictionary)[target_id] = mark_seconds(state)
		result["marked"] = true
	state["moon_trace"] = minf(float(state.get("moon_trace", 0.0)) + trace_gain, moon_trace_cap(state))
	result["moon_trace"] = float(state["moon_trace"])
	return result


static func on_kill(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	var gain := MOON_TRACE_PER_KILL * (1.0 + 0.1 * float(int(levels.get("moon_trace", 0))))
	state["moon_trace"] = minf(float(state.get("moon_trace", 0.0)) + gain, moon_trace_cap(state))
	if bool((state.get("evolutions", {}) as Dictionary).get("endless_chase", false)):
		state["chase_bonus"] = 1
	return float(state["moon_trace"])


static func mark_duration(state: Dictionary, target_id: String) -> float:
	return float((state.get("marks", {}) as Dictionary).get(target_id, 0.0))


## 猎印持续时间：猩红猎印每级 +0.5 秒。
static func mark_seconds(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	return MARK_BASE_SECONDS + 0.5 * float(int(levels.get("hunt_mark", 0)))


static func is_marked(state: Dictionary, target_id: String) -> bool:
	return (state.get("marks", {}) as Dictionary).has(target_id)


## 群刃解放：月痕满时释放，消耗月痕并进入爆发窗口。
static func start_burst(state: Dictionary) -> bool:
	if float(state.get("burst_time", 0.0)) > 0.0:
		return false
	if float(state.get("moon_trace", 0.0)) < moon_trace_cap(state):
		return false
	var levels: Dictionary = state.get("levels", {})
	var evo: Dictionary = state.get("evolutions", {})
	var cost := moon_trace_cap(state)
	if bool(evo.get("lingering_moon", false)):
		cost *= 0.8
	state["moon_trace"] = maxf(0.0, float(state["moon_trace"]) - cost)
	var duration := 6.0 + 1.0 * float(int(levels.get("dispersion", 0)))
	if bool(evo.get("eternal_hunt", false)):
		duration += 2.0
	state["burst_time"] = duration
	var cooldown := 12.0
	if bool(evo.get("lingering_moon", false)):
		cooldown += 4.0
	state["burst_cd"] = cooldown
	(state["events"] as Array).append("blade_burst")
	return true


## 星群扩散：生成一枚短暂幻刃，不参与月痕/刃痕/猎印。
static func spawn_phantom(state: Dictionary) -> bool:
	if not bool((state.get("evolutions", {}) as Dictionary).get("star_swarm", false)):
		return false
	var blades: Array = state.get("blades", [])
	for blade in blades:
		if bool(blade.get("phantom", false)):
			return false
	for blade in blades:
		if not bool(blade.get("phantom", false)):
			blade["phantom"] = true
			blade["target_id"] = ""
			state["phantom_time"] = 4.0
			(state["events"] as Array).append("phantom_blade")
			return true
	return false


## 每帧推进：爆发计时、冷却、猎印过期、幻刃消失。
static func tick(state: Dictionary, delta: float) -> Array:
	var emitted: Array = []
	if float(state.get("burst_time", 0.0)) > 0.0:
		state["burst_time"] = maxf(0.0, float(state["burst_time"]) - delta)
		if float(state["burst_time"]) == 0.0:
			emitted.append("burst_ended")
			(state["events"] as Array).append("burst_ended")
	if float(state.get("burst_cd", 0.0)) > 0.0:
		state["burst_cd"] = maxf(0.0, float(state["burst_cd"]) - delta)
	if float(state.get("phantom_time", 0.0)) > 0.0:
		state["phantom_time"] = maxf(0.0, float(state["phantom_time"]) - delta)
		if float(state["phantom_time"]) == 0.0:
			for blade in state.get("blades", []):
				blade["phantom"] = false
				blade["target_id"] = ""
			emitted.append("phantom_expired")
	var marks: Dictionary = state.get("marks", {})
	for target_id in marks.keys():
		marks[target_id] = maxf(0.0, float(marks[target_id]) - delta)
		if float(marks[target_id]) == 0.0:
			marks.erase(target_id)
	return emitted


## 终夜裁决：爆发结算收益（群刃终幕与月蚀反噬的倍率上限）。
static func burst_payout_multiplier(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	var evo: Dictionary = state.get("evolutions", {})
	var multiplier := 1.0 + 0.12 * float(int(levels.get("night_judgment", 0)))
	if bool(evo.get("eclipse_backlash", false)):
		multiplier += 0.25
	if bool(evo.get("blade_finale", false)):
		multiplier += 0.35
	return minf(multiplier, 2.0)


## 群刃终幕：爆发结束时对集火目标发动终结攻击。
static func finale_target(state: Dictionary, candidates: Array) -> String:
	var focus := str(state.get("focus_id", ""))
	if focus != "":
		return focus
	if candidates.is_empty():
		return ""
	return str(candidates[0])
