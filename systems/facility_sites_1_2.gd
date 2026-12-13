extends RefCounted

## 1.2 手工像素美术：设施贴图（缺失时退回矢量画法）。
const ART12 = preload("res://systems/art_1_2.gd")

## 1.2 WP5 — 六类撤离设施的运行时实体（P1-02）。
##
## 与 `data/content_catalog.gd` 的分工：
##   - 目录表负责 ID / 名称 / 状态名 / 音效键 / 美术键（哪些设施存在）；
##   - 本文件负责「实体怎么活」：落位、碰撞半径、交互半径、引导时长、状态机、
##     效果参数、失败与重复触发保护、清理。
##
## 为什么单开一层：目录存在不等于设施存在。设施必须能被玩家靠近、看见、操作、
## 得到结果，并且状态可被 HUD 读出；这些都需要一个每局活的实例。
##
## 数值口径：`PROFILES` 里的时长/半径/效果已在 `docs/NUMBERS_1_2_BASELINE.md`
## 的 FAC-01~06 冻结为 1.2 基线（内容基线，非实机平衡结论）。
## `PLACEHOLDER` 保留为 false，任何「临时值」都必须标 `status: "pending_measurement"`。

const Catalog = preload("res://data/content_catalog.gd")
const MapLayout = preload("res://systems/map_layout_1_2.gd")

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
const FREEZE_TAG := "1.2-baseline-r1"

## 交互半径：设施按钮出现的距离。与 1.1 设施（58 px）保持一致，避免两套手感。
const INTERACT_RADIUS := 58.0
## 引导被中断的容差：玩家离开交互半径这么多就判定中断，防止边缘抖动反复开关。
const CHANNEL_LEAVE_MARGIN := 10.0
## 断电事件（§20.4 临时电力故障）：重启引导时长；短于常规使用引导，
## 因为玩家是在高压窗口里做抢修，不能要求站桩太久。
const FAULT_REPAIR_SECONDS := 4.0

## 六类设施的冻结参数。`kind` 与目录表的 states 一一对应。
const PROFILES := {
	"power_node": {
		"channel": 2.5,
		"beacon_scale": 0.8,
		"beacon_min": 4.0,
		"art": "post",
		"color": "69d0ff",
		"grow": Vector2(20.0, 34.0),
		"status": "frozen",
	},
	"furnace_valve": {
		"channel": 1.5,
		"zone_radius": 130.0,
		"zone_damage": 1.0,
		"zone_life": 5.0,
		"zone_slow": 0.15,
		"art": "valve",
		"color": "ff8b43",
		"grow": Vector2(30.0, 22.0),
		"status": "frozen",
	},
	"alarm_tower": {
		"channel": 2.0,
		"spawn_block": 20.0,
		"alarm_penalty": 2.0,
		"art": "tower",
		"color": "ffd05e",
		"grow": Vector2(18.0, 44.0),
		"status": "frozen",
	},
	"surveillance_terminal": {
		"channel": 2.0,
		"xp": 12,
		"reveal": 8.0,
		"art": "terminal",
		"color": "7fd6ff",
		"grow": Vector2(26.0, 20.0),
		"status": "frozen",
	},
	"jam_zone": {
		"channel": 0.0,
		"radius": 150.0,
		"slow": 0.2,
		"slow_refresh": 0.4,
		"tick_interval": 0.5,
		"art": "zone",
		"color": "c78bff",
		"grow": Vector2(0.0, 0.0),
		"status": "frozen",
	},
	"transfer_point": {
		"channel": 0.0,
		"radius": 62.0,
		"countdown_bonus": 30.0,
		"art": "pad",
		"color": "65d6a6",
		"grow": Vector2(26.0, 26.0),
		"status": "frozen",
	},
}


static func kinds() -> Array:
	var out: Array = PROFILES.keys()
	out.sort()
	return out


static func profile(kind: String) -> Dictionary:
	return (PROFILES.get(kind, {}) as Dictionary).duplicate(true)


static func interact_radius_of(kind: String) -> float:
	# 区域型设施没有"按键交互"，但 HUD 仍需要一个靠近判定。
	return INTERACT_RADIUS


## 每局构建六个实体。优先用布局层给的 4 个设施点，不够时按出生点环形补位并避墙。
static func build(world_map: Dictionary, map_id: String) -> Array:
	var sites: Array = []
	var spots: Array = (world_map.get("facility_spots", []) as Array).duplicate()
	var spawn: Vector2 = world_map.get("spawn", Vector2.ZERO)
	if spawn == Vector2.ZERO:
		spawn = Vector2(320.0, 320.0)
	var order := kinds()
	for i in order.size():
		var kind := str(order[i])
		var pos := Vector2.ZERO
		if i < spots.size():
			pos = spots[i]
		else:
			pos = _fallback_spot(world_map, spawn, i)
		sites.append(_make_site(kind, pos, map_id))
	return sites


static func _fallback_spot(world_map: Dictionary, spawn: Vector2, index: int) -> Vector2:
	var angle := TAU * float(index) / 6.0 + 0.4
	var raw := spawn + Vector2.from_angle(angle) * (240.0 + 36.0 * float(index % 3))
	if world_map.is_empty():
		return raw
	var snapped: Vector2 = MapLayout.snap_to_open(world_map, raw, 16.0)
	if snapped == Vector2.ZERO:
		return raw
	return snapped


static func _make_site(kind: String, at: Vector2, map_id: String) -> Dictionary:
	var data: Dictionary = Catalog.extraction_facility(kind)
	var prof: Dictionary = PROFILES.get(kind, {})
	var states: Array = data.get("states", [])
	var default_state := str(data.get("default_state", states[0] if not states.is_empty() else "idle"))
	return {
		"schema_version": SCHEMA_VERSION,
		"kind": kind,
		"name": str(data.get("name", kind)),
		"map_id": map_id,
		"pos": at,
		"state": default_state,
		"channel": 0.0,
		"channel_total": float(prof.get("channel", 0.0)),
		"channeling": false,
		"used": false,
		"failed": false,
		"hold_left": 0.0,
		"tick": 0.0,
		"reveal_left": 0.0,
		# 断电事件：>0 表示设施被强制断电，期间只能"抢修"（见 begin_channel/_complete）。
		"fault_left": 0.0,
		"fault_total": 0.0,
		"audio": (data.get("audio", {}) as Dictionary).duplicate(true),
		"art": (data.get("art", {}) as Dictionary).duplicate(true),
		"profile": prof,
	}


static func find(sites: Array, kind: String) -> int:
	for i in sites.size():
		if str((sites[i] as Dictionary).get("kind", "")) == kind:
			return i
	return -1


## 最近的可交互设施；区域型/出口型不是"按键交互"，不参与此判定。
static func nearest_interactive(sites: Array, at: Vector2) -> int:
	var best := -1
	var best_distance := INTERACT_RADIUS
	for i in sites.size():
		var site: Dictionary = sites[i]
		var kind := str(site.get("kind", ""))
		if kind == "jam_zone" or kind == "transfer_point":
			continue
		if bool(site.get("used", false)):
			continue
		var d: float = at.distance_to(site["pos"])
		if d <= best_distance:
			best = i
			best_distance = d
	return best


## 区域型设施是否覆盖某点（HUD 与减速效果共用同一判定）。
static func zone_covers(sites: Array, kind: String, at: Vector2) -> bool:
	var index := find(sites, kind)
	if index < 0:
		return false
	var site: Dictionary = sites[index]
	var radius := float((site["profile"] as Dictionary).get("radius", 150.0))
	return at.distance_to(site["pos"]) <= radius


## 开始引导。返回 {ok, reason, audio}。重复触发在这里被挡住。
static func begin_channel(sites: Array, index: int, at: Vector2) -> Dictionary:
	if index < 0 or index >= sites.size():
		return {"ok": false, "reason": "no_site", "audio": ""}
	var site: Dictionary = sites[index]
	if bool(site.get("used", false)):
		return {"ok": false, "reason": "used", "audio": ""}
	if bool(site.get("channeling", false)):
		return {"ok": false, "reason": "already_channeling", "audio": ""}
	# 断电期间：交互语义从"使用设备"变成"抢修设备"，时长用 FAULT_REPAIR_SECONDS。
	if float(site.get("fault_left", 0.0)) > 0.0:
		if at.distance_to(site["pos"]) > INTERACT_RADIUS + CHANNEL_LEAVE_MARGIN:
			return {"ok": false, "reason": "too_far", "audio": ""}
		site["channeling"] = true
		site["channel"] = 0.0
		site["channel_total"] = FAULT_REPAIR_SECONDS
		return {"ok": true, "reason": "fault_repair", "audio": ""}
	if at.distance_to(site["pos"]) > INTERACT_RADIUS + CHANNEL_LEAVE_MARGIN:
		return {"ok": false, "reason": "too_far", "audio": ""}
	var total := float(site.get("channel_total", 0.0))
	if total <= 0.0:
		return {"ok": false, "reason": "not_interactive", "audio": ""}
	site["channeling"] = true
	site["channel"] = 0.0
	# 引导音：用设施"当前状态"的音，玩家一按就知道这台设备有反应；
	# 完成时再播目标状态的音（`_complete`），形成「接触 → 生效」两段反馈。
	var audio: Dictionary = site.get("audio", {})
	return {"ok": true, "reason": "", "audio": str(audio.get(str(site.get("state", "")), ""))}


## 打断引导：离开范围/受伤/暂停/场景结束。不消耗设施次数。
static func cancel_channel(sites: Array, index: int, reason: String = "") -> void:
	if index < 0 or index >= sites.size():
		return
	var site: Dictionary = sites[index]
	site["channeling"] = false
	site["channel"] = 0.0
	if reason == "hurt" and str(site.get("kind", "")) == "alarm_tower":
		# 警报塔的失败条件：引导中被击中 → 警报被拉响，压力上升。
		site["state"] = "alarm"
		site["failed"] = true
		site["used"] = true
		site["hold_left"] = 0.0


## 每帧推进。返回本帧产生的事件与需要主流程应用的效果：
## {events: Array[Dictionary], audio: Array[String], spawn_block: float}
static func tick(sites: Array, at: Vector2, delta: float) -> Dictionary:
	var out := {"events": [], "audio": [], "spawn_block": 0.0}
	for i in sites.size():
		var site: Dictionary = sites[i]
		var prof: Dictionary = site["profile"]
		var kind := str(site.get("kind", ""))
		# 1) 引导推进
		if bool(site.get("channeling", false)):
			if at.distance_to(site["pos"]) > INTERACT_RADIUS + CHANNEL_LEAVE_MARGIN:
				cancel_channel(sites, i, "leave")
			else:
				site["channel"] = float(site.get("channel", 0.0)) + delta
				if float(site["channel"]) >= float(site.get("channel_total", 0.0)):
					var done := _complete(sites, i, at)
					if not (done["events"] as Array).is_empty():
						(out["events"] as Array).append_array(done["events"])
					if not (done["audio"] as Array).is_empty():
						(out["audio"] as Array).append_array(done["audio"])
		# 2) 有持续时间的状态
		if float(site.get("fault_left", 0.0)) > 0.0:
			site["fault_left"] = maxf(float(site["fault_left"]) - delta, 0.0)
			if float(site["fault_left"]) <= 0.0:
				_restore_faulted(site)
				(out["events"] as Array).append({"kind": "fault_timeout", "site": kind})
		if float(site.get("hold_left", 0.0)) > 0.0:
			site["hold_left"] = maxf(float(site["hold_left"]) - delta, 0.0)
			if float(site["hold_left"]) <= 0.0 and kind == "furnace_valve":
				site["state"] = "locked"
		if float(site.get("reveal_left", 0.0)) > 0.0:
			site["reveal_left"] = maxf(float(site["reveal_left"]) - delta, 0.0)
		# 3) 区域型：玩家进入/离开 + 持续减速（由主流程消费）
		if kind == "jam_zone":
			var radius := float(prof.get("radius", 150.0))
			var inside: bool = at.distance_to(site["pos"]) <= radius
			var previous := str(site.get("state", "left"))
			if inside and previous != "entered":
				site["state"] = "entered"
				(out["audio"] as Array).append(str((site["audio"] as Dictionary).get("entered", "")))
				(out["events"] as Array).append({"kind": "enter", "site": kind})
			elif not inside and previous == "entered":
				site["state"] = "left"
				(out["audio"] as Array).append(str((site["audio"] as Dictionary).get("left", "")))
				(out["events"] as Array).append({"kind": "leave", "site": kind})
			site["tick"] = float(site.get("tick", 0.0)) + delta
		# 4) 出口型：在线即提供倒计时加成（只加一次）
		if kind == "transfer_point" and str(site.get("state", "lost")) == "online":
			if not bool(site.get("bonus_applied", false)):
				site["bonus_applied"] = true
				(out["events"] as Array).append({"kind": "transfer_online", "site": kind,
					"countdown_bonus": float(prof.get("countdown_bonus", 30.0))})
		# 5) 警报塔的效果窗口
		if kind == "alarm_tower" and str(site.get("state", "silent")) == "muted":
			out["spawn_block"] = maxf(float(out["spawn_block"]), float(site.get("hold_left", 0.0)))
	# 区域减速是持续效果，单独返回给主流程（只对敌人生效）。
	if zone_covers(sites, "jam_zone", at) == false:
		pass
	return out


## 引导完成：切状态、置 used、产出效果事件与音效。
static func _complete(sites: Array, index: int, at: Vector2) -> Dictionary:
	var site: Dictionary = sites[index]
	var kind := str(site.get("kind", ""))
	var prof: Dictionary = site["profile"]
	site["channeling"] = false
	site["channel"] = 0.0
	# 断电抢修：不消耗设施次数，恢复默认状态并产出"抢修成功"事件。
	if float(site.get("fault_total", 0.0)) > 0.0:
		_restore_faulted(site)
		return {"events": [{"kind": "fault_repair", "site": kind}], "audio": []}
	site["used"] = true
	var events: Array = []
	var audio: Array = []
	var states: Array = (Catalog.extraction_facility(kind).get("states", []) as Array)
	var done_state := str(states[states.size() - 1]) if not states.is_empty() else "done"
	site["state"] = done_state
	audio.append(str((site["audio"] as Dictionary).get(done_state, "")))
	match kind:
		"power_node":
			events.append({"kind": "beacon_scale", "site": kind,
				"scale": float(prof.get("beacon_scale", 0.8)),
				"min_seconds": float(prof.get("beacon_min", 4.0))})
		"furnace_valve":
			site["hold_left"] = float(prof.get("zone_life", 5.0))
			events.append({"kind": "burn_zone", "site": kind, "pos": site["pos"],
				"radius": float(prof.get("zone_radius", 130.0)),
				"damage": float(prof.get("zone_damage", 1.0)),
				"life": float(prof.get("zone_life", 5.0)),
				"slow": float(prof.get("zone_slow", 0.15))})
		"alarm_tower":
			site["hold_left"] = float(prof.get("spawn_block", 20.0))
			site["state"] = "muted"
			events.append({"kind": "spawn_block", "site": kind, "seconds": float(prof.get("spawn_block", 20.0))})
		"surveillance_terminal":
			site["reveal_left"] = float(prof.get("reveal", 8.0))
			events.append({"kind": "reveal", "site": kind, "xp": int(prof.get("xp", 12)),
				"seconds": float(prof.get("reveal", 8.0))})
		"transfer_point":
			events.append({"kind": "transfer_online", "site": kind,
				"countdown_bonus": float(prof.get("countdown_bonus", 30.0))})
		_:
			pass
	return {"events": events, "audio": audio}


## §20.4 临时电力故障：强制一处设施断电。返回是否成功施加。
## 只对可交互且未使用的设施生效；已经用掉的设施不再被断电，避免"奖励被吞"。
static func apply_fault(sites: Array, index: int, seconds: float) -> bool:
	if index < 0 or index >= sites.size():
		return false
	var site: Dictionary = sites[index]
	if bool(site.get("used", false)) or float(site.get("fault_left", 0.0)) > 0.0:
		return false
	if str(site.get("kind", "")) == "jam_zone" or str(site.get("kind", "")) == "transfer_point":
		return false
	site["fault_left"] = maxf(seconds, 1.0)
	site["fault_total"] = maxf(seconds, 1.0)
	site["channeling"] = false
	site["channel"] = 0.0
	return true


static func faulted(sites: Array, index: int) -> bool:
	if index < 0 or index >= sites.size():
		return false
	return float((sites[index] as Dictionary).get("fault_total", 0.0)) > 0.0


static func _restore_faulted(site: Dictionary) -> void:
	site["fault_left"] = 0.0
	site["fault_total"] = 0.0
	site["channeling"] = false
	site["channel"] = 0.0
	var kind := str(site.get("kind", ""))
	var prof: Dictionary = site.get("profile", {})
	site["channel_total"] = float(prof.get("channel", 0.0))
	var data: Dictionary = Catalog.extraction_facility(kind)
	var states: Array = (data.get("states", []) as Array)
	site["state"] = str(data.get("default_state", states[0] if not states.is_empty() else "idle"))


## 撤离点是否"通电"：转移撤离点在线时，撤离判定接受它作为第二出口。
static func transfer_online(sites: Array) -> bool:
	var index := find(sites, "transfer_point")
	if index < 0:
		return false
	return str((sites[index] as Dictionary).get("state", "lost")) == "online"


## 清理：Run 结束/重开/切模式时调用，避免残留状态影响下一局。
static func reset(sites: Array) -> void:
	for site in sites:
		var entry: Dictionary = site
		entry["channeling"] = false
		entry["channel"] = 0.0
		entry["hold_left"] = 0.0
		entry["reveal_left"] = 0.0


## HUD 用的一行状态。`states` 由目录表给，不在这里另造词。
static func hud_line(site: Dictionary) -> String:
	var kind := str(site.get("kind", ""))
	var state := str(site.get("state", ""))
	var name := str(site.get("name", kind))
	if bool(site.get("channeling", false)):
		var pct := int(round(float(site.get("channel", 0.0)) / maxf(float(site.get("channel_total", 1.0)), 0.01) * 100.0))
		return "%s · 引导 %d%%" % [name, pct]
	match kind:
		"jam_zone":
			return "%s · %s" % [name, "已进入" if state == "entered" else "区域外"]
		"transfer_point":
			return "%s · %s" % [name, "在线" if state == "online" else "断开"]
		_:
			if state == "alarm":
				return "%s · 警报已触发" % name
			return "%s · %s" % [name, "已完成" if bool(site.get("used", false)) else "待激活"]


## 画六个设施。传 CanvasItem 进来（main.gd 的 _draw），不新建节点、不建粒子。
static func draw_all(canvas: CanvasItem, sites: Array, time: float, reveal_left: float = 0.0) -> void:
	if sites.is_empty():
		return
	for site in sites:
		var entry: Dictionary = site
		var kind := str(entry.get("kind", ""))
		var prof: Dictionary = entry["profile"]
		var base := Color(str(prof.get("color", "8fa0ff")))
		var done := bool(entry.get("used", false))
		var active_state := str(entry.get("state", "")) in ["activated", "operating", "muted", "accessed", "online", "alarm"]
		var tint := base
		tint.a = 0.95 if active_state else 0.55
		# 已用设施整体压暗：先让「还能不能用」一眼看出来，再看形状细节。
		if done:
			tint = Color(base.r * 0.42, base.g * 0.42, base.b * 0.42, 0.70)
		var at: Vector2 = entry["pos"]
		var grow: Vector2 = prof.get("grow", Vector2(18.0, 24.0))
		# 六类设施各有独立像素外观：先画贴图，再用矢量画法叠状态（激活光环/波场半径）。
		# 贴图缺失时整段跳过，下面的 match 分支仍然能画出可读的形状。
		# 状态图优先：同一设施有「通电 / 断电」两张贴图时直接用，缺图再退回单张。
		var tex: Texture2D = ART12.tex("facility_" + kind + ("_active" if active_state else "_idle"))
		if tex == null:
			tex = ART12.tex("facility_" + kind)
		if tex != null and kind != "jam_zone":
			var span := maxf(grow.x, 26.0) * 1.6
			var box := Vector2(span, span * float(tex.get_height()) / float(tex.get_width()))
			canvas.draw_rect(Rect2((at + Vector2(-box.x * 0.34, box.y * 0.20)).round(), Vector2(box.x * 0.68, 3.0)), Color(0, 0, 0, 0.20))
			canvas.draw_texture_rect(tex, Rect2((at - Vector2(box.x * 0.5, box.y * 0.72)).round(), box), false, tint)
		# 状态表现：贴图只给"这是什么"，状态要靠这一层动起来。
		# 每个状态至少有一处随时间变化的东西，玩家不用读文字也能看出设施在干嘛。
		_draw_state_accent(canvas, kind, at, str(entry.get("state", "")), time, base)
		match kind:
			"power_node":
				if tex == null:
					canvas.draw_rect(Rect2(at - grow * 0.5, grow), tint)
				canvas.draw_line(at + Vector2(0, -grow.y * 0.5), at + Vector2(0, -grow.y * 0.5 - 8.0), tint, 2.0)
				if active_state:
					canvas.draw_arc(at, 14.0 + 2.0 * sin(time * 4.0), 0.0, TAU, 20, base, 1.5)
			"furnace_valve":
				if tex == null:
					canvas.draw_circle(at, grow.x * 0.5, tint)
					canvas.draw_line(at + Vector2(-grow.x * 0.4, 0), at + Vector2(grow.x * 0.4, 0), Color(0.1, 0.08, 0.08, 0.9), 3.0)
					canvas.draw_line(at + Vector2(0, -grow.x * 0.4), at + Vector2(0, grow.x * 0.4), Color(0.1, 0.08, 0.08, 0.9), 3.0)
			"alarm_tower":
				var tip := at + Vector2(0, -grow.y)
				if tex == null:
					canvas.draw_line(at + Vector2(0, grow.y * 0.4), tip, tint, 3.0)
					canvas.draw_circle(tip, 6.0, tint)
				if active_state:
					canvas.draw_arc(tip, 12.0 + 3.0 * sin(time * 6.0), 0.0, TAU, 18, Color(base.r, base.g, base.b, 0.7), 1.5)
			"surveillance_terminal":
				if tex == null:
					var rect := Rect2(at - grow * 0.5, grow)
					canvas.draw_rect(rect, tint)
					canvas.draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size - Vector2(6, 6)), Color(0.05, 0.08, 0.1, 0.9))
					canvas.draw_line(at + Vector2(-6, 2), at + Vector2(6, 2), base, 2.0)
			"jam_zone":
				var radius := float(prof.get("radius", 150.0))
				var alpha := 0.10 if str(entry.get("state", "left")) == "entered" else 0.05
				canvas.draw_circle(at, radius, Color(base.r, base.g, base.b, alpha))
				canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(base.r, base.g, base.b, 0.45), 1.5)
				for ring in 3:
					var r := radius * (0.35 + 0.2 * float(ring))
					canvas.draw_arc(at, r, time * 0.6 + float(ring), time * 0.6 + float(ring) + 2.2, 16, Color(base.r, base.g, base.b, 0.25), 1.0)
			"transfer_point":
				var radius2 := float(prof.get("radius", 62.0))
				if tex == null:
					canvas.draw_arc(at, radius2, 0.0, TAU, 32, tint, 2.0)
					canvas.draw_arc(at, radius2 * 0.55, 0.0, TAU, 24, tint, 2.0)
				if active_state:
					canvas.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), base, 2.0)
					canvas.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), base, 2.0)
			_:
				canvas.draw_rect(Rect2(at - grow * 0.5, grow), tint)
		# 引导进度环：只在该设施正在被操作时画，避免常驻噪声。
		if bool(entry.get("channeling", false)):
			var total := maxf(float(entry.get("channel_total", 1.0)), 0.01)
			var ratio := clampf(float(entry.get("channel", 0.0)) / total, 0.0, 1.0)
			canvas.draw_arc(at, INTERACT_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * ratio, 32, base, 3.0)
		# 失败/破坏状态：拉响过的警报塔有红叉和火花，和「安静地用完了」区分开。
		if bool(entry.get("failed", false)):
			canvas.draw_line(at + Vector2(-7, -7), at + Vector2(7, 7), Color(1.0, 0.33, 0.41, 0.9), 2.0)
			canvas.draw_line(at + Vector2(-7, 7), at + Vector2(7, -7), Color(1.0, 0.33, 0.41, 0.9), 2.0)
			for spark in 2:
				var spark_angle := time * 3.0 + PI * float(spark)
				canvas.draw_rect(Rect2(at + Vector2.from_angle(spark_angle) * 13.0 - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.69, 0.29, 0.9))
		# 已用设施给一个压暗的封闭框，玩家一眼能分辨"这处已经用过了"。
		if done and kind != "jam_zone":
			canvas.draw_arc(at, INTERACT_RADIUS * 0.8, 0.0, TAU, 20, Color(0.35, 0.38, 0.42, 0.55), 1.0)
		# 情报揭示窗口内：给每个设施一个短暂的高亮十字，便于定位。
		if reveal_left > 0.0:
			canvas.draw_line(at + Vector2(-INTERACT_RADIUS, 0), at + Vector2(INTERACT_RADIUS, 0), Color(base.r, base.g, base.b, 0.5), 1.0)
			canvas.draw_line(at + Vector2(0, -INTERACT_RADIUS), at + Vector2(0, INTERACT_RADIUS), Color(base.r, base.g, base.b, 0.5), 1.0)


## 状态强调：只画"正在发生的事"，不重复主体外形。
## 六个设施各有一套：供电上冲、阀门蒸汽、警报扩散、终端扫描线、干扰抖动、撤离读条。
static func _draw_state_accent(canvas: CanvasItem, kind: String, at: Vector2, state: String, time: float, base: Color) -> void:
	match kind:
		"power_node":
			if state == "activated":
				# 三道向上冲的能量条，循环上升：读作"在供电"。
				for i in 3:
					var t := fmod(time * 1.6 + float(i) / 3.0, 1.0)
					var h := 10.0 + t * 14.0
					canvas.draw_line(at + Vector2(-6.0 + float(i) * 6.0, -12.0 - h * 0.4),
						at + Vector2(-6.0 + float(i) * 6.0, -12.0 - h), Color(base.r, base.g, base.b, 0.55 * (1.0 - t)), 2.0)
		"furnace_valve":
			if state in ["operating", "done"]:
				# 蒸汽：两团向上飘并淡出，越接近完成越密。
				for i in 2:
					var t := fmod(time * 0.9 + float(i) * 0.5, 1.0)
					var puff := at + Vector2(-5.0 + float(i) * 10.0 + sin(t * 6.0) * 2.0, -18.0 - t * 16.0)
					canvas.draw_circle(puff, 2.0 + t * 3.0, Color(0.78, 0.80, 0.84, 0.22 * (1.0 - t)))
		"alarm_tower":
			if state == "alarm":
				# 警报扩散环：半径一直向外推，节奏比"激活光环"快一倍。
				for i in 2:
					var t := fmod(time * 1.8 + float(i) * 0.5, 1.0)
					canvas.draw_arc(at + Vector2(0, -20.0), 6.0 + t * 26.0, 0.0, TAU, 24, Color(1.0, 0.33, 0.41, 0.65 * (1.0 - t)), 2.0)
				canvas.draw_circle(at + Vector2(0, -20.0), 4.0, Color(1.0, 0.42, 0.48, 0.85 if int(time * 6.0) % 2 == 0 else 0.35))
		"surveillance_terminal":
			if state == "accessed":
				# 扫描线：一条亮线在屏幕范围内上下扫，说明"已接入、还在读"。
				var sweep := fmod(time * 0.8, 1.0)
				var y := at.y - 8.0 + sweep * 14.0
				canvas.draw_line(Vector2(at.x - 8.0, y), Vector2(at.x + 8.0, y), Color(base.r, base.g, base.b, 0.55), 1.0)
		"jam_zone":
			if state == "entered":
				# 已进入：内圈加一层轻微抖动的锁环，提示"你正在干扰里"。
				var wobble := sin(time * 12.0) * 1.5
				canvas.draw_arc(at, 22.0 + wobble, 0.0, TAU, 20, Color(base.r, base.g, base.b, 0.55), 2.0)
		"transfer_point":
			if state == "online":
				# 可撤离：外圈跑一段弧光，中间补三根读数刻度。
				var spin := time * 2.2
				canvas.draw_arc(at, 30.0, spin, spin + 1.6, 20, Color(base.r, base.g, base.b, 0.8), 3.0)
				for i in 3:
					var a := TAU * float(i) / 3.0 + spin * 0.5
					canvas.draw_line(at + Vector2.from_angle(a) * 18.0, at + Vector2.from_angle(a) * 24.0, Color(base.r, base.g, base.b, 0.45), 1.0)


## 自检：目录表的六个 ID 必须都有运行时档案；状态与音效键不得缺。
static func validate() -> Array:
	var problems: Array = []
	var catalog_ids: Array = Catalog.extraction_facility_ids()
	for id in catalog_ids:
		if not PROFILES.has(id):
			problems.append("missing profile: " + str(id))
	for id in kinds():
		var data: Dictionary = Catalog.extraction_facility(str(id))
		if data.is_empty():
			problems.append("profile without catalog entry: " + str(id))
			continue
		if (data.get("states", []) as Array).size() < 2:
			problems.append("catalog states too short: " + str(id))
		if (data.get("audio", {}) as Dictionary).is_empty():
			problems.append("catalog audio missing: " + str(id))
		var prof: Dictionary = PROFILES[id]
		if float(prof.get("channel", 0.0)) < 0.0:
			problems.append("negative channel: " + str(id))
		if str(prof.get("status", "")) != "frozen":
			problems.append("profile not frozen: " + str(id))
	return problems
