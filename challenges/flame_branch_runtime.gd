extends RefCounted

# Flame Calamity challenge branches (fc_*). Lives outside main.gd so the
# challenge content stays isolated from global character tables.
#
# Every effect is driven by the branch level, so a run that never picks the
# branch behaves exactly like the pre-1.0 build.

const MAX_EMBERS := 12
const MAX_WALLS := 6
const MAX_CHARGE := 100.0

var host = null
var embers: Array = []
var walls: Array = []
var charge := 0.0
var wall_cd := 0.0
var core_cd := 0.0
var ritual: Dictionary = {}
var last_resonance_at := -99.0

func _init(host_ref) -> void:
	host = host_ref

func reset() -> void:
	embers.clear()
	walls.clear()
	charge = 0.0
	wall_cd = 0.0
	core_cd = 0.0
	ritual.clear()
	last_resonance_at = -99.0

func active() -> bool:
	if host == null:
		return false
	return str(host.mode_id) == "challenge" and str(host.challenge_id) == "flame_calamity" and str(host.hero) == "mage"

func _lv(id: String) -> int:
	return int(host.lv(id)) if host != null else 0

# --- damage multipliers -----------------------------------------------------

func damage_multiplier(e: Dictionary, fire: bool) -> float:
	if not active() or not fire:
		return 1.0
	var multiplier := 1.0
	var uid := int(e.get("uid", -1))
	var state: Dictionary = ritual.get(uid, {})
	if not state.is_empty() and float(state.get("boost", 0.0)) > 0.0:
		var bonus := 0.25
		if _lv("fc_ritual_heart") > 0:
			bonus = 0.35
		multiplier *= 1.0 + bonus
	if charge >= MAX_CHARGE:
		var charge_bonus := 0.20
		if _lv("fc_resonance_ember") > 0:
			charge_bonus = 0.35
		multiplier *= 1.0 + charge_bonus
		charge = 0.0
	return multiplier

# --- hooks ------------------------------------------------------------------

func on_fire_hit(e: Dictionary, source_id: String, damage: float) -> void:
	if not active() or damage <= 0.0:
		return
	if bool(e.get("seed", false)):
		return
	var burning := float(e.get("burn_time", 0.0)) > 0.0
	if burning:
		_spread_from(e)
		_charge_core(e)
		_gain_resonance(e)
	else:
		_spawn_wall(e)
	if bool(e.get("elite", false)) or bool(e.get("boss", false)):
		_tick_ritual(e)

func on_kill(e: Dictionary) -> void:
	if not active():
		return
	_leave_embers(e)
	if _lv("fc_spread_chain") > 0 and float(e.get("burn_time", 0.0)) > 0.0:
		var spread := 0
		for other in host.enemies:
			if spread >= 2:
				break
			if other == e or float(other.get("hp", 0.0)) <= 0.0:
				continue
			if bool(other.get("boss", false)):
				continue
			if Vector2(other.pos).distance_to(Vector2(e.pos)) > 80.0:
				continue
			other.burn_time = maxf(float(other.get("burn_time", 0.0)), 1.0)
			spread += 1
			host.fx.append({"type":"ring", "pos": Vector2(other.pos), "radius": 16.0, "life": 0.18, "color": Color("ff8a3d")})
	var uid := int(e.get("uid", -1))
	var state: Dictionary = ritual.get(uid, {})
	if not state.is_empty() and float(state.get("boost", 0.0)) > 0.0 and _lv("fc_ritual_domain") > 0:
		host.add_zone(Vector2(e.pos), 70.0, float(host.bp("fc_ritual")) * 0.5, 3.0, 0.25, 0.0, Color("ff7a33"), "fc_ritual_domain")
	ritual.erase(uid)

func update(delta: float) -> void:
	if not active():
		return
	wall_cd = maxf(0.0, wall_cd - delta)
	core_cd = maxf(0.0, core_cd - delta)
	_update_embers(delta)
	_update_walls(delta)
	for uid in ritual.keys():
		var state: Dictionary = ritual[uid]
		state["boost"] = maxf(0.0, float(state.get("boost", 0.0)) - delta)
		if float(state.boost) <= 0.0:
			state["stacks"] = 0.0
		ritual[uid] = state

# --- fc_spread --------------------------------------------------------------

func _spread_from(e: Dictionary) -> void:
	if _lv("fc_spread") <= 0 or float(e.get("spread_cd", 0.0)) > 0.0:
		return
	var radius := 80.0 + 12.0 * float(_lv("fc_spread"))
	if _lv("fc_spread_direct") > 0 and host.flame_runner != null and host.flame_runner.burning_near(Vector2(e.pos)):
		radius += 40.0
	var limit := 2 + (1 if _lv("fc_spread") >= 3 else 0)
	var applied := 0
	for other in host.enemies:
		if applied >= limit:
			break
		if other == e or float(other.get("hp", 0.0)) <= 0.0:
			continue
		if bool(other.get("boss", false)):
			continue
		if Vector2(other.pos).distance_to(Vector2(e.pos)) > radius:
			continue
		other.burn_time = maxf(float(other.get("burn_time", 0.0)), 1.5)
		other.spread_cd = 0.6
		applied += 1
		host.fx.append({"type":"ring", "pos": Vector2(other.pos), "radius": 14.0, "life": 0.16, "color": Color("ff9c45")})
	if applied > 0:
		e.spread_cd = 0.6

# --- fc_core ----------------------------------------------------------------

func _charge_core(e: Dictionary) -> void:
	if _lv("fc_core") <= 0 or core_cd > 0.0:
		return
	e["core_stacks"] = int(e.get("core_stacks", 0)) + 1
	if int(e.core_stacks) < 3:
		return
	e["core_stacks"] = 0
	core_cd = 0.25
	var focus := _lv("fc_core_focus") > 0
	var radius := 40.0 if focus else 55.0
	var amount: float = float(host.bp("fc_core")) * (0.9 + 0.15 * float(_lv("fc_core")))
	host.fx.append({"type":"ring", "pos": Vector2(e.pos), "radius": radius, "life": 0.28, "color": Color("ffb03a")})
	var caught := 0
	for other in host.enemies:
		if float(other.get("hp", 0.0)) <= 0.0:
			continue
		if Vector2(other.pos).distance_to(Vector2(e.pos)) > radius + float(other.get("size", 10.0)) * 0.5:
			continue
		var scaled: float = amount
		if focus and (bool(other.get("elite", false)) or bool(other.get("boss", false))):
			scaled *= 1.8
		host.hit(other, scaled, "fc_core_blast", false, false)
		caught += 1
	if _lv("fc_core_chain") > 0 and caught >= 3:
		for other in host.enemies:
			if float(other.get("hp", 0.0)) <= 0.0 or bool(other.get("boss", false)):
				continue
			if Vector2(other.pos).distance_to(Vector2(e.pos)) > radius + float(other.get("size", 10.0)) * 0.5:
				continue
			other["core_stacks"] = int(other.get("core_stacks", 0)) + 1
			other.spread_cd = 0.4

# --- fc_ember ---------------------------------------------------------------

func _leave_embers(e: Dictionary) -> void:
	if _lv("fc_ember") <= 0:
		return
	var radius := 26.0
	embers.append({
		"pos": Vector2(e.pos),
		"radius": radius,
		"life": 2.5,
		"tick": 0.0,
		"slow": 0.30 if _lv("fc_ember_barrier") > 0 else 0.0,
		"amount": float(host.bp("fc_ember")) * 0.35
	})
	while embers.size() > MAX_EMBERS:
		embers.pop_front()

func _update_embers(delta: float) -> void:
	var alive: Array = []
	for zone in embers:
		zone["life"] = float(zone.get("life", 0.0)) - delta
		if float(zone.life) <= 0.0:
			continue
		var radius := float(zone.get("radius", 26.0))
		for enemy in host.enemies:
			if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("boss", false)):
				continue
			if Vector2(enemy.pos).distance_to(Vector2(zone.pos)) > radius + float(enemy.get("size", 10.0)) * 0.5:
				continue
			if _lv("fc_ember_reignite") > 0 and float(enemy.get("burn_time", 0.0)) > 0.0 and float(enemy.get("reignite_cd", 0.0)) <= 0.0:
				enemy.burn_time = minf(4.0, float(enemy.get("burn_time", 0.0)) + 1.2)
				enemy.reignite_cd = 2.0
			enemy.slow_time = maxf(float(enemy.get("slow_time", 0.0)), 0.2)
			enemy.slow = maxf(float(enemy.get("slow", 0.0)), float(zone.get("slow", 0.0)))
			enemy.slow_source = "fc_ember"
		zone["tick"] = float(zone.get("tick", 0.0)) + delta
		if float(zone.tick) >= 0.5:
			zone["tick"] = 0.0
			for enemy in host.enemies:
				if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("boss", false)):
					continue
				if Vector2(enemy.pos).distance_to(Vector2(zone.pos)) > radius + float(enemy.get("size", 10.0)) * 0.5:
					continue
				host.hit(enemy, float(zone.get("amount", 0.0)), "fc_ember_burn", false, false)
		alive.append(zone)
	embers = alive

# --- fc_wall ----------------------------------------------------------------

func _spawn_wall(e: Dictionary) -> void:
	if _lv("fc_wall") <= 0 or wall_cd > 0.0:
		return
	wall_cd = 1.6
	var center: Vector2 = host.pos
	var facing := center.direction_to(Vector2(e.pos))
	if facing.length() < 0.1:
		facing = Vector2.RIGHT
	if _lv("fc_wall_ring") > 0:
		walls.append({"kind":"ring", "pos": center, "radius": 62.0, "life": 1.8, "tick": 0.0, "radius_end": 62.0})
	else:
		walls.append({"kind":"line", "pos": center + facing * 46.0, "dir": facing.orthogonal(), "length": 110.0, "life": 2.5, "tick": 0.0})
	while walls.size() > MAX_WALLS:
		walls.pop_front()

func _update_walls(delta: float) -> void:
	var alive: Array = []
	for wall in walls:
		wall["life"] = float(wall.get("life", 0.0)) - delta
		if float(wall.life) <= 0.0:
			continue
		wall["tick"] = float(wall.get("tick", 0.0)) + delta
		var hurt_tick := float(wall.tick) >= 0.5
		if hurt_tick:
			wall["tick"] = 0.0
		var crosses := false
		for enemy in host.enemies:
			if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("boss", false)):
				continue
			var inside := false
			if str(wall.get("kind", "line")) == "ring":
				inside = Vector2(enemy.pos).distance_to(Vector2(wall.pos)) <= float(wall.get("radius", 62.0)) + float(enemy.get("size", 10.0)) * 0.5
			else:
				var offset: Vector2 = Vector2(enemy.pos) - Vector2(wall.pos)
				var along := absf(offset.dot(Vector2(wall.dir)))
				var across := absf(offset.dot(Vector2(wall.dir).orthogonal()))
				inside = along <= float(wall.get("length", 110.0)) * 0.5 and across <= 12.0 + float(enemy.get("size", 10.0)) * 0.5
			if not inside:
				continue
			enemy.slow_time = maxf(float(enemy.get("slow_time", 0.0)), 0.3)
			enemy.slow = maxf(float(enemy.get("slow", 0.0)), 0.25)
			enemy.slow_source = "fc_wall"
			if hurt_tick:
				host.hit(enemy, float(host.bp("fc_wall")) * 0.30, "fc_wall_burn", false, false)
			crosses = true
		if crosses and _lv("fc_wall_walk") > 0:
			host.flame_wall_speed_time = 1.5
		alive.append(wall)
	walls = alive

# --- fc_resonance -----------------------------------------------------------

func _gain_resonance(e: Dictionary) -> void:
	if _lv("fc_resonance") <= 0:
		return
	var gain := 4.0
	var near_burning: bool = host.flame_runner != null and bool(host.flame_runner.burning_near(Vector2(e.pos)))
	if near_burning:
		gain = 8.0
		if _lv("fc_resonance_seed") > 0:
			gain = 12.0
	if _lv("fc_resonance_ember") > 0:
		gain *= 0.5
	charge = minf(MAX_CHARGE, charge + gain)

# --- fc_ritual --------------------------------------------------------------

func _tick_ritual(e: Dictionary) -> void:
	if _lv("fc_ritual") <= 0:
		return
	var uid := int(e.get("uid", -1))
	var state: Dictionary = ritual.get(uid, {"stacks":0.0, "boost":0.0, "last_at":-99.0})
	if float(host.time) - float(state.get("last_at", -99.0)) < 0.5:
		ritual[uid] = state
		return
	state["last_at"] = float(host.time)
	state["stacks"] = float(state.get("stacks", 0.0)) + 1.0
	var threshold := 3.0 if _lv("fc_ritual_heart") > 0 else 5.0
	if float(state.stacks) >= threshold:
		state["stacks"] = 0.0
		state["boost"] = 4.0
		host.fx.append({"type":"ring", "pos": Vector2(e.pos), "radius": 34.0, "life": 0.3, "color": Color("ff6b3a")})
	ritual[uid] = state
