extends RefCounted

## 1.2 WP11 第二批 — 场景实体音频接驳表（六类撤离设施 / 六个具名敌人 / 两个 Boss / 门禁环境）。
##
## 与 core/extraction_feedback.gd 的分工：
## - extraction_feedback.gd：撤离「状态机」事件（信号就绪、信标启停、倒计时、结算），8 条 1.2 音效。
## - 本文件：场景「实体」的一次性反馈与循环底噪，30 条，资源已入仓并注册到 main.gd 的 SFX_PATHS。
##
## 集成状态（2026-12-11）：资源完成 + 注册完成。触发点在 WP3（设施）/ WP4（敌人）的实体落地时才接线，
## 现阶段没有任何实体调用这些键，因此对外只能报「延期待替换 / 集成未开始」，不得写成已完成。
## 判定口径见《PixelSurvivor 1.2｜资源补齐与美术交付验收标准》§10 状态用语。
##
## 本文件不创建 Node、不播放声音、不绘制；main.gd 只消费 audio_registration() 与 loop_keys()。

const SCHEMA_VERSION := 1
const BUS_SFX := "SFX"
const INTEGRATION_STATE := "pending_wp3_wp4"
const CATEGORIES: Array = ["facility", "enemy", "boss", "world"]

## 每条登记：category / entity / state / loop / priority / throttle / concurrency / trigger。
## loop=true 的键必须走独立的循环播放器（带距离衰减），不能塞进 8 个一次性池位。
const ENTITY_FEEDBACK := {
	# --- 六类撤离设施（WP3）---
	"fac_power_on": {
		"category": "facility", "entity": "power_node", "state": "activated",
		"loop": false, "priority": 6, "throttle": 0.25, "concurrency": 1,
		"trigger": "电力节点通电成功",
	},
	"fac_power_off": {
		"category": "facility", "entity": "power_node", "state": "offline",
		"loop": false, "priority": 6, "throttle": 0.25, "concurrency": 1,
		"trigger": "电力节点断电或失效",
	},
	"fac_valve_open": {
		"category": "facility", "entity": "furnace_valve", "state": "operating",
		"loop": false, "priority": 6, "throttle": 0.60, "concurrency": 1,
		"trigger": "熔炉阀门开阀（5 秒蒸汽，交互期间只响一次）",
	},
	"fac_valve_lock": {
		"category": "facility", "entity": "furnace_valve", "state": "locked",
		"loop": false, "priority": 6, "throttle": 0.30, "concurrency": 1,
		"trigger": "阀门闭锁或不可用",
	},
	"fac_alarm_trigger": {
		"category": "facility", "entity": "alarm_tower", "state": "alarm",
		"loop": false, "priority": 9, "throttle": 0.0, "concurrency": 1,
		"trigger": "警报塔触发（关键预警，不节流；需同时给文本与危险等级）",
	},
	"fac_alarm_clear": {
		"category": "facility", "entity": "alarm_tower", "state": "silent",
		"loop": false, "priority": 6, "throttle": 0.0, "concurrency": 1,
		"trigger": "警报解除或进入冷却",
	},
	"fac_terminal_access": {
		"category": "facility", "entity": "surveillance_terminal", "state": "accessed",
		"loop": false, "priority": 6, "throttle": 0.20, "concurrency": 1,
		"trigger": "监控终端接入成功",
	},
	"fac_terminal_denied": {
		"category": "facility", "entity": "surveillance_terminal", "state": "denied",
		"loop": false, "priority": 7, "throttle": 0.20, "concurrency": 1,
		"trigger": "监控终端拒绝接入或破解失败",
	},
	"fac_jam_enter": {
		"category": "facility", "entity": "jam_zone", "state": "entered",
		"loop": false, "priority": 8, "throttle": 0.50, "concurrency": 1,
		"trigger": "玩家进入电子干扰区（重复进出按 throttle 合并）",
	},
	"fac_jam_exit": {
		"category": "facility", "entity": "jam_zone", "state": "left",
		"loop": false, "priority": 7, "throttle": 0.50, "concurrency": 1,
		"trigger": "玩家离开干扰区或干扰解除",
	},
	"fac_transfer_online": {
		"category": "facility", "entity": "transfer_point", "state": "online",
		"loop": false, "priority": 8, "throttle": 0.30, "concurrency": 1,
		"trigger": "转移撤离点激活",
	},
	"fac_transfer_lost": {
		"category": "facility", "entity": "transfer_point", "state": "lost",
		"loop": false, "priority": 9, "throttle": 0.30, "concurrency": 1,
		"trigger": "转移撤离点失效（关键预警，需同时给文本）",
	},

	# --- 六个具名普通敌人（WP4）---
	"foe_drone_approach": {
		"category": "enemy", "entity": "tracking_drone", "state": "approach",
		"loop": true, "priority": 5, "throttle": 0.0, "concurrency": 1,
		"trigger": "追踪无人机接近（循环底噪，按距离衰减，不是一次性提示）",
	},
	"foe_drone_down": {
		"category": "enemy", "entity": "tracking_drone", "state": "dead",
		"loop": false, "priority": 6, "throttle": 0.05, "concurrency": 2,
		"trigger": "追踪无人机被击落",
	},
	"foe_jammer_cast": {
		"category": "enemy", "entity": "jammer", "state": "cast",
		"loop": false, "priority": 7, "throttle": 0.30, "concurrency": 1,
		"trigger": "干扰者施放干扰",
	},
	"foe_bomber_arm": {
		"category": "enemy", "entity": "bomber", "state": "arming",
		"loop": false, "priority": 7, "throttle": 0.10, "concurrency": 1,
		"trigger": "自爆机械体起爆倒计时（按固定间隔重复，配合红圈预警）",
	},
	"foe_bomber_detonate": {
		"category": "enemy", "entity": "bomber", "state": "detonate",
		"loop": false, "priority": 8, "throttle": 0.05, "concurrency": 2,
		"trigger": "自爆机械体爆炸",
	},
	"foe_guard_step": {
		"category": "enemy", "entity": "armored_guard", "state": "moving",
		"loop": false, "priority": 3, "throttle": 0.12, "concurrency": 2,
		"trigger": "装甲守卫移动重步（最低优先级，绝不挤掉受击音）",
	},
	"foe_guard_plate": {
		"category": "enemy", "entity": "armored_guard", "state": "blocked",
		"loop": false, "priority": 6, "throttle": 0.06, "concurrency": 2,
		"trigger": "装甲守卫格挡或装甲受击",
	},
	"foe_summoner_chant": {
		"category": "enemy", "entity": "signal_summoner", "state": "channeling",
		"loop": false, "priority": 7, "throttle": 0.60, "concurrency": 1,
		"trigger": "信号召唤者吟唱（给玩家打断窗口的听觉锚点）",
	},
	"foe_looter_grab": {
		"category": "enemy", "entity": "looter", "state": "grab",
		"loop": false, "priority": 7, "throttle": 0.20, "concurrency": 1,
		"trigger": "物资掠夺者抢走物资",
	},

	# --- 两个 Boss（WP4）---
	"boss_warden_enter": {
		"category": "boss", "entity": "furnace_warden", "state": "enter",
		"loop": false, "priority": 10, "throttle": 0.0, "concurrency": 1,
		"trigger": "熔炉监管者登场",
	},
	"boss_warden_phase": {
		"category": "boss", "entity": "furnace_warden", "state": "phase_shift",
		"loop": false, "priority": 9, "throttle": 0.0, "concurrency": 1,
		"trigger": "熔炉监管者阶段切换（低频钟声族，与零号监管 AI 的电子族区分）",
	},
	"boss_warden_weak": {
		"category": "boss", "entity": "furnace_warden", "state": "weakpoint",
		"loop": false, "priority": 8, "throttle": 0.60, "concurrency": 1,
		"trigger": "熔炉监管者弱点暴露窗口",
	},
	"boss_overseer_enter": {
		"category": "boss", "entity": "overseer_ai", "state": "enter",
		"loop": false, "priority": 10, "throttle": 0.0, "concurrency": 1,
		"trigger": "零号监管 AI 登场（5 秒机器噪声，登场过程一次性播放）",
	},
	"boss_overseer_phase": {
		"category": "boss", "entity": "overseer_ai", "state": "phase_shift",
		"loop": false, "priority": 9, "throttle": 0.0, "concurrency": 1,
		"trigger": "零号监管 AI 阶段切换",
	},
	"boss_overseer_weak": {
		"category": "boss", "entity": "overseer_ai", "state": "weakpoint",
		"loop": false, "priority": 8, "throttle": 0.60, "concurrency": 1,
		"trigger": "零号监管 AI 弱点暴露窗口",
	},

	# --- 门禁与环境（WP2/WP3 共用）---
	"world_gate_open": {
		"category": "world", "entity": "blast_door", "state": "open",
		"loop": false, "priority": 5, "throttle": 0.30, "concurrency": 1,
		"trigger": "封锁门开启",
	},
	"world_gate_close": {
		"category": "world", "entity": "blast_door", "state": "close",
		"loop": false, "priority": 5, "throttle": 0.30, "concurrency": 1,
		"trigger": "封锁门关闭",
	},
	"world_facility_hum": {
		"category": "world", "entity": "facility_ambience", "state": "humming",
		"loop": true, "priority": 4, "throttle": 0.0, "concurrency": 1,
		"trigger": "设施运转底噪（循环，随设施存活启停，离场要淡出而非硬切）",
	},
}


static func keys() -> Array:
	var out: Array = ENTITY_FEEDBACK.keys()
	out.sort()
	return out


static func for_key(sfx_key: String) -> Dictionary:
	if not ENTITY_FEEDBACK.has(sfx_key):
		return {}
	return (ENTITY_FEEDBACK[sfx_key] as Dictionary).duplicate(true)


static func loop_keys() -> Array:
	var out: Array = []
	for sfx_key in ENTITY_FEEDBACK.keys():
		if bool((ENTITY_FEEDBACK[sfx_key] as Dictionary).get("loop", false)):
			out.append(sfx_key)
	out.sort()
	return out


static func by_category(category: String) -> Array:
	var out: Array = []
	for sfx_key in ENTITY_FEEDBACK.keys():
		if str((ENTITY_FEEDBACK[sfx_key] as Dictionary).get("category", "")) == category:
			out.append(sfx_key)
	out.sort()
	return out


## 供 main.gd 的 _register_audio_throttles() 统一登记总线、优先级、冷却与并发上限。
static func audio_registration() -> Dictionary:
	var out: Dictionary = {}
	for sfx_key in ENTITY_FEEDBACK.keys():
		var entry: Dictionary = ENTITY_FEEDBACK[sfx_key]
		out[sfx_key] = {
			"bus": BUS_SFX,
			"priority": int(entry.get("priority", 5)),
			"throttle": float(entry.get("throttle", 0.0)),
			"concurrency": int(entry.get("concurrency", 1)),
			"loop": bool(entry.get("loop", false)),
			"category": str(entry.get("category", "")),
			"integration": INTEGRATION_STATE,
		}
	return out


static func validate() -> Array:
	var problems: Array = []
	if CATEGORIES.is_empty():
		problems.append("category list is empty")
	for sfx_key in ENTITY_FEEDBACK.keys():
		var entry: Dictionary = ENTITY_FEEDBACK[sfx_key]
		for field in ["category", "entity", "state", "loop", "priority", "throttle", "concurrency", "trigger"]:
			if not entry.has(field):
				problems.append("%s missing %s" % [str(sfx_key), str(field)])
		if not CATEGORIES.has(str(entry.get("category", ""))):
			problems.append("%s has an unknown category" % str(sfx_key))
		if str(entry.get("entity", "")) == "":
			problems.append("%s has an empty entity id" % str(sfx_key))
		if str(entry.get("trigger", "")) == "":
			problems.append("%s has no trigger description" % str(sfx_key))
		if not (entry.get("loop", false) is bool):
			problems.append("%s loop flag must be bool" % str(sfx_key))
		var priority := int(entry.get("priority", 0))
		if priority < 1 or priority > 10:
			problems.append("%s priority out of range" % str(sfx_key))
		if float(entry.get("throttle", -1.0)) < 0.0:
			problems.append("%s has a negative throttle" % str(sfx_key))
		var concurrency := int(entry.get("concurrency", 0))
		if concurrency < 1 or concurrency > 3:
			problems.append("%s concurrency out of range" % str(sfx_key))
	return problems
