extends RefCounted

## 1.2 通用专属试炼控制器（纯数据层）。
##
## 两个 1.2 专属试炼共用这一套结构：
##   《冬林归途》——点亮三处枯枝节点，唤起枯冠猎主，击杀即通关；
##   《月下狩场》——四段狩场压制，唤起狩场主宰，击杀即通关。
## 规则约束：
##   - 节点数量固定，不得通过升级复制；
##   - 节点必须全部激活，首领才会登场（首领登场时间只作为兜底保险）；
##   - 首领登场后倒计时继续走，超时按失败结算；
##   - 首领阶段不覆盖任何其他挑战的仇恨与阶段脚本。
## 本文件不创建 Node、不绘制；main.gd 负责放节点、刷怪与结算。

const SCHEMA_VERSION := 1
const NODE_KINDS := ["枯枝", "月痕", "猎场信标"]

## 节点稳定度：点亮后离开看护范围会缓慢失稳，泡在腐化区里失稳更快；
## 归零即失守，必须重新交互修复才能计入通关条件（预案 §3.2 冬林 / §4.3 月下）。
const STABILITY_MAX := 1.0
const STABILITY_DECAY := 0.020
const CORRUPTION_DRAIN := 0.070
const WATCH_RANGE_MULT := 1.30
const WATCH_SLOW := 0.35
const REPAIR_AMOUNT := 0.35
const CORRUPTION_RADIUS := 110.0

## 两处试炼的守卫精英与首领机制。守卫在节点点亮时出现，击杀后才算真正点亮。
const GUARDS := {
	"winter_return": {"kind": "枯枝守卫", "elite": true},
	"moonhunt": {"kind": "裂面猎手", "elite": true},
}

## 冬林归途的枯冠猎主：三阶段，各自带一条可读机制。
const BOSS_WINTER := {
	"name": "枯冠猎主",
	"phases": [
		{"id": 1, "label": "枯枝缠足", "mechanic": "地面伸出枯枝，先预警后缠足减速"},
		{"id": 2, "label": "落冠", "mechanic": "冠冕碎裂成三段落点，落点暴露核心"},
		{"id": 3, "label": "林葬", "mechanic": "全场腐化扩散，安全缝随节点剩余数增加"},
	],
	"weakness": "落冠落地后核心暴露 2 秒；失守节点越少，林葬安全缝越宽。",
}

## 月下狩场的狩场主宰：四招循环，按阶段解锁。
const BOSS_MOON := {
	"name": "狩场主宰",
	"moves": [
		{"id": "crescent_slash", "label": "裂月斩", "phase": 1},
		{"id": "shadow_pounce", "label": "逐影扑", "phase": 1},
		{"id": "moon_lock", "label": "月痕锁定", "phase": 2},
		{"id": "hunt_roar", "label": "狩场咆哮", "phase": 3},
	],
	"weakness": "逐影扑落点固定，横移即可绕后；咆哮期间不追击，是唯一稳定输出窗口。",
}

## 三条临时强化：每推进一个阶段给一条，离场即清空（dispose 会清 temporary_buffs）。
const BUFF_LIBRARY := {
	"winter_return": [
		{"id": "frost_step", "name": "霜步", "desc": "移动 +12%，节点失稳速度 -30%", "move_speed": 0.12, "decay": -0.30},
		{"id": "bark_ward", "name": "树皮护符", "desc": "受到伤害 -12%，腐化流失 -40%", "damage_taken": -0.12, "corruption": -0.40},
		{"id": "hunter_mark", "name": "猎手刻印", "desc": "对枯冠猎主伤害 +15%；佩施塔切换形态时，旧形态的余势横扫一圈", "boss_damage": 0.15, "form_echo": 1.0},
	],
	"moonhunt": [
		{"id": "moon_veil", "name": "月纱", "desc": "移动 +10%，节点失稳速度 -25%", "move_speed": 0.10, "decay": -0.25},
		{"id": "tracker_sense", "name": "猎迹直觉", "desc": "对狩场主宰伤害 +12%；群刃命中后对最近另一名敌人弹射 40% 伤害", "boss_damage": 0.12, "blade_ricochet": 1.0},
		{"id": "moon_ward", "name": "月痕护体", "desc": "受到伤害 -12%，腐化流失 -35%", "damage_taken": -0.12, "corruption": -0.35},
	],
}


## 试炼用哪张时间轴（框架侧另有阶段表；这里只负责取 id）。
static func timeline_id(challenge_id: String) -> String:
	return "moonhunt" if challenge_id == "moonhunt" else "winter_return"


static func buff_library(challenge_id: String) -> Array:
	return (BUFF_LIBRARY.get(challenge_id, BUFF_LIBRARY["winter_return"]) as Array).duplicate(true)


static func boss_spec(challenge_id: String) -> Dictionary:
	return (BOSS_WINTER if challenge_id != "moonhunt" else BOSS_MOON).duplicate(true)


## 首领阶段：按登场后经过时间推进，保证三阶段都能被看到。
static func boss_phase(since_spawn: float) -> int:
	if since_spawn >= 76.0:
		return 3
	if since_spawn >= 38.0:
		return 2
	return 1


static func boss_phase_text(challenge_id: String, phase: int) -> String:
	var spec := boss_spec(challenge_id)
	if challenge_id == "moonhunt":
		var labels: Array = []
		for move in spec.get("moves", []):
			if int(move.get("phase", 1)) <= phase:
				labels.append(str(move.get("label", "")))
		return " / ".join(labels)
	for entry in spec.get("phases", []):
		if int(entry.get("id", 0)) == phase:
			return "%s：%s" % [str(entry.get("label", "")), str(entry.get("mechanic", ""))]
	return ""


static func create(challenge_id: String, hero_id: String, params: Dictionary = {}) -> Dictionary:
	var config := {
		"node_count": int(params.get("node_count", 3)),
		"node_label": str(params.get("node_label", NODE_KINDS[0])),
		"boss_name": str(params.get("boss_name", "试炼首领")),
		"boss_at": float(params.get("boss_at", 210.0)),
		"boss_hp": float(params.get("boss_hp", 1400.0)),
		"node_radius": float(params.get("node_radius", 58.0)),
		"node_spread": float(params.get("node_spread", 420.0)),
		"time_limit": float(params.get("time_limit", 300.0)),
		"stability_max": float(params.get("stability_max", STABILITY_MAX)),
		"stability_decay": float(params.get("stability_decay", STABILITY_DECAY)),
		"corruption_drain": float(params.get("corruption_drain", CORRUPTION_DRAIN)),
		"corruption_radius": float(params.get("corruption_radius", CORRUPTION_RADIUS)),
		"corruption_count": int(params.get("corruption_count", 2)),
		"guard_enabled": bool(params.get("guard_enabled", true)),
		"guard_kind": str(params.get("guard_kind", (GUARDS.get(challenge_id, GUARDS["winter_return"]) as Dictionary)["kind"])),
	}
	return {
		"schema_version": SCHEMA_VERSION,
		"challenge_id": challenge_id,
		"hero_id": hero_id,
		"config": config,
		"nodes": [],
		"nodes_activated": 0,
		"corruption": [],
		"node_lost": 0,
		"boss_spawned": false,
		"boss_time": -1.0,
		"boss_phase": 1,
		"buff_stage": 0,
		"temporary_buffs": [],
		"resolved": false,
		"events": [],
	}


static func validate(state: Dictionary) -> Array:
	var problems: Array = []
	if int(state.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("trial schema version mismatch")
	var config: Dictionary = state.get("config", {})
	if int(config.get("node_count", 0)) < 1:
		problems.append("a trial needs at least one node")
	if str(config.get("boss_name", "")) == "":
		problems.append("a trial needs a boss name")
	if float(config.get("boss_at", 0.0)) <= 0.0:
		problems.append("a trial needs a boss time")
	var nodes: Array = state.get("nodes", [])
	# 节点尚未放置时（刚创建）不做数量校验，放置后必须与配置一致。
	if not nodes.is_empty() and nodes.size() != int(config.get("node_count", 0)):
		problems.append("trial node count mismatch")
	var ids: Dictionary = {}
	for node in nodes:
		var node_id := str(node.get("id", ""))
		if node_id == "" or ids.has(node_id):
			problems.append("unstable or duplicate trial node id")
		ids[node_id] = true
	if int(state.get("nodes_activated", 0)) < 0 or int(state.get("nodes_activated", 0)) > nodes.size():
		problems.append("activated node count out of range")
	if bool(state.get("resolved", false)) and float(state.get("boss_time", -1.0)) < 0.0 and int(state.get("nodes_activated", 0)) == 0:
		problems.append("a resolved trial must have progressed")
	var max_stability := float(config.get("stability_max", STABILITY_MAX))
	for node in nodes:
		var stability := float(node.get("stability", max_stability))
		if stability < -0.001 or stability > max_stability + 0.001:
			problems.append("node stability out of range on %s" % str(node.get("id", "")))
		if bool(node.get("guard_alive", false)) and bool(node.get("active", false)):
			problems.append("a contested node cannot already be active on %s" % str(node.get("id", "")))
	for zone in state.get("corruption", []):
		if float(zone.get("radius", 0.0)) <= 0.0:
			problems.append("corruption zone needs a radius")
	for buff in state.get("temporary_buffs", []):
		var known := false
		for entry in buff_library(str(state.get("challenge_id", ""))):
			if str(entry.get("id", "")) == str(buff):
				known = true
				break
		if not known:
			problems.append("unknown temporary buff %s" % str(buff))
	if (state.get("temporary_buffs", []) as Array).size() > 3:
		problems.append("at most three temporary buffs are allowed")
	return problems


## 按固定角度散开放置节点，保证同一局的重开位置一致且彼此够得着但不会挤在一起。
static func place_nodes(state: Dictionary, player_pos: Vector2, count: int = 0, spread: float = -1.0) -> Array:
	var config: Dictionary = state.get("config", {})
	var total := int(config.get("node_count", 3)) if count <= 0 else count
	var radius := float(config.get("node_spread", 420.0)) if spread < 0.0 else spread
	var nodes: Array = []
	for i in total:
		var angle := TAU * float(i) / float(maxi(total, 1)) + 0.35
		var at := (player_pos + Vector2.from_angle(angle) * radius).clamp(Vector2(90, 90), Vector2(1510, 1110))
		nodes.append({
			"id": "node_%d" % i,
			"pos": at,
			"active": false,
			"label": str(config.get("node_label", NODE_KINDS[0])),
			"stability": float(config.get("stability_max", STABILITY_MAX)),
			"guard_alive": false,
			"guard_uid": -1,
			"contested": false,
		})
	state["nodes"] = nodes
	return nodes


## 放置腐化区：固定角度散开，避开玩家出生点，供节点失稳与绘制使用。
static func place_corruption(state: Dictionary, player_pos: Vector2) -> Array:
	var config: Dictionary = state.get("config", {})
	var total := int(config.get("corruption_count", 2))
	var radius := float(config.get("corruption_radius", CORRUPTION_RADIUS))
	var zones: Array = []
	for i in total:
		var angle := TAU * float(i) / float(maxi(total, 1)) + 1.9
		var at := (player_pos + Vector2.from_angle(angle) * float(config.get("node_spread", 420.0)) * 0.55).clamp(Vector2(90, 90), Vector2(1510, 1110))
		zones.append({"id": "corruption_%d" % i, "pos": at, "radius": radius})
	state["corruption"] = zones
	return zones


static func in_corruption(state: Dictionary, at: Vector2) -> bool:
	for zone in state.get("corruption", []):
		if at.distance_to(Vector2(zone.get("pos", Vector2.ZERO))) <= float(zone.get("radius", CORRUPTION_RADIUS)):
			return true
	return false


## 节点失稳/失守推进：守卫未死不计；离看护范围失稳，泡在腐化里失稳更快。
static func stability_tick(state: Dictionary, delta: float, player_pos: Vector2, player_in_corruption: bool = false) -> Array:
	var emitted: Array = []
	if bool(state.get("resolved", false)) or delta <= 0.0:
		return emitted
	var config: Dictionary = state.get("config", {})
	var decay := float(config.get("stability_decay", STABILITY_DECAY))
	var drain := float(config.get("corruption_drain", CORRUPTION_DRAIN))
	var watch_range := float(config.get("node_radius", 58.0)) * WATCH_RANGE_MULT
	var buffs := buff_modifiers(state)
	decay *= 1.0 + float(buffs.get("decay", 0.0))
	drain *= 1.0 + float(buffs.get("corruption", 0.0))
	for node in state.get("nodes", []):
		if bool(node.get("guard_alive", false)):
			continue
		if bool(node.get("active", false)) and player_pos.distance_to(Vector2(node.get("pos", Vector2.ZERO))) <= watch_range:
			# 站在看护范围内只会极慢地失稳，逼玩家在节点之间做取舍而不是死守一处。
			pass
		var before := float(node.get("stability", 1.0))
		var loss := decay * WATCH_SLOW if player_pos.distance_to(Vector2(node.get("pos", Vector2.ZERO))) <= watch_range else decay
		if player_in_corruption:
			loss += drain
		var after := clampf(before - loss * delta, 0.0, 1.0)
		node["stability"] = after
		if before >= 0.35 and after < 0.35:
			emitted.append("node_unstable")
		if before > 0.0 and after <= 0.0 and bool(node.get("active", false)):
			node["active"] = false
			state["node_lost"] = int(state.get("node_lost", 0)) + 1
			state["nodes_activated"] = maxi(0, int(state.get("nodes_activated", 0)) - 1)
			emitted.append("node_lost")
	for event in emitted:
		(state.get("events", []) as Array).append(event)
	return emitted


## 修复节点：一次交互补 REPAIR_AMOUNT，恢复到 0 以上的失守节点重新点亮。
static func repair_node(state: Dictionary, node_id: String) -> Dictionary:
	var result := {"repaired": false, "stability": 0.0, "reactivated": false}
	for node in state.get("nodes", []):
		if str(node.get("id", "")) != node_id:
			continue
		if bool(node.get("guard_alive", false)):
			return result
		var max_stability := float((state.get("config", {}) as Dictionary).get("stability_max", STABILITY_MAX))
		if float(node.get("stability", 0.0)) >= max_stability - 0.001:
			return result
		node["stability"] = clampf(float(node.get("stability", 0.0)) + REPAIR_AMOUNT, 0.0, max_stability)
		result["stability"] = float(node["stability"])
		result["repaired"] = true
		if not bool(node.get("active", false)):
			node["active"] = true
			state["nodes_activated"] = int(state.get("nodes_activated", 0)) + 1
			result["reactivated"] = true
		break
	return result


## 最近的「需要修复」节点（已点亮但稳定度未满），没有则 -1。
static func nearest_unstable(state: Dictionary, at: Vector2, radius: float) -> int:
	var best := -1
	var best_distance := radius
	var nodes: Array = state.get("nodes", [])
	for index in nodes.size():
		var node: Dictionary = nodes[index]
		if bool(node.get("guard_alive", false)):
			continue
		if not bool(node.get("active", false)):
			continue
		var max_stability := float((state.get("config", {}) as Dictionary).get("stability_max", STABILITY_MAX))
		if float(node.get("stability", 0.0)) >= max_stability - 0.001:
			continue
		var distance := at.distance_to(Vector2(node.get("pos", Vector2.ZERO)))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


## 临时强化：每推进一个阶段发一条，按库内顺序发放且不重复。
static func grant_buff(state: Dictionary, stage_index: int) -> Dictionary:
	var challenge_id := str(state.get("challenge_id", ""))
	var library := buff_library(challenge_id)
	var already: Array = state.get("temporary_buffs", [])
	if int(stage_index) <= int(state.get("buff_stage", 0)):
		return {}
	var chosen := {}
	for buff in library:
		if not already.has(str(buff.get("id", ""))):
			chosen = buff
			break
	if chosen.is_empty():
		return {}
	state["buff_stage"] = int(stage_index)
	(already as Array).append(str(chosen["id"]))
	state["temporary_buffs"] = already
	(state.get("events", []) as Array).append("buff_granted")
	return chosen


## 汇总当前临时强化效果（移动、减伤、Boss 增伤、失稳/腐化减免）。
static func buff_modifiers(state: Dictionary) -> Dictionary:
	var out := {"move_speed": 0.0, "damage_taken": 0.0, "boss_damage": 0.0, "decay": 0.0, "corruption": 0.0}
	var held: Array = state.get("temporary_buffs", [])
	for buff in buff_library(str(state.get("challenge_id", ""))):
		if not held.has(str(buff.get("id", ""))):
			continue
		for key in out.keys():
			if buff.has(key):
				out[key] = float(out[key]) + float(buff[key])
	return out


## 遭遇隔离：试炼首领只认自己的仇恨表，不覆盖其他挑战的阶段脚本。
static func isolation(state: Dictionary) -> Dictionary:
	return {
		"owner": str(state.get("challenge_id", "")),
		"suppress_other_phase_scripts": true,
		"suppress_other_aggro": true,
		"ok": str(state.get("challenge_id", "")) != "",
	}


## 激活节点：幂等，重复激活同一个节点不重复计数。
static func activate_node(state: Dictionary, node_id: String) -> Dictionary:
	var result := {"activated": false, "all_active": false, "count": int(state.get("nodes_activated", 0)), "guard": false, "guard_kind": ""}
	for node in state.get("nodes", []):
		if str(node.get("id", "")) != node_id:
			continue
		if bool(node.get("active", false)) or bool(node.get("guard_alive", false)):
			result["all_active"] = all_active(state)
			return result
		var config: Dictionary = state.get("config", {})
		if bool(config.get("guard_enabled", true)) and not bool(node.get("guard_resolved", false)):
			# 先打守卫，守卫倒下才算点亮：返回 guard=true 供 main.gd 刷精英并按 uid 回填。
			node["guard_alive"] = true
			node["contested"] = true
			result["guard"] = true
			result["guard_kind"] = str(config.get("guard_kind", "守卫"))
			(state.get("events", []) as Array).append("guard_spawned")
			return result
		node["active"] = true
		node["stability"] = float(config.get("stability_max", STABILITY_MAX))
		state["nodes_activated"] = int(state.get("nodes_activated", 0)) + 1
		result["activated"] = true
		result["count"] = int(state["nodes_activated"])
		break
	result["all_active"] = all_active(state)
	if result["all_active"]:
		(state.get("events", []) as Array).append("all_nodes_active")
	return result


## 回填守卫 uid，供 main.gd 判断这只精英是否已被清除。
static func assign_guard(state: Dictionary, node_id: String, uid: int) -> void:
	for node in state.get("nodes", []):
		if str(node.get("id", "")) == node_id:
			node["guard_uid"] = int(uid)
			return


## 守卫被击杀：节点正式点亮，计入通关条件。
static func resolve_guard_defeated(state: Dictionary, node_id: String) -> Dictionary:
	var result := {"activated": false, "all_active": false, "count": int(state.get("nodes_activated", 0))}
	for node in state.get("nodes", []):
		if str(node.get("id", "")) != node_id:
			continue
		if not bool(node.get("guard_alive", false)):
			result["all_active"] = all_active(state)
			return result
		node["guard_alive"] = false
		node["guard_resolved"] = true
		node["contested"] = false
		node["active"] = true
		node["stability"] = float((state.get("config", {}) as Dictionary).get("stability_max", STABILITY_MAX))
		state["nodes_activated"] = int(state.get("nodes_activated", 0)) + 1
		result["activated"] = true
		result["count"] = int(state["nodes_activated"])
		break
	result["all_active"] = all_active(state)
	if result["all_active"]:
		(state.get("events", []) as Array).append("all_nodes_active")
	return result


static func all_active(state: Dictionary) -> bool:
	var nodes: Array = state.get("nodes", [])
	if nodes.is_empty():
		return false
	for node in nodes:
		if not bool(node.get("active", false)):
			return false
	return true


## 每帧推进：节点全亮或到达兜底时间时催首领登场。
static func tick(state: Dictionary, delta: float, elapsed: float) -> Array:
	var emitted: Array = []
	if bool(state.get("resolved", false)):
		return emitted
	if bool(state.get("boss_spawned", false)):
		var since_spawn := elapsed - float(state.get("boss_time", elapsed))
		var phase := boss_phase(since_spawn)
		if phase != int(state.get("boss_phase", 1)):
			state["boss_phase"] = phase
			emitted.append("boss_phase")
			(state.get("events", []) as Array).append("boss_phase")
		return emitted
	var config: Dictionary = state.get("config", {})
	var due_by_nodes := all_active(state)
	var due_by_time := elapsed >= float(config.get("boss_at", 210.0))
	if due_by_nodes or due_by_time:
		state["boss_spawned"] = true
		state["boss_time"] = elapsed
		emitted.append("boss_ready")
		(state.get("events", []) as Array).append("boss_ready")
	return emitted


## 首领被击杀：记下击杀时刻与节点数，供评级与结算使用。
static func resolve_boss_defeated(state: Dictionary, elapsed: float) -> Dictionary:
	if bool(state.get("resolved", false)):
		return {"resolved": false}
	state["resolved"] = true
	state["boss_time"] = elapsed if float(state.get("boss_time", -1.0)) < 0.0 else float(state["boss_time"])
	return {
		"resolved": true,
		"nodes_activated": int(state.get("nodes_activated", 0)),
		"boss_time": float(state.get("boss_time", elapsed)),
	}


static func nearest_node(state: Dictionary, at: Vector2, radius: float) -> int:
	var best := -1
	var best_distance := radius
	var nodes: Array = state.get("nodes", [])
	for index in nodes.size():
		var node: Dictionary = nodes[index]
		if bool(node.get("active", false)):
			continue
		var distance := at.distance_to(Vector2(node.get("pos", Vector2.ZERO)))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best
