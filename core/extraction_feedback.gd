extends RefCounted

## 1.2 WP11 — 撤离与角色事件的反馈映射表（音频 / 图标 / 既有 VFX）。
##
## 「运用好已有资源包」的落点：不重做视觉系统，把 1.1 已接入的
## PVFX 19 个 clip、Kenney UI 零件与 open-game-sfx-index 音效按 1.2 事件重新编排，
## 并从五个已接入素材包中按批次补充 8 条 CC0 音效与 3 张灰白可染色图标。
## 关键预警一律带文本 + 危险等级，绝不允许只靠声音表达（预案 0.8 / 25 章）。
## 本文件不创建 Node、不播放声音、不绘制；main.gd 只消费 audio_registration()。

const SCHEMA_VERSION := 1
const FALLBACK_SFX := "ui_click"
const VISUAL_DANGERS: Array = ["none", "low", "medium", "high", "critical"]
const ICON_FAIL := "res://assets/ui/extraction_fail.png"
const ICON_SUCCESS := "res://assets/ui/extraction_success.png"
const ICON_WARNING := "res://assets/ui/extraction_warning.png"

## 每条登记：sfx / icon / vfx(既有 clip id) / bus / priority / throttle / concurrency /
## visual(文本 + 危险等级) / critical(是否关键预警)。
const FEEDBACK := {
	"signal_ready": {
		"sfx": "extraction_signal_ready", "icon": ICON_SUCCESS, "vfx": "lock_unlock",
		"bus": "SFX", "priority": 6, "throttle": 0.20, "concurrency": 1,
		"visual": {"label": "撤离信号已就绪", "danger": "low"}, "critical": false,
	},
	"beacon_start": {
		"sfx": "extraction_beacon_start", "icon": ICON_WARNING, "vfx": "arcane_cast",
		"bus": "SFX", "priority": 8, "throttle": 0.50, "concurrency": 1,
		"visual": {"label": "信标启动中 · 保持在范围内", "danger": "medium"}, "critical": false,
	},
	"beacon_interrupt": {
		"sfx": "extraction_beacon_interrupt", "icon": ICON_FAIL, "vfx": "hit_spark",
		"bus": "SFX", "priority": 9, "throttle": 0.15, "concurrency": 1,
		"visual": {"label": "信标受干扰 · 进度中断", "danger": "high"}, "critical": true,
	},
	"beacon_complete": {
		"sfx": "extraction_signal_ready", "icon": ICON_SUCCESS, "vfx": "level_up",
		"bus": "SFX", "priority": 7, "throttle": 0.30, "concurrency": 1,
		"visual": {"label": "信标已启动", "danger": "medium"}, "critical": false,
	},
	"hold_interrupted": {
		"sfx": "extraction_beacon_interrupt", "icon": ICON_FAIL, "vfx": "block_guard",
		"bus": "SFX", "priority": 9, "throttle": 0.30, "concurrency": 1,
		"visual": {"label": "已离开守点区 · 进度暂停", "danger": "high"}, "critical": true,
	},
	"countdown_started": {
		"sfx": "extraction_countdown_warn", "icon": ICON_WARNING, "vfx": "blood_nova",
		"bus": "SFX", "priority": 9, "throttle": 0.0, "concurrency": 1,
		"visual": {"label": "全局撤离倒计时开始", "danger": "critical"}, "critical": true,
	},
	"countdown_tick": {
		"sfx": "extraction_countdown_tick", "icon": ICON_WARNING, "vfx": "hit_spark",
		"bus": "SFX", "priority": 7, "throttle": 0.45, "concurrency": 1,
		"visual": {"label": "撤离剩余时间", "danger": "critical"}, "critical": true,
	},
	"countdown_expired": {
		"sfx": "extraction_fail", "icon": ICON_FAIL, "vfx": "death_poof",
		"bus": "SFX", "priority": 10, "throttle": 0.0, "concurrency": 1,
		"visual": {"label": "撤离超时", "danger": "critical"}, "critical": true,
	},
	"elite_spawned": {
		"sfx": "extraction_elite", "icon": ICON_WARNING, "vfx": "lock_on_reticle",
		"bus": "SFX", "priority": 8, "throttle": 0.80, "concurrency": 1,
		"visual": {"label": "战术精英出现", "danger": "high"}, "critical": true,
	},
	"boss_weakpoint_opened": {
		"sfx": "extraction_elite", "icon": ICON_WARNING, "vfx": "crit_hit",
		"bus": "SFX", "priority": 9, "throttle": 0.60, "concurrency": 1,
		"visual": {"label": "Boss 弱点暴露", "danger": "high"}, "critical": true,
	},
	"extraction_success": {
		"sfx": "extraction_success", "icon": ICON_SUCCESS, "vfx": "level_up",
		"bus": "SFX", "priority": 10, "throttle": 0.0, "concurrency": 1,
		"visual": {"label": "撤离成功", "danger": "none"}, "critical": false,
	},
	"extraction_failure": {
		"sfx": "extraction_fail", "icon": ICON_FAIL, "vfx": "death_poof",
		"bus": "SFX", "priority": 10, "throttle": 0.0, "concurrency": 1,
		"visual": {"label": "撤离失败", "danger": "critical"}, "critical": true,
	},
	"form_changed": {
		"sfx": "phase", "icon": ICON_WARNING, "vfx": "blink_dash",
		"bus": "SFX", "priority": 6, "throttle": 0.18, "concurrency": 1,
		"visual": {"label": "伙伴形态切换", "danger": "low"}, "critical": false,
	},
	"companion_recalled": {
		"sfx": "heal", "icon": ICON_SUCCESS, "vfx": "heal_plus",
		"bus": "SFX", "priority": 7, "throttle": 0.30, "concurrency": 1,
		"visual": {"label": "伙伴已召回", "danger": "low"}, "critical": false,
	},
	"full_cycle_complete": {
		"sfx": "level", "icon": ICON_SUCCESS, "vfx": "level_up",
		"bus": "SFX", "priority": 8, "throttle": 0.40, "concurrency": 1,
		"visual": {"label": "三相循环完成", "danger": "low"}, "critical": false,
	},
	"challenge_resolved": {
		"sfx": "ui_confirm", "icon": ICON_SUCCESS, "vfx": "lock_unlock",
		"bus": "UI", "priority": 5, "throttle": 0.0, "concurrency": 1,
		"visual": {"label": "挑战结算", "danger": "none"}, "critical": false,
	},
}


static func events() -> Dictionary:
	return FEEDBACK.duplicate(true)


static func for_event(event_id: String) -> Dictionary:
	if not FEEDBACK.has(event_id):
		return {}
	return (FEEDBACK[event_id] as Dictionary).duplicate(true)


static func event_ids() -> Array:
	var ids: Array = FEEDBACK.keys()
	ids.sort()
	return ids


## 供 main.gd 的 _register_audio_throttles() 一次性登记所有 1.2 音效策略。
static func audio_registration() -> Dictionary:
	var out: Dictionary = {}
	for event_id in FEEDBACK.keys():
		var entry: Dictionary = FEEDBACK[event_id]
		var key := str(entry["sfx"])
		if not out.has(key):
			out[key] = {
				"bus": str(entry["bus"]),
				"priority": int(entry["priority"]),
				"throttle": float(entry["throttle"]),
				"concurrency": int(entry["concurrency"]),
				"is_new": key.begins_with("extraction_"),
				"events": [],
			}
		(out[key]["events"] as Array).append(event_id)
	return out


static func validate() -> Array:
	var problems: Array = []
	for event_id in FEEDBACK.keys():
		var e: Dictionary = FEEDBACK[event_id]
		for key in ["sfx", "icon", "vfx", "bus", "priority", "throttle", "concurrency", "visual", "critical"]:
			if not e.has(key):
				problems.append("%s missing %s" % [str(event_id), key])
		if str(e.get("sfx", "")) == "":
			problems.append("%s has an empty sfx key" % str(event_id))
		if not str(e.get("icon", "")).begins_with("res://assets/ui/"):
			problems.append("%s icon must live under assets/ui" % str(event_id))
		if str(e.get("vfx", "")) == "":
			problems.append("%s has no VFX clip" % str(event_id))
		if not ["SFX", "UI"].has(str(e.get("bus", ""))):
			problems.append("%s has an unknown audio bus" % str(event_id))
		if int(e.get("priority", 0)) < 1 or int(e.get("priority", 0)) > 10:
			problems.append("%s priority out of range" % str(event_id))
		if float(e.get("throttle", -1.0)) < 0.0:
			problems.append("%s has a negative throttle" % str(event_id))
		if int(e.get("concurrency", 0)) < 1 or int(e.get("concurrency", 0)) > 3:
			problems.append("%s concurrency out of range" % str(event_id))
		var visual: Dictionary = e.get("visual", {})
		if str(visual.get("label", "")) == "":
			problems.append("%s has no visual label (audio-only warning is forbidden)" % str(event_id))
		if not VISUAL_DANGERS.has(str(visual.get("danger", ""))):
			problems.append("%s has an unknown danger level" % str(event_id))
		if bool(e.get("critical", false)) and str(visual.get("danger", "")) in ["none", "low"]:
			problems.append("%s is critical but has no meaningful danger level" % str(event_id))
	if FALLBACK_SFX == "":
		problems.append("fallback sfx is empty")
	return problems
