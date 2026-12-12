extends RefCounted

## 1.2 WP7 — 精英词缀（预案 §5.2 / §21.2）。
##
## 约束来自预案原文：
## - 精英最多同时拥有两个主要词缀；
## - 组合要过兼容表，不允许「高机动追击 + 大范围无预警爆发」、
##   不允许「持续隐身 + 无法反制的设施破坏」、不允许多个增援词缀叠加；
## - 精英的控制/减速按统一抗性走，不因词缀改规则；
## - 奖励按威胁等级配置，不因词缀数量无限叠加。
##
## 数值全是 PLACEHOLDER：预案要求「词缀倍率经实测冻结」，这里只给结构与兼容口径。

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false
const MAX_AFFIXES := 2
const MAX_TIER := 3
const MAX_REWARD_MULTIPLIER := 1.3

## tags 用来表达「数量叠加禁令」与「不可反制组合」，不靠 id 硬编码。
const AFFIXES := {
	"armored": {
		"name": "装甲外壳", "tags": ["defense"],
		"damage_taken": 0.72, "hp": 1.15, "speed": 0.95,
		"threat": 1.40, "color": "9fb4c8",
	},
	"berserk": {
		"name": "狂暴", "tags": ["burst"],
		"damage": 1.30, "speed": 1.15,
		"threat": 1.50, "color": "e2603f",
	},
	"swift": {
		"name": "迅捷", "tags": ["mobility"],
		"speed": 1.35,
		"threat": 1.35, "color": "7fd6ff",
	},
	"stealth": {
		"name": "隐匿", "tags": ["stealth"],
		"alpha": 0.55,
		"threat": 1.30, "color": "8fa0ff",
	},
	"reinforce": {
		"name": "增援", "tags": ["reinforce"],
		"adds": 2,
		"threat": 1.60, "color": "ffd05e",
	},
	"sabotage": {
		"name": "设施干扰", "tags": ["sabotage"],
		"pad_radius": 260.0, "pad_pressure": 0.25,
		"threat": 1.50, "color": "c78bff",
	},
}

## 预案点名的两类禁止组合；「多个增援」由 tags 里 reinforce 只允许一个来兜。
const FORBIDDEN_PAIRS := [
	["berserk", "swift"],
	["stealth", "sabotage"],
]


static func ids() -> Array:
	var out: Array = AFFIXES.keys()
	out.sort()
	return out


static func has(id: String) -> bool:
	return AFFIXES.has(id)


static func tags_of(id: String) -> Array:
	if not AFFIXES.has(id):
		return []
	return (AFFIXES[id] as Dictionary).get("tags", [])


static func name_of(id: String) -> String:
	if not AFFIXES.has(id):
		return id
	return str((AFFIXES[id] as Dictionary).get("name", id))


## 两个词缀能否同时存在：不能重复、不能撞同一组 reinforce、不能落在禁配表里。
static func compatible(a: String, b: String) -> bool:
	if a == b or not AFFIXES.has(a) or not AFFIXES.has(b):
		return false
	for pair in FORBIDDEN_PAIRS:
		if (a == str(pair[0]) and b == str(pair[1])) or (a == str(pair[1]) and b == str(pair[0])):
			return false
	var a_tags: Array = tags_of(a)
	var b_tags: Array = tags_of(b)
	if a_tags.has("reinforce") and b_tags.has("reinforce"):
		return false
	return true


## 一组词缀是否合法；返回问题清单，空数组即通过。
static func validate(list: Array) -> Array:
	var problems: Array = []
	if list.size() > MAX_AFFIXES:
		problems.append("too many affixes: %d" % list.size())
	var seen: Dictionary = {}
	for id in list:
		var key := str(id)
		if not AFFIXES.has(key):
			problems.append("unknown affix: " + key)
			continue
		if seen.has(key):
			problems.append("duplicate affix: " + key)
		seen[key] = true
	for i in range(list.size()):
		for j in range(i + 1, list.size()):
			var a := str(list[i])
			var b := str(list[j])
			if AFFIXES.has(a) and AFFIXES.has(b) and not compatible(a, b):
				problems.append("incompatible pair: %s + %s" % [a, b])
	return problems


static func _next(state: Dictionary) -> float:
	var value: int = int(state.get("state", 1))
	var nxt: int = (value * 1103515245 + 12345) & 0x7fffffff
	state["state"] = nxt
	return float(nxt) / 2147483647.0


## 确定性抽取：同 state 必得同结果，供固定种子回放与回归复用。
## 精英词缀统一按「先抽一个，再抽一个合法搭档」走，抽不到合法搭档就停在一个。
static func roll(state: Dictionary, pool: Array = [], min_count: int = 1) -> Array:
	var candidates: Array = ids() if pool.is_empty() else pool.duplicate()
	candidates.sort()
	var out: Array = []
	var want: int = clampi(min_count if min_count > 0 else 1, 1, MAX_AFFIXES)
	if _next(state) >= 0.45:
		want = MAX_AFFIXES if want < MAX_AFFIXES else want
	for _slot in range(want):
		var open: Array = []
		for id in candidates:
			var ok := true
			for chosen in out:
				if not compatible(str(id), str(chosen)):
					ok = false
					break
			if ok:
				open.append(id)
		if open.is_empty():
			break
		out.append(str(open[int(_next(state) * float(open.size()))]))
	return out


## 组合后的运行时修正值。奖励倍率只按 tier 走，不按词缀个数累加。
static func modifiers(list: Array) -> Dictionary:
	var out := {
		"speed": 1.0, "hp": 1.0, "damage": 1.0, "damage_taken": 1.0,
		"alpha": 1.0, "adds": 0, "pad_pressure": 0.0, "pad_radius": 0.0,
		"threat": 1.0, "tier": 0, "names": [],
	}
	for id in list:
		var key := str(id)
		if not AFFIXES.has(key):
			continue
		var spec: Dictionary = AFFIXES[key]
		out["speed"] = float(out["speed"]) * float(spec.get("speed", 1.0))
		out["hp"] = float(out["hp"]) * float(spec.get("hp", 1.0))
		out["damage"] = float(out["damage"]) * float(spec.get("damage", 1.0))
		out["damage_taken"] = float(out["damage_taken"]) * float(spec.get("damage_taken", 1.0))
		out["alpha"] = minf(float(out["alpha"]), float(spec.get("alpha", 1.0)))
		out["adds"] = int(out["adds"]) + int(spec.get("adds", 0))
		out["pad_pressure"] = maxf(float(out["pad_pressure"]), float(spec.get("pad_pressure", 0.0)))
		out["pad_radius"] = maxf(float(out["pad_radius"]), float(spec.get("pad_radius", 0.0)))
		out["threat"] = float(out["threat"]) * float(spec.get("threat", 1.0))
		(out["names"] as Array).append(str(spec.get("name", key)))
	out["tier"] = tier(list)
	out["threat"] = minf(float(out["threat"]), 2.6)
	return out


## 威胁等级：0 词缀=1，1 个=2，2 个=3。奖励按等级给，不按词缀硬度继续加分。
static func tier(list: Array) -> int:
	return clampi(list.size() + 1, 1, MAX_TIER)


static func reward_multiplier(list: Array) -> float:
	match tier(list):
		3:
			return MAX_REWARD_MULTIPLIER
		2:
			return 1.15
		_:
			return 1.0


static func label(list: Array) -> String:
	if list.is_empty():
		return "无词缀"
	var names: Array = []
	for id in list:
		names.append(name_of(str(id)))
	return " / ".join(names)


## 兼容表自检：任何禁配对都不能通过；供回归直接调用。
static func compatibility_report() -> Dictionary:
	var checked := 0
	var failures: Array = []
	var all := ids()
	for i in range(all.size()):
		for j in range(all.size()):
			var a := str(all[i])
			var b := str(all[j])
			checked += 1
			var ok := compatible(a, b)
			if a == b and ok:
				failures.append("self pair allowed: " + a)
			for pair in FORBIDDEN_PAIRS:
				var forbidden: bool = (a == str(pair[0]) and b == str(pair[1])) or (a == str(pair[1]) and b == str(pair[0]))
				if forbidden and ok:
					failures.append("forbidden pair allowed: %s + %s" % [a, b])
	return {"checked": checked, "failures": failures}
