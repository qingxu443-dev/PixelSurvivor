extends SceneTree

## 1.2 WP8 — 新角色规格、伙伴闭环、四刃分配与通用挑战框架回归。
## 结构不变式来自预案 98 / 99 / 100 / 101 / 103；数值一律不冻结。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const Framework = preload("res://core/challenge_framework.gd")
const Unlocks = preload("res://core/hero_unlocks.gd")
const ChallengeDefinition = preload("res://core/challenge_definition.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO SPEC FAILURE: " + label)


func _profile() -> Dictionary:
	return {"unlocks": {"heroes": []}}


func _initialize() -> void:
	_test_id_freeze_and_specs()
	_test_growth_structures()
	_test_companion_loop()
	_test_blades()
	_test_challenge_framework()
	_test_unlock_isolation()
	if failures.is_empty():
		print("HERO SPEC 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO SPEC 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_id_freeze_and_specs() -> void:
	expect(HeroSpec.validate().is_empty(), "hero specs validate: " + str(HeroSpec.validate()))
	var all := HeroSpec.specs()
	expect(all.size() == 2, "exactly two new heroes")
	expect(str(all[HeroSpec.PESCHTA_ID]["display_name"]) == "佩施塔", "Peschta display name")
	expect(str(all[HeroSpec.LAPPLAND_ID]["display_name"]) == "拉普兰德", "Lappland display name")
	expect(HeroSpec.PESCHTA_ID == "peschta" and HeroSpec.LAPPLAND_ID == "lappland", "stable hero ids are frozen")
	expect(HeroSpec.CHALLENGE_WINTER_RETURN == "winter_return" and HeroSpec.CHALLENGE_MOONHUNT == "moonhunt", "stable challenge ids are frozen")
	for banned in HeroSpec.BANNED_NAMES:
		expect(not JSON.stringify(all).contains(str(banned)), "banned draft name is absent: " + str(banned))
	expect(not HeroSpec.PLACEHOLDER, "hero numbers are frozen into the 1.2 baseline")
	expect(HeroSpec.FREEZE_TAG != "", "hero spec carries a freeze tag")


func _test_growth_structures() -> void:
	expect(HeroSpec.branch_ids(HeroSpec.PESCHTA_ID).size() == 6, "Peschta has six branches")
	expect(HeroSpec.branch_ids(HeroSpec.LAPPLAND_ID).size() == 6, "Lappland has six branches")
	var p_nodes := 0
	for b in HeroSpec.branch_ids(HeroSpec.PESCHTA_ID):
		var branch: Dictionary = HeroSpec.specs()[HeroSpec.PESCHTA_ID]["branches"][b]
		p_nodes += (branch["nodes"] as Array).size()
		expect((branch["evolutions"] as Array).size() == 2, "Peschta branch has two evolutions: " + str(b))
	expect(p_nodes == 18, "Peschta declares 18 normal nodes, got %d" % p_nodes)
	var l_branch: Dictionary = HeroSpec.specs()[HeroSpec.LAPPLAND_ID]["branches"]["blades"]
	expect(not l_branch.has("nodes"), "Lappland branches do not fake a fixed node table")
	expect(int(HeroSpec.GROWTH_PROJECT["level_cap"]) == -1, "Lappland growth is uncapped")
	expect(int(HeroSpec.GROWTH_PROJECT["evolution_at_level"]) == 3, "evolution opens at level 3")
	expect(int(HeroSpec.GROWTH_PROJECT["awakening_every_levels"]) == 5, "awakening every 5 levels")

	var state := {"chosen": {}, "levels": {"blades": 3}}
	var p_choices := HeroSpec.evolution_ids(HeroSpec.PESCHTA_ID, "vow_guard")
	expect(p_choices.size() == 2, "two mutually exclusive Peschta evolutions")
	expect(HeroSpec.can_choose_evolution(state, HeroSpec.PESCHTA_ID, "vow_guard", p_choices[0]), "Peschta evolution selectable")
	expect(HeroSpec.choose_evolution(state, HeroSpec.PESCHTA_ID, "vow_guard", p_choices[0]), "first evolution chosen")
	expect(not HeroSpec.can_choose_evolution(state, HeroSpec.PESCHTA_ID, "vow_guard", p_choices[1]), "same-branch second evolution is blocked")
	expect(HeroSpec.can_choose_evolution(state, HeroSpec.PESCHTA_ID, "lure_path", "red_fruit_lure"), "other branches remain available")
	expect(not HeroSpec.can_choose_evolution(state, HeroSpec.PESCHTA_ID, "vow_guard", "not_an_evo"), "unknown evolution rejected")
	var low := {"chosen": {}, "levels": {"blades": 2}}
	expect(not HeroSpec.can_choose_evolution(low, HeroSpec.LAPPLAND_ID, "blades", "moonlit_combo"), "Lappland evolution blocked below level 3")
	expect(HeroSpec.can_choose_evolution(state, HeroSpec.LAPPLAND_ID, "blades", "moonlit_combo"), "Lappland evolution opens at level 3")


func _test_companion_loop() -> void:
	var c := HeroSpec.create_companion()
	expect(HeroSpec.validate_companion(c).is_empty(), "companion validates")
	expect(int(c["entity_count"]) == 1, "exactly one companion entity exists")
	expect(str(c["form"]) == HeroSpec.FORM_GUARD, "companion starts in guard form")
	HeroSpec.add_resource(c, 20)
	var hp_before := float(c["hp"])
	expect(HeroSpec.cycle_form(c), "form can be cycled")
	expect(str(c["form"]) == HeroSpec.FORM_LURE, "guard -> lure")
	expect(float(c["hp"]) == hp_before, "form switch preserves companion hp")
	expect(int(c["resource"]) == 20, "form switch preserves resource")
	expect(HeroSpec.cycle_form(c) and str(c["form"]) == HeroSpec.FORM_HUNT, "lure -> hunt")
	expect(HeroSpec.cycle_form(c) and str(c["form"]) == HeroSpec.FORM_GUARD, "hunt -> guard")
	expect(int(c["completed_cycles"]) == 1, "one full cycle is recorded")
	expect((c["events"] as Array).has("full_cycle_complete"), "full cycle emits an event")

	var absorbed := HeroSpec.absorb_damage(c, 200.0)
	expect(bool(absorbed["capped"]), "damage transfer respects the cap")
	expect(is_equal_approx(float(absorbed["to_companion"]), 15.0), "transfer is capped at 15% of max hp")
	expect(is_equal_approx(float(absorbed["to_player"]), 185.0), "player takes only the remainder, not the full hit twice")
	expect(HeroSpec.validate_companion(c).is_empty(), "companion still valid after absorbing")

	var small := HeroSpec.create_companion({"max_hp": 20.0})
	HeroSpec.absorb_damage(small, 1000.0)
	expect(float(small["hp"]) > 0.0, "a single transfer cannot kill the companion because of the cap")
	var direct := HeroSpec.damage_companion(small, 999.0)
	expect(bool(direct["dormant"]), "a direct lethal hit makes the companion dormant")
	expect(int(small["entity_count"]) == 0, "dormant companion has no entity")
	expect(not HeroSpec.cycle_form(small), "dormant companion cannot switch form")
	expect((small["events"] as Array).has("companion_dormant"), "dormancy emits an event")
	expect(not HeroSpec.recall(small), "recall fails without enough resource")
	HeroSpec.add_resource(small, 60)
	expect(HeroSpec.recall(small), "recall succeeds with sufficient resource")
	expect(int(small["entity_count"]) == 1 and not bool(small["dormant"]), "recall restores exactly one entity")
	expect(str(small["form"]) == HeroSpec.FORM_GUARD, "recall defaults to guard form")
	expect(is_equal_approx(float(small["hp"]), 13.0), "recall hp starts at 65% of max, not the 85% ceiling")
	expect(int(small["resource"]) == 15, "recall cost is deducted once")
	expect(not HeroSpec.recall(small), "recall is guarded against duplicate input")
	expect(HeroSpec.validate_companion(small).is_empty(), "recalled companion validates")


func _test_blades() -> void:
	var blades := HeroSpec.create_blades()
	expect(HeroSpec.validate_blades(blades).is_empty(), "four blades validate")
	expect(blades.size() == HeroSpec.BLADE_COUNT, "exactly four floating blades")
	var auto := HeroSpec.assign_targets(blades, ["e1", "e2", "e3", "e4"], "")
	expect(not bool(auto["manual"]), "without focus the blades auto-acquire")
	expect((auto["blades"] as Array).size() == 4, "all four blades get an assignment")
	expect(str(auto["blades"][0]["source"]) == "auto_acquire", "auto assignment is labelled")
	var focused := HeroSpec.assign_targets(blades, ["e1", "e2"], "boss")
	expect(bool(focused["manual"]), "manual focus is recorded")
	for entry in focused["blades"]:
		expect(str(entry["target_id"]) == "boss", "every blade honours the focus target")
	var bad: Array = blades.duplicate()
	bad.append({"blade_id": 4, "target_id": "", "hit_streak": 0})
	expect(not HeroSpec.validate_blades(bad).is_empty(), "a fifth blade is rejected")


func _test_challenge_framework() -> void:
	var trials := Framework.definitions()
	expect(trials.size() == 3, "built-in trial plus two new unlock trials")
	expect(ChallengeDefinition.validate(trials).is_empty(), "trial definitions validate: " + str(ChallengeDefinition.validate(trials)))
	var s := Framework.create("run-winter", HeroSpec.CHALLENGE_WINTER_RETURN, trials)
	expect(Framework.validate(s).is_empty(), "challenge state validates")
	expect(str(s["phase"]) == Framework.PHASE_BRIEFING, "challenge starts in briefing")
	expect(int(s["controller_count"]) == 1, "exactly one run controller")
	expect(Framework.begin(s), "challenge begins")
	expect(not Framework.begin(s), "challenge cannot begin twice")
	expect(Framework.stage_at(0.0) == 0 and Framework.stage_at(140.0) == 2, "stage boundaries are deterministic")
	var events := Framework.update(s, 140.0)
	expect(events.has("stage_changed"), "stage change emits an event")
	expect(int(s["stage_index"]) == 2, "state follows the timeline")
	expect(Framework.update(s, 200.0).has("time_expired"), "total timer expiry emits an event")
	var unknown := Framework.create("run-unknown", "does_not_exist", trials)
	expect(not Framework.validate(unknown).is_empty(), "unknown challenge id is rejected")

	var profile := _profile()
	var win := Framework.create("run-win", HeroSpec.CHALLENGE_WINTER_RETURN, trials)
	Framework.begin(win)
	var resolution := Framework.resolve(win, profile, true)
	expect(bool(resolution["success"]) and bool(resolution["unlocked"]), "first clear unlocks the hero")
	expect(bool(resolution["reward_claimed"]), "first clear claims the unlock reward once")
	expect((win["ledger"] as Dictionary).size() == 1, "ledger holds exactly one reward")
	expect(bool((profile["unlocks"] as Dictionary)["heroes"].has(HeroSpec.PESCHTA_ID)), "unlock persisted to profile")
	expect(str(win["phase"]) == Framework.PHASE_RESOLVED, "challenge is resolved")
	var again := Framework.resolve(win, profile, true)
	expect(bool(again["repeat"]) and not bool(again["reward_claimed"]), "repeat resolution does not re-claim")
	expect((win["ledger"] as Dictionary).size() == 1, "repeat resolution does not grow the ledger")

	var loss := Framework.create("run-loss", HeroSpec.CHALLENGE_MOONHUNT, trials)
	Framework.begin(loss)
	var failed := Framework.resolve(loss, profile, false, "timeout")
	expect(not bool(failed["success"]) and not bool(failed["unlocked"]), "failure grants no unlock")
	expect(not bool((profile["unlocks"] as Dictionary)["heroes"].has(HeroSpec.LAPPLAND_ID)), "failed hero stays locked")
	expect((loss["ledger"] as Dictionary).is_empty(), "failed run grants no reward")


func _test_unlock_isolation() -> void:
	var trials := Framework.definitions()
	var profile := _profile()
	expect(not Framework.can_use(profile, HeroSpec.PESCHTA_ID, "survival", ""), "locked hero cannot enter normal mode")
	expect(Framework.can_use(profile, HeroSpec.PESCHTA_ID, "challenge", HeroSpec.CHALLENGE_WINTER_RETURN), "locked hero can enter its own trial")
	expect(not Framework.can_use(profile, HeroSpec.PESCHTA_ID, "challenge", HeroSpec.CHALLENGE_MOONHUNT), "locked hero cannot enter another hero's trial")
	expect(not Framework.can_use(profile, HeroSpec.LAPPLAND_ID, "challenge", HeroSpec.CHALLENGE_WINTER_RETURN), "trial hero restriction is symmetric")
	var win := Framework.create("run-isolation", HeroSpec.CHALLENGE_MOONHUNT, trials)
	Framework.begin(win)
	Framework.resolve(win, profile, true)
	expect(Framework.can_use(profile, HeroSpec.LAPPLAND_ID, "survival", ""), "unlocked hero works in normal mode")
	expect(not bool((profile["unlocks"] as Dictionary)["heroes"].has(HeroSpec.PESCHTA_ID)), "one trial does not unlock the other hero")
	expect(Unlocks.is_unlocked(profile, HeroSpec.LAPPLAND_ID), "existing HeroUnlocks API sees the new unlock")
	expect(Unlocks.has_successful_trial_record({"challenge_best": {}}) == false, "legacy record helper still behaves")

	var s := Framework.create("run-clean", HeroSpec.CHALLENGE_WINTER_RETURN, trials)
	s["nodes"] = [{"id": "n1"}]
	s["enemies"] = [{"id": "e1"}]
	s["marks"] = ["m1"]
	s["temporary_buffs"] = ["b1"]
	Framework.dispose(s)
	expect(bool(s["disposed"]), "challenge is marked disposed")
	expect((s["nodes"] as Array).is_empty() and (s["enemies"] as Array).is_empty(), "nodes and enemies are cleared on exit")
	expect((s["marks"] as Array).is_empty() and (s["temporary_buffs"] as Array).is_empty(), "marks and temporary buffs are cleared on exit")
	expect(not Framework.begin(s), "disposed challenge cannot be restarted")

