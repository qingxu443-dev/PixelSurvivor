extends RefCounted

## 1.2 WP5 — 任务图、交互状态机与软锁保护。
## 纯数据层，依赖 WP1 的 RunContext / RewardSnapshot 做幂等奖励；
## 不创建 Node、不绘制、不改 main.gd。

const RewardSnapshot = preload("res://core/reward_snapshot.gd")

const SCHEMA_VERSION := 1
const STATE_LOCKED := "locked"
const STATE_ACTIVE := "active"
const STATE_READY := "ready"
const STATE_DONE := "done"
const STATE_FAILED := "failed"
const KIND_MAIN := "main"
const KIND_OPTIONAL := "optional"
const KIND_FALLBACK := "fallback"

const VALID_STATES: Array = [STATE_LOCKED, STATE_ACTIVE, STATE_READY, STATE_DONE, STATE_FAILED]
const VALID_KINDS: Array = [KIND_MAIN, KIND_OPTIONAL, KIND_FALLBACK]


static func create(nodes: Array) -> Dictionary:
	var graph := {
		"schema_version": SCHEMA_VERSION,
		"nodes": [],
		"active_id": "",
		"fallback_id": "",
		"fallback_used": false,
		"interaction_count": 0,
		"claimed": [],
	}
	for entry in nodes:
		if not (entry is Dictionary):
			continue
		var n: Dictionary = entry
		graph["nodes"].append({
			"id": str(n.get("id", "")),
			"label": str(n.get("label", "")),
			"kind": str(n.get("kind", KIND_OPTIONAL)),
			"requires": (n.get("requires", []) as Array).duplicate(),
			"interaction_id": str(n.get("interaction_id", "")),
			"reward_id": str(n.get("reward_id", "")),
			"state": STATE_LOCKED,
			"repeat_count": 0,
		})
	_refresh(graph)
	return graph


static func validate(graph: Dictionary) -> Array:
	var problems: Array = []
	if int(graph.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	var ids: Dictionary = {}
	var mains := 0
	var fallbacks := 0
	var rewards: Dictionary = {}
	for entry in graph.get("nodes", []):
		if not (entry is Dictionary):
			problems.append("node is not a dictionary")
			continue
		var n: Dictionary = entry
		var id := str(n.get("id", ""))
		if id == "" or ids.has(id):
			problems.append("missing or duplicate node id %s" % id)
		ids[id] = true
		if not VALID_STATES.has(str(n.get("state", ""))):
			problems.append("invalid state on %s" % id)
		if not VALID_KINDS.has(str(n.get("kind", ""))):
			problems.append("invalid kind on %s" % id)
		if str(n.get("kind", "")) == KIND_MAIN:
			mains += 1
		if str(n.get("kind", "")) == KIND_FALLBACK:
			fallbacks += 1
		var reward_id := str(n.get("reward_id", ""))
		if reward_id != "":
			if rewards.has(reward_id):
				problems.append("duplicate reward_id %s" % reward_id)
			rewards[reward_id] = true
	if mains != 1:
		problems.append("exactly one main objective is required")
	if fallbacks < 1:
		problems.append("a fallback objective is required")
	for entry in graph.get("nodes", []):
		if not (entry is Dictionary):
			continue
		var n: Dictionary = entry
		for dep in n.get("requires", []):
			if not ids.has(str(dep)):
				problems.append("%s depends on unknown node %s" % [str(n.get("id", "")), str(dep)])
	if _has_cycle(graph):
		problems.append("dependency cycle detected")
	var active := str(graph.get("active_id", ""))
	if active != "" and not ids.has(active):
		problems.append("active_id is not declared")
	var fallback := str(graph.get("fallback_id", ""))
	if fallback != "" and not ids.has(fallback):
		problems.append("fallback_id is not declared")
	return problems


static func _has_cycle(graph: Dictionary) -> bool:
	var states: Dictionary = {}
	for entry in graph.get("nodes", []):
		if entry is Dictionary:
			states[str(entry["id"])] = 0
	for id in states.keys():
		if _visit(graph, str(id), states):
			return true
	return false


static func _visit(graph: Dictionary, id: String, states: Dictionary) -> bool:
	if int(states.get(id, 0)) == 1:
		return true
	if int(states.get(id, 0)) == 2:
		return false
	states[id] = 1
	for entry in graph.get("nodes", []):
		if entry is Dictionary and str(entry["id"]) == id:
			for dep in entry.get("requires", []):
				if _visit(graph, str(dep), states):
					return true
			break
	states[id] = 2
	return false


static func node_for(graph: Dictionary, node_id: String) -> Dictionary:
	for entry in graph.get("nodes", []):
		if entry is Dictionary and str(entry.get("id", "")) == node_id:
			return entry
	return {}


static func _refresh(graph: Dictionary) -> void:
	var active := ""
	var fallback := ""
	for entry in graph["nodes"]:
		var n: Dictionary = entry
		if n["state"] == STATE_LOCKED and _deps_done(graph, n):
			n["state"] = STATE_ACTIVE
		if n["state"] == STATE_ACTIVE and str(n.get("interaction_id", "")) == "":
			n["state"] = STATE_READY
		if n["state"] == STATE_ACTIVE and active == "" and str(n["kind"]) != KIND_FALLBACK:
			active = str(n["id"])
		if str(n["kind"]) == KIND_FALLBACK and fallback == "":
			fallback = str(n["id"])
	graph["active_id"] = active
	graph["fallback_id"] = fallback


static func _deps_done(graph: Dictionary, node: Dictionary) -> bool:
	for dep in node.get("requires", []):
		var d := node_for(graph, str(dep))
		if d.is_empty() or str(d["state"]) != STATE_DONE:
			return false
	return true


static func available(graph: Dictionary) -> Array:
	var out: Array = []
	for entry in graph.get("nodes", []):
		if entry is Dictionary:
			var n: Dictionary = entry
			if n["state"] == STATE_ACTIVE or n["state"] == STATE_READY:
				if str(n["kind"]) == KIND_FALLBACK and not bool(graph.get("fallback_used", false)):
					continue
				out.append(str(n["id"]))
	return out


## 一次交互只允许推进一次状态；重复交互不重复发奖（MIS-002）。
## reward_id 与 run_id 组成复合键写入 RunContext 的 claimed_reward_keys。
static func interact(graph: Dictionary, node_id: String, ctx: Dictionary) -> bool:
	var n := node_for(graph, node_id)
	if n.is_empty():
		return false
	if str(n["kind"]) == KIND_FALLBACK and not bool(graph.get("fallback_used", false)):
		return false
	if str(n["state"]) == STATE_DONE:
		return false
	if str(n["state"]) != STATE_ACTIVE and str(n["state"]) != STATE_READY:
		return false
	var reward_id := str(n.get("reward_id", ""))
	if reward_id != "":
		var run_id := str(ctx.get("run_id", ""))
		if run_id == "":
			return false
		var key := RewardSnapshot.dedupe_key(run_id, reward_id)
		if not _claim(ctx, key):
			return false
	n["state"] = STATE_DONE
	n["repeat_count"] = int(n["repeat_count"]) + 1
	graph["interaction_count"] = int(graph.get("interaction_count", 0)) + 1
	_refresh(graph)
	return true


static func _claim(ctx: Dictionary, key: String) -> bool:
	var claimed: Array = ctx.get("claimed_reward_keys", [])
	if claimed.has(key):
		return false
	claimed.append(key)
	ctx["claimed_reward_keys"] = claimed
	return true


static func fail(graph: Dictionary, node_id: String) -> bool:
	var n := node_for(graph, node_id)
	if n.is_empty() or str(n["state"]) == STATE_DONE:
		return false
	n["state"] = STATE_FAILED
	_refresh(graph)
	return true


## 软锁检测：主任务卡住且没有任何可推进节点时，启用备用目标（MIS-003）。
static func detect_soft_lock(graph: Dictionary) -> Array:
	var problems: Array = []
	var main := ""
	for entry in graph.get("nodes", []):
		if entry is Dictionary and str(entry["kind"]) == KIND_MAIN:
			main = str(entry["id"])
			break
	if main == "":
		return problems
	var main_node := node_for(graph, main)
	if str(main_node["state"]) == STATE_DONE:
		return problems
	if not available(graph).is_empty():
		return problems
	if bool(graph.get("fallback_used", false)):
		problems.append("fallback already used but main objective is still blocked")
		return problems
	problems.append("no actionable objective: fallback required")
	return problems


static func activate_fallback(graph: Dictionary) -> bool:
	if detect_soft_lock(graph).is_empty():
		return false
	var fallback := str(graph.get("fallback_id", ""))
	var n := node_for(graph, fallback)
	if n.is_empty():
		return false
	n["state"] = STATE_ACTIVE
	graph["fallback_used"] = true
	_refresh(graph)
	return true


static func main_done(graph: Dictionary) -> bool:
	for entry in graph.get("nodes", []):
		if entry is Dictionary and str(entry["kind"]) == KIND_MAIN:
			return str(entry["state"]) == STATE_DONE
	return false


static func summary(graph: Dictionary) -> Dictionary:
	var done := 0
	var failed := 0
	for entry in graph.get("nodes", []):
		if entry is Dictionary:
			if str(entry["state"]) == STATE_DONE:
				done += 1
			elif str(entry["state"]) == STATE_FAILED:
				failed += 1
	return {
		"total": (graph.get("nodes", []) as Array).size(),
		"done": done,
		"failed": failed,
		"active_id": str(graph.get("active_id", "")),
		"fallback_used": bool(graph.get("fallback_used", false)),
		"interaction_count": int(graph.get("interaction_count", 0)),
	}
