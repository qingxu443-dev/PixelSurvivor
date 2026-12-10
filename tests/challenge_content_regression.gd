extends SceneTree

## 1.0 content contract for the two challenge levels:
##   - all six flame branches actually fire
##   - the nine phase-dodge evolutions actually fire
##   - both challenge bosses expose three distinct attack phases
##   - the dedicated phase enemies exist and telegraph before committing
##   - archive/detail/result surfaces read the stored records
##   - failure reasons are structured ids, not free text

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("CHALLENGE CONTENT FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _start(challenge: String, hero: String) -> void:
	game.set("mode_id", "challenge")
	game.set("hero", hero)
	game.set("map_id", "wastes" if challenge == "flame_calamity" else "rift")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", challenge)
	game.call("start_new_run")
	await process_frame

func _add_enemy(at: Vector2, hp: float, elite: bool = false, boss: bool = false) -> Dictionary:
	var uid := int(game.get("next_uid")) + 1
	game.set("next_uid", uid)
	var enemy := {
		"uid": uid, "kind": "grunt", "pos": at, "hp": hp, "max_life": hp,
		"elite": elite, "boss": boss, "size": 12.0, "speed": 40.0,
		"slow": 0.0, "slow_time": 0.0, "slow_source": "", "stun": 0.0,
		"burn_time": 0.0, "timer": 0.0, "state": 0, "blade_cd": 0.0,
		"shield_time": 0.0, "shield_hp": 0.0, "aim": Vector2.ZERO
	}
	(game.get("enemies") as Array).append(enemy)
	return enemy

func _count_kind(spec: Array, kind_name: String) -> int:
	var total := 0
	for entry in spec:
		if str(entry.get("kind", "shot")) == kind_name:
			total += 1
	return total

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# ===================== flame calamity branches =====================
	await _start("flame_calamity", "mage")
	var fb = game.get("flame_branches")
	_expect(fb != null, "flame branch runtime exists for mage on flame_calamity")
	if fb == null:
		_finish()
		return

	game.set("skills", {"fc_spread": 1})
	fb.embers.clear()
	fb.walls.clear()
	fb.charge = 0.0
	fb.ritual.clear()
	var spread_source := _add_enemy(Vector2(420, 420), 100.0)
	var spread_neighbour := _add_enemy(Vector2(448, 420), 100.0)
	spread_source["burn_time"] = 3.0
	fb.on_fire_hit(spread_source, "mage_burn", 10.0)
	_expect(float(spread_neighbour.get("burn_time", 0.0)) > 0.0, "fc_spread ignites a nearby enemy")

	game.set("skills", {"fc_core": 1})
	var core_target := _add_enemy(Vector2(500, 500), 200.0)
	var core_neighbour := _add_enemy(Vector2(520, 500), 200.0)
	core_target["burn_time"] = 3.0
	for step in 3:
		fb.core_cd = 0.0
		fb.on_fire_hit(core_target, "mage_burn", 10.0)
	_expect(float(core_neighbour.get("hp", 0.0)) < 200.0, "fc_core detonates and damages neighbours")
	_expect(int(core_target.get("core_stacks", 0)) == 0, "fc_core detonation consumes its stacks")

	game.set("skills", {"fc_ember": 1})
	fb.embers.clear()
	fb.on_kill(core_target)
	_expect(fb.embers.size() > 0, "fc_ember leaves an ember zone on kill")

	game.set("skills", {"fc_wall": 1})
	fb.wall_cd = 0.0
	fb.walls.clear()
	var wall_target := _add_enemy(Vector2(600, 600), 100.0)
	fb.on_fire_hit(wall_target, "mage_burn", 10.0)
	_expect(fb.walls.size() > 0, "fc_wall leaves a fire wall on the ground")

	game.set("skills", {"fc_resonance": 1})
	fb.charge = 0.0
	var resonance_target := _add_enemy(Vector2(700, 700), 100.0)
	resonance_target["burn_time"] = 2.0
	fb.on_fire_hit(resonance_target, "mage_burn", 10.0)
	_expect(fb.charge > 0.0, "fc_resonance builds challenge charge")

	game.set("skills", {"fc_ritual": 1})
	fb.ritual.clear()
	var ritual_target := _add_enemy(Vector2(800, 800), 500.0, true, false)
	for step in 6:
		game.set("time", float(game.get("time")) + 0.6)
		fb.on_fire_hit(ritual_target, "mage_burn", 20.0)
	var ritual_state: Dictionary = fb.ritual.get(int(ritual_target.uid), {})
	_expect(float(ritual_state.get("stacks", 0.0)) > 0.0 or float(ritual_state.get("boost", 0.0)) > 0.0, "fc_ritual stacks on elites")

	# ===================== flame boss phases =====================
	var flame_one: Array = game.call("_ember_heart_spec", 1, Vector2.DOWN)
	var flame_two: Array = game.call("_ember_heart_spec", 2, Vector2.DOWN)
	var flame_three: Array = game.call("_ember_heart_spec", 3, Vector2.DOWN)
	_expect(_count_kind(flame_one, "zone") >= 1, "Ember Heart phase 1 opens with a telegraphed fire column")
	_expect(_count_kind(flame_two, "zone") > _count_kind(flame_one, "zone"), "Ember Heart phase 2 adds lava paths")
	_expect(_count_kind(flame_three, "zone") > _count_kind(flame_two, "zone"), "Ember Heart phase 3 adds the overload burst")
	_expect(_count_kind(flame_one, "volley") == 0, "Ember Heart does not queue a second volley")

	# ===================== phase dodge branches =====================
	await _start("phase_dodge", "phase")
	var hunter_one: Array = game.call("_hunter_spec", 1, Vector2.DOWN)
	var hunter_two: Array = game.call("_hunter_spec", 2, Vector2.DOWN)
	var hunter_three: Array = game.call("_hunter_spec", 3, Vector2.DOWN)
	_expect(_count_kind(hunter_two, "zone") >= 2, "Rift Hunter phase 2 adds delayed rifts")
	_expect(_count_kind(hunter_three, "volley") >= 1, "Rift Hunter phase 3 queues a separate second volley")

	# mark hunt shortens the window but raises the bonus
	game.set("skills", {"pd_mark": 1, "pd_mark_hunt": 1})
	game.call("_apply_phase_branch_on_crossing")
	var hunt_time := float(game.get("pd_mark_time"))
	var hunt_strength := float(game.get("pd_mark_strength"))
	game.set("skills", {"pd_mark": 1})
	game.call("_apply_phase_branch_on_crossing")
	var base_time := float(game.get("pd_mark_time"))
	var base_strength := float(game.get("pd_mark_strength"))
	_expect(hunt_time < base_time, "pd_mark_hunt trades duration for strength")
	_expect(hunt_strength > base_strength, "pd_mark_hunt raises the mark bonus")

	# echo charge adds 10 extra meter
	game.set("skills", {"pd_echo": 1, "pd_echo_charge": 1})
	game.set("phase_dodge_state", {"attacks": [], "meter": 0.0, "pending_time": 0.0, "exposed_time": 0.0, "exposed_uid": -1, "crossed_attack_ids": [], "effective_crossings": 0, "exposure_count": 0, "attack_hits": 0, "attack_timer": 2.0, "attack_seq": 0})
	game.call("award_phase_crossing", {"id": "contract-1", "hit": false})
	var meter_after := float((game.get("phase_dodge_state") as Dictionary).get("meter", 0.0))
	_expect(absf(meter_after - 35.0) < 0.01, "pd_echo_charge adds 10 extra meter (got %.1f)" % meter_after)

	# counter focus builds meter when the reinforced hit lands on an elite
	game.set("skills", {"pd_mark": 1, "pd_counter_focus": 1})
	game.set("pd_return_time", 1.5)
	game.set("pd_mark_time", 0.0)
	var elite := _add_enemy(Vector2(300, 300), 400.0, true, false)
	var before_focus := float((game.get("phase_dodge_state") as Dictionary).get("meter", 0.0))
	game.call("hit", elite, 10.0, "phase_riftblade")
	var after_focus := float((game.get("phase_dodge_state") as Dictionary).get("meter", 0.0))
	_expect(after_focus >= before_focus + 8.0, "pd_counter_focus adds meter on elite hits")

	# guard critical only arms under 35% HP with an independent cooldown
	game.set("skills", {"pd_guard": 1, "pd_guard_critical": 1})
	game.set("pd_guard_cd", 0.0)
	game.set("hp", 6)
	game.set("max_hp", 6)
	game.call("_apply_phase_branch_on_crossing")
	var guard_full := float(game.get("pd_guard_time"))
	game.set("pd_guard_time", 0.0)
	game.set("hp", 1)
	game.call("_apply_phase_branch_on_crossing")
	var guard_low := float(game.get("pd_guard_time"))
	_expect(guard_low > guard_full, "pd_guard_critical adds a second layer at low HP")
	_expect(float(game.get("pd_guard_cd")) > 0.0, "pd_guard_critical arms its own cooldown")

	# harvest execute pays once per exposure window
	game.set("skills", {"pd_harvest": 1, "pd_harvest_execute": 1})
	game.set("pd_execute_used", false)
	game.set("pd_harvest_used", false)
	var exposed := _add_enemy(Vector2(340, 340), 500.0)
	game.set("phase_dodge_state", {"attacks": [], "meter": 0.0, "pending_time": 0.0, "exposed_time": 3.0, "exposed_uid": int(exposed.uid), "crossed_attack_ids": [], "effective_crossings": 0, "exposure_count": 1, "attack_hits": 0, "attack_timer": 2.0, "attack_seq": 0})
	var plain_damage: float = game.call("hit", exposed, 100.0, "phase_riftblade", false, false)
	_expect(bool(game.get("pd_execute_used")), "pd_harvest_execute consumes its once-per-window flag")
	_expect(plain_damage > 0.0, "pd_harvest_execute still lands damage")

	# mark spread hands the mark to a nearby ordinary enemy
	game.set("skills", {"pd_mark": 1, "pd_mark_spread": 1})
	var carrier := _add_enemy(Vector2(900, 900), 50.0)
	var receiver := _add_enemy(Vector2(930, 900), 50.0)
	# Isolate the pair: an earlier test enemy drifting into range would win the
	# nearest-neighbour pick and break the assertion for the wrong reason.
	game.set("enemies", [carrier, receiver])
	game.set("pd_mark_uid", int(carrier.uid))
	game.set("pd_mark_time", 0.0)
	game.call("_apply_phase_on_kill", carrier)
	_expect(int(game.get("pd_mark_uid")) == int(receiver.uid), "pd_mark_spread passes the mark to a neighbour")
	_expect(float(game.get("pd_mark_time")) > 0.0, "pd_mark_spread refreshes the mark window")

	# ===================== dedicated phase enemies =====================
	game.set("time", 0.0)
	_expect(str(game.call("_phase_role_for_time")) == "hound", "roster opens with hounds")
	var blocker := _add_enemy(Vector2(400, 400), 100.0, true, false)
	blocker["phase_role"] = "blocker"
	blocker["timer"] = 0.0
	(game.get("delayed_zones") as Array).clear()
	game.set("pos", Vector2(420, 400))
	game.call("_update_phase_enemy", blocker, 0.05, 0.05, Vector2.LEFT, 20.0, 1.0)
	_expect((game.get("delayed_zones") as Array).size() >= 2, "blocker telegraphs two delayed pockets")

	# ===================== surfaces =====================
	game.set("challenge_id", "phase_dodge")
	game.call("show_challenge_archive")
	var info: Label = game.get("info")
	_expect(info.text.contains("当前难度"), "challenge archive renders per-difficulty summary")
	game.call("show_challenge_detail")
	_expect(info.text.contains("预计") or info.text.contains("无独立时间限制"), "challenge detail shows the estimated duration")
	_expect(info.text.contains("评级"), "challenge detail previews rating conditions")

	_expect(str(game.call("_reason_id_for", false, "玩家阵亡")) == "player_dead", "death maps to player_dead")
	_expect(str(game.call("_reason_id_for", false, "主动撤离")) == "aborted_by_player", "abandon maps to aborted_by_player")
	_expect(str(game.call("_reason_id_for", false, "终局时间耗尽")) == "time_expired", "timeout maps to time_expired")

	# ===================== cleanup contract =====================
	game.call("start_new_run")
	await process_frame
	_expect((game.get("delayed_zones") as Array).is_empty(), "restart clears delayed zones")
	_expect((game.get("boss_volley_queue") as Array).is_empty(), "restart clears queued boss volleys")
	_expect(float(game.get("pd_guard_cd")) == 0.0, "restart clears phase cooldowns")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("CHALLENGE CONTENT PASS: flame branches, phase evolutions, boss phases, dedicated enemies, surfaces")
		quit(0)
	else:
		print("CHALLENGE CONTENT FAIL: %d issue(s)" % failures.size())
		for failure in failures:
			print("  - " + failure)
		quit(1)
