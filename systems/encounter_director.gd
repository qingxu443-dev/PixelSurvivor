extends RefCounted

## 1.2 WP7 — 撤离模式敌人调度、精英原型与 Boss 阶段控制。
## 纯数据层：不创建 Node、不绘制、不播放声音，只产出 spawn / 阶段事件供上层消费。
## 所有数值均为 PLACEHOLDER（未冻结前不得当作最终平衡值），且不改动
## data/content_catalog.gd 里 1.1 的 5 精英 / 3 Boss 计数。

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false

const ThreatBudget = preload("res://systems/threat_budget.gd")

## 三类 1.2 战术精英。signal_jammer 干扰撤离信号、hold_breaker 压迫守点区、
## path_hunter 追踪玩家路径；Boss 永不因猎印改变阶段脚本或仇恨。
## role 是三类语义，ROSTER 里每个具名敌人挂到其中一个 role 上：
## 精英化时先抽 role，再从该 role 的成员里抽具体身份，外观与行为才对得上。
const ELITE_ARCHETYPES := {
	"signal_jammer": {
		"role": "signal", "markable": false, "lure_resist": 0.5, "threat": 2.0,
	},
	"hold_breaker": {
		"role": "hold", "markable": true, "lure_resist": 0.25, "threat": 2.5,
	},
	"path_hunter": {
		"role": "chase", "markable": true, "lure_resist": 0.0, "threat": 1.5,
	},
}

## 撤离模式常规敌人名单（WP4 六个具名敌人）。这里只放「调度用」的 role 与权重；
## 生命/移速/体量在 data.gd 的 KINDS，造型在 art.gd 的 SHAPES。
## 三处键集必须一致，由 tests/enemy_roster_regression.gd 双向校验。
const ROSTER := {
	"tracking_drone": {"role": "chase", "weight": 4},
	"looter": {"role": "chase", "weight": 2},
	"jammer": {"role": "signal", "weight": 2},
	"signal_summoner": {"role": "signal", "weight": 1},
	"armored_guard": {"role": "hold", "weight": 2},
	"bomber": {"role": "hold", "weight": 3},
}

const PHASE_PRESSURE := {
	"explore": 1.0,
	"objective": 1.2,
	"beacon": 1.8,
	"hold": 2.4,
	"countdown": 3.0,
	"resolved": 0.0,
}

const BOSS_PHASE_DORMANT := "dormant"
const BOSS_PHASE_APPROACH := "approach"
const BOSS_PHASE_EXPOSED := "exposed"
const BOSS_PHASE_ENRAGED := "enraged"
const BOSS_PHASE_DEFEATED := "defeated"

const DEFAULT_CONFIG := {
	"base_wave_count": 3,
	"max_wave_count": 9,
	"max_concurrent": 24,
	"elite_chance": 0.35,
	"elite_cooldown_waves": 2,
	"boss_hp": 1000.0,
	"boss_enrage_ratio": 0.3,
	"boss_expose_seconds": 4.0,
	"spawn_tries": 40,
}


static func create(run_id: String, seed_value: int, overrides: Dictionary = {}) -> Dictionary:
	var config := DEFAULT_CONFIG.duplicate(true)
	for key in overrides.keys():
		if config.has(key):
			config[key] = overrides[key]
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": run_id,
		"seed": seed_value,
		"rng_state": absi(seed_value) + 1,
		"config": config,
		"wave_index": 0,
		"elite_cooldown": 0,
		"active_count": 0,
		"events": [],
		"boss": {},
		# 威胁预算：默认不挂。挂上后刷怪要过预算与职责上限，未挂时行为与 1.1 一致。
		"budget": {},
		# 精英词缀抽取状态：同种子回放必须抽到同一组词缀。
		"affix_state": {"state": absi(seed_value) + 7},
		"disposed": false,
	}


## 给调度器挂一份威胁预算（见 systems/threat_budget.gd）。
static func attach_budget(d: Dictionary, budget: Dictionary) -> void:
	d["budget"] = budget


static func drain_affix_state(d: Dictionary) -> Dictionary:
	return d.get("affix_state", {"state": 1})


static func validate(d: Dictionary) -> Array:
	var problems: Array = []
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if str(d.get("run_id", "")) == "":
		problems.append("run_id is empty")
	var config: Dictionary = d.get("config", {})
	for key in DEFAULT_CONFIG.keys():
		if not config.has(key):
			problems.append("missing config " + str(key))
	if int(config.get("max_wave_count", 0)) < int(config.get("base_wave_count", 1)):
		problems.append("max_wave_count below base_wave_count")
	if float(config.get("elite_chance", 0.0)) < 0.0 or float(config.get("elite_chance", 0.0)) > 1.0:
		problems.append("elite_chance out of range")
	if float(config.get("boss_enrage_ratio", 0.0)) <= 0.0 or float(config.get("boss_enrage_ratio", 0.0)) >= 1.0:
		problems.append("boss_enrage_ratio out of range")
	var budget: Dictionary = d.get("budget", {})
	if not budget.is_empty():
		for problem in ThreatBudget.validate(budget):
			problems.append("budget: " + str(problem))
	return problems


static func pressure(phase: String) -> float:
	return float(PHASE_PRESSURE.get(phase, 0.0))


static func _next(d: Dictionary) -> float:
	var state: int = int(d.get("rng_state", 1))
	var nxt: int = (state * 1103515245 + 12345) & 0x7fffffff
	d["rng_state"] = nxt
	return float(nxt) / 2147483647.0


static func _cell_key(cell: Array) -> String:
	return "%d,%d" % [int(cell[0]), int(cell[1])]


## 某个 role 下的具名敌人，按 id 排序——排序是为了同种子回放得到同一结果。
static func role_members(role: String) -> Array:
	var out: Array = []
	for kind in ROSTER.keys():
		if str(ROSTER[kind]["role"]) == role:
			out.append(str(kind))
	out.sort()
	return out


## 具名敌人或 elite 原型对应的 role；未知 id 返回空串。
## 猎印与精英化都走这里，避免同一个语义在两处各写一份映射。
static func role_of(target_id: String) -> String:
	if ROSTER.has(target_id):
		return str(ROSTER[target_id]["role"])
	if ELITE_ARCHETYPES.has(target_id):
		return str(ELITE_ARCHETYPES[target_id]["role"])
	return ""


## 常规槽位按权重抽一个具名敌人。
static func _weighted_roster_kind(d: Dictionary) -> String:
	var ids: Array = ROSTER.keys()
	ids.sort()
	var total := 0
	for kind in ids:
		total += int(ROSTER[kind]["weight"])
	if total <= 0 or ids.is_empty():
		return "grunt"
	var roll := int(_next(d) * float(total))
	for kind in ids:
		roll -= int(ROSTER[kind]["weight"])
		if roll < 0:
			return str(kind)
	return str(ids[ids.size() - 1])


## 生成本波敌人。撤离守点区与已占用格绝不生成任何单位；
## 同种子 + 同输入必得同一结果，便于固定种子回放。
static func spawn_wave(d: Dictionary, phase: String, occupied: Array, hold_cells: Array, width: int, height: int) -> Array:
	var out: Array = []
	if bool(d.get("disposed", false)) or pressure(phase) <= 0.0 or width <= 0 or height <= 0:
		return out
	var config: Dictionary = d["config"]
	var want: int = int(round(float(config["base_wave_count"]) * pressure(phase)))
	want = mini(want, int(config["max_wave_count"]))
	want = mini(want, maxi(int(config["max_concurrent"]) - int(d.get("active_count", 0)), 0))
	var blocked: Dictionary = {}
	for cell in occupied:
		blocked[_cell_key(cell)] = true
	for cell in hold_cells:
		blocked[_cell_key(cell)] = true
	var elite_pending := false
	if int(d.get("elite_cooldown", 0)) <= 0 and phase != "explore" and _next(d) < float(config["elite_chance"]):
		elite_pending = true
	var tries := int(config["spawn_tries"])
	var budget: Dictionary = d.get("budget", {})
	var placed := 0
	while placed < want and tries > 0:
		tries -= 1
		var cell: Array = [int(_next(d) * width), int(_next(d) * height)]
		var key := _cell_key(cell)
		if blocked.has(key):
			continue
		blocked[key] = true
		var kind := "grunt"
		var variant := ""
		var elite := false
		var threat := 1.0
		if elite_pending and placed == 0:
			var ids: Array = ELITE_ARCHETYPES.keys()
			ids.sort()
			kind = str(ids[int(_next(d) * ids.size())])
			var elite_role := role_of(kind)
			# 预算不够、同屏精英已达上限时，这一波退化成普通敌人，而不是整波作废。
			if not budget.is_empty() and not ThreatBudget.can_spawn(budget, phase, elite_role, true):
				elite_pending = false
				kind = "grunt"
				d["elite_cooldown"] = maxi(int(d.get("elite_cooldown", 0)), 1)
				variant = _weighted_roster_kind(d)
			else:
				threat = float(ELITE_ARCHETYPES[kind]["threat"])
				elite = true
				# 先定 role 再定身份：精英的贴图必须是它那个 role 的成员，
				# 否则「干扰信号的精英」会长成装甲守卫的样子。
				var members: Array = role_members(str((ELITE_ARCHETYPES[kind] as Dictionary)["role"]))
				variant = str(members[int(_next(d) * members.size())])
				d["elite_cooldown"] = int(config["elite_cooldown_waves"])
				(d["events"] as Array).append("elite_spawned")
		else:
			variant = _weighted_roster_kind(d)
		if not budget.is_empty():
			var role := role_of(variant)
			if role == "":
				role = "chase"
			if not ThreatBudget.can_spawn(budget, phase, role, elite):
				# 预算耗尽时优先停止新增威胁，而不是继续堆单位（§29.2）。
				(d["events"] as Array).append("budget_exhausted")
				break
			ThreatBudget.commit(budget, role, elite)
		out.append({
			"id": "%s:w%d:%d" % [str(d["run_id"]), int(d["wave_index"]), placed],
			"kind": kind,
			"variant": variant,
			"elite": elite,
			"cell": cell,
			"phase": phase,
			"threat": threat,
		})
		placed += 1
	d["wave_index"] = int(d["wave_index"]) + 1
	if int(d.get("elite_cooldown", 0)) > 0:
		d["elite_cooldown"] = int(d["elite_cooldown"]) - 1
	d["active_count"] = int(d["active_count"]) + out.size()
	if not out.is_empty():
		(d["events"] as Array).append("wave_spawned")
	return out


static func despawn(d: Dictionary, count: int) -> void:
	d["active_count"] = maxi(int(d.get("active_count", 0)) - maxi(count, 0), 0)


static func spawn_boss(d: Dictionary) -> void:
	if not (d["boss"] as Dictionary).is_empty():
		return
	var hp := float((d["config"] as Dictionary)["boss_hp"])
	d["boss"] = {
		"hp": hp,
		"max_hp": hp,
		"phase": BOSS_PHASE_DORMANT,
		"expose_remaining": 0.0,
		"aggro_owner": "script",
		"markable": true,
	}
	(d["events"] as Array).append("boss_spawned")


static func update(d: Dictionary, delta: float) -> Array:
	var emitted: Array = []
	if (d["boss"] as Dictionary).is_empty() or delta <= 0.0:
		return emitted
	var boss: Dictionary = d["boss"]
	var config: Dictionary = d["config"]
	if float(boss.get("expose_remaining", 0.0)) > 0.0:
		boss["expose_remaining"] = maxf(float(boss["expose_remaining"]) - delta, 0.0)
		if float(boss["expose_remaining"]) == 0.0 and str(boss["phase"]) == BOSS_PHASE_EXPOSED:
			boss["phase"] = BOSS_PHASE_APPROACH
			emitted.append("boss_weakpoint_closed")
	if str(boss["phase"]) == BOSS_PHASE_DORMANT:
		boss["phase"] = BOSS_PHASE_APPROACH
		emitted.append("boss_approach")
	for event in emitted:
		(d["events"] as Array).append(event)
	return emitted


## 弱点窗口：只有暴露或狂暴阶段才能被有效命中，避免常态无脑磨血。
static func expose_weakpoint(d: Dictionary) -> bool:
	var boss: Dictionary = d.get("boss", {})
	if boss.is_empty() or str(boss.get("phase", "")) == BOSS_PHASE_DEFEATED:
		return false
	boss["phase"] = BOSS_PHASE_EXPOSED
	boss["expose_remaining"] = float((d["config"] as Dictionary)["boss_expose_seconds"])
	(d["events"] as Array).append("boss_weakpoint_opened")
	return true


static func apply_boss_damage(d: Dictionary, amount: float, weakpoint_hit: bool) -> Dictionary:
	var boss: Dictionary = d.get("boss", {})
	var result := {"applied": false, "damage": 0.0, "phase": str(boss.get("phase", ""))}
	if boss.is_empty() or amount <= 0.0 or str(boss.get("phase", "")) == BOSS_PHASE_DEFEATED:
		return result
	var vulnerable := weakpoint_hit or str(boss.get("phase", "")) == BOSS_PHASE_EXPOSED or str(boss.get("phase", "")) == BOSS_PHASE_ENRAGED
	if not vulnerable:
		(d["events"] as Array).append("boss_armored")
		return result
	var dealt: float = minf(amount, float(boss["hp"]))
	boss["hp"] = maxf(float(boss["hp"]) - dealt, 0.0)
	result["applied"] = true
	result["damage"] = dealt
	var config: Dictionary = d["config"]
	if float(boss["hp"]) <= 0.0:
		boss["phase"] = BOSS_PHASE_DEFEATED
		(d["events"] as Array).append("boss_defeated")
	elif float(boss["hp"]) / float(boss["max_hp"]) <= float(config["boss_enrage_ratio"]):
		boss["phase"] = BOSS_PHASE_ENRAGED
		(d["events"] as Array).append("boss_enraged")
	result["phase"] = str(boss["phase"])
	return result


## 猎印可以标记 Boss，但绝不改写仇恨与阶段脚本（预案 98.8 / 103.7）。
static func apply_mark(d: Dictionary, target_id: String) -> Dictionary:
	var result := {"target_id": target_id, "marked": false, "redirects_aggro": false, "lure_effectiveness": 0.0}
	if target_id == "boss":
		var boss: Dictionary = d.get("boss", {})
		result["marked"] = not boss.is_empty() and bool(boss.get("markable", false))
		return result
	if ELITE_ARCHETYPES.has(target_id):
		return _mark_by_archetype(result, ELITE_ARCHETYPES[target_id])
	# 具名敌人按它所属 role 的抗性算：装甲守卫该按「守点型」处理，
	# 不能因为它在 ROSTER 里就退回成无抗性的普通杂兵。
	if ROSTER.has(target_id):
		var role := role_of(target_id)
		for archetype_id in ELITE_ARCHETYPES.keys():
			if str((ELITE_ARCHETYPES[archetype_id] as Dictionary)["role"]) == role:
				return _mark_by_archetype(result, ELITE_ARCHETYPES[archetype_id])
	result["marked"] = true
	result["redirects_aggro"] = true
	result["lure_effectiveness"] = 1.0
	return result


static func _mark_by_archetype(result: Dictionary, archetype: Dictionary) -> Dictionary:
	result["marked"] = bool(archetype["markable"])
	var resist := float(archetype["lure_resist"])
	result["redirects_aggro"] = result["marked"] and resist < 0.5
	result["lure_effectiveness"] = (1.0 - resist) if result["redirects_aggro"] else 0.0
	return result


static func drain_events(d: Dictionary) -> Array:
	var out: Array = (d["events"] as Array).duplicate()
	(d["events"] as Array).clear()
	return out


## 关卡卸载：清空敌人、Boss、临时事件与随机状态，避免残留到下一局。
static func dispose(d: Dictionary) -> void:
	d["boss"] = {}
	d["active_count"] = 0
	d["wave_index"] = 0
	d["elite_cooldown"] = 0
	d["rng_state"] = absi(int(d.get("seed", 0))) + 1
	d["affix_state"] = {"state": absi(int(d.get("seed", 0))) + 7}
	var budget: Dictionary = d.get("budget", {})
	if not budget.is_empty():
		budget["spent"] = 0.0
		budget["alive_total"] = 0
		budget["alive_roles"] = {}
		(budget["events"] as Array).clear()
	(d["events"] as Array).clear()
	d["disposed"] = true
