extends RefCounted

## 1.2 WP8 — 两名新增角色的规格层、稳定 ID 冻结与核心状态机。
##
## 重要：本文件不修改 data.gd:CHARACTERS（1.1 的 7 角色 / 42 分支 / 84 进化由
## tests/content_audit.gd 与 tests/upgrade_audit.py 硬校验）。新角色以独立规格层
## 表达，待原创美术与 main.gd 接线完成后再并入，避免打碎 27 套件旧模式回归。
##
## 两名角色的成长结构不同，不得互相套用：
##  - 佩施塔：6 分支 × 3 普通节点 + 每分支 2 个互斥进化（18 / 12）。
##  - 拉普兰德：沿用项目真实成长结构（无封顶、3 级进化二选一、每 5 级觉醒），
##    预案 101.9 明确禁止伪造「18 普通节点 + 12 进化」的固定结构。
## 所有数值仅为 PLACEHOLDER，未冻结前不得当最终平衡值。

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false

## ── 稳定 ID 冻结（依据 WP0 对 data.gd / mode_registry.gd 的命名规范审计）──
## 既有 ID 全为小写 snake_case 短标识（mage / semmelweis / crimson_circulation）。
## 显示名一律使用第 100 节定名；下列历史草案名禁止进入代码、UI、注释与报告。
const PESCHTA_ID := "peschta"
const LAPPLAND_ID := "lappland"
const CHALLENGE_WINTER_RETURN := "winter_return"
const CHALLENGE_MOONHUNT := "moonhunt"
const BANNED_NAMES: Array = ["绯枝", "弦月", "Lunara"]

const FORM_GUARD := "guard"
const FORM_LURE := "lure"
const FORM_HUNT := "hunt"
const COMPANION_FORMS: Array = [FORM_GUARD, FORM_LURE, FORM_HUNT]

## 佩施塔：预案 98.12 的六分支 / 十八节点 / 十二进化候选。
const PESCHTA_BRANCHES := {
	"vow_guard": {
		"label": "白枝守誓",
		"nodes": ["vow_guard_01", "vow_guard_02", "vow_guard_03"],
		"evolutions": ["unbroken_vow", "last_companion"],
	},
	"lure_path": {
		"label": "迷途引路",
		"nodes": ["lure_path_01", "lure_path_02", "lure_path_03"],
		"evolutions": ["red_fruit_lure", "mistwood"],
	},
	"thorn_hunt": {
		"label": "荆棘猎手",
		"nodes": ["thorn_hunt_01", "thorn_hunt_02", "thorn_hunt_03"],
		"evolutions": ["splintering_bough", "pack_hunt"],
	},
	"blood_echo": {
		"label": "血色回响",
		"nodes": ["blood_echo_01", "blood_echo_02", "blood_echo_03"],
		"evolutions": ["resentment_blade", "hundred_grudges"],
	},
	"nameless_vessel": {
		"label": "无名替身",
		"nodes": ["nameless_vessel_01", "nameless_vessel_02", "nameless_vessel_03"],
		"evolutions": ["enduring_shadow", "suffer_for_me"],
	},
	"winter_finale": {
		"label": "冬林终曲",
		"nodes": ["winter_finale_01", "winter_finale_02", "winter_finale_03"],
		"evolutions": ["threefold_rotation", "winter_hunt"],
	},
}

## 佩施塔 18 个普通节点（规格 2.7）：每个节点是独立效果，不再共用一个「每阶 +X%」的线性成长。
## 效果键放在 effects 里，由 systems/peschta_companion.gd 与 main.gd 读取；desc 必须与该实现一致。
## 文本里的数字必须与实装公式一致，改公式要同步改这里。
const PESCHTA_NODE_TABLE := {
	# 分支 1：白枝守誓（承伤 / 反击 / 屏障）
	"vow_guard_01": {"branch": "vow_guard", "tier": 1, "name": "白枝守誓·坚定守护",
		"desc": "守誓承伤比例 +5 个百分点", "effects": {"transfer": 0.05}},
	"vow_guard_02": {"branch": "vow_guard", "tier": 2, "name": "白枝守誓·白枝反击",
		"desc": "伙伴承伤后反击最近敌人 0.35×BP，0.5 秒一次", "effects": {"counter": 0.35}},
	"vow_guard_03": {"branch": "vow_guard", "tier": 3, "name": "白枝守誓·誓约屏障",
		"desc": "伙伴生命>50% 时玩家承伤再降 5%", "effects": {"barrier": 0.05}},
	# 分支 2：迷途引路（猎印 / 易伤 / 协同）
	"lure_path_01": {"branch": "lure_path", "tier": 1, "name": "迷途引路·迷途印记",
		"desc": "猎印持续 +1 秒", "effects": {"mark_seconds": 1.0}},
	"lure_path_02": {"branch": "lure_path", "tier": 2, "name": "迷途引路·引路追击",
		"desc": "伙伴攻击猎印目标伤害 +10%", "effects": {"marked_damage": 0.10}},
	"lure_path_03": {"branch": "lure_path", "tier": 3, "name": "迷途引路·红果诱引",
		"desc": "猎印目标死亡时把猎印转给附近一名敌人", "effects": {"mark_spread": 1.0}},
	# 分支 3：荆棘猎手（伙伴输出 / 追猎）
	"thorn_hunt_01": {"branch": "thorn_hunt", "tier": 1, "name": "荆棘猎手·荆棘利爪",
		"desc": "伙伴基础攻击伤害 +10%", "effects": {"attack_damage": 0.10}},
	"thorn_hunt_02": {"branch": "thorn_hunt", "tier": 2, "name": "荆棘猎手·不息追猎",
		"desc": "猎杀形态追猎层上限 +1", "effects": {"hunt_stack": 1}},
	"thorn_hunt_03": {"branch": "thorn_hunt", "tier": 3, "name": "荆棘猎手·群猎本能",
		"desc": "伙伴击杀后 0.25 秒内立刻重选目标", "effects": {"kill_refocus": 0.25}},
	# 分支 4：血色回响（雪恨 → 主动伤害）
	"blood_echo_01": {"branch": "blood_echo", "tier": 1, "name": "血色回响·血色积怨",
		"desc": "伙伴每 100 点伤害额外换 1 点雪恨", "effects": {"damage_resource": 1.0}},
	"blood_echo_02": {"branch": "blood_echo", "tier": 2, "name": "血色回响·怨念反击",
		"desc": "血色反击伤害 +15%", "effects": {"counter_damage": 0.15}},
	"blood_echo_03": {"branch": "blood_echo", "tier": 3, "name": "血色回响·百重回响",
		"desc": "雪恨≥80 时本体下一击 +50%（一次）", "effects": {"echo_attack": 0.50}},
	# 分支 5：无名替身（耐久 / 召回）
	"nameless_vessel_01": {"branch": "nameless_vessel", "tier": 1, "name": "无名替身·替身之躯",
		"desc": "伙伴最大生命 +10%", "effects": {"max_hp": 0.10}},
	"nameless_vessel_02": {"branch": "nameless_vessel", "tier": 2, "name": "无名替身·余烬守护",
		"desc": "召回消耗 -5（最低 25）", "effects": {"recall_cost": 5.0}},
	"nameless_vessel_03": {"branch": "nameless_vessel", "tier": 3, "name": "无名替身·无名替身",
		"desc": "伙伴休眠时给玩家 3 点限时护盾", "effects": {"dormant_shield": 3.0}},
	# 分支 6：冬林终曲（轮转 / 共鸣）
	"winter_finale_01": {"branch": "winter_finale", "tier": 1, "name": "冬林终曲·三重轮转",
		"desc": "每种形态持续 -0.5 秒（最低 4 秒）", "effects": {"cycle_seconds": 0.5}},
	"winter_finale_02": {"branch": "winter_finale", "tier": 2, "name": "冬林终曲·冬林回响",
		"desc": "完整循环共鸣额外回复伙伴 5% 生命", "effects": {"resonance_heal": 0.05}},
	"winter_finale_03": {"branch": "winter_finale", "tier": 3, "name": "冬林终曲·终曲猎杀",
		"desc": "共鸣后伙伴下一击 +25%（一次）", "effects": {"finale_hunt": 0.25}},
}

const PESCHTA_NODE_CAP := 3


## 节点 → 所属分支；不是节点 ID 时返回空串。
static func node_branch(node_id: String) -> String:
	var node: Dictionary = PESCHTA_NODE_TABLE.get(node_id, {})
	return str(node.get("branch", ""))


static func node_data(node_id: String) -> Dictionary:
	return (PESCHTA_NODE_TABLE.get(node_id, {}) as Dictionary).duplicate(true)


## 某分支在给定等级下下一张可抽的节点卡；已满 3 阶返回空串。
static func next_node(branch_id: String, branch_level: int) -> String:
	if branch_level >= PESCHTA_NODE_CAP:
		return ""
	var tier := branch_level + 1
	for node_id in PESCHTA_NODE_TABLE:
		var node: Dictionary = PESCHTA_NODE_TABLE[node_id]
		if str(node["branch"]) == branch_id and int(node["tier"]) == tier:
			return node_id
	return ""


## 拉普兰德：预案 101.9 的六分支。普通等级与觉醒由项目统一升级规则生成，
## 因此这里不列固定节点表；只冻结分支职责、进化候选与成长模型。
const LAPPLAND_BRANCHES := {
	"blades": {"label": "追月之刃", "evolutions": ["moonlit_combo", "star_chase"]},
	"fracture": {"label": "裂痕回响", "evolutions": ["deep_fracture", "breaking_point"]},
	"hunt_mark": {"label": "猩红猎印", "evolutions": ["blood_echo_field", "silent_domain"]},
	"dispersion": {"label": "群星离散", "evolutions": ["star_swarm", "endless_chase"]},
	"moon_trace": {"label": "月蚀循环", "evolutions": ["eclipse_backlash", "lingering_moon"]},
	"night_judgment": {"label": "终夜裁决", "evolutions": ["blade_finale", "eternal_hunt"]},
}

const GROWTH_PROJECT := {
	"model": "project_unbounded",
	"level_cap": -1,
	"evolution_at_level": 3,
	"awakening_every_levels": 5,
	"fixed_node_table": false,
}

## 伙伴默认参数（预案 98.5）。
## 注意：预案里「召回初始生命 65%」与「召回生命受 85% 上限约束」是两件事，
## 不能把 85% 直接当成召回初值，否则伙伴每次召回都是满血，休眠机制失去意义。
const COMPANION_DEFAULTS := {
	"max_hp_ratio": 1.8,       # 伙伴最大生命 = 角色最大生命 × 180%
	"max_hp": 100.0,           # 未提供角色生命时的兜底绝对值
	"recall_cost": 45,
	"recall_hp_ratio": 0.65,   # 召回初始生命 = 最大生命的 65%
	"recall_hp_cap_ratio": 0.85,
	"transfer_cap_ratio": 0.15, # 单次承接上限 = 伙伴最大生命的 15%
	"transfer_ratio": 0.5,     # 守誓形态基础承伤比例
	"resource_cap": 100,
	"resource_per_100_damage": 3,
}

## 1.2 平衡表：用仓库真实公式（power/bp/攻速）复算后调平的初值。
## 这些数字与仓库既有七名角色同档，不因"新角色"而偏弱；仍属 PLACEHOLDER，
## DEC 冻结与实机手感验证后才算最终值。
const BALANCE := {
	"peschta": {
		"attack_interval": 0.80,        # 预案 98.3
		"attack_coefficient": 1.00,     # 伤害系数 = 角色基础攻击伤害的 100%
		"attack_range": 350.0,
		"mark_bonus": 0.15,             # 猎印目标额外伤害
		"companion_attack_coefficient": 0.55,
		"companion_attack_interval": 1.00,
		"companion_speed_ratio": 1.15,
		"companion_follow_distance": 90.0,
	},
	"lappland": {
		"blade_count": 4,
		"blade_coefficient": 0.50,      # 单刃伤害 = BP(blades) × 系数
		"attack_interval": 1.35,
		"acquire_range": 280.0,
		"max_chase_range": 600.0,
		"hit_streak_step": 0.05,        # 每段连续命中 +5%
		"burst_coefficient": 0.62,      # 群刃解放期间单刃伤害系数
		"burst_interval": 1.05,
	},
}

const BLADE_COUNT := 4


## 事件数组可能缺失（旧存档/手工构造），补空数组再记录，避免整局中断。
static func _push_event(c: Dictionary, event_name: String) -> void:
	if not c.has("events") or not (c["events"] is Array):
		c["events"] = []
	(c["events"] as Array).append(event_name)


static func specs() -> Dictionary:
	return {
		PESCHTA_ID: {
			"display_name": "佩施塔",
			"challenge_id": CHALLENGE_WINTER_RETURN,
			"growth_model": "six_branch_eighteen_nodes",
			"branches": PESCHTA_BRANCHES.duplicate(true),
			"companion_forms": COMPANION_FORMS.duplicate(),
			"resource": "雪恨",
			"blade_count": 0,
		},
		LAPPLAND_ID: {
			"display_name": "拉普兰德",
			"challenge_id": CHALLENGE_MOONHUNT,
			"growth_model": "project_unbounded",
			"branches": LAPPLAND_BRANCHES.duplicate(true),
			"growth": GROWTH_PROJECT.duplicate(true),
			"resource": "月痕",
			"blade_count": BLADE_COUNT,
		},
	}


static func validate() -> Array:
	var problems: Array = []
	var all: Dictionary = specs()
	if all.size() != 2:
		problems.append("expected exactly two 1.2 hero specs")
	var seen_nodes: Dictionary = {}
	var seen_evos: Dictionary = {}
	for hero_id in all.keys():
		var hero: Dictionary = all[hero_id]
		if str(hero.get("display_name", "")) == "":
			problems.append("%s missing display_name" % str(hero_id))
		var serialized := JSON.stringify(hero)
		for banned in BANNED_NAMES:
			if serialized.contains(str(banned)):
				problems.append("banned draft name %s appears in %s" % [str(banned), str(hero_id)])
		var branches: Dictionary = hero["branches"]
		if branches.size() != 6:
			problems.append("%s must have six branches" % str(hero_id))
		for branch_id in branches.keys():
			var branch: Dictionary = branches[branch_id]
			if (branch.get("evolutions", []) as Array).size() != 2:
				problems.append("%s.%s must have two exclusive evolutions" % [str(hero_id), str(branch_id)])
			for evo in branch.get("evolutions", []):
				if seen_evos.has(evo):
					problems.append("duplicate evolution id %s" % str(evo))
				seen_evos[evo] = true
			for node_id in branch.get("nodes", []):
				if seen_nodes.has(node_id):
					problems.append("duplicate node id %s" % str(node_id))
				seen_nodes[node_id] = true
	var peschta: Dictionary = all[PESCHTA_ID]
	if seen_nodes.size() != 18:
		problems.append("Peschta must declare 18 normal nodes, got %d" % seen_nodes.size())
	if peschta.get("growth_model", "") != "six_branch_eighteen_nodes":
		problems.append("Peschta growth model mismatch")
	var lappland: Dictionary = all[LAPPLAND_ID]
	if (lappland["branches"] as Dictionary).values().any(func(b): return b.has("nodes")):
		problems.append("Lappland must not use a fixed 18-node table")
	if (lappland.get("growth", {}) as Dictionary).get("model", "") != "project_unbounded":
		problems.append("Lappland must reuse the project growth model")
	if int(lappland.get("blade_count", 0)) != BLADE_COUNT:
		problems.append("Lappland must have exactly four blades")
	if seen_evos.size() != 24:
		problems.append("expected 24 distinct evolution ids, got %d" % seen_evos.size())
	return problems


static func branch_ids(hero_id: String) -> Array:
	var hero: Dictionary = specs().get(hero_id, {})
	var ids: Array = (hero.get("branches", {}) as Dictionary).keys()
	ids.sort()
	return ids


static func evolution_ids(hero_id: String, branch_id: String) -> Array:
	var hero: Dictionary = specs().get(hero_id, {})
	var branch: Dictionary = (hero.get("branches", {}) as Dictionary).get(branch_id, {})
	return (branch.get("evolutions", []) as Array).duplicate()


## 同一分支 A/B 进化互斥；拉普兰德还需达到项目 3 级进化门槛。
static func can_choose_evolution(growth_state: Dictionary, hero_id: String, branch_id: String, evo_id: String) -> bool:
	var choices := evolution_ids(hero_id, branch_id)
	if not choices.has(evo_id):
		return false
	var chosen: Dictionary = growth_state.get("chosen", {})
	if chosen.has(branch_id):
		return false
	if hero_id == LAPPLAND_ID:
		var levels: Dictionary = growth_state.get("levels", {})
		if int(levels.get(branch_id, 0)) < int(GROWTH_PROJECT["evolution_at_level"]):
			return false
	return true


static func choose_evolution(growth_state: Dictionary, hero_id: String, branch_id: String, evo_id: String) -> bool:
	if not can_choose_evolution(growth_state, hero_id, branch_id, evo_id):
		return false
	var chosen: Dictionary = (growth_state.get("chosen", {}) as Dictionary).duplicate()
	chosen[branch_id] = evo_id
	growth_state["chosen"] = chosen
	return true


## ── 佩施塔：唯一伙伴实体与三形态闭环 ──
static func create_companion(overrides: Dictionary = {}, hero_max_hp: float = 0.0) -> Dictionary:
	var cfg := COMPANION_DEFAULTS.duplicate(true)
	for key in overrides.keys():
		if cfg.has(key):
			cfg[key] = overrides[key]
	var max_hp := float(cfg["max_hp"])
	if hero_max_hp > 0.0:
		max_hp = hero_max_hp * float(cfg["max_hp_ratio"])
	return {
		"schema_version": SCHEMA_VERSION,
		"entity_count": 1,
		"form": FORM_GUARD,
		"hp": max_hp,
		"max_hp": max_hp,
		"resource": 0,
		"dormant": false,
		"cycle_progress": 0,
		"completed_cycles": 0,
		"recall_lock": false,
		"config": cfg,
		"events": [],
	}


static func validate_companion(c: Dictionary) -> Array:
	var problems: Array = []
	var count := int(c.get("entity_count", -1))
	if count != 0 and count != 1:
		problems.append("companion entity count must be 0 or 1")
	if not COMPANION_FORMS.has(str(c.get("form", ""))):
		problems.append("unknown companion form")
	if float(c.get("hp", -1.0)) < 0.0 or float(c.get("hp", 0.0)) > float(c.get("max_hp", 0.0)):
		problems.append("companion hp out of range")
	if bool(c.get("dormant", false)) and count != 0:
		problems.append("dormant companion must have no entity")
	if not bool(c.get("dormant", true)) and count != 1:
		problems.append("active companion must have exactly one entity")
	return problems


## 形态切换固定循环 守誓 → 引猎 → 猎杀 → 守誓；不重置生命、不清空雪恨。
static func cycle_form(c: Dictionary) -> bool:
	if bool(c.get("dormant", false)) or int(c.get("entity_count", 0)) != 1:
		return false
	var idx: int = COMPANION_FORMS.find(str(c["form"]))
	var hp_before := float(c["hp"])
	var resource_before := int(c["resource"])
	c["form"] = COMPANION_FORMS[(idx + 1) % COMPANION_FORMS.size()]
	c["cycle_progress"] = (int(c.get("cycle_progress", 0)) + 1) % COMPANION_FORMS.size()
	if int(c["cycle_progress"]) == 0:
		c["completed_cycles"] = int(c.get("completed_cycles", 0)) + 1
		_push_event(c, "full_cycle_complete")
	_push_event(c, "form_changed")
	return float(c["hp"]) == hp_before and int(c["resource"]) == resource_before


## 伤害承接：先按比例分流，再按伙伴最大生命的固定上限截断；
## 同一笔伤害不会先完整打玩家再额外扣伙伴，也不会重复扣除。
static func absorb_damage(c: Dictionary, incoming: float) -> Dictionary:
	var result := {"to_player": maxf(incoming, 0.0), "to_companion": 0.0, "capped": false}
	if bool(c.get("dormant", false)) or incoming <= 0.0:
		return result
	var cfg: Dictionary = c["config"]
	var cap := float(c["max_hp"]) * float(cfg["transfer_cap_ratio"])
	var wanted: float = incoming * float(cfg["transfer_ratio"])
	var transferred: float = minf(wanted, cap)
	transferred = minf(transferred, float(c["hp"]))
	result["to_companion"] = transferred
	result["to_player"] = incoming - transferred
	result["capped"] = wanted > cap
	damage_companion(c, transferred)
	var resource_gain: int = int(transferred / 100.0) * 3
	c["resource"] = mini(int(c.get("resource", 0)) + resource_gain, int(cfg["resource_cap"]))
	return result


## 敌人直接指定伙伴为目标的伤害：不经过承伤转移，也不二次作用于玩家。
static func damage_companion(c: Dictionary, amount: float) -> Dictionary:
	var result := {"applied": 0.0, "dormant": bool(c.get("dormant", false))}
	if bool(c.get("dormant", false)) or amount <= 0.0:
		return result
	var dealt: float = minf(amount, float(c["hp"]))
	c["hp"] = maxf(float(c["hp"]) - dealt, 0.0)
	result["applied"] = dealt
	if float(c["hp"]) <= 0.0:
		c["dormant"] = true
		c["entity_count"] = 0
		_push_event(c, "companion_dormant")
		result["dormant"] = true
	return result


static func add_resource(c: Dictionary, amount: int) -> void:
	c["resource"] = clampi(int(c.get("resource", 0)) + maxi(amount, 0), 0, int((c["config"] as Dictionary)["resource_cap"]))


## 休眠召回：只在休眠且资源足够时生效；防重复输入。
static func recall(c: Dictionary) -> bool:
	if not bool(c.get("dormant", false)) or bool(c.get("recall_lock", false)) or int(c.get("entity_count", 0)) != 0:
		return false
	var cfg: Dictionary = c["config"]
	if int(c.get("resource", 0)) < int(cfg["recall_cost"]):
		return false
	c["resource"] = int(c["resource"]) - int(cfg["recall_cost"])
	c["hp"] = float(c["max_hp"]) * minf(float(cfg["recall_hp_ratio"]), float(cfg["recall_hp_cap_ratio"]))
	c["dormant"] = false
	c["entity_count"] = 1
	c["form"] = FORM_GUARD
	c["cycle_progress"] = 0
	c["recall_lock"] = true
	_push_event(c, "companion_recalled")
	return true


## ── 拉普兰德：四刃半自动目标分配 ──
static func create_blades() -> Array:
	var out: Array = []
	for i in range(BLADE_COUNT):
		out.append({"blade_id": i, "target_id": "", "hit_streak": 0})
	return out


static func assign_targets(blades: Array, candidates: Array, focus_id: String) -> Dictionary:
	var result := {"blades": [], "focus_id": focus_id, "manual": focus_id != ""}
	if blades.size() != BLADE_COUNT:
		return result
	var pool: Array = candidates.duplicate()
	if focus_id != "" and not pool.has(focus_id):
		pool.insert(0, focus_id)
	for blade in blades:
		var target := ""
		if focus_id != "":
			target = focus_id
		elif not pool.is_empty():
			target = str(pool[int(blade["blade_id"]) % pool.size()])
		result["blades"].append({
			"blade_id": int(blade["blade_id"]),
			"target_id": target,
			"source": "manual_focus" if focus_id != "" else "auto_acquire",
		})
	return result


static func validate_blades(blades: Array) -> Array:
	var problems: Array = []
	if blades.size() != BLADE_COUNT:
		problems.append("expected exactly four blades")
	var ids: Dictionary = {}
	for blade in blades:
		var id := int(blade.get("blade_id", -1))
		if id < 0 or id >= BLADE_COUNT or ids.has(id):
			problems.append("unstable or duplicate blade id")
		ids[id] = true
	return problems
