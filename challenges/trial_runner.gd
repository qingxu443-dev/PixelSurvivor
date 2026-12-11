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
	}
	return {
		"schema_version": SCHEMA_VERSION,
		"challenge_id": challenge_id,
		"hero_id": hero_id,
		"config": config,
		"nodes": [],
		"nodes_activated": 0,
		"boss_spawned": false,
		"boss_time": -1.0,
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
		})
	state["nodes"] = nodes
	return nodes


## 激活节点：幂等，重复激活同一个节点不重复计数。
static func activate_node(state: Dictionary, node_id: String) -> Dictionary:
	var result := {"activated": false, "all_active": false, "count": int(state.get("nodes_activated", 0))}
	for node in state.get("nodes", []):
		if str(node.get("id", "")) != node_id:
			continue
		if bool(node.get("active", false)):
			result["all_active"] = all_active(state)
			return result
		node["active"] = true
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
