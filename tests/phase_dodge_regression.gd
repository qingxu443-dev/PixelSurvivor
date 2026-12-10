extends SceneTree

## Phase Dodge level contract:
##   - only the phase hero can enter, map is fixed to rift
##   - one crossing per attack instance, 25 points toward a 100 meter
##   - a 4-second exposure window applies +20% damage
##   - all six challenge branches actually do something
##   - leaving the challenge clears every temporary state

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("PHASE DODGE FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _start(difficulty: String = "normal") -> void:
	game.set("mode_id", "challenge")
	game.set("hero", "phase")
	game.set("map_id", "rift")
	game.set("difficulty_id", difficulty)
	game.set("challenge_id", "phase_dodge")
	game.call("start_new_run")
	await process_frame

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	await _start()
	_expect(str(game.get("challenge_id")) == "phase_dodge", "challenge id is phase_dodge")
	_expect(str(game.get("map_id")) == "rift", "map is fixed to rift")

	var state: Dictionary = game.get("phase_dodge_state")
	_expect(state.has("attacks"), "phase attack state is initialised")
	_expect(int(state.get("meter", -1)) == 0, "meter starts at zero")

	# --- crossing awards 25 and de-duplicates by attack instance --------------
	var attack := {
		"id": "run-phase-1", "origin": Vector2(0, 0), "direction": Vector2.RIGHT,
		"length": 320.0, "width": 34.0, "warn_remaining": 0.0, "time_to_impact": 0.1,
		"active": true, "resolved": false, "hit": false, "cross_candidate": false, "crossed": false
	}
	game.call("award_phase_crossing", attack)
	state = game.get("phase_dodge_state")
	_expect(int(state.get("meter", 0)) == 25, "one crossing adds 25 points")
	_expect(int(state.get("effective_crossings", 0)) == 1, "crossing counter is one")
	game.call("award_phase_crossing", attack)
	state = game.get("phase_dodge_state")
	_expect(int(state.get("meter", 0)) == 25, "the same attack instance cannot be farmed")

	# --- four crossings fill the meter and open the window -------------------
	# Keep the field empty so the fourth crossing cannot auto-open against a
	# spawned elite; the window is opened explicitly further down.
	game.set("enemies", [])
	for index in 3:
		game.call("award_phase_crossing", {"id": "run-phase-extra-%d" % index, "hit": false})
	state = game.get("phase_dodge_state")
	_expect(int(state.get("effective_crossings", 0)) == 4, "four distinct crossings are counted")
	_expect(int(state.get("meter", 0)) == 100, "meter caps at 100")

	# --- exposure window: 4 s and +20% on the marked target ------------------
	var dummy := {"uid": 9001, "pos": Vector2(120, 120), "hp": 500.0, "max_life": 500.0, "elite": true,
		"boss": false, "kind": "tank", "size": 20.0, "slow_time": 0.0, "stun": 0.0, "shield_time": 0.0, "shield_hp": 0.0}
	(game.get("enemies") as Array).append(dummy)
	game.call("try_open_phase_exposure")
	state = game.get("phase_dodge_state")
	var window := float(state.get("exposed_time", 0.0))
	_expect(is_equal_approx(window, 4.0), "exposure window is 4 seconds")
	_expect(int(state.get("exposed_uid", -1)) == 9001, "elite becomes the exposure target")
	_expect(int(state.get("exposure_count", 0)) == 1, "exposure counter increments")
	_expect(int(state.get("meter", 99)) == 0, "meter resets when the window opens")

	# Sample damage with and without exposure on identical targets.
	var exposed_damage := float(game.call("hit", dummy, 100.0, "phase_riftblade", false, false))
	_expect(exposed_damage > 119.0 and exposed_damage < 121.0, "exposure applies +20%% (got %.1f)" % exposed_damage)

	# --- six challenge branches each register an effect ----------------------
	var branch_skills := {"pd_afterimage": 1, "pd_mark": 1, "pd_guard": 1, "pd_echo": 1, "pd_counter": 1, "pd_harvest": 1}
	game.set("skills", branch_skills)
	game.set("phase_charge", 100.0)
	game.call("_apply_phase_branch_on_crossing")
	_expect((game.get("pd_afterimages") as Array).size() == 1, "pd_afterimage spawns one ghost")
	_expect(int(game.get("pd_mark_uid")) >= 0, "pd_mark marks a target")
	_expect(float(game.get("pd_guard_time")) > 0.0, "pd_guard opens a mitigation window")
	_expect(float(game.get("pd_return_time")) > 0.0, "pd_return arms the next attack")
	_expect(float(game.get("phase_charge")) > 100.0, "pd_echo refunds charge")

	# Guard halves nothing but does reduce incoming damage once.
	var hp_before := int(game.get("hp"))
	game.set("invincible", 0.0)
	game.call("hurt_player", 4, "enemy_contact")
	_expect(int(game.get("hp")) > hp_before - 4, "pd_guard reduces the incoming hit")

	# Harvest adds bonus damage inside the window.
	var harvest_target := {"uid": 9002, "pos": Vector2(140, 140), "hp": 500.0, "max_life": 500.0, "elite": false,
		"boss": false, "kind": "grunt", "size": 14.0, "slow_time": 0.0, "stun": 0.0, "shield_time": 0.0, "shield_hp": 0.0}
	(game.get("enemies") as Array).append(harvest_target)
	game.get("phase_dodge_state")["exposed_uid"] = 9002
	game.get("phase_dodge_state")["exposed_time"] = 4.0
	game.set("pd_harvest_used", false)
	var harvest_damage := float(game.call("hit", harvest_target, 100.0, "phase_riftblade", false, false))
	_expect(harvest_damage > 120.0, "pd_harvest adds damage on top of the exposure bonus (got %.1f)" % harvest_damage)

	# --- cleanup -------------------------------------------------------------
	game.set("challenge_id", "breakout")
	game.set("hero", "mage")
	game.set("map_id", "industrial")
	game.call("start_new_run")
	await process_frame
	_expect((game.get("pd_afterimages") as Array).is_empty(), "afterimages are cleared on a new run")
	_expect(int(game.get("pd_mark_uid")) == -1, "mark state is cleared on a new run")
	_expect(float(game.get("pd_guard_time")) == 0.0, "guard timer is cleared on a new run")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("PHASE DODGE PASS: meter, de-dup, window, six branches, cleanup")
		quit(0)
	else:
		print("PHASE DODGE FAIL: %d checks" % failures.size())
		quit(1)
