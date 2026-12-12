extends RefCounted

## 1.2 佩施塔：唯一旅伴的形态、承伤、雪恨与召回状态机（纯数据层）。
##
## 规则来源：预案 98.5 / 98.7 / 98.8 / 98.9。核心约束：
##   - 伙伴实体数量只能是 0 或 1，任何时刻不得复制；
##   - 三形态共享同一份生命、雪恨与冷却，切换不重置；
##   - 单次承伤上限 = 伙伴最大生命的 15%；
##   - 伙伴被打败进入休眠，必须消耗雪恨召回，召回后回到守誓形态。
## 本文件不创建 Node、不绘制；main.gd 只负责把等级与进化传进来并驱动表现层。

const FORMS: Array = ["guard", "lure", "hunt"]
const FORM_GUARD := "guard"
const FORM_LURE := "lure"
const FORM_HUNT := "hunt"

## R8：数值一律读 HeroSpec，不再在本文件复制一份。
const SPEC := preload("res://core/hero_spec_1_2.gd")
const _DEFAULTS := SPEC.COMPANION_DEFAULTS
const _PESCHTA := SPEC.BALANCE["peschta"]

const TRANSFER_BASE := _DEFAULTS["transfer_ratio"]
const TRANSFER_CAP_RATIO := _DEFAULTS["transfer_cap_ratio"]
const RECALL_BASE_COST := _DEFAULTS["recall_cost"]
const RECALL_MIN_COST := 35
const RECALL_HP_RATIO := _DEFAULTS["recall_hp_ratio"]
const RECALL_HP_CAP := _DEFAULTS["recall_hp_cap_ratio"]
const COMPANION_HP_RATIO := _DEFAULTS["max_hp_ratio"]
const RESOURCE_BASE_CAP := _DEFAULTS["resource_cap"]
const RESOURCE_PER_100_DAMAGE := _DEFAULTS["resource_per_100_damage"]
const LURE_BASE_RADIUS := 120.0
const MARK_BASE_SECONDS := 4.0
const ATTACK_BASE_INTERVAL := _PESCHTA["companion_attack_interval"]
const ATTACK_BASE_COEFFICIENT := _PESCHTA["companion_attack_coefficient"]
const VOW_STACK_MAX := 3
const VOW_STACK_REDUCTION := 0.04
const CYCLE_BONUS_RESOURCE := 6.0
## 完整形态循环的基础雪恨（规格 2.6：+8），冬林终曲在此之上再加 6/12/18。
const CYCLE_BASE_RESOURCE := 8.0
## 雪恨来源：伙伴每造成 100 点有效伤害 +2（规格 2.6）。
const COMPANION_DAMAGE_RESOURCE := 2.0
## 替我受难：伙伴承伤 +20%。
const SUFFER_DAMAGE_TAKEN := 1.2
## 守誓形态的守护冲击：3.5 秒一次，0.70×BP，100 px。
const GUARD_SHOCK_COOLDOWN := 3.5
const GUARD_SHOCK_RADIUS := 100.0
const GUARD_SHOCK_COEFFICIENT := 0.70
## 被守护冲击命中的「守誓仇敌」标记时长。
const VOW_ENEMY_SECONDS := 4.0
## 长存之影：召回后 3 秒减伤 20%。
const RECALL_SHIELD_SECONDS := 3.0
const RECALL_SHIELD_REDUCTION := 0.20
## 雪恨用途：血色反击 30 点 / 2.0×BP；猎杀强化 25 点 / 4 秒 +35% 攻速 +20% 伤害。
const COUNTER_COST := 30.0
const COUNTER_COEFFICIENT := 2.0
const HUNT_BOOST_COST := 25.0
const HUNT_BOOST_SECONDS := 4.0
const HUNT_BOOST_HASTE := 1.35
const HUNT_BOOST_DAMAGE := 1.20
## 迷雾林：普通敌人 15% / 精英 5% 减速，Boss 只吃标记不吃减速。
const MIST_SLOW_NORMAL := 0.15
const MIST_SLOW_ELITE := 0.05
const MIST_SECONDS := 2.0
const HUNT_STACK_MAX := 5
const HUNT_STACK_STEP := 0.04
const HUNT_SPEED_BONUS := 1.2
const CYCLE_SECONDS := 6.0


static func create(hero_max_hp: float, levels: Dictionary = {}, evolutions: Dictionary = {}) -> Dictionary:
	var lv := {
		"vow_guard": int(levels.get("vow_guard", 0)),
		"lure_path": int(levels.get("lure_path", 0)),
		"thorn_hunt": int(levels.get("thorn_hunt", 0)),
		"blood_echo": int(levels.get("blood_echo", 0)),
		"nameless_vessel": int(levels.get("nameless_vessel", 0)),
		"winter_finale": int(levels.get("winter_finale", 0)),
	}
	var evo := {
		"unbroken_vow": bool(evolutions.get("unbroken_vow", false)),
		"last_companion": bool(evolutions.get("last_companion", false)),
		"red_fruit_lure": bool(evolutions.get("red_fruit_lure", false)),
		"mistwood": bool(evolutions.get("mistwood", false)),
		"splintering_bough": bool(evolutions.get("splintering_bough", false)),
		"pack_hunt": bool(evolutions.get("pack_hunt", false)),
		"resentment_blade": bool(evolutions.get("resentment_blade", false)),
		"hundred_grudges": bool(evolutions.get("hundred_grudges", false)),
		"enduring_shadow": bool(evolutions.get("enduring_shadow", false)),
		"suffer_for_me": bool(evolutions.get("suffer_for_me", false)),
		"threefold_rotation": bool(evolutions.get("threefold_rotation", false)),
		"winter_hunt": bool(evolutions.get("winter_hunt", false)),
	}
	var max_hp := maxf(1.0, hero_max_hp) * (COMPANION_HP_RATIO + 0.15 * float(lv["vow_guard"]) + 0.20 * float(lv["nameless_vessel"]))
	return {
		"schema_version": 1,
		"entity_count": 1,
		"form": FORM_GUARD,
		"hp": max_hp,
		"max_hp": max_hp,
		"resource": 0.0,
		"resource_cap": RESOURCE_BASE_CAP + 15.0 * float(lv["blood_echo"]),
		"dormant": false,
		"recall_lock": false,
		"vow_stacks": 0,
		"guard_credit": 0.0,
		"hunt_stacks": 0,
		"cycle_progress": 0,
		"completed_cycles": 0,
		"attack_timer": 0.0,
		"hit_counter": 0,
		"pending_thorn": false,
		"pending_finale": false,
		"levels": lv,
		"evolutions": evo,
		"events": [],
	}


static func validate(c: Dictionary) -> Array:
	var problems: Array = []
	var count := int(c.get("entity_count", -1))
	if count != 0 and count != 1:
		problems.append("companion entity count must be 0 or 1")
	if not FORMS.has(str(c.get("form", ""))):
		problems.append("unknown companion form")
	if float(c.get("hp", -1.0)) < 0.0 or float(c.get("hp", 0.0)) > float(c.get("max_hp", 0.0)):
		problems.append("companion hp out of range")
	if bool(c.get("dormant", false)) and count != 0:
		problems.append("dormant companion must have no entity")
	if not bool(c.get("dormant", true)) and count != 1:
		problems.append("active companion must have exactly one entity")
	if int(c.get("vow_stacks", 0)) < 0 or int(c.get("vow_stacks", 0)) > VOW_STACK_MAX:
		problems.append("vow stacks out of range")
	if float(c.get("resource", 0.0)) < 0.0 or float(c.get("resource", 0.0)) > resource_cap(c) + 0.001:
		problems.append("resource out of range")
	return problems


## 玩家主动指定形态：不重置生命、雪恨、冷却；休眠或实体异常时拒绝并返回 false，
## 由调用方给出「伙伴休眠」提示，不能静默吞掉输入。
static func set_form(c: Dictionary, form: String) -> bool:
	if not FORMS.has(form):
		return false
	if bool(c.get("dormant", false)) or int(c.get("entity_count", 0)) != 1:
		return false
	if str(c.get("form", FORM_GUARD)) == form:
		return false
	c["form"] = form
	(c["events"] as Array).append("form_changed")
	return true


## 形态切换：守誓 → 引猎 → 猎杀 → 守誓。生命、雪恨、冷却都不重置。
static func cycle_form(c: Dictionary) -> String:
	if bool(c.get("dormant", false)) or int(c.get("entity_count", 0)) != 1:
		return str(c.get("form", FORM_GUARD))
	var idx: int = FORMS.find(str(c["form"]))
	c["form"] = FORM_GUARD if idx < 0 else str(FORMS[(idx + 1) % FORMS.size()])
	c["cycle_progress"] = (int(c.get("cycle_progress", 0)) + 1) % FORMS.size()
	if int(c["cycle_progress"]) == 0:
		c["completed_cycles"] = int(c.get("completed_cycles", 0)) + 1
		# 冬林终曲：完整循环回血恨。
		var cycle_levels: Dictionary = c.get("levels", {})
		var winter_level := int(cycle_levels.get("winter_finale", 0))
		add_resource(c, CYCLE_BASE_RESOURCE + CYCLE_BONUS_RESOURCE * float(winter_level))
		# 三相轮转：完整一圈后，伙伴下一次猎杀 200%（由 consume_rotation_bonus 消耗）。
		# 这里必须置位，否则该进化永远不生效。
		if bool((c.get("evolutions", {}) as Dictionary).get("threefold_rotation", false)):
			c["rotation_pending"] = true
		(c["events"] as Array).append("full_cycle_complete")
	(c["events"] as Array).append("form_changed")
	return str(c["form"])


## 守誓承伤：主伤害路径唯一入口（R1）。
##
## 玩家生命是整数点数，伙伴生命是浮点；直接 floor(amount × ratio) 会让
## 1 点伤害的杂兵攻击永远转移 0。这里用「承伤额度」做整数转移：
##   - 每次受击先把 amount × ratio 记入 guard_credit，按上限截断；
##   - 只有攒满 1 点才从玩家身上扣，差额留在 credit 里，下一击继续；
##   - 伙伴的减伤从 credit 里消耗（dealt 小于移走的点数），因此不会出现
##     「伙伴少扣、玩家照扣、伤害凭空消失」；
##   - 雪恨按伙伴实际承受的 dealt 结算，同一事件只结算一次。
static func absorb_player_damage(c: Dictionary, amount: int, player_hp_ratio: float) -> Dictionary:
	var result := {"to_player": maxi(amount, 0), "to_companion": 0.0, "moved": 0}
	if amount <= 0 or bool(c.get("dormant", false)) or int(c.get("entity_count", 0)) != 1:
		return result
	if str(c.get("form", FORM_GUARD)) != FORM_GUARD:
		return result
	var cap: float = float(c["max_hp"]) * TRANSFER_CAP_RATIO
	var credit: float = minf(float(c.get("guard_credit", 0.0)) + float(amount) * transfer_ratio(c, player_hp_ratio), cap)
	var moved := clampi(int(floor(credit)), 0, amount)
	if moved <= 0 or float(c["hp"]) <= 0.0:
		c["guard_credit"] = maxf(credit, 0.0)
		return result
	var dealt: float = minf(float(moved) * (1.0 - vow_reduction(c)) * damage_taken_multiplier(c), float(c["hp"]))
	# 未消耗的额度留到下一次受击，保证长期比例正确。
	c["guard_credit"] = maxf(credit - dealt, 0.0)
	c["hp"] = maxf(float(c["hp"]) - dealt, 0.0)
	result["moved"] = moved
	result["to_companion"] = dealt
	result["to_player"] = amount - moved
	add_resource(c, dealt * float(RESOURCE_PER_100_DAMAGE) / 100.0)
	if bool((c.get("evolutions", {}) as Dictionary).get("unbroken_vow", false)) and dealt > 0.0:
		c["vow_stacks"] = mini(int(c.get("vow_stacks", 0)) + 1, VOW_STACK_MAX)
	if float(c["hp"]) <= 0.0:
		c["dormant"] = true
		c["entity_count"] = 0
		c["vow_stacks"] = 0
		c["guard_credit"] = 0.0
		(c["events"] as Array).append("companion_dormant")
	return result


## 形态轮转：守誓 → 引猎 → 猎杀。返回是否完成一整圈（用于共鸣）。
static func auto_cycle(c: Dictionary) -> bool:
	if bool(c.get("dormant", false)) or int(c.get("entity_count", 0)) != 1:
		return false
	var before := int(c.get("completed_cycles", 0))
	cycle_form(c)
	return int(c.get("completed_cycles", 0)) > before


## 守誓承伤比例：基础 50%，白枝守誓每级 +5 个百分点；
## 最后的同行者（低血）与替我受难（更低血）提供额外百分点。
static func transfer_ratio(c: Dictionary, player_hp_ratio: float) -> float:
	var levels: Dictionary = c.get("levels", {})
	var evo: Dictionary = c.get("evolutions", {})
	var ratio := TRANSFER_BASE + 0.05 * float(int(levels.get("vow_guard", 0)))
	if bool(evo.get("last_companion", false)) and player_hp_ratio < 0.25:
		ratio += 0.20
	if bool(evo.get("suffer_for_me", false)) and player_hp_ratio < 0.5:
		ratio += 0.15
	return clampf(ratio, 0.0, 0.95)


## 伤害承接：先按比例分流，再按伙伴最大生命的 15% 截断；
## 同一笔伤害不会先完整打玩家再额外扣伙伴。
static func absorb_damage(c: Dictionary, incoming: float, player_hp_ratio: float) -> Dictionary:
	var result := {"to_player": maxf(incoming, 0.0), "to_companion": 0.0, "capped": false, "stacked": 0}
	if bool(c.get("dormant", false)) or incoming <= 0.0 or str(c.get("form", "")) != FORM_GUARD:
		return result
	var wanted: float = incoming * transfer_ratio(c, player_hp_ratio)
	var cap: float = float(c["max_hp"]) * TRANSFER_CAP_RATIO
	var transferred: float = minf(wanted, cap)
	transferred = minf(transferred, float(c["hp"]))
	result["to_companion"] = transferred
	result["to_player"] = incoming - transferred
	result["capped"] = wanted > cap
	damage_companion(c, transferred)
	# 守誓承伤按实际承接伤害结算雪恨。
	add_resource(c, float(int(transferred / 100.0)) * RESOURCE_PER_100_DAMAGE)
	# 不破之约：每次有效承伤叠一层守誓，伙伴受伤降低 4%。
	if bool((c.get("evolutions", {}) as Dictionary).get("unbroken_vow", false)) and transferred > 0.0:
		var stacks: int = mini(int(c.get("vow_stacks", 0)) + 1, VOW_STACK_MAX)
		c["vow_stacks"] = stacks
		result["stacked"] = stacks
	return result


## 守誓层数提供的减伤（不破之约）。
static func vow_reduction(c: Dictionary) -> float:
	if not bool((c.get("evolutions", {}) as Dictionary).get("unbroken_vow", false)):
		return 0.0
	return VOW_STACK_REDUCTION * float(int(c.get("vow_stacks", 0)))


## 替我受难：伙伴受到的伤害放大 20%。只放大伙伴自身承伤，不改玩家承担部分。
static func damage_taken_multiplier(c: Dictionary) -> float:
	var multiplier := 1.0
	if bool((c.get("evolutions", {}) as Dictionary).get("suffer_for_me", false)):
		multiplier *= SUFFER_DAMAGE_TAKEN
	if float(c.get("recall_shield_time", 0.0)) > 0.0:
		multiplier *= 1.0 - RECALL_SHIELD_REDUCTION
	return multiplier


## 雪恨来源：伙伴每 100 点有效伤害 +2（追加伤害不重复计入，由调用点保证）。
static func resource_from_companion_damage(dealt: float) -> float:
	return maxf(dealt, 0.0) * COMPANION_DAMAGE_RESOURCE / 100.0


## 敌人直接指定伙伴为目标的伤害：不经过承伤转移，也不二次作用于玩家。
static func damage_companion(c: Dictionary, amount: float) -> Dictionary:
	var result := {"applied": 0.0, "dormant": bool(c.get("dormant", false))}
	if bool(c.get("dormant", false)) or amount <= 0.0:
		return result
	var reduced := amount * (1.0 - vow_reduction(c)) * damage_taken_multiplier(c)
	var dealt: float = minf(reduced, float(c["hp"]))
	c["hp"] = maxf(float(c["hp"]) - dealt, 0.0)
	result["applied"] = dealt
	if float(c["hp"]) <= 0.0:
		c["dormant"] = true
		c["entity_count"] = 0
		c["vow_stacks"] = 0
		(c["events"] as Array).append("companion_dormant")
		result["dormant"] = true
	return result


## 资源上限：随血色回响等级动态提高，升级后立刻生效。
static func resource_cap(c: Dictionary) -> float:
	var levels: Dictionary = c.get("levels", {})
	return RESOURCE_BASE_CAP + 15.0 * float(int(levels.get("blood_echo", 0)))


static func add_resource(c: Dictionary, amount: float) -> float:
	var cap := resource_cap(c)
	c["resource"] = clampf(float(c.get("resource", 0.0)) + amount, 0.0, cap)
	return float(c["resource"])


static func recall_cost(c: Dictionary) -> int:
	var levels: Dictionary = c.get("levels", {})
	return maxi(RECALL_BASE_COST - 5 * int(levels.get("nameless_vessel", 0)), RECALL_MIN_COST)


## 召回：只在休眠且雪恨足够时生效；防重复输入；召回后回到守誓形态。
static func recall(c: Dictionary) -> bool:
	if not bool(c.get("dormant", false)) or bool(c.get("recall_lock", false)) or int(c.get("entity_count", 0)) != 0:
		return false
	var cost := recall_cost(c)
	if float(c.get("resource", 0.0)) < float(cost):
		return false
	c["resource"] = float(c["resource"]) - float(cost)
	var levels: Dictionary = c.get("levels", {})
	var ratio: float = minf(RECALL_HP_RATIO + 0.10 * float(int(levels.get("nameless_vessel", 0))), RECALL_HP_CAP)
	c["hp"] = float(c["max_hp"]) * ratio
	if bool((c.get("evolutions", {}) as Dictionary).get("enduring_shadow", false)):
		c["hp"] = minf(float(c["hp"]) + float(c["max_hp"]) * 0.10, float(c["max_hp"]) * RECALL_HP_CAP)
	c["dormant"] = false
	c["entity_count"] = 1
	if bool((c.get("evolutions", {}) as Dictionary).get("enduring_shadow", false)):
		c["recall_shield_time"] = RECALL_SHIELD_SECONDS
	c["form"] = FORM_GUARD
	c["cycle_progress"] = 0
	c["recall_lock"] = true
	(c["events"] as Array).append("companion_recalled")
	return true


## 伙伴攻击：伤害与间隔都吃荆棘猎手等级；猎杀形态再加攻速与追猎层。
static func attack_damage(c: Dictionary, base_power: float) -> float:
	var levels: Dictionary = c.get("levels", {})
	var damage := base_power * ATTACK_BASE_COEFFICIENT * (1.0 + 0.15 * float(int(levels.get("thorn_hunt", 0))))
	if str(c.get("form", "")) == FORM_HUNT:
		damage *= 1.0 + HUNT_STACK_STEP * float(int(c.get("hunt_stacks", 0)))
	if float(c.get("hunt_boost_time", 0.0)) > 0.0:
		damage *= HUNT_BOOST_DAMAGE
	return damage


static func attack_interval(c: Dictionary) -> float:
	var levels: Dictionary = c.get("levels", {})
	var interval := maxf(0.5, ATTACK_BASE_INTERVAL - 0.10 * float(int(levels.get("thorn_hunt", 0))))
	if str(c.get("form", "")) == FORM_HUNT:
		interval /= HUNT_SPEED_BONUS
	if float(c.get("hunt_boost_time", 0.0)) > 0.0:
		interval /= HUNT_BOOST_HASTE
	return interval


## 猎杀形态连续命中同一目标累计追猎层；击杀后保留 50%。
static func register_hunt_hit(c: Dictionary) -> int:
	if str(c.get("form", "")) != FORM_HUNT or bool(c.get("dormant", false)):
		return int(c.get("hunt_stacks", 0))
	c["hunt_stacks"] = mini(int(c.get("hunt_stacks", 0)) + 1, HUNT_STACK_MAX)
	return int(c["hunt_stacks"])


static func on_kill(c: Dictionary) -> void:
	c["hunt_stacks"] = int(int(c.get("hunt_stacks", 0)) * 0.5)


static func heal_companion(c: Dictionary, amount: float) -> float:
	if bool(c.get("dormant", false)) or amount <= 0.0:
		return 0.0
	var before := float(c["hp"])
	c["hp"] = minf(float(c["hp"]) + amount, float(c["max_hp"]))
	return float(c["hp"]) - before


static func lure_radius(c: Dictionary) -> float:
	return LURE_BASE_RADIUS + 15.0 * float(int((c.get("levels", {}) as Dictionary).get("lure_path", 0)))


static func mark_seconds(c: Dictionary) -> float:
	return MARK_BASE_SECONDS + 1.0 * float(int((c.get("levels", {}) as Dictionary).get("lure_path", 0)))


## 休眠期间的自然恢复：不灭之影让效率 +50%。
static func dormant_regen(c: Dictionary, delta: float) -> float:
	if not bool(c.get("dormant", false)):
		return 0.0
	var rate := 2.0
	if bool((c.get("evolutions", {}) as Dictionary).get("enduring_shadow", false)):
		rate *= 1.5
	return add_resource(c, rate * delta)


## 裂枝：每第三次有效攻击标记一次追加穿刺。
static func consume_thorn(c: Dictionary) -> bool:
	if not bool((c.get("evolutions", {}) as Dictionary).get("splintering_bough", false)):
		return false
	c["hit_counter"] = int(c.get("hit_counter", 0)) + 1
	if int(c["hit_counter"]) % 3 == 0:
		c["hit_counter"] = 0
		return true
	return false


## 百怨归林：雪恨达到 100 时自动消耗 30 点触发一次范围爆发。
static func try_grudge_burst(c: Dictionary) -> bool:
	if not bool((c.get("evolutions", {}) as Dictionary).get("hundred_grudges", false)):
		return false
	if float(c.get("resource", 0.0)) < 100.0:
		return false
	c["resource"] = float(c["resource"]) - 30.0
	(c["events"] as Array).append("grudge_burst")
	return true


## 终曲/百怨是否可主动释放（HUD 按钮亮起条件）。
static func finale_ready(c: Dictionary) -> bool:
	return bool((c.get("evolutions", {}) as Dictionary).get("winter_hunt", false)) and float(c.get("resource", 0.0)) >= 60.0 and not bool(c.get("dormant", false))


static func grudge_ready(c: Dictionary) -> bool:
	return bool((c.get("evolutions", {}) as Dictionary).get("hundred_grudges", false)) and float(c.get("resource", 0.0)) >= 100.0 and not bool(c.get("dormant", false))


## 积怨成刃：雪恨达到 50 时飞刃获得一次额外穿透。
static func thorn_pierce(c: Dictionary) -> int:
	if bool((c.get("evolutions", {}) as Dictionary).get("resentment_blade", false)) and float(c.get("resource", 0.0)) >= 50.0:
		return 2
	return 1


## 血色反击：消耗 30 雪恨，本体发动一次 2.0×BP 范围反击。
static func counter_ready(c: Dictionary) -> bool:
	return not bool(c.get("dormant", false)) and float(c.get("resource", 0.0)) >= COUNTER_COST


static func try_blood_counter(c: Dictionary) -> bool:
	if not counter_ready(c):
		return false
	c["resource"] = float(c["resource"]) - COUNTER_COST
	(c["events"] as Array).append("blood_counter")
	return true


## 猎杀强化：消耗 25 雪恨，伙伴 4 秒内 +35% 攻速、+20% 伤害。
static func hunt_boost_ready(c: Dictionary) -> bool:
	return not bool(c.get("dormant", false)) and float(c.get("resource", 0.0)) >= HUNT_BOOST_COST


static func try_hunt_boost(c: Dictionary) -> bool:
	if not hunt_boost_ready(c):
		return false
	c["resource"] = float(c["resource"]) - HUNT_BOOST_COST
	c["hunt_boost_time"] = HUNT_BOOST_SECONDS
	(c["events"] as Array).append("hunt_boost")
	return true


## 每帧推进临时增益；休眠时不倒计时（休眠期间不产生战斗增益）。
static func tick_boosts(c: Dictionary, delta: float) -> void:
	if bool(c.get("dormant", false)):
		return
	c["hunt_boost_time"] = maxf(0.0, float(c.get("hunt_boost_time", 0.0)) - delta)
	c["recall_shield_time"] = maxf(0.0, float(c.get("recall_shield_time", 0.0)) - delta)


## 冬日狩猎：消耗 60 雪恨触发一次终曲。
static func try_finale(c: Dictionary) -> bool:
	if not bool((c.get("evolutions", {}) as Dictionary).get("winter_hunt", false)):
		return false
	if float(c.get("resource", 0.0)) < 60.0:
		return false
	c["resource"] = float(c["resource"]) - 60.0
	c["pending_finale"] = true
	(c["events"] as Array).append("winter_finale")
	return true


## 三相轮转：完成一次完整循环后，伙伴下一次猎杀造成 200% 伤害。
static func consume_rotation_bonus(c: Dictionary) -> bool:
	if not bool((c.get("evolutions", {}) as Dictionary).get("threefold_rotation", false)):
		return false
	if int(c.get("completed_cycles", 0)) > 0 and bool(c.get("rotation_pending", false)):
		c["rotation_pending"] = false
		return true
	return false
