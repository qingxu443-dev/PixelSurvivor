extends RefCounted

## 1.2 收尾 —— 数值基线注册表（P0-02）。
##
## 存在意义：项目里所有「可调数字」过去散在 8 个模块里，各自写着「这是占位值」，
## 没人能回答「这个 36 是什么、谁定的、范围多少、改了会影响什么」。
## 这张表把每个数字变成一条有 ID、有来源、有上下限、有影响面的记录。
##
## 口径（重要，别误读）：
##   - `status = "frozen_baseline"`：数值已定稿进 1.2 发售基线，代码以它为准；
##   - `BALANCE_VERIFIED = false`：基线不等于实测平衡，真机/长局数据仍待记录；
##   - 数值来源必须能被 `live_value()` 复核，防止注册表和代码各说各话
##     （`tests/numbers_baseline_1_2_regression.gd` 逐条比对）。
##
## 冻结流程见 docs/NUMBERS_1_2_BASELINE.md：改值 → 改本表 → 改代码 → 跑回归 →
## 在文档「变更记录」里留旧值/新值/理由/影响面。三者缺一不可。

const ExtractionRules = preload("res://core/extraction_rules.gd")
const ThreatBudget = preload("res://systems/threat_budget.gd")
const BossProfiles = preload("res://systems/boss_profiles_1_2.gd")
const EliteAffixes = preload("res://systems/elite_affixes.gd")
const FacilitySites = preload("res://systems/facility_sites_1_2.gd")

const SCHEMA_VERSION := 1
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false

## 每组必须存在，缺组即视为表被改坏。
const REQUIRED_GROUPS: Array = ["EXT", "THR", "DIF", "ELT", "BOSS", "FAC", "RES"]

## 单条字段：id / group / name / value / unit / source / min / max / affects / tunable / status / note
const ENTRIES: Array = [
	# ---- 撤离流程（EXT）----
	{"id": "EXT-01", "group": "EXT", "name": "信标充能时长", "value": 8.0, "unit": "s",
		"source": "core/extraction_rules.gd DEFAULT_RULES.beacon_seconds", "min": 4.0, "max": 15.0,
		"affects": "撤离流程 / 电力节点减免", "tunable": true, "status": "frozen_baseline",
		"note": "设施 FAC-01 可把它压到 80%，下限 4 秒"},
	{"id": "EXT-02", "group": "EXT", "name": "守点时长", "value": 30.0, "unit": "s",
		"source": "core/extraction_rules.gd DEFAULT_RULES.hold_seconds", "min": 15.0, "max": 60.0,
		"affects": "守点阶段 / 波次压力", "tunable": true, "status": "frozen_baseline",
		"note": "离开守点区即中断，进度保留"},
	{"id": "EXT-03", "group": "EXT", "name": "撤离倒计时", "value": 90.0, "unit": "s",
		"source": "core/extraction_rules.gd DEFAULT_RULES.countdown_seconds", "min": 45.0, "max": 150.0,
		"affects": "收尾压力 / 转移撤离点加成", "tunable": true, "status": "frozen_baseline",
		"note": "设施 FAC-06 可 +30 秒"},
	{"id": "EXT-04", "group": "EXT", "name": "撤离台半径", "value": 96.0, "unit": "px",
		"source": "core/extraction_rules.gd DEFAULT_RULES.hold_radius", "min": 64.0, "max": 160.0,
		"affects": "守点判定 / 调度器留空区", "tunable": true, "status": "frozen_baseline",
		"note": "调度器按此半径留空，避免刷脸"},
	{"id": "EXT-05", "group": "EXT", "name": "撤离总窗口", "value": 128.0, "unit": "s",
		"source": "core/extraction_rules.gd total_window(默认规则) 派生值", "min": 64.0, "max": 225.0,
		"affects": "HUD 估算 / 关卡时长目标", "tunable": false, "status": "frozen_baseline",
		"note": "派生值：8 + 30 + 90；改上面三条必须同步"},
	{"id": "EXT-06", "group": "EXT", "name": "任务节点数", "value": 2.0, "unit": "个",
		"source": "main.gd _start_extraction_run 的 MissionGraph.create", "min": 2.0, "max": 3.0,
		"affects": "主线 + 备用终端 / 软锁保护", "tunable": false, "status": "documented",
		"note": "主线失败可由备用终端兜底，不出现死局；数量在 main.gd 的任务表里，不做数值复核"},

	# ---- 威胁预算（THR）----
	{"id": "THR-01", "group": "THR", "name": "单次遭遇硬上限", "value": 36.0, "unit": "点",
		"source": "systems/threat_budget.gd FIELDS.threat_budget", "min": 20.0, "max": 60.0,
		"affects": "所有撤离刷怪", "tunable": true, "status": "frozen_baseline", "note": "阶段预算之和不得超过它"},
	{"id": "THR-02", "group": "THR", "name": "刷怪窗口", "value": 2.4, "unit": "s",
		"source": "systems/threat_budget.gd FIELDS.spawn_window", "min": 1.2, "max": 4.0,
		"affects": "波次节奏 / 手机帧率", "tunable": true, "status": "frozen_baseline", "note": "与 main.gd 的 extraction_spawn_timer 同值"},
	{"id": "THR-03", "group": "THR", "name": "同屏上限", "value": 24.0, "unit": "只",
		"source": "systems/threat_budget.gd FIELDS.max_alive_count", "min": 12.0, "max": 40.0,
		"affects": "同屏压力 / 性能", "tunable": true, "status": "frozen_baseline", "note": "城区可由调度覆盖到 26"},
	{"id": "THR-04", "group": "THR", "name": "职责上限（追击/信号/守点）", "value": 14.0, "unit": "只",
		"source": "systems/threat_budget.gd FIELDS.role_caps.chase", "min": 6.0, "max": 20.0,
		"affects": "敌人构成", "tunable": true, "status": "frozen_baseline", "note": "signal 6 / hold 8，结构不变"},
	{"id": "THR-05", "group": "THR", "name": "精英预算", "value": 6.0, "unit": "点",
		"source": "systems/threat_budget.gd FIELDS.elite_budget", "min": 4.0, "max": 10.0,
		"affects": "精英出现频率", "tunable": true, "status": "frozen_baseline", "note": "同屏精英上限 1"},
	{"id": "THR-06", "group": "THR", "name": "阶段预算：探索", "value": 7.0, "unit": "点",
		"source": "systems/threat_budget.gd PHASE_BUDGET.explore", "min": 4.0, "max": 12.0,
		"affects": "开局压力", "tunable": true, "status": "frozen_baseline", "note": "objective 11 / beacon 16"},
	{"id": "THR-07", "group": "THR", "name": "阶段预算：守点", "value": 22.0, "unit": "点",
		"source": "systems/threat_budget.gd PHASE_BUDGET.hold", "min": 14.0, "max": 30.0,
		"affects": "守点压力峰值", "tunable": true, "status": "frozen_baseline", "note": "countdown 28 为全局限值"},
	{"id": "THR-08", "group": "THR", "name": "预算恢复速度", "value": 0.45, "unit": "点/s",
		"source": "systems/threat_budget.gd REGEN_PER_SECOND", "min": 0.2, "max": 1.0,
		"affects": "清场后的再压速度", "tunable": true, "status": "frozen_baseline", "note": "喘息期额外 +1.6/s，持续 4 秒"},

	# ---- 难度（DIF）----
	{"id": "DIF-01", "group": "DIF", "name": "普通难度预算系数", "value": 1.0, "unit": "×",
		"source": "systems/threat_budget.gd DIFFICULTY_SCALE.normal", "min": 1.0, "max": 1.0,
		"affects": "普通难度全部刷怪", "tunable": false, "status": "frozen_baseline", "note": "基准线，不允许改"},
	{"id": "DIF-02", "group": "DIF", "name": "困难难度预算系数", "value": 1.15, "unit": "×",
		"source": "systems/threat_budget.gd DIFFICULTY_SCALE.hard", "min": 1.05, "max": 1.25,
		"affects": "困难难度", "tunable": true, "status": "frozen_baseline", "note": "与极限保持 0.15 的档差"},
	{"id": "DIF-03", "group": "DIF", "name": "极限难度预算系数", "value": 1.3, "unit": "×",
		"source": "systems/threat_budget.gd DIFFICULTY_SCALE.extreme", "min": 1.2, "max": 1.45,
		"affects": "极限难度", "tunable": true, "status": "frozen_baseline", "note": "上限受 THR-01 硬压"},

	# ---- 精英词缀（ELT）----
	{"id": "ELT-01", "group": "ELT", "name": "精英主词缀上限", "value": 2.0, "unit": "个",
		"source": "systems/elite_affixes.gd MAX_AFFIXES", "min": 1.0, "max": 2.0,
		"affects": "精英强度 / 可读性", "tunable": false, "status": "frozen_baseline", "note": "硬上限，组合表另有禁配"},
	{"id": "ELT-02", "group": "ELT", "name": "词缀奖励倍率上限", "value": 1.3, "unit": "×",
		"source": "systems/elite_affixes.gd MAX_REWARD_MULTIPLIER", "min": 1.0, "max": 1.5,
		"affects": "精英掉落", "tunable": true, "status": "frozen_baseline", "note": "词缀数量不叠加奖励"},

	# ---- 两名主题 Boss（BOSS）----
	{"id": "BOSS-01", "group": "BOSS", "name": "熔炉监管者生命", "value": 1650.0, "unit": "HP",
		"source": "systems/boss_profiles_1_2.gd BOSSES.furnace_overseer.hp", "min": 1200.0, "max": 2400.0,
		"affects": "工业区撤离 Boss 战", "tunable": true, "status": "frozen_baseline", "note": "目标击杀 45~70 秒（待实测）"},
	{"id": "BOSS-02", "group": "BOSS", "name": "零号监管 AI 生命", "value": 1500.0, "unit": "HP",
		"source": "systems/boss_profiles_1_2.gd BOSSES.warden_zero_ai.hp", "min": 1100.0, "max": 2200.0,
		"affects": "城区撤离 Boss 战", "tunable": true, "status": "frozen_baseline", "note": "有假身，单体窗口略短"},
	{"id": "BOSS-03", "group": "BOSS", "name": "Boss 攻击间隔（首阶段）", "value": 4.6, "unit": "s",
		"source": "systems/boss_profiles_1_2.gd attack_interval 基值", "min": 3.6, "max": 6.0,
		"affects": "预警可读性", "tunable": true, "status": "frozen_baseline", "note": "每阶段 -0.7，下限 2.6"},
	{"id": "BOSS-04", "group": "BOSS", "name": "Boss 攻击间隔下限", "value": 2.6, "unit": "s",
		"source": "systems/boss_profiles_1_2.gd attack_interval 下限", "min": 2.0, "max": 3.2,
		"affects": "第三阶段节奏", "tunable": true, "status": "frozen_baseline", "note": "低于 2.6 手机端读不出前摇"},
	{"id": "BOSS-05", "group": "BOSS", "name": "核心暴露倍率", "value": 1.5, "unit": "×",
		"source": "systems/boss_profiles_1_2.gd EXPOSE_MULTIPLIER", "min": 1.2, "max": 2.0,
		"affects": "Boss 主要输出窗口", "tunable": true, "status": "frozen_baseline", "note": "设计意图：靠窗口而不是堆血"},
	{"id": "BOSS-06", "group": "BOSS", "name": "重启期减伤", "value": 0.35, "unit": "剩余承伤",
		"source": "systems/boss_profiles_1_2.gd REBOOT_ARMOR", "min": 0.2, "max": 0.6,
		"affects": "零号监管 AI 防御窗口", "tunable": true, "status": "frozen_baseline", "note": "重启是防御窗口，别当输出窗口"},
	{"id": "BOSS-07", "group": "BOSS", "name": "增援上限", "value": 3.0, "unit": "只",
		"source": "systems/boss_profiles_1_2.gd MAX_ADD_CAP", "min": 2.0, "max": 4.0,
		"affects": "Boss 场地压力", "tunable": true, "status": "frozen_baseline", "note": "熔炉 3 / 零号 2"},

	# ---- 六类撤离设施（FAC）----
	{"id": "FAC-01", "group": "FAC", "name": "电力节点引导", "value": 2.5, "unit": "s",
		"source": "systems/facility_sites_1_2.gd PROFILES.power_node.channel", "min": 1.5, "max": 4.0,
		"affects": "信标充能 -20%", "tunable": true, "status": "frozen_baseline", "note": "受击即中断"},
	{"id": "FAC-02", "group": "FAC", "name": "熔炉阀门热区", "value": 130.0, "unit": "px",
		"source": "systems/facility_sites_1_2.gd PROFILES.furnace_valve.zone_radius", "min": 90.0, "max": 180.0,
		"affects": "区域压制 5 秒", "tunable": true, "status": "frozen_baseline", "note": "伤害 1/次，减速 15%"},
	{"id": "FAC-03", "group": "FAC", "name": "警报塔静默窗口", "value": 20.0, "unit": "s",
		"source": "systems/facility_sites_1_2.gd PROFILES.alarm_tower.spawn_block", "min": 10.0, "max": 30.0,
		"affects": "停止增援 / 失败则立刻增援", "tunable": true, "status": "frozen_baseline", "note": "引导被打断＝拉响警报"},
	{"id": "FAC-04", "group": "FAC", "name": "监控终端情报窗口", "value": 8.0, "unit": "s",
		"source": "systems/facility_sites_1_2.gd PROFILES.surveillance_terminal.reveal", "min": 4.0, "max": 12.0,
		"affects": "设施标记 + 12 经验", "tunable": true, "status": "frozen_baseline", "note": "附带 3 秒敌方扫描"},
	{"id": "FAC-05", "group": "FAC", "name": "电子干扰区减速", "value": 0.2, "unit": "比例",
		"source": "systems/facility_sites_1_2.gd PROFILES.jam_zone.slow", "min": 0.1, "max": 0.35,
		"affects": "区域内敌人机动", "tunable": true, "status": "frozen_baseline", "note": "半径 150，每 0.5 秒刷新"},
	{"id": "FAC-06", "group": "FAC", "name": "转移撤离点加成", "value": 30.0, "unit": "s",
		"source": "systems/facility_sites_1_2.gd PROFILES.transfer_point.countdown_bonus", "min": 15.0, "max": 45.0,
		"affects": "撤离倒计时延长", "tunable": true, "status": "frozen_baseline", "note": "上线只加一次，不逐帧叠加"},

	# ---- 四类资源口径（RES）----
	{"id": "RES-01", "group": "RES", "name": "生命（HP）", "value": 0.0, "unit": "点",
		"source": "main.gd hp / hurt_player / heal", "min": 0.0, "max": 20.0,
		"affects": "死亡判定 / 设施代价", "tunable": false, "status": "documented", "note": "上限由角色与难度配置决定，不在本表冻结"},
	{"id": "RES-02", "group": "RES", "name": "临时生命", "value": 0.0, "unit": "点",
		"source": "main.gd temp_hearts / TEMP_CAP", "min": 0.0, "max": 6.0,
		"affects": "受击顺序：护盾 → 临时生命 → 真实生命", "tunable": false, "status": "documented", "note": "优先于真实生命扣减"},
	{"id": "RES-03", "group": "RES", "name": "能量碎片", "value": 0.0, "unit": "个",
		"source": "main.gd energy_fragments", "min": 0.0, "max": 99.0,
		"affects": "1.1 设施维修 / 撤离物资", "tunable": false, "status": "documented", "note": "来源：精英击杀、空投、事件"},
	{"id": "RES-04", "group": "RES", "name": "经验（XP）", "value": 0.0, "unit": "点",
		"source": "main.gd xp / level_up", "min": 0.0, "max": 9999.0,
		"affects": "升级节奏 / 监控终端奖励", "tunable": false, "status": "documented", "note": "失败撤离不清零，按结算规则折算"},
]


static func ids() -> Array:
	var out: Array = []
	for entry in ENTRIES:
		out.append(str((entry as Dictionary)["id"]))
	return out


static func by_id(id: String) -> Dictionary:
	for entry in ENTRIES:
		if str((entry as Dictionary)["id"]) == id:
			return (entry as Dictionary).duplicate(true)
	return {}


static func by_group(group: String) -> Array:
	var out: Array = []
	for entry in ENTRIES:
		if str((entry as Dictionary)["group"]) == group:
			out.append((entry as Dictionary).duplicate(true))
	return out


## 代码里的真实值。注册表与代码对不上时，回归测试必须红。
static func live_value(id: String) -> Variant:
	match id:
		"EXT-01": return float(ExtractionRules.DEFAULT_RULES["beacon_seconds"])
		"EXT-02": return float(ExtractionRules.DEFAULT_RULES["hold_seconds"])
		"EXT-03": return float(ExtractionRules.DEFAULT_RULES["countdown_seconds"])
		"EXT-04": return float(ExtractionRules.DEFAULT_RULES["hold_radius"])
		"EXT-05": return float(ExtractionRules.total_window(ExtractionRules.defaults()))
		"THR-01": return float(ThreatBudget.FIELDS["threat_budget"])
		"THR-02": return float(ThreatBudget.FIELDS["spawn_window"])
		"THR-03": return float(ThreatBudget.FIELDS["max_alive_count"])
		"THR-04": return float((ThreatBudget.FIELDS["role_caps"] as Dictionary)["chase"])
		"THR-05": return float(ThreatBudget.FIELDS["elite_budget"])
		"THR-06": return float(ThreatBudget.PHASE_BUDGET["explore"])
		"THR-07": return float(ThreatBudget.PHASE_BUDGET["hold"])
		"THR-08": return float(ThreatBudget.REGEN_PER_SECOND)
		"DIF-01": return float(ThreatBudget.DIFFICULTY_SCALE["normal"])
		"DIF-02": return float(ThreatBudget.DIFFICULTY_SCALE["hard"])
		"DIF-03": return float(ThreatBudget.DIFFICULTY_SCALE["extreme"])
		"ELT-01": return float(EliteAffixes.MAX_AFFIXES)
		"ELT-02": return float(EliteAffixes.MAX_REWARD_MULTIPLIER)
		"BOSS-01": return float((BossProfiles.BOSSES["furnace_overseer"] as Dictionary)["hp"])
		"BOSS-02": return float((BossProfiles.BOSSES["warden_zero_ai"] as Dictionary)["hp"])
		"BOSS-03": return float(BossProfiles.attack_interval("furnace_overseer", 1))
		"BOSS-04": return float(BossProfiles.attack_interval("furnace_overseer", 9))
		"BOSS-05": return float(BossProfiles.EXPOSE_MULTIPLIER)
		"BOSS-06": return float(BossProfiles.REBOOT_ARMOR)
		"BOSS-07": return float(BossProfiles.MAX_ADD_CAP)
		"FAC-01": return float((FacilitySites.PROFILES["power_node"] as Dictionary)["channel"])
		"FAC-02": return float((FacilitySites.PROFILES["furnace_valve"] as Dictionary)["zone_radius"])
		"FAC-03": return float((FacilitySites.PROFILES["alarm_tower"] as Dictionary)["spawn_block"])
		"FAC-04": return float((FacilitySites.PROFILES["surveillance_terminal"] as Dictionary)["reveal"])
		"FAC-05": return float((FacilitySites.PROFILES["jam_zone"] as Dictionary)["slow"])
		"FAC-06": return float((FacilitySites.PROFILES["transfer_point"] as Dictionary)["countdown_bonus"])
		_:
			return null


## `documented` 条目只登记口径，不做数值复核；其余必须能取到真实值。
static func is_numeric(id: String) -> bool:
	return live_value(id) != null


static func validate() -> Array:
	var problems: Array = []
	if SCHEMA_VERSION != 1:
		problems.append("schema version drifted")
	var seen: Dictionary = {}
	var groups: Dictionary = {}
	for entry in ENTRIES:
		var row: Dictionary = entry
		var id := str(row.get("id", ""))
		if id == "":
			problems.append("entry without id")
			continue
		if seen.has(id):
			problems.append("duplicate id: " + id)
		seen[id] = true
		var group := str(row.get("group", ""))
		if not REQUIRED_GROUPS.has(group):
			problems.append("%s has unknown group %s" % [id, group])
		groups[group] = true
		if str(row.get("name", "")) == "":
			problems.append("%s missing name" % id)
		if str(row.get("source", "")) == "":
			problems.append("%s missing source" % id)
		if str(row.get("affects", "")) == "":
			problems.append("%s missing affects" % id)
		if str(row.get("status", "")) not in ["frozen_baseline", "documented", "pending_measurement"]:
			problems.append("%s has unknown status" % id)
		if float(row.get("min", 0.0)) > float(row.get("max", 0.0)):
			problems.append("%s has inverted bounds" % id)
		var value := float(row.get("value", 0.0))
		if str(row.get("status", "")) == "frozen_baseline" and is_numeric(id):
			if value < float(row.get("min", 0.0)) or value > float(row.get("max", 0.0)):
				problems.append("%s value outside its own bounds" % id)
	for group in REQUIRED_GROUPS:
		if not groups.has(str(group)):
			problems.append("missing group: " + str(group))
	return problems
