extends RefCounted

## 1.2 拉普兰德：四枚浮游刃的目标分配、刃痕、猎印、月痕与群刃解放（纯数据层）。
##
## 规则来源：预案 101.3 / 101.8 / 101.9：
##   - 四枚刃是固定数量，不通过普通升级复制；
##   - 半自动：刃自动索敌，玩家可手动指定集火目标；
##   - 刃痕、猎印、分支 BP、通用伤害强化与遗物增伤使用同一套属性顺序；
##   - 幻刃不产生月痕、刃痕与猎印；Boss 不因猎印改变阶段。
## 本文件不创建 Node、不绘制；main.gd 负责生成弹体与结算伤害。

## R8：四刃数值一律读 HeroSpec 的 lappland 平衡表。
const SPEC := preload("res://core/hero_spec_1_2.gd")
const _BAL := SPEC.BALANCE["lappland"]

const BLADE_COUNT := _BAL["blade_count"]
const BLADE_COEFFICIENT := _BAL["blade_coefficient"]
const BURST_COEFFICIENT := _BAL["burst_coefficient"]
const BASE_ATTACK_INTERVAL := _BAL["attack_interval"]
const BURST_ATTACK_INTERVAL := _BAL["burst_interval"]
const HIT_STREAK_STEP := _BAL["hit_streak_step"]
const HIT_STREAK_CAP_BASE := 8
const DEEP_FRACTURE_EXTRA := 2
const MARK_HITS := 4
const MARK_BASE_SECONDS := 4.0
const MOON_TRACE_BASE_CAP := 100.0
const MOON_TRACE_PER_KILL := 6.0
const MOON_TRACE_PER_HIT := 1.0
const FOCUS_RANGE := _BAL["max_chase_range"]
const ACQUIRE_RANGE := _BAL["acquire_range"]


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
			"last_target": "",
			"pending_streak": 0,
			"timer": 0.0,
			"phantom": false,
		})
	return {
		"schema_version": 1,
		"blades": blades,
		"chase_time": 0.0,
		"breaking_cd": 0.0,
		"burst_hits": 0,
		"endless_pending": false,
		"focus_id": "",
		"marks": {},
		"mark_hits": {},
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


## 局内成长同步：分支等级与进化是局内可变的，升级卡选中后必须立刻进入战斗状态。
## 之前只在 create() 时拷一份，导致「卡面能选、实战不生效」。
static func sync(state: Dictionary, levels: Dictionary, evolutions: Dictionary) -> void:
	var lv: Dictionary = state.get("levels", {})
	for key in ["blades", "fracture", "hunt_mark", "dispersion", "moon_trace", "night_judgment"]:
		lv[key] = int(levels.get(key, lv.get(key, 0)))
	state["levels"] = lv
	var evo: Dictionary = state.get("evolutions", {})
	for key in ["moonlit_combo", "star_chase", "deep_fracture", "breaking_point", "blood_echo_field",
		"silent_domain", "star_swarm", "endless_chase", "eclipse_backlash", "lingering_moon",
		"blade_finale", "eternal_hunt"]:
		evo[key] = bool(evolutions.get(key, evo.get(key, false)))
	state["evolutions"] = evo


## 月痕上限：随月蚀循环等级动态提高。
static func moon_trace_cap(state: Dictionary) -> float:
	var levels: Dictionary = state.get("levels", {})
	return MOON_TRACE_BASE_CAP + 10.0 * float(int(levels.get("moon_trace", 0)))


static func validate(state: Dictionary) -> Array:
	var problems: Array = []
	var blades: Array = state.get("blades", [])
	var phantom_count := 0
	for blade in blades:
		if bool(blade.get("phantom", false)):
			phantom_count += 1
	if blades.size() != BLADE_COUNT + phantom_count:
		problems.append("Lappland must have four blades plus at most one phantom")
	if phantom_count > 1:
		problems.append("only one phantom blade may exist")
	var ids: Dictionary = {}
	for blade in blades:
		var id := int(blade.get("blade_id", -1))
		if id < 0 or id >= BLADE_COUNT + 1 or ids.has(id):
			problems.append("unstable or duplicate blade id")
		ids[id] = true
	if float(state.get("moon_trace", 0.0)) < 0.0 or float(state.get("moon_trace", 0.0)) > moon_trace_cap(state) + 0.001:
		problems.append("moon trace out of range")
	return problems


## 半自动目标分配：有集火指令时四刃打同一个目标，否则按序轮转自动索敌。
static func assign_targets(state: Dictionary, candidates: Array, focus_id: String) -> Array:
	var blades: Array = state.get("blades", [])
	var out: Array = []
	if blades.size() < BLADE_COUNT:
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
	if bool((state.get("evolutions", {}) as Dictionary).get("star_chase", false)) and float(state.get("chase_time", 0.0)) > 0.0:
		speed *= 0.85
	return maxf(0.4, base * speed)


## 刃痕上限：基础 8 层，深层裂痕 +2。
static func hit_streak_cap(state: Dictionary) -> int:
	var cap := HIT_STREAK_CAP_BASE
	if bool((state.get("evolutions", {}) as Dictionary).get("deep_fracture", false)):
		cap += DEEP_FRACTURE_EXTRA
	return cap


## 单刃伤害：BP × 系数 × 该刃自己的刃痕（不再拿四刃最高层数加成全队）。
## blade_id < 0 时取四刃最高层数，只用于旧口径对照。
static func blade_damage(state: Dictionary, base_power: float, blade_id: int = -1) -> float:
	var levels: Dictionary = state.get("levels", {})
	var burst := float(state.get("burst_time", 0.0)) > 0.0
	var coefficient := BURST_COEFFICIENT if burst else BLADE_COEFFICIENT
	var damage := base_power * coefficient * (1.0 + 0.12 * float(int(levels.get("blades", 0))))
	var streak := 0
	for blade in state.get("blades", []):
		if bool(blade.get("phantom", false)):
			continue
		if blade_id >= 0 and int(blade.get("blade_id", -1)) != blade_id:
			continue
		streak = maxi(streak, int(blade.get("hit_streak", 0)))
	return damage * (1.0 + HIT_STREAK_STEP * float(streak))


## 命中结算：叠该刃的刃痕、按 4 次命中建立猎印、累积月痕。
static func on_hit(state: Dictionary, blade_id: int, target_id: String, is_boss: bool = false) -> Dictionary:
	var result := {"streak": 0, "marked": false, "refreshed": false, "moon_trace": 0.0, "breaking_point": false, "moonlit_combo": false}
	var levels: Dictionary = state.get("levels", {})
	var evo: Dictionary = state.get("evolutions", {})
	var blade: Dictionary = {}
	for b in state.get("blades", []):
		if int(b.get("blade_id", -1)) == blade_id:
			blade = b
			break
	if blade.is_empty() or bool(blade.get("phantom", false)):
		# 幻刃不产生月痕、刃痕与猎印。
		return result
	var key := str(target_id)
	# 普通换目标清零；击杀转移的 50% 由 pending_streak 带入。
	if str(blade.get("last_target", "")) != key:
		blade["hit_streak"] = int(blade.get("pending_streak", 0))
		blade["pending_streak"] = 0
		blade["last_target"] = key
	var cap := hit_streak_cap(state)
	blade["hit_streak"] = mini(int(blade.get("hit_streak", 0)) + 1, cap)
	result["streak"] = int(blade["hit_streak"])
	# 猎印：同一敌人累计 4 次有效命中建立，之后命中只刷新时间，不叠层。
	var hits: Dictionary = state.get("mark_hits", {})
	state["mark_hits"] = hits
	hits[key] = int(hits.get(key, 0)) + 1
	if int(hits[key]) >= MARK_HITS:
		hits[key] = 0
		var marks: Dictionary = state.get("marks", {})
		state["marks"] = marks
		marks[key] = mark_seconds(state)
		result["marked"] = true
	elif is_marked(state, key):
		var marks2: Dictionary = state.get("marks", {})
		marks2[key] = maxf(float(marks2.get(key, 0.0)), mark_seconds(state))
		result["refreshed"] = true
		result["marked"] = true
	var full := int(blade["hit_streak"]) >= cap
	# 月下连斩：刃痕达到 6 层后追加一击，每刃每 2 秒一次。
	if bool(evo.get("moonlit_combo", false)) and int(blade["hit_streak"]) >= 6 and float(blade.get("combo_cd", 0.0)) <= 0.0:
		result["moonlit_combo"] = true
		blade["combo_cd"] = 2.0
	# 破碎临界：满层后下一击追加 0.75×BP 并清空，1.5 秒冷却。
	if bool(evo.get("breaking_point", false)) and full and float(state.get("breaking_cd", 0.0)) <= 0.0:
		result["breaking_point"] = true
		state["breaking_cd"] = 1.5
		blade["hit_streak"] = 0
		blade["last_target"] = ""
	# 月痕：命中 +1；群刃解放期间暂停获取，避免自循环。
	if float(state.get("burst_time", 0.0)) <= 0.0:
		var gain := MOON_TRACE_PER_HIT * (1.0 + 0.03 * float(int(levels.get("moon_trace", 0))))
		state["moon_trace"] = minf(float(state.get("moon_trace", 0.0)) + gain, moon_trace_cap(state))
	result["moon_trace"] = float(state["moon_trace"])
	return result


## 击杀：该刃下一目标继承 50% 层数；月痕按猎印击杀 +3 / 精英击杀 +5 结算。
static func on_kill(state: Dictionary, blade_id: int = -1, marked: bool = false, elite: bool = false) -> float:
	var levels: Dictionary = state.get("levels", {})
	if blade_id >= 0:
		for blade in state.get("blades", []):
			if int(blade.get("blade_id", -1)) != blade_id:
				continue
			blade["pending_streak"] = int(int(blade.get("hit_streak", 0)) * 0.5)
			blade["hit_streak"] = 0
			blade["last_target"] = ""
			blade["target_id"] = ""
			break
	var gain := 0.0
	if marked:
		gain += 3.0
	if elite:
		gain += 5.0
	if gain > 0.0 and float(state.get("burst_time", 0.0)) <= 0.0:
		gain *= 1.0 + 0.03 * float(int(levels.get("moon_trace", 0)))
		state["moon_trace"] = minf(float(state.get("moon_trace", 0.0)) + gain, moon_trace_cap(state))
	var evo: Dictionary = state.get("evolutions", {})
	if bool(evo.get("star_chase", false)):
		state["chase_time"] = 2.0
	if bool(evo.get("endless_chase", false)) and float(state.get("burst_time", 0.0)) > 0.0:
		state["endless_pending"] = true
	return float(state["moon_trace"])


## 猎印增伤：固定 +10%，不随等级变化。
static func mark_bonus(_state: Dictionary) -> float:
	return 0.10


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
	state["burst_hits"] = 0
	var cooldown := 12.0
	if bool(evo.get("lingering_moon", false)):
		cooldown *= 1.2
	if bool(evo.get("eternal_hunt", false)):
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
	# 额外生成第五枚限时幻刃，不改写四枚基础刃的层数与目标。
	blades.append({
		"blade_id": BLADE_COUNT,
		"target_id": "",
		"hit_streak": 0,
		"last_target": "",
		"pending_streak": 0,
		"timer": 0.0,
		"phantom": true,
	})
	state["phantom_time"] = 4.0
	(state["events"] as Array).append("phantom_blade")
	return true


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
	state["chase_time"] = maxf(0.0, float(state.get("chase_time", 0.0)) - delta)
	state["breaking_cd"] = maxf(0.0, float(state.get("breaking_cd", 0.0)) - delta)
	for blade in state.get("blades", []):
		blade["combo_cd"] = maxf(0.0, float(blade.get("combo_cd", 0.0)) - delta)
	if float(state.get("phantom_time", 0.0)) > 0.0:
		state["phantom_time"] = maxf(0.0, float(state["phantom_time"]) - delta)
		if float(state["phantom_time"]) == 0.0:
			state["blades"] = (state.get("blades", []) as Array).filter(func(blade): return not bool(blade.get("phantom", false)))
			emitted.append("phantom_expired")
	var marks: Dictionary = state.get("marks", {})
	for target_id in marks.keys():
		marks[target_id] = maxf(0.0, float(marks[target_id]) - delta)
		if float(marks[target_id]) == 0.0:
			marks.erase(target_id)
			(state.get("mark_hits", {}) as Dictionary).erase(target_id)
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


## 月蚀反噬：爆发结束时按有效命中次数结算一次范围伤害，总上限 3.0×BP。
static func backlash_damage(state: Dictionary, base_power: float) -> float:
	if not bool((state.get("evolutions", {}) as Dictionary).get("eclipse_backlash", false)):
		return 0.0
	return minf(float(state.get("burst_hits", 0)) * 0.12, 3.0) * base_power


## 无尽追逐：爆发期击杀储存一次强化，下一次出击消耗。
static func consume_endless(state: Dictionary) -> bool:
	if not bool(state.get("endless_pending", false)):
		return false
	state["endless_pending"] = false
	return true


## 幻刃伤害系数：基础刃的 35%。
const PHANTOM_COEFFICIENT := 0.35
