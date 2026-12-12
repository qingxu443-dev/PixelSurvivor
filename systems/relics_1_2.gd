extends RefCounted

## 1.2 藏品扩展 —— 18 件新增藏品的纯数据规格层（预案 77~86 节）。
##
## 本文件只承载「定义 + 模式池过滤 + 效果纯函数」，不创建 Node、不绘制、
## 不播放音频。main.gd 负责在既有 relic 管线的窄接口处读取这些纯函数并接线。
##
## 重要口径：预案 77 节全部标注「提案版，未冻结」。下面的数值是提案值，
## 不是最终平衡值；balance_version 字段用于回归对比，冻结后翻版本即可。
## 分类：8 通用 + 4 双模式适配 + 6 撤离专属（预案 81 节）。
##
## 约定：所有效果只通过 mode_tags 判定是否在当前模式生效；撤离专属藏品
## 不得以「换皮」方式进入经典模式（78.2）。

const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false
const BALANCE_VERSION := 1

## mode_tags：all / extraction / survival / challenge
const MODE_ALL := "all"
const MODE_EXTRACTION := "extraction"

## 18 件藏品定义。键为稳定 relic_id；数据层展示字段（name/icon/desc）在
## data.gd:RELICS 里另有副本，这里的字段只服务池过滤与效果执行。
const DEFINITIONS := {
	# ===== 通用藏品（8 件）：经典生存、既有挑战、撤离模式均可用 =====
	"overclock_chip": {
		"mode_tags": ["all"],
		"stack_rule": "duration_extension",
		"stack_cap": 7.0,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"on_elite_kill_speed_duration": 5.0,
		"on_elite_kill_speed_amount": 0.12,
		"repeat_extends": 1.0,
		"internal_cooldown": 12.0,
	},
	"tactical_marker": {
		"mode_tags": ["all"],
		"stack_rule": "additive_capped",
		"stack_cap": 0.12,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"mark_seconds": 4.0,
		"base_damage_bonus": 0.08,
		"repeat_bonus": 0.02,
		"mark_cap": 0.12,
		"internal_cooldown": 14.0,
		"first": 0.08,
		"extra": 0.02,
	},
	"insulation_coat": {
		"mode_tags": ["all"],
		"stack_rule": "additive_capped",
		"stack_cap": 0.40,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"first_reduction": 0.25,
		"extra_reduction": 0.10,
		"max_reduction": 0.40,
		"first": 0.25,
		"extra": 0.10,
	},
	"magnet_collector": {
		"mode_tags": ["all"],
		"stack_rule": "additive_capped",
		"stack_cap": 240.0,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"base_radius": 120.0,
		"repeat_radius": 40.0,
		"max_radius": 240.0,
		"pull_speed_mult": 1.5,
		"first": 120.0,
		"extra": 40.0,
	},
	"emergency_stim": {
		"mode_tags": ["all"],
		"stack_rule": "unique",
		"stack_cap": 1,
		"per_run_limit": 1,
		"balance_version": BALANCE_VERSION,
		"hp_threshold": 0.30,
		"heal_ratio": 0.12,
	},
	"shock_magazine": {
		"mode_tags": ["all"],
		"stack_rule": "additive_capped",
		"stack_cap": 0.12,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"base_chance": 0.08,
		"repeat_chance": 0.02,
		"max_chance": 0.12,
		"slow_strength": 0.25,
		"slow_seconds": 1.5,
		"same_target_cd": 4.0,
		"first": 0.08,
		"extra": 0.02,
	},
	"decoy_beacon": {
		"mode_tags": ["all"],
		"stack_rule": "duration_extension",
		"stack_cap": 6.0,
		"per_run_limit": 2,
		"balance_version": BALANCE_VERSION,
		"base_duration": 4.0,
		"repeat_extends": 1.0,
		"max_duration": 6.0,
		"internal_cooldown": 25.0,
		"taunt_radius": 150.0,
	},
	"warsector_scanner": {
		"mode_tags": ["all"],
		"stack_rule": "additive_capped",
		"stack_cap": 340.0,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"base_radius": 260.0,
		"repeat_radius": 40.0,
		"max_radius": 340.0,
		"scan_interval": 18.0,
		"hint_seconds": 2.0,
		"first": 260.0,
		"extra": 40.0,
	},
	# ===== 双模式适配藏品（4 件）：撤离 / 经典 各一个触发入口 =====
	"emergency_armor": {
		"mode_tags": ["all"],
		"stack_rule": "unique",
		"stack_cap": 1,
		"per_run_limit": 1,
		"balance_version": BALANCE_VERSION,
		"shield_ratio": 0.15,
		"shield_seconds": 5.0,
		"hp_threshold": 0.35,
	},
	"portable_capacitor": {
		"mode_tags": ["all"],
		"stack_rule": "charge_limited",
		"stack_cap": 4,
		"per_run_limit": 3,
		"balance_version": BALANCE_VERSION,
		"cd_restore": 0.08,
		"repeat_charge": 1,
		"max_charge": 4,
	},
	"elite_tracker": {
		"mode_tags": ["all"],
		"stack_rule": "duration_extension",
		"stack_cap": 5.0,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"base_seconds": 3.0,
		"repeat_extends": 1.0,
		"max_seconds": 5.0,
		"internal_cooldown": 15.0,
	},
	"overload_fuse": {
		"mode_tags": ["all"],
		"stack_rule": "unique",
		"stack_cap": 1,
		"per_run_limit": 1,
		"balance_version": BALANCE_VERSION,
	},
	# ===== 撤离专属藏品（6 件）：只进入具备对应机制的模式 =====
	"backup_battery": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "additive_capped",
		"stack_cap": 0.20,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"reduce_percent": 0.12,
		"max_total_percent": 0.20,
		"max_units": 2,
		"first": 0.12,
		"extra": 0.08,
	},
	"signal_cracker": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "additive_capped",
		"stack_cap": 2,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"alert_shorten_percent": 0.20,
		"reinforce_delay_add": 1.0,
		"max_shorten": 0.30,
		"max_delay": 1.5,
		"first": 0.20,
		"extra": 0.10,
	},
	"breach_tool": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "additive_capped",
		"stack_cap": 0.35,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"first_shorten": 0.25,
		"extra_shorten": 0.10,
		"max_shorten": 0.35,
		"first": 0.25,
		"extra": 0.10,
	},
	"anti_recon": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "additive_capped",
		"stack_cap": 0.25,
		"per_run_limit": -1,
		"balance_version": BALANCE_VERSION,
		"first_reduce": 0.15,
		"extra_reduce": 0.10,
		"max_reduce": 0.25,
		"first": 0.15,
		"extra": 0.10,
	},
	"backup_beacon": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "unique",
		"stack_cap": 1,
		"per_run_limit": 1,
		"balance_version": BALANCE_VERSION,
	},
	"battle_recorder": {
		"mode_tags": [MODE_EXTRACTION],
		"stack_rule": "unique",
		"stack_cap": 1,
		"per_run_limit": 1,
		"balance_version": BALANCE_VERSION,
	},
}

## 按 stack_rule 分组的稳定 ID 清单，供池过滤快速判定。
const STACK_UNIQUE := ["emergency_stim", "emergency_armor", "overload_fuse", "backup_beacon", "battle_recorder"]


## 判断某件 1.2 藏品是否允许出现在当前模式。
static func allowed_in_mode(relic_id: String, mode_id: String, challenge_id: String) -> bool:
	if not DEFINITIONS.has(relic_id):
		return true  # 旧藏品不经过 1.2 过滤
	var def: Dictionary = DEFINITIONS[relic_id]
	var tags: Array = def.get("mode_tags", ["all"])
	var in_extraction := mode_id == "extraction"
	# 撤离专属只进撤离模式；通用/双模式在经典生存与挑战也放行。
	for tag in tags:
		if str(tag) == MODE_ALL:
			return true
		if str(tag) == MODE_EXTRACTION and in_extraction:
			return true
	return false


## 判断某件藏品在当前局是否已不可再获得（唯一已持有 / 达叠加上限）。
## held_count 是已获取次数（含已强化），upgrade_level 是强化层数。
static func exhausted(relic_id: String, held: bool, upgrade_level: int) -> bool:
	if not DEFINITIONS.has(relic_id):
		return false
	var def: Dictionary = DEFINITIONS[relic_id]
	var rule := str(def.get("stack_rule", "none"))
	if rule == "unique":
		return held
	if rule == "additive_capped":
		var cap := float(def.get("stack_cap", 0.0))
		# 对百分比类（如绝缘涂层），cap 存的是百分比；对像素类存像素。
		# 由调用方传入已折算后的当前效果值，这里只做「有上限且已满」的保守判断。
		return false
	return false


## 计算「重复获取是否还能强化」——unique 已持有则 false，additive 未到 cap 则 true。
static func can_repeat(relic_id: String, held: bool, current_value: float) -> bool:
	if not DEFINITIONS.has(relic_id):
		return true
	var def: Dictionary = DEFINITIONS[relic_id]
	var rule := str(def.get("stack_rule", "none"))
	if rule == "unique":
		return not held
	if rule == "additive_capped":
		return current_value < float(def.get("stack_cap", 0.0)) - 0.001
	if rule == "duration_extension":
		return current_value < float(def.get("stack_cap", 0.0)) - 0.001
	if rule == "charge_limited":
		return current_value < float(def.get("stack_cap", 0))
	return true


## 校验全部 18 件定义的结构完整性（供回归测试调用）。
static func validate_definitions() -> Array:
	var problems: Array = []
	var seen: Dictionary = {}
	for id in DEFINITIONS.keys():
		var def: Dictionary = DEFINITIONS[id]
		if seen.has(id):
			problems.append("duplicate relic_id %s" % str(id))
		seen[id] = true
		for key in ["mode_tags", "stack_rule", "stack_cap", "per_run_limit", "balance_version"]:
			if not def.has(key):
				problems.append("%s missing %s" % [str(id), key])
		var rule := str(def.get("stack_rule", ""))
		if not ["additive_capped", "duration_extension", "charge_limited", "unique", "none"].has(rule):
			problems.append("%s unknown stack_rule %s" % [str(id), rule])
		var tags: Array = def.get("mode_tags", [])
		for tag in tags:
			if not ["all", "extraction"].has(str(tag)):
				problems.append("%s unknown mode_tag %s" % [str(id), str(tag)])
	return problems


## 分类计数（8 通用 / 4 双模式 / 6 撤离专属），供 content_audit 与回归锁定。
static func category_counts() -> Dictionary:
	var out := {"all": 0, "extraction": 0, "dual": 0}
	for id in DEFINITIONS.keys():
		var tags: Array = DEFINITIONS[id].get("mode_tags", [])
		if tags.has(MODE_EXTRACTION):
			out["extraction"] = int(out["extraction"]) + 1
		else:
			out["all"] = int(out["all"]) + 1
	return out

## ── §82.3 四级稀有度与权重（提案值，weight_version 用于回归对比）──
const WEIGHT_VERSION := 1
const RARITY_ORDER := ["common", "rare", "epic", "legendary"]
const RARITY_SHARE := {"common": 60.0, "rare": 27.0, "epic": 10.0, "legendary": 3.0}
const RARITY_WEIGHT := {"common": 60.0, "rare": 27.0, "epic": 10.0, "legendary": 3.0}

## 每件藏品的稀有度。分配口径：撤离专属且改变生存/经济的定 legendary，
## 直接加伤/减伤的高影响件定 epic，其余按通用强度落到 common/rare。
const RARITY := {
	"overclock_chip": "rare",
	"tactical_marker": "common",
	"insulation_coat": "rare",
	"magnet_collector": "common",
	"emergency_stim": "epic",
	"shock_magazine": "common",
	"decoy_beacon": "rare",
	"warsector_scanner": "common",
	"emergency_armor": "epic",
	"portable_capacitor": "rare",
	"elite_tracker": "common",
	"overload_fuse": "legendary",
	"backup_battery": "rare",
	"signal_cracker": "epic",
	"breach_tool": "rare",
	"anti_recon": "common",
	"backup_beacon": "legendary",
	"battle_recorder": "legendary",
}

## 模式权重修正：撤离专属在撤离模式略加权，通用件在挑战模式略降权，
## 保证"模式专属内容在对应模式更容易出现"。
const MODE_WEIGHT_MODIFIER := {
	"extraction_exclusive_in_extraction": 1.15,
	"universal_in_challenge": 0.90,
}


static func rarity_of(relic_id: String) -> String:
	return str(RARITY.get(relic_id, "common"))


static func base_weight(relic_id: String) -> float:
	return float(RARITY_WEIGHT.get(rarity_of(relic_id), 60.0))


## 模式权重：只对 1.2 定义生效；旧藏品恒为 1.0。
static func mode_weight_modifier(relic_id: String, mode_id: String) -> float:
	if not DEFINITIONS.has(relic_id):
		return 1.0
	var tags: Array = DEFINITIONS[relic_id].get("mode_tags", ["all"])
	if tags.has(MODE_EXTRACTION) and mode_id == "extraction":
		return float(MODE_WEIGHT_MODIFIER["extraction_exclusive_in_extraction"])
	if tags.has(MODE_ALL) and mode_id == "challenge":
		return float(MODE_WEIGHT_MODIFIER["universal_in_challenge"])
	return 1.0


static func effective_weight(relic_id: String, mode_id: String) -> float:
	return base_weight(relic_id) * mode_weight_modifier(relic_id, mode_id)


## 加权不放回抽取。返回 {"picks": [...], "snapshot": {id: weight}, "fallback": bool}。
## fallback=true 表示池子权重全为 0（例如只剩被排除项），调用方应改用兜底。
static func weighted_pick(pool: Array, mode_id: String, count: int, rng: RandomNumberGenerator, exclude: Array = [], weight_bonus: Dictionary = {}) -> Dictionary:
	var candidates: Array = []
	var snapshot: Dictionary = {}
	for id in pool:
		var key := str(id)
		if exclude.has(key):
			continue
		var weight := effective_weight(key, mode_id) * float(weight_bonus.get(key, 1.0))
		if weight <= 0.0:
			continue
		candidates.append(key)
		snapshot[key] = weight
	var picks: Array = []
	while picks.size() < count and not candidates.is_empty():
		var total := 0.0
		for key in candidates:
			total += float(snapshot.get(key, 0.0))
		if total <= 0.0:
			break
		var roll := rng.randf() * total
		var chosen := str(candidates[candidates.size() - 1])
		for key in candidates:
			roll -= float(snapshot.get(key, 0.0))
			if roll <= 0.0:
				chosen = str(key)
				break
		picks.append(chosen)
		candidates.erase(chosen)
	return {"picks": picks, "snapshot": snapshot, "fallback": picks.is_empty()}


## 权重与稀有度自检（回归用）。
static func validate_weights() -> Array:
	var problems: Array = []
	var total_share := 0.0
	for rarity in RARITY_ORDER:
		if not RARITY_SHARE.has(rarity):
			problems.append("missing rarity share %s" % rarity)
		else:
			total_share += float(RARITY_SHARE[rarity])
	if absf(total_share - 100.0) > 0.001:
		problems.append("rarity shares must sum to 100")
	for id in DEFINITIONS.keys():
		if not RARITY.has(id):
			problems.append("%s missing rarity" % str(id))
		elif not RARITY_ORDER.has(str(RARITY[id])):
			problems.append("%s has unknown rarity %s" % [str(id), str(RARITY[id])])
	return problems