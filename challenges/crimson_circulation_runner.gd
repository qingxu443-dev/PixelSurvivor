extends RefCounted
class_name CrimsonCirculationRunner

## Run-local systems for the Semmelweis unlock trial. The host owns combat,
## enemy entities, player health and the canonical Semmelweis blood pool.

const NODE_COST := 20.0
const NODE_REPAIR_COST := 15.0
const NODE_INTERACTION_TIME := 0.75
const NODE_INTERACTION_RANGE := 58.0
const NODE_MAX_INTEGRITY := 3
const NODE_DISABLED_TIME := 8.0
const BLOOD_RETURN_INTERVAL := 10.0
const BLOOD_RETURN_AMOUNT := 2.0
const BLOOD_RETURN_CAP := 20.0
const HAZARD_START := 150.0
const HAZARD_INTERVAL := 18.0
const HAZARD_WARNING := 2.0
const HAZARD_ACTIVE := 4.0
const HAZARD_RADIUS := 130.0
const HAZARD_GRACE := 0.5
const HAZARD_DAMAGE_INTERVAL := 1.5

var host: Node
var nodes: Array = []
var hazards: Array = []
var boss_attacks: Array = []
var blood_return_timer := BLOOD_RETURN_INTERVAL
var blood_returned := 0.0
var hazard_cycle := -1
var hazard_cycle_timer := 0.0
var hazard_warning_timer := 0.0
var hazard_active_timer := 0.0
var hazard_grace := 0.0
var hazard_damage_accum := 0.0
var boss_attack_timer := 2.5
var boss_attack_sequence := 0
var boss_reverse_cast_uid := -1
var boss_reverse_cast_timer := 0.0
var boss_reverse_interrupted := false
var boss_interrupts := 0
var boss_reverse_shield_ratio := 0.08
var all_nodes_bonus_used := false
var pulse_expand_ready := false
var rune_chain_cooldown := 0.0
var nodes_activated := 0
var unique_nodes_activated := 0
var node_breaks := 0
var domain_cleanses := 0
var contamination_damage := 0
var blood_spent_nodes := 0
var announced_stage := 0
var last_player_hp := -1
var last_player_damage_taken := 0
var mending_fraction := 0.0
var mending_healed := 0
var boss_intro_played := false

func setup(run_host: Node) -> void:
	host = run_host
	host.set_meta("cc_blood_return_cd", 0.0)
	host.set_meta("cc_runes", [])
	host.set_meta("cc_rune_cooldowns", {})
	host.set_meta("cc_interact_required", OS.has_feature("mobile"))
	host.set_meta("cc_interact_pressed", false)
	nodes = [
		{"id":"heart", "pos":Vector2(800, 336), "active":false, "integrity":3, "progress":0.0, "disabled":0.0, "activation_count":0, "ever_activated":false, "attack_cooldowns":{}},
		{"id":"left_vessel", "pos":Vector2(400, 780), "active":false, "integrity":3, "progress":0.0, "disabled":0.0, "attack_cooldowns":{}},
		{"id":"right_vessel", "pos":Vector2(1200, 780), "active":false, "integrity":3, "progress":0.0, "disabled":0.0, "attack_cooldowns":{}}
	]
	hazards.clear()
	boss_attacks.clear()
	blood_return_timer = BLOOD_RETURN_INTERVAL
	blood_returned = 0.0
	hazard_cycle = -1
	hazard_cycle_timer = 0.0
	hazard_warning_timer = 0.0
	hazard_active_timer = 0.0
	hazard_grace = 0.0
	hazard_damage_accum = 0.0
	boss_attack_timer = 2.5
	boss_attack_sequence = 0
	boss_reverse_cast_uid = -1
	boss_reverse_cast_timer = 0.0
	boss_reverse_interrupted = false
	boss_interrupts = 0
	boss_reverse_shield_ratio = 0.08
	all_nodes_bonus_used = false
	pulse_expand_ready = false
	rune_chain_cooldown = 0.0
	nodes_activated = 0
	unique_nodes_activated = 0
	node_breaks = 0
	domain_cleanses = 0
	contamination_damage = 0
	blood_spent_nodes = 0
	announced_stage = 0
	last_player_hp = int(host.get("hp"))
	last_player_damage_taken = int(host.get("run_damage_taken"))
	mending_fraction = 0.0
	mending_healed = 0
	boss_intro_played = false
	host.call("say", "猩红循环：击败敌人获取血液，靠近循环节点并停留以激活。")

func clear() -> void:
	if host != null:
		for key in ["cc_blood_return_cd", "cc_runes", "cc_rune_cooldowns", "cc_interact_required", "cc_interact_pressed"]:
			if host.has_meta(key):
				host.remove_meta(key)
	host = null
	nodes.clear()
	hazards.clear()
	boss_attacks.clear()
	boss_reverse_cast_uid = -1

func _node_name(node_id: String) -> String:
	return {"heart":"心脏", "left_vessel":"左侧血管", "right_vessel":"右侧血管"}.get(node_id, node_id)

func target_position_for_enemy(enemy: Dictionary) -> Vector2:
	var assigned_id := str(enemy.get("crimson_node_target", ""))
	if assigned_id != "":
		for node in nodes:
			if str(node.get("id", "")) == assigned_id and bool(node.get("active", false)):
				return Vector2(node.pos)
		enemy.erase("crimson_node_target")
	var best_node: Dictionary = {}
	var best_distance := INF
	for node in nodes:
		if not bool(node.get("active", false)):
			continue
		var assigned := 0
		for other in host.get("enemies"):
			if int(other.get("uid", -1)) != int(enemy.get("uid", -2)) and float(other.get("hp", 0.0)) > 0.0 and str(other.get("crimson_node_target", "")) == str(node.id):
				assigned += 1
		if assigned >= 2:
			continue
		var distance := Vector2(enemy.get("pos", Vector2.ZERO)).distance_to(Vector2(node.pos))
		if distance < best_distance:
			best_distance = distance
			best_node = node
	if best_node.is_empty() or best_distance > 520.0:
		return Vector2(-1.0, -1.0)
	enemy["crimson_node_target"] = str(best_node.id)
	return Vector2(best_node.pos)

func nearest_interactable_cost() -> int:
	if host == null:
		return 0
	var player_pos: Vector2 = Vector2(host.get("pos"))
	for node in nodes:
		if bool(node.get("active", false)) or float(node.get("disabled", 0.0)) > 0.0:
			continue
		if player_pos.distance_to(Vector2(node.pos)) <= NODE_INTERACTION_RANGE:
			return int(NODE_REPAIR_COST if int(node.get("activation_count", 0)) > 0 else NODE_COST)
	return 0

func has_interactable_node() -> bool:
	return nearest_interactable_cost() > 0 and float(host.get("sem_blood")) >= float(nearest_interactable_cost())

func active_node_count() -> int:
	var count := 0
	for node in nodes:
		if bool(node.get("active", false)):
			count += 1
	return count

func update(delta: float) -> void:
	if host == null or bool(host.get("dead")):
		return
	var current_hp := int(host.get("hp"))
	var current_damage_taken := int(host.get("run_damage_taken"))
	if (last_player_hp >= 0 and current_hp < last_player_hp) or current_damage_taken > last_player_damage_taken:
		for node in nodes:
			node["progress"] = 0.0
	last_player_hp = current_hp
	last_player_damage_taken = current_damage_taken
	_update_nodes(delta)
	var elapsed := float(host.get("time"))
	var stage := 0 if elapsed < 70.0 else (1 if elapsed < 150.0 else (2 if elapsed < 240.0 else 3))
	if stage > announced_stage:
		announced_stage = stage
		if stage == 1:
			host.call("say", "循环节点受到敌群威胁！保护已激活的节点。")
		elif stage == 2:
			host.call("say", "血红污染开始扩散！血红之域可以清理危险区域。")
	rune_chain_cooldown = maxf(0.0, rune_chain_cooldown - delta)
	_update_blood_return(delta)
	_update_contamination(delta)
	cleanse_with_domain()
	_update_boss(delta)

func _update_nodes(delta: float) -> void:
	var player_pos: Vector2 = Vector2(host.get("pos"))
	var blood := float(host.get("sem_blood"))
	for node in nodes:
		var disabled := float(node.get("disabled", 0.0))
		if disabled > 0.0:
			disabled = maxf(0.0, disabled - delta)
			node["disabled"] = disabled
			if disabled <= 0.0:
				node["integrity"] = NODE_MAX_INTEGRITY
				node["active"] = false
		if bool(node.get("active", false)):
			node["progress"] = 0.0
			_update_node_attacks(node, delta)
			continue
		if disabled > 0.0:
			continue
		var cost := NODE_REPAIR_COST if int(node.get("activation_count", 0)) > 0 else NODE_COST
		var interaction_held := not bool(host.get_meta("cc_interact_required", false)) or bool(host.get_meta("cc_interact_pressed", false))
		if player_pos.distance_to(Vector2(node.pos)) <= NODE_INTERACTION_RANGE and blood >= cost and interaction_held:
			var progress := float(node.get("progress", 0.0)) + delta
			node["progress"] = progress
			if progress >= NODE_INTERACTION_TIME:
				host.set("sem_blood", maxf(0.0, float(host.get("sem_blood")) - cost))
				blood_spent_nodes += int(cost)
				node["active"] = true
				node["progress"] = 0.0
				node["activation_count"] = int(node.get("activation_count", 0)) + 1
				nodes_activated += 1
				if not bool(node.get("ever_activated", false)):
					node["ever_activated"] = true
					unique_nodes_activated += 1
					if int(host.call("lv", "cc_blood_return_mending")) > 0:
						mending_fraction += float(host.get("max_hp")) * 0.03
						var target_heal := roundi(mending_fraction)
						var heal_amount := maxi(0, target_heal - mending_healed)
						if heal_amount > 0:
							host.call("heal", heal_amount, "crimson_node_mending")
							mending_healed += heal_amount
				host.call("sfx", "crimson_node")
				host.call("say", "循环节点已激活：%s" % _node_name(str(node.id)))
		else:
			node["progress"] = 0.0

func _update_node_attacks(node: Dictionary, delta: float) -> void:
	if not bool(node.get("active", false)):
		return
	var cooldowns: Dictionary = node.get("attack_cooldowns", {})
	for enemy in host.get("enemies"):
		if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("boss", false)):
			continue
		if Vector2(enemy.get("pos", Vector2.ZERO)).distance_to(Vector2(node.pos)) > 34.0:
			continue
		var uid := str(enemy.get("uid", -1))
		var left := maxf(0.0, float(cooldowns.get(uid, 0.0)) - delta)
		if left <= 0.0:
			node["integrity"] = int(node.get("integrity", NODE_MAX_INTEGRITY)) - 1
			cooldowns[uid] = 1.5
			if int(node.integrity) <= 0:
				node["active"] = false
				node["disabled"] = NODE_DISABLED_TIME
				node_breaks += 1
				host.call("sfx", "crimson_break")
				host.call("say", "循环节点遭到破坏，8 秒后可重新激活。")
				break
		else:
			cooldowns[uid] = left
	node["attack_cooldowns"] = cooldowns

func _update_blood_return(delta: float) -> void:
	if active_node_count() < 2 or float(host.get("sem_domain_time")) > 0.0:
		return
	blood_return_timer -= delta
	if blood_return_timer > 0.0:
		return
	blood_return_timer += BLOOD_RETURN_INTERVAL
	var amount := minf(BLOOD_RETURN_AMOUNT, BLOOD_RETURN_CAP - blood_returned)
	var actual := minf(amount, 100.0 - float(host.get("sem_blood")))
	if actual <= 0.0:
		return
	host.set("sem_blood", float(host.get("sem_blood")) + actual)
	blood_returned += actual

func _update_contamination(delta: float) -> void:
	var elapsed := float(host.get("time"))
	if elapsed < HAZARD_START:
		return
	hazard_cycle_timer -= delta
	if hazard_cycle_timer <= 0.0:
		hazard_cycle += 1
		hazard_cycle_timer += HAZARD_INTERVAL
		var run_config: Dictionary = host.get("run_config")
		var seed_value := int(run_config.get("seed", 1))
		var sector := posmod(seed_value + hazard_cycle * 7, 3)
		var centers := [Vector2(800, 600), Vector2(560, 760), Vector2(1040, 760)]
		hazards.append({"id":hazard_cycle, "pos":centers[sector], "warning":HAZARD_WARNING, "active":HAZARD_ACTIVE, "cleansed":false})
		host.call("say", "血红污染即将扩散！")
	for hazard in hazards:
		if bool(hazard.get("cleansed", false)):
			continue
		var warning := float(hazard.get("warning", 0.0))
		if warning > 0.0:
			hazard["warning"] = maxf(0.0, warning - delta)
		else:
			hazard["active"] = maxf(0.0, float(hazard.get("active", 0.0)) - delta)
	_apply_contamination_damage(delta)
	hazards = hazards.filter(func(item): return float(item.get("warning", 0.0)) > 0.0 or float(item.get("active", 0.0)) > 0.0)

func _apply_contamination_damage(delta: float) -> void:
	var player_pos: Vector2 = Vector2(host.get("pos"))
	var inside := false
	for hazard in hazards:
		if float(hazard.get("warning", 0.0)) > 0.0 or float(hazard.get("active", 0.0)) <= 0.0 or bool(hazard.get("cleansed", false)):
			continue
		if player_pos.distance_to(Vector2(hazard.pos)) <= HAZARD_RADIUS:
			inside = true
			break
	if not inside:
		hazard_grace = 0.0
		hazard_damage_accum = 0.0
		return
	if hazard_grace < HAZARD_GRACE:
		hazard_grace += delta
		return
	hazard_damage_accum += delta
	while hazard_damage_accum >= HAZARD_DAMAGE_INTERVAL:
		hazard_damage_accum -= HAZARD_DAMAGE_INTERVAL
		host.call("hurt_player", 1, "crimson_contamination")
		contamination_damage += 1

func cleanse_with_domain() -> void:
	if host == null or float(host.get("sem_domain_time")) <= 0.0:
		return
	var player_pos: Vector2 = Vector2(host.get("pos"))
	var radius := float(host.call("_sem_domain_radius"))
	for hazard in hazards:
		if float(hazard.get("warning", 0.0)) <= 0.0 and float(hazard.get("active", 0.0)) > 0.0 and not bool(hazard.get("cleansed", false)):
			if player_pos.distance_to(Vector2(hazard.pos)) <= radius + HAZARD_RADIUS:
				hazard["cleansed"] = true
				domain_cleanses += 1

func _update_boss(delta: float) -> void:
	var boss: Dictionary = {}
	for enemy in host.get("enemies"):
		if bool(enemy.get("boss", false)) and float(enemy.get("hp", 0.0)) > 0.0 and str(enemy.get("boss_name", "")) == "无脉之核":
			boss = enemy
			break
	if boss.is_empty():
		boss_attacks.clear()
		boss_reverse_cast_uid = -1
		return
	if not boss_intro_played:
		boss_intro_played = true
		host.call("sfx", "crimson_boss")
	# Telegraphs advance every frame, independently of the next attack schedule.
	for attack in boss_attacks:
		attack["warning"] = maxf(0.0, float(attack.get("warning", 0.0)) - delta)
		if float(attack.warning) <= 0.0 and float(attack.active) > 0.0:
			if str(attack.get("kind", "")) == "sever" and not bool(attack.get("applied", false)):
				var node_index := int(attack.get("node_index", -1))
				if node_index >= 0 and node_index < nodes.size():
					nodes[node_index]["active"] = false
					nodes[node_index]["disabled"] = 5.0
				attack["applied"] = true
			if not bool(attack.hit) and Vector2(host.get("pos")).distance_to(Vector2(attack.pos)) <= float(attack.radius):
				host.call("hurt_player", 1, "crimson_boss_" + str(attack.kind))
				attack["hit"] = true
			attack["active"] = maxf(0.0, float(attack.active) - delta)
	boss_attacks = boss_attacks.filter(func(item): return float(item.get("warning", 0.0)) > 0.0 or float(item.get("active", 0.0)) > 0.0)
	if boss_reverse_cast_uid >= 0:
		boss_reverse_cast_timer -= delta
		if boss_reverse_cast_timer <= 0.0:
			if not boss_reverse_interrupted:
				boss["shield_hp"] = float(boss.get("max_life", 1.0)) * boss_reverse_shield_ratio
				boss["shield_time"] = 4.0
			boss_reverse_cast_uid = -1
			boss_reverse_interrupted = false
		return
	boss_attack_timer -= delta
	if boss_attack_timer > 0.0:
		return
	boss_attack_sequence += 1
	boss_attack_timer = 2.8 if float(boss.get("hp", 0.0)) <= float(boss.get("max_life", 1.0)) * 0.30 else 3.5
	var attack_type := "surge" if boss_attack_sequence % 3 == 2 else ("reverse" if boss_attack_sequence % 3 == 0 else "sever")
	if attack_type == "reverse":
		boss_reverse_cast_uid = int(boss.get("uid", -1))
		boss_reverse_cast_timer = 1.4
		boss_reverse_shield_ratio = 0.08
		if active_node_count() == 3 and not all_nodes_bonus_used:
			boss_reverse_cast_timer = 2.4
			boss_reverse_shield_ratio = 0.068
			all_nodes_bonus_used = true
		boss_reverse_interrupted = false
		host.call("say", "无脉之核正在逆向循环！集中攻击核心打断蓄力。")
	elif attack_type == "sever":
		var target_node := -1
		var best_distance := INF
		for index in range(nodes.size()):
			if not bool(nodes[index].get("active", false)):
				continue
			var distance := Vector2(boss.get("pos", Vector2.ZERO)).distance_to(Vector2(nodes[index].pos))
			if distance < best_distance:
				best_distance = distance
				target_node = index
		var target_pos: Vector2 = Vector2(nodes[target_node].pos) if target_node >= 0 else Vector2(host.get("pos"))
		boss_attacks.append({"id":boss_attack_sequence, "pos":target_pos, "warning":0.9, "radius":42.0, "active":0.25, "hit":false, "kind":"sever", "node_index":target_node, "applied":false})
		host.call("say", "无脉之核正在切断血管连接！")
	else:
		var target: Vector2 = Vector2(host.get("pos"))
		boss_attacks.append({"id":boss_attack_sequence, "pos":target, "warning":1.1, "radius":92.0, "active":0.25, "hit":false, "kind":"surge", "node_index":-1, "applied":false})

func interrupt_boss_cast(enemy: Dictionary) -> void:
	if boss_reverse_cast_uid >= 0 and int(enemy.get("uid", -2)) == boss_reverse_cast_uid:
		boss_reverse_interrupted = true
		boss_reverse_cast_uid = -1
		boss_interrupts += 1
		host.call("say", "逆向循环已被打断！")

func on_domain_pulse_hit(hit_count: int) -> void:
	if int(host.call("lv", "cc_domain_expansion")) > 0 and hit_count >= 3:
		pulse_expand_ready = true

func consume_pulse_expansion() -> float:
	if pulse_expand_ready:
		pulse_expand_ready = false
		return 1.15
	return 1.0

func adjust_blood_gain(value: float) -> float:
	for node in nodes:
		if str(node.get("id", "")) == "heart" and bool(node.get("active", false)) and value > 0.0:
			return maxf(1.0, floorf(value * 1.15))
	return value

func domain_duration_bonus() -> float:
	for node in nodes:
		if str(node.get("id", "")) == "left_vessel" and bool(node.get("active", false)):
			return 1.0
	return 0.0

func rune_radius_multiplier() -> float:
	for node in nodes:
		if str(node.get("id", "")) == "right_vessel" and bool(node.get("active", false)):
			return 1.15
	return 1.0

func damage_multiplier(enemy: Dictionary, source_id: String) -> float:
	if source_id != "sem_domain_pulse" or float(host.get("sem_domain_time")) <= 0.0:
		return 1.0
	if int(host.call("lv", "cc_domain_resonance")) <= 0:
		return 1.0
	for node in nodes:
		if bool(node.get("active", false)) and Vector2(enemy.get("pos", Vector2.ZERO)).distance_to(Vector2(node.pos)) <= 90.0:
			return 1.15
	return 1.0

func on_kill(enemy: Dictionary) -> void:
	if float(host.get("sem_domain_time")) > 0.0:
		return
	if bool(enemy.get("elite", false)) or bool(enemy.get("boss", false)):
		return
	if int(host.call("lv", "cc_blood_return")) <= 0:
		return
	var cooldown := float(host.get_meta("cc_blood_return_cd", 0.0))
	if cooldown > 0.0:
		return
	host.set_meta("cc_blood_return_cd", 2.0)
	if randf() < 0.20:
		host.set("sem_blood", minf(100.0, float(host.get("sem_blood")) + 1.0))

func update_cooldowns(delta: float) -> void:
	if host != null:
		host.set_meta("cc_blood_return_cd", maxf(0.0, float(host.get_meta("cc_blood_return_cd", 0.0)) - delta))

func on_bolt_landed(enemy: Dictionary) -> void:
	if int(host.call("lv", "cc_rune_proliferation")) <= 0:
		return
	var runes: Array = host.get_meta("cc_runes", [])
	if runes.size() >= 8:
		return
	var uid := int(enemy.get("uid", -1))
	var cooldowns: Dictionary = host.get_meta("cc_rune_cooldowns", {})
	if float(cooldowns.get(str(uid), 0.0)) > 0.0:
		return
	cooldowns[str(uid)] = 1.5
	host.set_meta("cc_rune_cooldowns", cooldowns)
	if randf() < 0.15:
		runes.append({"uid":uid, "pos":Vector2(enemy.get("pos", Vector2.ZERO)), "time":2.0, "tick":0.0})
		host.set_meta("cc_runes", runes)

func update_runes(delta: float) -> void:
	if host == null:
		return
	var runes: Array = host.get_meta("cc_runes", [])
	for rune in runes:
		rune["time"] = float(rune.get("time", 0.0)) - delta
		rune["tick"] = float(rune.get("tick", 0.0)) - delta
		if float(rune.tick) <= 0.0 and float(rune.time) > 0.0:
			rune["tick"] = 0.6
			for enemy in host.get("enemies"):
				if float(enemy.get("hp", 0.0)) > 0.0 and Vector2(enemy.get("pos", Vector2.ZERO)).distance_to(Vector2(rune.pos)) <= 44.0:
					host.call("hit", enemy, 5.0, "cc_rune", false, false)
	runes = runes.filter(func(item): return float(item.get("time", 0.0)) > 0.0)
	host.set_meta("cc_runes", runes)
	if int(host.call("lv", "cc_rune_chain")) > 0 and rune_chain_cooldown <= 0.0 and runes.size() >= 2:
		var chain_center := Vector2.ZERO
		var chain_found := false
		for i in range(runes.size()):
			for j in range(i + 1, runes.size()):
				var a: Vector2 = Vector2(runes[i].pos)
				var b: Vector2 = Vector2(runes[j].pos)
				if a.distance_to(b) <= 80.0:
					chain_center = (a + b) * 0.5
					chain_found = true
					break
			if chain_found:
				break
		if chain_found:
			for enemy in host.get("enemies"):
				if float(enemy.get("hp", 0.0)) <= 0.0 or Vector2(enemy.get("pos", Vector2.ZERO)).distance_to(chain_center) > 76.0:
					continue
				var burst_damage := 8.0
				if bool(enemy.get("boss", false)):
					burst_damage = float(enemy.get("max_life", 1.0)) * 0.02
				host.call("hit", enemy, burst_damage, "cc_rune_chain", false, false)
			rune_chain_cooldown = 4.0
			host.call("say", "血色术阵发生连锁爆发！")

func metrics() -> Dictionary:
	return {
		"crimson_nodes_activated": unique_nodes_activated,
		"crimson_node_breaks": node_breaks,
		"crimson_blood_spent_nodes": blood_spent_nodes,
		"crimson_blood_returned": int(blood_returned),
		"crimson_contamination_damage": contamination_damage,
		"crimson_boss_interrupts": boss_interrupts,
		"crimson_domain_cleanses": domain_cleanses
	}

func draw_world() -> void:
	if host == null:
		return
	if nodes.size() >= 3:
		var heart_pos: Vector2 = Vector2(nodes[0].pos)
		for index in [1, 2]:
			var node_pos: Vector2 = Vector2(nodes[index].pos)
			var active_link := bool(nodes[0].get("active", false)) and bool(nodes[index].get("active", false))
			host.draw_line(heart_pos, node_pos, Color("c34c66", 0.72) if active_link else Color("65414c", 0.5), 4.0 if active_link else 2.0)
	for node in nodes:
		var at: Vector2 = Vector2(node.pos)
		var radius := 27.0
		var ring := Color("a84a5c") if bool(node.active) else Color("69515a")
		if float(node.get("disabled", 0.0)) > 0.0:
			ring = Color("51444a")
		host.draw_circle(at, radius, Color(ring, 0.14))
		host.draw_arc(at, radius, 0.0, TAU, 28, ring, 3.0)
		host.draw_arc(at, radius * 0.58, 0.0, TAU, 20, Color("e6a0ac") if bool(node.active) else Color("9b8188"), 2.0)
		if float(node.get("progress", 0.0)) > 0.0:
			host.draw_arc(at, radius + 7.0, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, float(node.progress) / NODE_INTERACTION_TIME), 24, Color("ffd4dc"), 3.0)
		for pip in range(int(node.integrity)):
			host.draw_circle(at + Vector2(-8 + pip * 8, 0), 2.0, Color("ffe0e5"))
	for hazard in hazards:
		var at: Vector2 = Vector2(hazard.pos)
		if float(hazard.get("warning", 0.0)) > 0.0:
			host.draw_arc(at, HAZARD_RADIUS, 0.0, TAU, 36, Color("ffb0bd", 0.85), 3.0)
			host.draw_arc(at, HAZARD_RADIUS * clampf(float(hazard.warning) / HAZARD_WARNING, 0.0, 1.0), 0.0, TAU, 30, Color("ffe5e9", 0.85), 2.0)
		elif float(hazard.get("active", 0.0)) > 0.0 and not bool(hazard.get("cleansed", false)):
			host.draw_circle(at, HAZARD_RADIUS, Color(0.78, 0.12, 0.25, 0.16))
			host.draw_arc(at, HAZARD_RADIUS, 0.0, TAU, 36, Color("f34e6b", 0.9), 3.0)
	for attack in boss_attacks:
		var at: Vector2 = Vector2(attack.pos)
		var radius := float(attack.radius)
		if float(attack.get("warning", 0.0)) > 0.0:
			host.draw_arc(at, radius, 0.0, TAU, 32, Color("ffc0ca", 0.9), 3.0)
			host.draw_arc(at, radius * (1.0 - clampf(float(attack.warning) / 1.1, 0.0, 1.0)), 0.0, TAU, 28, Color("fff0f2", 0.85), 2.0)
		elif float(attack.get("active", 0.0)) > 0.0:
			host.draw_circle(at, radius, Color(0.9, 0.1, 0.25, 0.25))
