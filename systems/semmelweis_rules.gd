extends RefCounted

## 1.2 塞梅尔维斯角色重做 — 唯一数值规则模块。
##
## 依据《PixelSurvivor｜塞梅尔维斯角色全面重做规格》（§2–§6、§9、§10-P0）：
##  - 运行时、升级卡预览、角色图鉴必须调用同一份规则，禁止各自复制公式；
##  - HP / Blood / Missing HP(H) 三种数值严格分离，任何治疗不产血、任何血液不恢复 HP；
##  - 六分支沿用 Lv1-10、Lv3 双选进化、Lv5/Lv10 成长节点；
##  - 分支伤害统一 B(n) = P × (1 + 0.12×max(n-1,0) + 0.20×floor(n/5))。
##
## 全部为静态函数，无状态、无节点依赖，便于 main.gd / skill_text.gd / 回归共用。

const SCHEMA_VERSION := 1

const BRANCHES := {
	"coagulation": {"name": "凝血武装", "role": "基础远程攻击、穿透、侧向齐射与精英/Boss 对策"},
	"red_domain": {"name": "血红之域", "role": "自动支付生命开启领域、周期范围脉冲、领域范围与持续时间"},
	"circulation": {"name": "血液循环", "role": "有效命中与击杀产生 Blood，血液收益倍率成长（不提供 HP 治疗）"},
	"sacrifice": {"name": "献血契约", "role": "领域支付风险、低生命领域增伤、领域结束恢复条件"},
	"spreading": {"name": "鲜血共鸣", "role": "血术阵、领域内外铺场与缺失生命比例转化"},
	"finale": {"name": "终末血宴", "role": "领域关闭时的范围终结爆发、领域击杀兑现、低生命风险收益"},
}

const EVOLUTIONS := {
	"coagulation": {
		"evo_twin_clot": {"name": "双生凝血", "note": "额外一枚 70% 伤害飞弹；不产血、不铺阵、不递归"},
		"evo_deep_clot": {"name": "深层凝结", "note": "穿透 +2；对精英/Boss +20%，与 Lv7 的 +8% 分属独立乘区"},
	},
	"red_domain": {
		"evo_broad_rite": {"name": "广域仪式", "note": "半径 +25%，脉冲伤害 ×0.90"},
		"evo_high_pulse": {"name": "高压脉冲", "note": "脉冲伤害 ×1.25，半径 ×0.90"},
	},
	"circulation": {
		"evo_fast_cycle": {"name": "快速循环", "note": "命中血液 +2，单目标冷却固定 0.50 秒"},
		"evo_precise_bleed": {"name": "精准采血", "note": "精英/Boss 击杀额外 +8 Blood，再统一乘循环倍率"},
	},
	"sacrifice": {
		"evo_blood_pact": {"name": "血契回响", "note": "终结爆发命中至少 5 名敌人时保证恢复 1 HP，不叠第二次"},
		"evo_danger_bloom": {"name": "危境盛放", "note": "低生命领域伤害额外 +20 个百分点；取消全部领域结束恢复与 Lv7 血液返还"},
	},
	"spreading": {
		"evo_chain_rune": {"name": "连锁术阵", "note": "向 220 px 内最近未命中目标追加 55% 术阵伤害，不铺阵、不产血、不递归"},
		"evo_blood_pool": {"name": "持续血池", "note": "术阵后 1.5 秒血池，半径 80%，每 0.5 秒结算，每敌至多 3 次，单次 25%"},
	},
	"finale": {
		"evo_execution_feast": {"name": "处决盛宴", "note": "普通敌人 HP≤50% 时 ×1.35；Boss 额外 ×1.10"},
		"evo_aftershock_finale": {"name": "余震终章", "note": "0.8 秒后余震，半径 70%、伤害 45%，不再触发回血/产血/余震"},
	},
}

const BLOOD_MAX := 100.0
const DOMAIN_COST_HP := 1
const DOMAIN_DURATION_BASE := 8.5
const DOMAIN_DURATION_CAP := 11.5
const DOMAIN_RADIUS_BASE := 145.0
const PULSE_COEFF := 0.44
const FINALE_COEFF := 2.15
const FINALE_RADIUS_BASE := 150.0
const RUNE_RADIUS_BASE := 38.0
const RUNE_COEFF := 0.35
const RUNE_DELAY := 0.45
const RUNE_BURST_CAP := 5
const RUNE_OUTSIDE_CAP := 8
const RUNE_OUTSIDE_DAMAGE := 0.55
const RUNE_OUTSIDE_RADIUS := 0.85
const RUNE_OUTSIDE_INTERVAL := 1.6
const BLOOD_PACT_HITS := 5
const FIRST_DOMAIN_EXTRA_KILLS := 20
const RECOVERY_CAP := 2

## 献血契约低生命增伤（百分点累计），Lv1-10。
const LOW_HP_BONUS := [0.02, 0.10, 0.12, 0.12, 0.12, 0.22, 0.22, 0.22, 0.28, 0.30]
const DANGER_BLOOM_EXTRA := 0.20
const LOW_HP_CAP := 0.50

## 鲜血共鸣：系数与上限按等级分段（规格 §4.5）。
const RESONANCE_COEF := [0.18, 0.18, 0.24, 0.24, 0.24, 0.30, 0.30, 0.30, 0.36, 0.36]
const RESONANCE_CAP := [0.10, 0.15, 0.15, 0.20, 0.20, 0.20, 0.20, 0.20, 0.20, 0.30]


static func branch_mult(level: int, power: float) -> float:
	var n := maxi(level, 0)
	return power * (1.0 + 0.12 * float(maxi(n - 1, 0)) + 0.20 * float(n / 5))


## 单一倍率表：便于升级卡直接展示 Lv1-10。
static func mult_table() -> Array:
	var out: Array = []
	for n in range(1, 11):
		out.append(branch_mult(n, 1.0))
	return out


static func missing_hp_ratio(current_hp: float, max_hp: float) -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(1.0 - current_hp / max_hp, 0.0, 1.0)


static func is_low_hp(current_hp: float, max_hp: float) -> bool:
	return missing_hp_ratio(current_hp, max_hp) >= (1.0 - LOW_HP_CAP) - 0.0001


## 献血契约低生命增伤：只作用于领域脉冲与终末血宴。
static func low_hp_multiplier(sacrifice_level: int, current_hp: float, max_hp: float, has_danger_bloom: bool) -> float:
	if not is_low_hp(current_hp, max_hp):
		return 1.0
	var bonus := float(LOW_HP_BONUS[clampi(sacrifice_level, 1, 10) - 1]) if sacrifice_level > 0 else 0.0
	if has_danger_bloom:
		bonus += DANGER_BLOOM_EXTRA
	return 1.0 + minf(bonus, 0.50)


## 共鸣强度 = min(H × 系数, 上限)。Lv0 视为未解锁。
static func resonance(spreading_level: int, current_hp: float, max_hp: float) -> float:
	if spreading_level <= 0:
		return 0.0
	var index := clampi(spreading_level, 1, 10) - 1
	return minf(missing_hp_ratio(current_hp, max_hp) * float(RESONANCE_COEF[index]), float(RESONANCE_CAP[index]))


## 共鸣作用对象：飞弹恒生效；术阵/血池自 Lv8 起生效；领域脉冲与终结爆发永不生效。
static func resonance_applies_to(target: String, spreading_level: int) -> bool:
	if spreading_level <= 0:
		return false
	match target:
		"bolt":
			return true
		"rune", "pool":
			return spreading_level >= 8
		_:
			return false


static func resonance_multiplier(target: String, spreading_level: int, current_hp: float, max_hp: float) -> float:
	if not resonance_applies_to(target, spreading_level):
		return 1.0
	return 1.0 + resonance(spreading_level, current_hp, max_hp)


# ---------------- 血红之域 ----------------

static func domain_duration(red_domain_level: int, external_bonus: float = 0.0) -> float:
	var total := DOMAIN_DURATION_BASE
	for level in [5, 8, 10]:
		if red_domain_level >= level:
			total += 1.0
	return minf(total + external_bonus, DOMAIN_DURATION_CAP)


static func domain_radius(red_domain_level: int, has_broad_rite: bool, has_high_pulse: bool, area_mult: float = 1.0) -> float:
	var mult := 1.0
	for level in [2, 4, 7]:
		if red_domain_level >= level:
			mult += 0.08
	if has_broad_rite:
		mult += 0.25
	if has_high_pulse:
		mult -= 0.10
	return DOMAIN_RADIUS_BASE * maxf(mult, 0.10) * area_mult


static func pulse_interval(red_domain_level: int) -> float:
	return 0.9 if red_domain_level >= 9 else 1.0


static func pulse_damage(red_domain_level: int, power: float, has_broad_rite: bool, has_high_pulse: bool, sacrifice_level: int, current_hp: float, max_hp: float, has_danger_bloom: bool) -> float:
	var amount := PULSE_COEFF * branch_mult(red_domain_level, power)
	if has_broad_rite:
		amount *= 0.90
	if has_high_pulse:
		amount *= 1.25
	return amount * low_hp_multiplier(sacrifice_level, current_hp, max_hp, has_danger_bloom)


# ---------------- 血液循环 ----------------

static func hit_blood(circulation_level: int, has_fast_cycle: bool) -> float:
	var value := 3.0
	if circulation_level >= 1:
		value += 1.0
	if has_fast_cycle:
		value += 2.0
	return value


static func hit_cooldown(circulation_level: int, has_fast_cycle: bool) -> float:
	if has_fast_cycle:
		return 0.50
	if circulation_level >= 9:
		return 0.46
	if circulation_level >= 6:
		return 0.52
	return 0.60


static func kill_blood(kind: String, circulation_level: int, has_precise_bleed: bool) -> float:
	var value := 0.0
	if kind == "boss":
		value = 18.0
		if circulation_level >= 5:
			value += 5.0
	elif kind == "elite":
		value = 10.0
		if circulation_level >= 2:
			value += 2.0
		if circulation_level >= 7:
			value += 2.0
	else:
		value = 3.0
		if circulation_level >= 4:
			value += 1.0
		if circulation_level >= 8:
			value += 1.0
	if has_precise_bleed and kind in ["elite", "boss"]:
		value += 8.0
	return value


static func blood_multiplier(circulation_level: int) -> float:
	return 1.0 + 0.05 * float(clampi(circulation_level, 0, 10))


static func blood_gain(kind: String, circulation_level: int, has_fast_cycle: bool, has_precise_bleed: bool) -> float:
	var base := kill_blood(kind, circulation_level, has_precise_bleed) if kind != "hit" else hit_blood(circulation_level, has_fast_cycle)
	return base * blood_multiplier(circulation_level)


## 普通模式领域结束的残余血液；挑战模式不套用（由挑战 runner 管）。
static func residual_blood(domain_kills: int) -> float:
	return maxf(20.0, minf(20.0 + 0.4 * float(maxi(domain_kills, 0)), 32.0))


static func can_open_domain(current_hp: float, blood: float) -> bool:
	return current_hp >= 2.0 and blood >= BLOOD_MAX - 0.0001


# ---------------- 鲜血共鸣 / 血术阵 ----------------

static func rune_radius(spreading_level: int, in_domain: bool, area_mult: float = 1.0) -> float:
	var mult := 1.0
	for level in [2, 6]:
		if spreading_level >= level:
			mult += 0.10
	if not in_domain:
		mult *= RUNE_OUTSIDE_RADIUS
	return RUNE_RADIUS_BASE * mult * area_mult


static func rune_interval(spreading_level: int, in_domain: bool) -> float:
	var interval := 1.2
	if spreading_level >= 7:
		interval = 1.0
	elif spreading_level >= 4:
		interval = 1.1
	if not in_domain:
		interval *= RUNE_OUTSIDE_INTERVAL
	return interval


static func rune_damage(spreading_level: int, power: float, in_domain: bool) -> float:
	var amount := RUNE_COEFF * branch_mult(spreading_level, power)
	if not in_domain:
		amount *= RUNE_OUTSIDE_DAMAGE
	return amount


static func rune_cap(spreading_level: int, in_domain: bool) -> int:
	if not in_domain:
		return RUNE_OUTSIDE_CAP
	if spreading_level >= 10:
		return 36
	if spreading_level >= 9:
		return 30
	return 24


## 领域外飞弹溅射半径：Lv5 且 H≥30% 时 +10%。
static func splash_radius(spreading_level: int, current_hp: float, max_hp: float) -> float:
	var radius := 30.0
	if spreading_level >= 5 and missing_hp_ratio(current_hp, max_hp) >= 0.30:
		radius *= 1.10
	return radius


static func splash_damage(bolt_amount: float) -> float:
	return bolt_amount * 0.35


# ---------------- 终末血宴 ----------------

static func finale_radius(finale_level: int, area_mult: float = 1.0) -> float:
	var mult := 1.0
	for level in [2, 4, 8]:
		if finale_level >= level:
			mult += 0.05
	return FINALE_RADIUS_BASE * mult * area_mult


static func finale_damage(finale_level: int, power: float, domain_kills: int, sacrifice_level: int, current_hp: float, max_hp: float, has_danger_bloom: bool) -> float:
	var amount := FINALE_COEFF * branch_mult(finale_level, power)
	amount *= 1.0 + finale_kill_bonus(finale_level, domain_kills)
	return amount * low_hp_multiplier(sacrifice_level, current_hp, max_hp, has_danger_bloom)


static func finale_kill_bonus(finale_level: int, domain_kills: int) -> float:
	var bonus := 0.0
	if finale_level >= 7 and domain_kills >= 10:
		bonus += 0.10
	if finale_level >= 9 and domain_kills >= 20:
		bonus += 0.10
	if finale_level >= 10 and domain_kills >= 30:
		bonus += 0.15
	return minf(bonus, 0.35)


## 一次终结爆发对单个目标的最终伤害倍率（精英/Boss 修正 + 处决盛宴）。
static func finale_target_multiplier(finale_level: int, is_elite: bool, is_boss: bool, target_hp: float, target_max_hp: float, has_execution_feast: bool) -> float:
	var mult := 1.0
	if finale_level >= 5 and (is_elite or is_boss):
		mult *= 1.15
	if has_execution_feast:
		if is_boss:
			mult *= 1.10
		elif target_max_hp > 0.0 and target_hp <= target_max_hp * 0.5:
			mult *= 1.35
	return mult


static func aftershock_radius(radius: float) -> float:
	return radius * 0.70


## 进化两方案对照：把每个方案的说明拆成最多两条要点，供卡片逐行展示。
static func evolution_points(branch: String, evo_id: String) -> Array:
	var table: Dictionary = EVOLUTIONS.get(branch, {})
	if not table.has(evo_id):
		return []
	var note := str((table[evo_id] as Dictionary).get("note", ""))
	var parts := note.split("；", false)
	return parts.slice(0, 2)


## 同一分支两个方案的一句话对照："双生凝血：… ｜ 深层凝结：…"。
static func evolution_compare(branch: String) -> String:
	var table: Dictionary = EVOLUTIONS.get(branch, {})
	if table.size() != 2:
		return ""
	var parts: Array = []
	for evo_id in table:
		parts.append("%s：%s" % [str((table[evo_id] as Dictionary).get("name", evo_id)), str((table[evo_id] as Dictionary).get("note", ""))])
	return "　｜　".join(parts)



static func aftershock_damage(amount: float) -> float:
	return amount * 0.45


# ---------------- 领域结束恢复 ----------------

## 返回结构化结果，调用方只负责治疗 / 加血：
## {"heal": 0..2, "blood_refund": 0/1, "reason": "...", "need": int}
static func recovery_plan(sacrifice_level: int, domain_kills: int, blast_hits: int, domain_clean: bool, first_domain: bool, extra_used: bool, has_blood_pact: bool, has_danger_bloom: bool) -> Dictionary:
	if has_danger_bloom:
		return {"heal": 0, "blood_refund": 0, "reason": "危境盛放取消领域恢复", "need": 0}
	var need := 0
	if sacrifice_level >= 1:
		need = 12
		if sacrifice_level >= 4:
			need = 10
		if sacrifice_level >= 8:
			need = 8
		if sacrifice_level >= 5 and domain_clean:
			need = 7
	var heal := 0
	if need > 0 and domain_kills >= need:
		heal = 1
	if has_blood_pact and blast_hits >= BLOOD_PACT_HITS:
		heal = maxi(heal, 1)
	var extra := 0
	if sacrifice_level >= 10 and first_domain and not extra_used and domain_kills >= FIRST_DOMAIN_EXTRA_KILLS:
		extra = 1
	heal = mini(heal + extra, RECOVERY_CAP)
	var refund := 0
	if heal == 0 and sacrifice_level >= 7:
		refund = 1
	return {"heal": heal, "blood_refund": refund, "need": need, "extra_used": extra > 0}


# ---------------- 升级卡预览（结构化） ----------------

## 返回一组行：{label, before, after, delta, unit, condition, cap, source}
## 只描述"这一级真正变化的东西"，不做第二套公式。
static func preview(branch: String, level: int, state: Dictionary = {}) -> Array:
	var rows: Array = []
	var next := level + 1
	if next > 10:
		return rows
	var power: float = float(state.get("power", 1.0))
	match branch:
		"coagulation":
			rows.append(_row("飞弹伤害倍率", branch_mult(level, 1.0), branch_mult(next, 1.0), "×"))
			if next == 3:
				rows.append(_row("穿透目标", 2.0, 3.0, "个"))
			if next in [2, 6]:
				rows.append(_row("飞弹速度加成", 10.0 * float(next - 1) - 10.0 if next > 2 else 0.0, 10.0 * float(next - 1), "%"))
			if next == 5:
				rows.append(_row("侧向飞弹", 0.0, 1.0, "枚/5 次", "每第 5 次主攻击循环", 1))
			if next == 7:
				rows.append(_row("对精英/Boss 额外", 0.0, 8.0, "%"))
			if next == 10:
				rows.append(_row("侧向飞弹", 1.0, 2.0, "枚/4 次", "每第 4 次主攻击循环", 2))
		"red_domain":
			rows.append(_row("脉冲伤害倍率", branch_mult(level, 1.0), branch_mult(next, 1.0), "×"))
			rows.append(_row("领域半径", domain_radius(level, false, false), domain_radius(next, false, false), "px"))
			if next in [5, 8, 10]:
				rows.append(_row("领域持续", domain_duration(level), domain_duration(next), "秒", "", DOMAIN_DURATION_CAP))
			if next == 9:
				rows.append(_row("脉冲间隔", pulse_interval(level), pulse_interval(next), "秒", "", 0.9))
		"circulation":
			rows.append(_row("血液收益倍率", 100.0 * blood_multiplier(level), 100.0 * blood_multiplier(next), "%"))
			if next == 1:
				rows.append(_row("有效命中血液", 3.0, 4.0, "Blood"))
				rows.append(_row("单目标命中冷却", 0.60, 0.60, "秒"))
			if next in [2, 7]:
				rows.append(_row("精英/Boss 击杀额外", 0.0, 2.0, "Blood"))
			if next in [4, 8]:
				rows.append(_row("普通击杀基础血液", 3.0 + (1.0 if next == 8 else 0.0), 3.0 + (2.0 if next == 8 else 1.0), "Blood"))
			if next == 5:
				rows.append(_row("Boss 击杀额外", 0.0, 5.0, "Blood"))
			if next in [6, 9]:
				rows.append(_row("单目标命中冷却", hit_cooldown(level, false), hit_cooldown(next, false), "秒"))
		"sacrifice":
			var before_low := 100.0 * low_hp_multiplier(level, 1.0, 6.0, false)
			var after_low := 100.0 * low_hp_multiplier(next, 1.0, 6.0, false)
			rows.append(_row("低生命领域增伤", before_low, after_low, "%", "HP ≤ 50% 最大生命", 50))
			if next in [4, 8]:
				var need_before := recovery_need(level)
				var need_after := recovery_need(next)
				rows.append(_row("领域结束恢复需求", float(need_before), float(need_after), "杀", "无伤时 7 杀"))
			if next == 7:
				rows.append(_row("未恢复时返还", 0.0, 1.0, "Blood"))
			if next == 10:
				rows.append(_row("首次领域 20 杀额外恢复", 0.0, 1.0, "HP", "每局一次", 1))
		"spreading":
			rows.append(_row("术阵伤害倍率", branch_mult(level, 1.0), branch_mult(next, 1.0), "×"))
			if next in [2, 6]:
				rows.append(_row("术阵半径", rune_radius(level, true), rune_radius(next, true), "px"))
			if next in [4, 7]:
				rows.append(_row("术阵生成间隔", rune_interval(level, true), rune_interval(next, true), "秒", "领域内", RUNE_BURST_CAP))
			if next in [9, 10]:
				rows.append(_row("领域内术阵上限", float(rune_cap(level, true)), float(rune_cap(next, true)), "个"))
			if next == 1:
				rows.append(_row("共鸣系数", 0.0, 18.0, "%", "H = 1 - HP/maxHP", 10))
			if next in [2, 4, 10]:
				rows.append(_row("共鸣上限", 100.0 * float(RESONANCE_CAP[maxi(level, 1) - 1]), 100.0 * float(RESONANCE_CAP[next - 1]), "%"))
			if next in [3, 6, 9]:
				rows.append(_row("共鸣系数", 100.0 * float(RESONANCE_COEF[maxi(level, 1) - 1]), 100.0 * float(RESONANCE_COEF[next - 1]), "%"))
			if next == 5:
				rows.append(_row("领域外溅射半径", 30.0, 33.0, "px", "H ≥ 30%"))
			if next == 8:
				rows.append(_row("共鸣作用对象", 1.0, 2.0, "类", "飞弹 → 飞弹+术阵+血池"))
		"finale":
			rows.append(_row("爆发伤害倍率", branch_mult(level, 1.0), branch_mult(next, 1.0), "×"))
			if next in [2, 4, 8]:
				rows.append(_row("爆发半径", finale_radius(level), finale_radius(next), "px"))
			if next == 5:
				rows.append(_row("对精英/Boss 额外", 0.0, 15.0, "%"))
			if next in [7, 9, 10]:
				rows.append(_row("领域击杀加成", 100.0 * finale_kill_bonus(level, 30), 100.0 * finale_kill_bonus(next, 30), "%", "10/20/30 杀档位", 35))
		_:
			pass
	for row in rows:
		row["power"] = power
	return rows


static func _row(label: String, before: float, after: float, unit: String, condition: String = "", cap = null) -> Dictionary:
	if cap == null:
		cap = -1
	return {
		"label": label,
		"before": before,
		"after": after,
		"delta": after - before,
		"unit": unit,
		"condition": condition,
		"cap": cap,
		"source": "semmelweis_rules",
	}


static func recovery_need(sacrifice_level: int) -> int:
	if sacrifice_level < 1:
		return 0
	if sacrifice_level >= 8:
		return 8
	if sacrifice_level >= 4:
		return 10
	return 12


## 把一行预览压成一条可放进卡片的短句："飞弹伤害倍率 1.00→1.12×"。
static func row_text(row: Dictionary, compact: bool = false) -> String:
	var unit := str(row.get("unit", ""))
	var before := float(row.get("before", 0.0))
	var after := float(row.get("after", 0.0))
	var label := str(row.get("label", ""))
	if compact:
		label = label.replace("倍率", "").replace("额外", "").strip_edges()
	if unit == "%":
		return "%s %.0f→%.0f%%" % [label, before, after]
	if unit == "×":
		return "%s %.2f→%.2f×" % [label, before, after]
	if unit == "":
		return "%s %.2f→%.2f" % [label, before, after]
	return "%s %.1f→%.1f%s" % [label, before, after, unit]


## 一行预览的变化量："Δ +0.12×" / "Δ +2 Blood"。
static func row_delta_text(row: Dictionary) -> String:
	var unit := str(row.get("unit", ""))
	var delta := float(row.get("delta", 0.0))
	var sign_text := "+" if delta >= 0.0 else ""
	if unit == "%":
		return "Δ %s%.0fpp" % [sign_text, delta]
	if unit == "×":
		return "Δ %s%.2f×" % [sign_text, delta]
	return "Δ %s%.1f%s" % [sign_text, delta, unit]



## 一级一句话（skill_text 直接调用，禁止再写第二份公式）。
static func level_effect(branch: String, level: int) -> String:
	var rows := preview(branch, level - 1, {})
	if rows.is_empty():
		return "已满级"
	var parts: Array = []
	for row in rows:
		var unit := str(row["unit"])
		var before := float(row["before"])
		var after := float(row["after"])
		if unit == "%":
			parts.append("%s %.1f%%→%.1f%%" % [row["label"], before, after])
		elif unit == "×":
			parts.append("%s %.2f×→%.2f×" % [row["label"], before, after])
		else:
			parts.append("%s %.2f→%.2f %s" % [row["label"], before, after, unit])
	return "；".join(parts)


## 六分支摘要（图鉴用）：读取规则，不写死文案。
static func branch_summary(branch: String, level: int, state: Dictionary = {}) -> String:
	var meta: Dictionary = BRANCHES.get(branch, {})
	if meta.is_empty():
		return ""
	if level <= 0:
		return "%s：未解锁。%s" % [str(meta["name"]), str(meta["role"])]
	var rows := preview(branch, level, state)
	var next_text := "已满级"
	if not rows.is_empty():
		next_text = str(rows[0]["label"]) + " 下一级 " + str(rows[0]["after"])
	return "%s Lv%d：%s（%s）" % [str(meta["name"]), level, str(meta["role"]), next_text]


static func validate() -> Array:
	var problems: Array = []
	var table := mult_table()
	for index in range(1, table.size()):
		if float(table[index]) <= float(table[index - 1]):
			problems.append("branch multiplier not increasing at Lv%d" % (index + 1))
	if absf(float(table[4]) - 1.68) > 0.001:
		problems.append("Lv5 multiplier must be 1.68")
	if absf(float(table[9]) - 2.48) > 0.001:
		problems.append("Lv10 multiplier must be 2.48")
	if LOW_HP_BONUS.size() != 10 or RESONANCE_COEF.size() != 10 or RESONANCE_CAP.size() != 10:
		problems.append("per-level tables must cover Lv1-10")
	for index in range(1, 10):
		if float(LOW_HP_BONUS[index]) < float(LOW_HP_BONUS[index - 1]):
			problems.append("low hp bonus decreases at Lv%d" % (index + 1))
		if float(RESONANCE_COEF[index]) < float(RESONANCE_COEF[index - 1]):
			problems.append("resonance coefficient decreases at Lv%d" % (index + 1))
		if float(RESONANCE_CAP[index]) < float(RESONANCE_CAP[index - 1]):
			problems.append("resonance cap decreases at Lv%d" % (index + 1))
	if EVOLUTIONS.size() != BRANCHES.size():
		problems.append("every branch needs two evolutions")
	for branch in EVOLUTIONS:
		if (EVOLUTIONS[branch] as Dictionary).size() != 2:
			problems.append("%s must have exactly two evolutions" % branch)
	return problems
