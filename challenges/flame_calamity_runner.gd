extends RefCounted

## Flame Calamity (flame_calamity) challenge runner.
##
## Owns the whole level loop for the challenge: combustible node graph, four
## state transitions (idle -> pre-burn -> burning -> ember), capped spread,
## three timed fire seeds, environment damage, and the Ember Heart boss guard.
##
## The runner never mutates global character data. It only reads and writes the
## live run state it created, so leaving the challenge leaves nothing behind.
##
## Seeded entities live inside host.enemies as normal dictionaries flagged with
## "seed": true. That reuses the existing projectile/hit pipeline instead of
## forking a second damage path.

const ChallengeSkills = preload("res://data/challenge_skills.gd")
const TUNING: Dictionary = ChallengeSkills.FLAME_TUNING

const NODE_IDLE := 0
const NODE_PREBURN := 1
const NODE_BURNING := 2
const NODE_EMBER := 3

var host = null
var nodes: Array = []
var seeds: Array = []
var state: Dictionary = {}

var spread_timer := 0.0
var env_accum := 0.0
var player_grace := 0.0
var seed_hp_scale := 1.0
var started := false


func setup(run_host) -> void:
	host = run_host
	started = false
	nodes.clear()
	seeds.clear()
	spread_timer = 0.0
	env_accum = 0.0
	player_grace = 0.0
	state = {
		"node_cap": int(TUNING.node_cap),
		"burning": 0,
		"seeds_destroyed": 0,
		"extinguish_success": 0,
		"nodes_ignited": 0,
		"burst_count": 0,
		"env_damage_taken": 0,
		"seed_destroyed_at": [],
		"guard_layers": 3
	}
	var difficulty_id := str(host.difficulty_id)
	seed_hp_scale = float(host.ModeRegistry.DIFFICULTIES[difficulty_id].get("hp", 1.0))
	var node_total := int(TUNING.nodes_by_difficulty.get(difficulty_id, 9))
	_build_graph(node_total)
	_spawn_seeds()
	started = true


## Lay nodes on a loose grid so the connection edges stay readable and two
## routes to every objective survive. Layout is deterministic per run seed.
func _build_graph(total: int) -> void:
	var map_size: Vector2 = host.MAP.size
	var cols := 4
	var rows := int(ceil(float(total) / float(cols)))
	var margin := 150.0
	for index in total:
		var col := index % cols
		var row := index / cols
		var jitter: Vector2 = Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0))
		var at := Vector2(
			margin + (map_size.x - margin * 2.0) * (float(col) + 0.5) / float(cols),
			margin + (map_size.y - margin * 2.0) * (float(row) + 0.5) / float(rows)
		) + jitter
		nodes.append({
			"index": index,
			"pos": at,
			"radius": 74.0,
			"links": [],
			"status": NODE_IDLE,
			"timer": 0.0,
			"preburn_from": -1
		})
	# Horizontal + vertical neighbours only, so fire always travels along a
	# visible edge and never teleports across the map.
	for index in total:
		var col := index % cols
		var row := index / cols
		if col + 1 < cols and index + 1 < total:
			_link(index, index + 1)
		if index + cols < total:
			_link(index, index + cols)


func _link(a: int, b: int) -> void:
	if not nodes[a].links.has(b):
		nodes[a].links.append(b)
	if not nodes[b].links.has(a):
		nodes[b].links.append(a)


func _spawn_seeds() -> void:
	var map_size: Vector2 = host.MAP.size
	var places := [
		Vector2(map_size.x * 0.22, map_size.y * 0.26),
		Vector2(map_size.x * 0.80, map_size.y * 0.34),
		Vector2(map_size.x * 0.46, map_size.y * 0.82)
	]
	for index in 3:
		var hp := float(TUNING.seed_durations[index]) * seed_hp_scale
		var seed_enemy: Dictionary = host.spawn_fixed_entity("tank", places[index], 30.0)
		if seed_enemy.is_empty():
			continue
		seed_enemy["seed"] = true
		seed_enemy["seed_index"] = index
		seed_enemy["hp"] = hp
		seed_enemy["max_life"] = hp
		seed_enemy["speed"] = 0.0
		seed_enemy["size"] = 26.0
		seed_enemy["elite"] = false
		seed_enemy["boss"] = false
		seed_enemy["invulnerable"] = float(TUNING.seed_open_at[index]) > 0.0
		seed_enemy["open_at"] = float(TUNING.seed_open_at[index])
		seeds.append({
			"uid": int(seed_enemy.get("uid", -1)),
			"index": index,
			"pos": places[index],
			"destroyed": false,
			"open_at": float(TUNING.seed_open_at[index]),
			"hp": hp,
			"max_hp": hp,
			"extinguish_progress": 0.0,
			"extinguisher_uid": -1
		})


func node_index_at(point: Vector2) -> int:
	for node in nodes:
		if point.distance_to(Vector2(node.pos)) <= float(node.radius):
			return int(node.index)
	return -1


## Called by main.gd when a flame-tagged projectile or area hits something.
## Returns true if a node was ignited by this hit.
func ignite_at(point: Vector2) -> bool:
	var index := node_index_at(point)
	if index < 0:
		return false
	return ignite_node(index)


func ignite_node(index: int) -> bool:
	var node: Dictionary = nodes[index]
	if int(node.status) != NODE_IDLE:
		return false
	var burning := 0
	for other in nodes:
		if int(other.status) == NODE_BURNING:
			burning += 1
	if burning >= int(state.node_cap):
		return false
	node["status"] = NODE_PREBURN
	node["timer"] = float(TUNING.pre_burn)
	node["preburn_from"] = -1
	state["nodes_ignited"] = int(state.get("nodes_ignited", 0)) + 1
	host.fx.append({"type": "ring", "pos": node.pos, "radius": 46.0, "life": 0.5, "color": Color("ff8a3d")})
	return true


func _burning_count() -> int:
	var count := 0
	for node in nodes:
		if int(node.status) == NODE_BURNING:
			count += 1
	return count


func update(delta: float) -> void:
	if not started:
		return
	_update_nodes(delta)
	_update_spread(delta)
	_update_seeds()
	_update_roles(delta)
	_apply_environment_damage(delta)

## Devourers eat one burning node every 5 s (max 3), then overload for 3 s.
## Extinguishers walk to a live seed and channel for 4 s. Both are ordinary
## enemies flagged with "flame_role" so every other system keeps working.
func _update_roles(delta: float) -> void:
	for enemy in host.enemies:
		var role := str(enemy.get("flame_role", ""))
		if role == "" or float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if role == "devourer":
			var overload := float(enemy.get("overload_time", 0.0))
			if overload > 0.0:
				enemy["overload_time"] = maxf(0.0, overload - delta)
				continue
			var timer := float(enemy.get("devour_timer", 0.0)) - delta
			if timer > 0.0:
				enemy["devour_timer"] = timer
				continue
			enemy["devour_timer"] = float(TUNING.devour_interval)
			if int(enemy.get("devour_count", 0)) >= int(TUNING.devour_max):
				continue
			var target := _nearest_burning_node(Vector2(enemy.pos), 160.0)
			if target >= 0:
				nodes[target]["status"] = NODE_EMBER
				nodes[target]["timer"] = float(TUNING.ember_time)
				enemy["devour_count"] = int(enemy.get("devour_count", 0)) + 1
				if int(enemy.devour_count) >= int(TUNING.devour_max):
					enemy["overload_time"] = float(TUNING.overload_time)
					host.say("吞焰者过载！火焰伤害对其提高")
					host.fx.append({"type": "ring", "pos": enemy.pos, "radius": 46.0, "life": 0.4, "color": Color("ff9c45")})
		elif role == "extinguisher":
			_update_extinguisher(enemy, delta)

func _update_extinguisher(enemy: Dictionary, delta: float) -> void:
	var target_index := -1
	var best := 999999.0
	for seed in seeds:
		if bool(seed.destroyed):
			continue
		var dist: float = Vector2(enemy.pos).distance_to(Vector2(seed.pos))
		if dist < best:
			best = dist
			target_index = int(seed.index)
	if target_index < 0:
		return
	if best > float(TUNING.extinguish_break_radius) + 60.0:
		enemy["extinguish_progress"] = 0.0
		return
	if int(enemy.get("extinguish_target", -1)) != target_index:
		enemy["extinguish_target"] = target_index
		enemy["extinguish_progress"] = 0.0
	var before_hp := float(enemy.get("last_hp_seen", enemy.hp))
	if float(enemy.hp) < before_hp - 0.01:
		enemy["extinguish_progress"] = 0.0
	enemy["last_hp_seen"] = float(enemy.hp)
	var progress := float(enemy.get("extinguish_progress", 0.0)) + delta
	enemy["extinguish_progress"] = progress
	if progress >= float(TUNING.extinguish_time):
		enemy["extinguish_progress"] = 0.0
		state["extinguish_success"] = int(state.get("extinguish_success", 0)) + 1
		_douse_around_seed(target_index)
		host.say("熄火祭徒扑灭了一处火场！")

func _douse_around_seed(seed_index: int) -> void:
	var seed_pos: Vector2 = Vector2.ZERO
	for seed in seeds:
		if int(seed.index) == seed_index:
			seed_pos = Vector2(seed.pos)
			break
	for node in nodes:
		if int(node.status) == NODE_BURNING and Vector2(node.pos).distance_to(seed_pos) < 220.0:
			node["status"] = NODE_EMBER
			node["timer"] = float(TUNING.ember_time)
			host.fx.append({"type": "ring", "pos": node.pos, "radius": 60.0, "life": 0.4, "color": Color("9fd8ff")})
			return

func _nearest_burning_node(from: Vector2, reach: float) -> int:
	var best := reach
	var found := -1
	for node in nodes:
		if int(node.status) != NODE_BURNING:
			continue
		var dist: float = from.distance_to(Vector2(node.pos))
		if dist < best:
			best = dist
			found = int(node.index)
	return found


func _update_nodes(delta: float) -> void:
	for node in nodes:
		var status := int(node.status)
		if status == NODE_PREBURN:
			node["timer"] = float(node.timer) - delta
			if float(node.timer) <= 0.0:
				node["status"] = NODE_BURNING
				node["timer"] = float(TUNING.burn_time)
		elif status == NODE_BURNING:
			node["timer"] = float(node.timer) - delta
			if float(node.timer) <= 0.0:
				node["status"] = NODE_EMBER
				node["timer"] = float(TUNING.ember_time)
		elif status == NODE_EMBER:
			node["timer"] = float(node.timer) - delta
			if float(node.timer) <= 0.0:
				node["status"] = NODE_IDLE
				node["timer"] = 0.0


## One spread step every `spread_interval` seconds, at most one new node, and
## only along a declared edge. Order is stable so players can predict it.
func _update_spread(delta: float) -> void:
	spread_timer += delta
	if spread_timer < float(TUNING.spread_interval):
		return
	spread_timer = 0.0
	if _burning_count() >= int(state.node_cap):
		return
	for node in nodes:
		if int(node.status) != NODE_BURNING:
			continue
		for neighbour in node.links:
			if int(nodes[neighbour].status) == NODE_IDLE:
				ignite_node(int(neighbour))
				return


func _update_seeds() -> void:
	for seed in seeds:
		if bool(seed.destroyed):
			continue
		var open_at := float(seed.open_at)
		if host.time < open_at:
			continue
		var enemy := _enemy_by_uid(int(seed.uid))
		if enemy.is_empty():
			continue
		if bool(enemy.get("invulnerable", false)):
			enemy["invulnerable"] = false
			host.say("灾厄火种已暴露")
		seed["hp"] = float(enemy.get("hp", 0.0))
		seed["max_hp"] = float(enemy.get("max_life", 1.0))


func _enemy_by_uid(uid: int) -> Dictionary:
	for enemy in host.enemies:
		if int(enemy.get("uid", -2)) == uid and float(enemy.get("hp", 0.0)) > 0.0:
			return enemy
	return {}


## Player takes 0.75 HP/s while standing in fire, after a grace window, using an
## accumulator so a 1.15x difficulty multiplier never rounds a tick up to 2.
func _apply_environment_damage(delta: float) -> void:
	var inside: bool = _point_in_burning(host.pos)
	if inside:
		if player_grace < float(TUNING.player_burn_grace):
			player_grace += delta
		else:
			env_accum += float(TUNING.player_burn_per_second) * float(host.ModeRegistry.DIFFICULTIES[str(host.difficulty_id)].get("damage", 1.0)) * delta
			while env_accum >= 1.0:
				env_accum -= 1.0
				host.hurt_player(1, "flame_environment")
				state["env_damage_taken"] = int(state.get("env_damage_taken", 0)) + 1
	else:
		player_grace = 0.0
		env_accum = 0.0
	# Enemies burn only while inside a burning node. Design 3.2 caps overlapping
	# fire sources at two, so standing in a stack of nodes never multiplies past
	# that: one node is 1x, two or more is 2x.
	for enemy in host.enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("seed", false)):
			continue
		var sources := _burning_sources(Vector2(enemy.pos))
		if sources <= 0:
			continue
		var ratio := float(TUNING.enemy_burn_normal)
		if bool(enemy.get("boss", false)):
			ratio = float(TUNING.enemy_burn_boss)
		elif bool(enemy.get("elite", false)):
			ratio = float(TUNING.enemy_burn_elite)
		host.hit(enemy, float(enemy.get("max_life", 1.0)) * ratio * delta * float(sources), "flame_environment", false, false)


## True when a burning node is within `reach` of the point. Used by the
## fc_spread_direct / fc_resonance_seed branches to reward fighting inside
## the connected fire field.
func burning_near(point: Vector2, reach: float = 40.0) -> bool:
	for node in nodes:
		if int(node.status) == NODE_BURNING and point.distance_to(Vector2(node.pos)) <= float(node.radius) + reach:
			return true
	return false


func _point_in_burning(point: Vector2) -> bool:
	for node in nodes:
		if int(node.status) == NODE_BURNING and point.distance_to(Vector2(node.pos)) <= float(node.radius):
			return true
	return false


## How many burning sources cover this point, capped by the design rule that a
## target only keeps two overlapping fire sources.
func _burning_sources(point: Vector2) -> int:
	var count := 0
	for node in nodes:
		if int(node.status) != NODE_BURNING:
			continue
		if point.distance_to(Vector2(node.pos)) <= float(node.radius):
			count += 1
			if count >= int(TUNING.burn_source_cap):
				return int(TUNING.burn_source_cap)
	return count


## Live ash swarm count, used to hold the group at the design cap of eight.
func swarm_alive() -> int:
	var count := 0
	for enemy in host.enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if str(enemy.get("flame_role", "")) == "swarm":
			count += 1
	return count


func on_seed_killed(enemy: Dictionary) -> void:
	var index := int(enemy.get("seed_index", -1))
	if index < 0:
		return
	for seed in seeds:
		if int(seed.index) == index and not bool(seed.destroyed):
			seed["destroyed"] = true
			state["seeds_destroyed"] = int(state.get("seeds_destroyed", 0)) + 1
			state["guard_layers"] = maxi(0, 3 - int(state.seeds_destroyed))
			var stamp: Array = state.get("seed_destroyed_at", [])
			stamp.append(host.time)
			state["seed_destroyed_at"] = stamp
			host.say("灾厄火种 %d/3 已摧毁" % int(state.seeds_destroyed))
			host.fx.append({"type": "ring", "pos": enemy.pos, "radius": 90.0, "life": 0.6, "color": Color("ffd166")})


func seeds_destroyed() -> int:
	return int(state.get("seeds_destroyed", 0))


func all_seeds_destroyed() -> bool:
	return seeds_destroyed() >= 3


## Boss damage reduction: 15% per surviving seed, additive, capped at 45%.
func boss_damage_multiplier() -> float:
	var layers := maxi(0, 3 - seeds_destroyed())
	return 1.0 - float(TUNING.boss_guard_per_seed) * float(layers)


## True while the boss must stay locked at 1 HP.
func boss_locked() -> bool:
	return not all_seeds_destroyed()


func clear() -> void:
	nodes.clear()
	seeds.clear()
	state.clear()
	started = false
	spread_timer = 0.0
	env_accum = 0.0
	player_grace = 0.0
