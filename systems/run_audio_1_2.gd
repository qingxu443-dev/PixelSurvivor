extends RefCounted

## 1.2 音频扩展：逐挑战战斗 BGM、环境底噪、新角色/新敌人音效策略。
##
## BGM（batch 15 口径）：五条都是原包真曲 —— Juhani Junkala《5 Action Chiptunes》
## （CC0 1.0，<https://opengameart.org/content/5-chiptunes-action>）：
##   title←Title Screen、combat←Level 1、extraction←Level 2、
##   extraction_hold←Level 3、ending←Ending。
## 母带只做「去直流 / 6 kHz 高频架式 -4 dB / 14 kHz 低通 / RMS 定值」，
## 由 tools/audio_1_2/import_bgm.py 生成，不合成任何音符；
## 详见 docs/AUDIO_1_2_BGM_PACK.md。batch 13 那版是临时自制曲，已作废。
## 5 首源曲无法一对一覆盖 11 个挑战，因此每个挑战使用
## 「曲目 + 调性 + 起始段 + 循环段」四元组区分；四元组互不重复，
## 并且都有单元测试守住，避免后续新增挑战时悄悄退回同一段音乐。

const BGM_TRACK_DIR := "res://assets/audio/bgm/"
const SFX_TRACK_DIR := "res://assets/audio/sfx/"

## 每个挑战的听感设计：
##   track       —— 复用的源曲（combat / extraction / extraction_hold）
##   pitch       —— 固定 1.0（batch 26）。芯片音色升半音就会把 2–6 kHz 方波泛音
##                  推成刺耳电子音，实机反复反馈“高频电子音”，因此不再做任何移调；
##                  区分挑战只靠 start_ratio / loop_ratio 截取不同段落
##   start_ratio —— 从曲子的哪一段开始（0..0.85）
##   loop_ratio  —— 循环回到哪一段（0..0.85），与 start 一起决定循环长度
const BGM_PROFILES := {
	"breakout": {"track": "combat", "pitch": 1.0, "start_ratio": 0.0, "loop_ratio": 0.0, "volume_db": -16.0, "mood": "正面冲锋"},
	"trial": {"track": "combat", "pitch": 1.0, "start_ratio": 0.18, "loop_ratio": 0.18, "volume_db": -16.0, "mood": "压迫围攻"},
	"machine": {"track": "combat", "pitch": 1.0, "start_ratio": 0.33, "loop_ratio": 0.33, "volume_db": -16.0, "mood": "机械推进"},
	"phase_dodge": {"track": "extraction", "pitch": 1.0, "start_ratio": 0.12, "loop_ratio": 0.12, "volume_db": -16.0, "mood": "裂隙疾走"},
	"crimson_circulation": {"track": "extraction_hold", "pitch": 1.0, "start_ratio": 0.22, "loop_ratio": 0.22, "volume_db": -16.0, "mood": "血色循环"},
	"winter_return": {"track": "combat", "pitch": 1.0, "start_ratio": 0.46, "loop_ratio": 0.46, "volume_db": -16.0, "mood": "寒林低鸣"},
	"moonhunt": {"track": "extraction_hold", "pitch": 1.0, "start_ratio": 0.30, "loop_ratio": 0.30, "volume_db": -16.0, "mood": "月下猎杀"},
	"flame_calamity": {"track": "extraction", "pitch": 1.0, "start_ratio": 0.40, "loop_ratio": 0.40, "volume_db": -16.0, "mood": "灼热灾厄"},
	"zero_supply": {"track": "extraction", "pitch": 1.0, "start_ratio": 0.05, "loop_ratio": 0.05, "volume_db": -16.0, "mood": "空手撤离"},
	"high_risk_recovery": {"track": "extraction_hold", "pitch": 1.0, "start_ratio": 0.50, "loop_ratio": 0.50, "volume_db": -16.0, "mood": "高危回收"},
	"signal_silence": {"track": "extraction", "pitch": 1.0, "start_ratio": 0.62, "loop_ratio": 0.62, "volume_db": -16.0, "mood": "信号静默"}
}

## 每张地图的环境底噪表（batch 26 起不再由音频导演常驻播放）：
## 实机反馈“所有模式都有高频电子音”，常驻嗡鸣是主要嫌疑之一。
## 保留表供 LoopAmbience 就地声源使用，导演不再全模式铺底。
const AMBIENT_PATHS := {
	"industrial": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 1.0},
	"city": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 0.96},
	"wastes": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 0.88},
	"rift": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 1.08},
	"crimson_clinic": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 0.92},
	"winter_forest": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 0.84},
	"moon_hunt": {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 1.12}
}

## 新角色与新敌人的音效键 -> 仓库既有文件。键名表达用途，换素材只改右边。
const SFX_PATHS_1_2 := {
	"peschta_form_shift": "res://assets/audio/sfx/world_gate_close.ogg",
	"peschta_lure": "res://assets/audio/sfx/extraction_beacon_start.ogg",
	"peschta_mark": "res://assets/audio/sfx/extraction_signal_ready.ogg",
	"peschta_finale": "res://assets/audio/sfx/boss_warden_phase.ogg",
	"peschta_grudge": "res://assets/audio/sfx/boss_overseer_phase.ogg",
	"peschta_down": "res://assets/audio/sfx/extraction_fail.ogg",
	"peschta_recall": "res://assets/audio/sfx/extraction_success.ogg",
	"lappland_blade_hit": "res://assets/audio/sfx/hit.ogg",
	"lappland_burst": "res://assets/audio/sfx/lappland_burst.ogg",
	"lappland_burst_end": "res://assets/audio/sfx/lappland_burst_end.ogg",
	"lappland_phantom": "res://assets/audio/sfx/phase.ogg",
	"lappland_focus": "res://assets/audio/sfx/ui_confirm.ogg"
}

## 优先级 / 关键帧节流 / 同键并发上限。数值与 1.1 的既有口径保持一致：
## 演出级反馈 8-10，形态类 5-6，命中类 4 且必须节流，UI 类 2。
const SFX_POLICY := {
	"peschta_form_shift": {"priority": 5, "throttle": 0.25, "concurrency": 1},
	"peschta_lure": {"priority": 6, "throttle": 0.40, "concurrency": 1},
	"peschta_mark": {"priority": 4, "throttle": 0.80, "concurrency": 1},
	"peschta_finale": {"priority": 9, "throttle": 0.50, "concurrency": 1},
	"peschta_grudge": {"priority": 9, "throttle": 0.50, "concurrency": 1},
	"peschta_down": {"priority": 10, "throttle": 0.50, "concurrency": 1},
	"peschta_recall": {"priority": 7, "throttle": 0.50, "concurrency": 1},
	"lappland_blade_hit": {"priority": 4, "throttle": 0.07, "concurrency": 2},
	"lappland_burst": {"priority": 8, "throttle": 0.50, "concurrency": 1},
	"lappland_burst_end": {"priority": 5, "throttle": 0.50, "concurrency": 1},
	"lappland_phantom": {"priority": 6, "throttle": 0.50, "concurrency": 1},
	"lappland_focus": {"priority": 2, "throttle": 0.20, "concurrency": 1}
}

## 佩施塔数据层事件 -> 音效键。事件由 peschta_companion.gd 追加。
const PESCHTA_EVENT_SFX := {
	"form_changed": "peschta_form_shift",
	"companion_dormant": "peschta_down",
	"companion_recalled": "peschta_recall",
	"winter_finale": "peschta_finale",
	"grudge_burst": "peschta_grudge"
}

## 拉普兰德数据层事件 -> 音效键。事件由 lappland_blades.gd 追加。
const LAPPLAND_EVENT_SFX := {
	"blade_burst": "lappland_burst",
	"burst_ended": "lappland_burst_end",
	"phantom_blade": "lappland_phantom"
}

const BGM_KEYS := ["combat", "extraction", "extraction_hold", "title", "ending"]

## 把一次 play_bgm(id) 解析成具体播放参数。挑战模式会落到逐挑战档案，
## 其它模式保持 1.1 行为。返回的 id 用于去重：同一挑战内重复调用不会重启动。
static func resolve_bgm(id: String, mode_id: String, challenge_id: String, map_id: String) -> Dictionary:
	var ambient := ambient_profile(map_id)
	if id == "combat" and mode_id == "challenge" and BGM_PROFILES.has(challenge_id):
		var profile: Dictionary = (BGM_PROFILES[challenge_id] as Dictionary).duplicate(true)
		profile["id"] = "challenge:" + challenge_id
		profile["ambient"] = str(ambient.get("path", ""))
		profile["ambient_pitch"] = float(ambient.get("pitch", 1.0))
		return profile
	if id == "combat" or id == "extraction":
		return {
			"id": id,
			"track": id,
			"pitch": 1.0,
			"start_ratio": 0.0,
			"loop_ratio": 0.0,
			"volume_db": -16.0,
			"ambient": str(ambient.get("path", "")),
			"ambient_pitch": float(ambient.get("pitch", 1.0))
		}
	if BGM_KEYS.has(id):
		return {"id": id, "track": id, "pitch": 1.0, "start_ratio": 0.0, "loop_ratio": 0.0, "volume_db": -16.0, "ambient": "", "ambient_pitch": 1.0}
	return {"id": "", "track": "", "pitch": 1.0, "start_ratio": 0.0, "loop_ratio": 0.0, "volume_db": -16.0, "ambient": "", "ambient_pitch": 1.0}

static func ambient_profile(map_id: String) -> Dictionary:
	return AMBIENT_PATHS.get(map_id, {"path": "res://assets/audio/sfx/world_facility_hum.ogg", "pitch": 1.0})

static func signature(challenge_id: String) -> String:
	var p: Dictionary = BGM_PROFILES.get(challenge_id, {})
	return "%s|%.4f|%.3f|%.3f" % [str(p.get("track", "")), float(p.get("pitch", 1.0)), float(p.get("start_ratio", 0.0)), float(p.get("loop_ratio", 0.0))]

## 每帧观察局内状态。只在事件/状态边界触发，不逐帧重复播放。
## 这样不需要在 main.gd 的每个技能分支里塞 sfx 调用，也不会漏掉数据层事件。
static func tick(host, delta: float) -> void:
	if host == null:
		return
	var cfg = host.run_config
	var run_id := ""
	if cfg is Dictionary:
		run_id = str(cfg.get("run_id", ""))
	var run_key := "%s|%s|%s|%s" % [str(host.mode_id), str(host.challenge_id), str(host.hero), run_id]
	var state: Dictionary = host.get_meta("run_audio_state", {})
	if str(state.get("run_key", "")) != run_key:
		state = {"run_key": run_key, "peschta": 0, "lappland": 0, "drones": {}, "guard_hp": {}, "focus": "", "lure": 0.0}
		host.set_meta("run_audio_state", state)
	_tick_peschta(host, state)
	_tick_lappland(host, state)
	_tick_enemies(host, state)

static func _tick_peschta(host, state: Dictionary) -> void:
	var comp = host.peschta_companion
	if not (comp is Dictionary) or (comp as Dictionary).is_empty():
		return
	var events: Array = comp.get("events", [])
	var idx := int(state.get("peschta", 0))
	if idx > events.size():
		idx = 0
	while idx < events.size():
		var ev := str(events[idx])
		idx += 1
		if PESCHTA_EVENT_SFX.has(ev):
			_sfx(host, str(PESCHTA_EVENT_SFX[ev]))
	state["peschta"] = idx
	# 诱饵释放没有事件，只能看计时器从 0 起跳；阈值大于两帧抖动。
	var lure := float(host.peschta_lure_time)
	if lure > float(state.get("lure", 0.0)) + 0.2:
		_sfx(host, "peschta_lure")
	state["lure"] = lure

static func _tick_lappland(host, state: Dictionary) -> void:
	var blades = host.lappland_state
	if not (blades is Dictionary) or (blades as Dictionary).is_empty():
		return
	var events: Array = blades.get("events", [])
	var idx := int(state.get("lappland", 0))
	if idx > events.size():
		idx = 0
	while idx < events.size():
		var ev := str(events[idx])
		idx += 1
		if LAPPLAND_EVENT_SFX.has(ev):
			_sfx(host, str(LAPPLAND_EVENT_SFX[ev]))
	state["lappland"] = idx
	var focus := str(host.lappland_focus_id)
	if focus != str(state.get("focus", "")):
		state["focus"] = focus
		if focus != "":
			_sfx(host, "lappland_focus")

static func _tick_enemies(host, state: Dictionary) -> void:
	var list = host.enemies
	if not (list is Array):
		return
	var drones: Dictionary = state.get("drones", {})
	var guard_hp: Dictionary = state.get("guard_hp", {})
	var player_pos: Vector2 = host.pos
	for e in list:
		if not (e is Dictionary):
			continue
		var kind := str(e.get("kind", ""))
		var uid := int(e.get("uid", -1))
		if uid < 0:
			continue
		if kind == "tracking_drone":
			if not drones.has(uid) and (e.get("pos", Vector2.ZERO) as Vector2).distance_to(player_pos) <= 260.0:
				drones[uid] = true
				_sfx(host, "foe_drone_approach")
		elif kind == "armored_guard":
			var hp := float(e.get("hp", 0.0))
			var prev := float(guard_hp.get(uid, hp))
			guard_hp[uid] = hp
			if hp < prev and float(e.get("affix_damage_taken", 1.0)) < 1.0:
				_sfx(host, "foe_guard_plate")
	state["drones"] = drones
	state["guard_hp"] = guard_hp

static func _sfx(host, key: String) -> void:
	if host != null and host.has_method("sfx"):
		host.sfx(key)
