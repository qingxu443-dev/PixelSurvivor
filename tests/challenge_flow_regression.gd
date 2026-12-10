extends SceneTree

## CH-003 / CH-011 / CH-012 plus the data-driven rating, reward idempotency and
## the three numeric rules that were missing from the first implementation pass:
## Ember Heart non-fire ratios, the eight-unit ash swarm cap and the two-source
## burn stacking cap.

const ModeRegistry = preload("res://core/mode_registry.gd")
const RunConfig = preload("res://core/run_config.gd")
const RecordStore = preload("res://systems/record_store.gd")
const ChallengeSkills = preload("res://data/challenge_skills.gd")

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("CHALLENGE FLOW FAILURE: " + label)

func _new_run(hero: String, challenge: String, map_id: String = "industrial", difficulty: String = "normal") -> void:
	game.set("mode_id", "challenge")
	game.set("hero", hero)
	game.set("map_id", map_id)
	game.set("difficulty_id", difficulty)
	game.set("challenge_id", challenge)
	game.call("start_new_run")
	await process_frame

func _boss() -> Dictionary:
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)):
			return enemy
	return {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# Config completeness: every challenge declares identity, pool, all three
	# rating tiers and the three reward ids.
	var problems: Array = ModeRegistry.config_problems()
	_expect(problems.is_empty(), "every challenge config is complete: %s" % str(problems))
	_expect(ModeRegistry.pool_for("phase_dodge") == "phase_dodge", "phase dodge pool is declared in config")
	_expect(ModeRegistry.pool_for("breakout") == "", "breakout uses the global character table")
	_expect(str(ModeRegistry.reward_ids("flame_calamity").get("badge", "")) == "badge_flame_calamity", "reward ids come from config")

	# Declarative rating evaluation for all five challenges, every tier boundary.
	_expect(ModeRegistry.best_tier("phase_dodge", {}) == "clear", "phase ratings: no crossings is clear only")
	_expect(ModeRegistry.best_tier("phase_dodge", {"effective_crossings": 6}) == "bronze", "phase ratings: 6 crossings is bronze")
	_expect(ModeRegistry.best_tier("phase_dodge", {"effective_crossings": 10, "exposure_count": 2}) == "silver", "phase ratings: 10+2 is silver")
	_expect(ModeRegistry.best_tier("phase_dodge", {"effective_crossings": 14, "exposure_count": 3, "attack_hits": 2}) == "gold", "phase ratings: 14+3+2 hits is gold")
	_expect(ModeRegistry.best_tier("phase_dodge", {"effective_crossings": 14, "exposure_count": 3, "attack_hits": 3}) == "silver", "phase ratings: 3 hits blocks gold")

	_expect(ModeRegistry.best_tier("breakout", {}) == "bronze", "breakout ratings: clearing alone is bronze")
	_expect(ModeRegistry.best_tier("breakout", {"breakout_kill_time": 470.0, "time": 560.0}) == "silver", "breakout ratings: 8:00 clear and 9:30 finish is silver")
	_expect(ModeRegistry.best_tier("breakout", {"breakout_kill_time": 410.0, "time": 500.0, "boss_attack_player_hits": 2}) == "gold", "breakout ratings: 7:00 clear and 8:30 finish is gold")

	_expect(ModeRegistry.best_tier("trial", {"boss_kill_time": 175.0}) == "silver", "trial ratings: 3:00 boss kill is silver")
	_expect(ModeRegistry.best_tier("trial", {"boss_kill_time": 115.0, "boss_attack_player_hits": 1}) == "gold", "trial ratings: 2:00 boss kill is gold")

	_expect(ModeRegistry.best_tier("machine", {"boss_kill_time": 110.0}) == "silver", "machine ratings: 2:00 core kill is silver")
	_expect(ModeRegistry.best_tier("machine", {"boss_kill_time": 85.0, "hp_damage": 2}) == "gold", "machine ratings: 1:30 core kill is gold")

	_expect(ModeRegistry.best_tier("flame_calamity", {"fast_seeds": 1, "extinguish_success": 2}) == "bronze", "flame ratings: one fast seed is bronze")
	_expect(ModeRegistry.best_tier("flame_calamity", {"mid_seeds": 2, "extinguish_success": 1}) == "silver", "flame ratings: two mid seeds is silver")
	_expect(ModeRegistry.best_tier("flame_calamity", {"gold_seeds": 3, "extinguish_success": 0, "env_hp": 3}) == "gold", "flame ratings: three fast seeds is gold")
	_expect(ModeRegistry.best_tier("flame_calamity", {"gold_seeds": 3, "extinguish_success": 1, "env_hp": 0}) == "clear", "flame ratings: an extinguish with no recorded seed timing stays clear")

	# The rule page copy is generated from the same table, so it must mention the
	# configured thresholds instead of drifting.
	var phase_copy: String = game.call("_rating_conditions_text", "phase_dodge")
	_expect(phase_copy.contains("有效穿越≥6") and phase_copy.contains("有效穿越≥14"), "rule copy reflects configured phase thresholds")
	var flame_copy: String = game.call("_rating_conditions_text", "flame_calamity")
	_expect(flame_copy.contains("90 秒内火种") and flame_copy.contains("环境伤害≤3"), "rule copy reflects configured flame thresholds")

	# CH-003: quick retry keeps challenge and difficulty, makes a new run id and
	# seed, clears run-local state and ignores a second tap inside the guard.
	await _new_run("mage", "flame_calamity", "wastes", "hard")
	var first_config: Dictionary = game.get("run_config")
	var first_id := str(first_config.get("run_id", ""))
	var first_seed := int(first_config.get("seed", 0))
	game.set("skills", {"fc_spread": 3})
	game.set("kills", 42)
	game.set("time", 123.0)
	game.call("choose", {"id": "retry_run"})
	await process_frame
	var retry_config: Dictionary = game.get("run_config")
	var retry_id := str(retry_config.get("run_id", ""))
	_expect(retry_id != first_id, "quick retry creates a new run id")
	_expect(int(retry_config.get("seed", 0)) != first_seed, "quick retry creates a new seed")
	_expect(str(retry_config.get("challenge_id", "")) == "flame_calamity", "quick retry keeps the challenge")
	_expect(str(retry_config.get("difficulty_id", "")) == "hard", "quick retry keeps the difficulty")
	_expect(int(game.get("kills")) == 0 and float(game.get("time")) < 0.5, "quick retry resets kills and time")
	_expect(not (game.get("skills") as Dictionary).has("fc_spread"), "quick retry clears challenge skills")
	_expect(game.get("flame_runner") != null and bool(game.get("flame_runner").started), "quick retry rebuilds the flame level state")
	_expect(int((game.get("flame_runner").seeds as Array).size()) == 3, "quick retry respawns all three seeds")
	var guard_id := str(game.get("run_config").get("run_id", ""))
	game.call("choose", {"id": "retry_run"})
	await process_frame
	_expect(str(game.get("run_config").get("run_id", "")) == guard_id, "second tap inside the retry guard starts no new run")

	# CH-011: the same seed produces the same opening sequence, a new run does not.
	var cfg_a: Dictionary = RunConfig.create("challenge", "industrial", "normal", "breakout", "mage", 4242)
	var cfg_b: Dictionary = RunConfig.create("challenge", "industrial", "normal", "breakout", "mage", 4242)
	_expect(int(cfg_a.get("seed", 0)) == int(cfg_b.get("seed", 0)), "identical seed values stay identical")
	_expect(str(cfg_a.get("run_id", "")) != str(cfg_b.get("run_id", "")), "identical seeds still get distinct run ids")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = int(cfg_a.get("seed", 0))
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = int(cfg_b.get("seed", 0))
	var same_sequence := true
	for _i in 12:
		if rng_a.randi() != rng_b.randi():
			same_sequence = false
			break
	_expect(same_sequence, "a shared seed reproduces the same random sequence")

	# CH-012: no challenge leaves state behind across challenge -> survival ->
	# infinite -> challenge. All five are exercised, not one representative case.
	var rotations := [
		["mage", "flame_calamity", "wastes"],
		["phase", "phase_dodge", "rift"],
		["engineer", "machine", "industrial"],
		["warden", "trial", "industrial"],
		["sniper", "breakout", "industrial"]
	]
	for rotation in rotations:
		var rot_hero := str(rotation[0])
		var rot_challenge := str(rotation[1])
		var rot_map := str(rotation[2])
		await _new_run(rot_hero, rot_challenge, rot_map)
		game.set("skills", {rot_challenge: 1})
		game.set("mode_id", "survival")
		game.call("start_new_run")
		await process_frame
		_expect(not (game.get("skills") as Dictionary).has(rot_challenge), "%s skills do not leak into survival" % rot_challenge)
		_expect(game.get("flame_runner") == null, "%s releases its flame runner before survival" % rot_challenge)
		game.set("mode_id", "infinite")
		game.call("start_new_run")
		await process_frame
		_expect(game.get("flame_runner") == null, "%s releases its flame runner before infinite" % rot_challenge)
		_expect(int(game.get("challenge_wave")) == 0, "%s wave counter resets outside the challenge" % rot_challenge)
		await _new_run(rot_hero, rot_challenge, rot_map)
		_expect(int(game.get("challenge_wave")) == 0 and float(game.get("time")) < 0.5, "%s restarts from a clean run state" % rot_challenge)
		_expect(float(game.get("phase_dodge_state").get("meter", 0.0)) == 0.0, "%s starts with an empty phase meter" % rot_challenge)

	# Design 3.1: the Ember Heart takes 60% from non-fire while seeded and 80%
	# once every seed is destroyed, on top of the per-seed guard reduction.
	await _new_run("mage", "flame_calamity", "wastes")
	game.set("time", 420.0)
	game.call("update_mode_rules", 0.1)
	var boss := _boss()
	_expect(not boss.is_empty(), "ember heart exists for the non-fire ratio check")
	var hp_before := float(boss.get("hp", 0.0))
	game.call("hit", boss, 100.0, "engineer_tesla", false, false)
	var locked_dealt := hp_before - float(boss.get("hp", 0.0))
	_expect(is_equal_approx(locked_dealt, 100.0 * 0.6 * 0.55), "non-fire hits the seeded Ember Heart at 60%% before guard reduction (dealt %.2f)" % locked_dealt)
	var runner = game.get("flame_runner")
	for seed in runner.seeds:
		var seed_enemy: Dictionary = runner.call("_enemy_by_uid", int(seed.uid))
		runner.call("on_seed_killed", seed_enemy)
	_expect(bool(runner.call("all_seeds_destroyed")), "all three seeds are marked destroyed")
	boss["hp"] = 500.0
	var open_before := float(boss.get("hp", 0.0))
	game.call("hit", boss, 100.0, "engineer_tesla", false, false)
	var open_dealt := open_before - float(boss.get("hp", 0.0))
	_expect(is_equal_approx(open_dealt, 100.0 * 0.8), "non-fire hits the unseeded Ember Heart at 80%% (dealt %.2f)" % open_dealt)

	# Design 3.4: the ash swarm never exceeds eight live units.
	game.set("time", 0.0)
	for _i in 40:
		game.call("_spawn_flame_special")
	_expect(int(runner.call("swarm_alive")) <= int(ChallengeSkills.FLAME_TUNING.swarm_cap), "ash swarm holds at the eight-unit cap (got %d)" % int(runner.call("swarm_alive")))

	# Design 3.2: overlapping fire sources stack at most twice.
	runner.nodes.clear()
	runner.nodes.append({"pos": Vector2(400, 400), "radius": 120.0, "status": 2, "timer": 9.0, "links": [], "index": 0})
	runner.nodes.append({"pos": Vector2(400, 400), "radius": 120.0, "status": 2, "timer": 9.0, "links": [], "index": 1})
	runner.nodes.append({"pos": Vector2(400, 400), "radius": 120.0, "status": 2, "timer": 9.0, "links": [], "index": 2})
	_expect(int(runner.call("_burning_sources", Vector2(400, 400))) == 2, "three overlapping fires count as two sources")
	_expect(int(runner.call("_burning_sources", Vector2(900, 900))) == 0, "a point outside every node counts zero sources")

	# Reward ledger idempotency: replaying the same run never duplicates rewards.
	var rewards: Array = [
		{"reward_id":"phase_dodge:normal:clear", "unlock_id":"challenge_archive_phase_dodge", "challenge_id":"phase_dodge", "difficulty_id":"normal", "tier":"clear", "run_id":"flow-run"},
		{"reward_id":"phase_dodge:normal:bronze", "unlock_id":"badge_phase_dodge_bronze", "challenge_id":"phase_dodge", "difficulty_id":"normal", "tier":"bronze", "run_id":"flow-run"},
		{"reward_id":"phase_dodge:normal:silver", "unlock_id":"badge_phase_dodge_silver", "challenge_id":"phase_dodge", "difficulty_id":"normal", "tier":"silver", "run_id":"flow-run"},
		{"reward_id":"phase_dodge:normal:gold", "unlock_id":"badge_phase_dodge_gold", "challenge_id":"phase_dodge", "difficulty_id":"normal", "tier":"gold", "run_id":"flow-run"},
		{"reward_id":"phase_dodge:normal:gold_title", "unlock_id":"title_phase_dodge", "challenge_id":"phase_dodge", "difficulty_id":"normal", "tier":"gold_title", "run_id":"flow-run"}
	]
	var flow_result := {
		"run_id":"flow-run", "challenge_id":"phase_dodge", "difficulty_id":"normal", "rules_version":2,
		"success":true, "time":300.0, "rating_tier":"gold", "reward_events":rewards
	}
	var ledger := RecordStore.defaults()
	ledger = RecordStore.apply_challenge_result(ledger, flow_result)
	var first_rewards := int((ledger.get("challenge_rewards", {}) as Dictionary).size())
	var first_unlocks := int((ledger.get("challenge_unlocks", {}) as Dictionary).size())
	ledger = RecordStore.apply_challenge_result(ledger, flow_result)
	_expect(int((ledger.get("challenge_rewards", {}) as Dictionary).size()) == first_rewards, "replaying a run does not duplicate reward rows")
	_expect(int((ledger.get("challenge_unlocks", {}) as Dictionary).size()) == first_unlocks, "replaying a run does not duplicate unlocks")
	_expect(int((ledger.get("challenge_recent", {}).get("phase_dodge:normal:v2", []) as Array).size()) == 1, "replaying a run does not duplicate recent history")

	if failures.is_empty():
		print("CHALLENGE FLOW PASS: config, ratings, rule copy, quick retry, seed replay, cross-mode cleanup, non-fire boss ratios, swarm cap, burn source cap, reward idempotency")
		quit(0)
	else:
		push_error("CHALLENGE FLOW FAILED: %d checks" % failures.size())
		quit(1)
