extends SceneTree

## 1.2 WP1 — 核心数据契约回归。
## 覆盖 RunContext / RewardSnapshot / ChallengeDefinition / ExtractionRules，
## 并验证既有 RunConfig 与 HeroUnlocks 行为未被改写。

const RunConfig = preload("res://core/run_config.gd")
const RunContext = preload("res://core/run_context.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")
const ChallengeDefinition = preload("res://core/challenge_definition.gd")
const ExtractionRules = preload("res://core/extraction_rules.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const SaveManager = preload("res://systems/save_manager.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("CONTRACT FAILURE: " + label)


func _initialize() -> void:
	_test_run_context()
	_test_reward_snapshot()
	_test_challenge_definition()
	_test_extraction_rules()
	_test_existing_contracts()
	if failures.is_empty():
		print("CONTEXT CONTRACT REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("CONTEXT CONTRACT REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_run_context() -> void:
	var cfg := RunConfig.create("challenge", "industrial", "normal", "breakout", "mage", 4242)
	var ctx := RunContext.create(cfg)
	expect(str(ctx["run_id"]) == str(cfg["run_id"]), "RunContext inherits run_id")
	expect(str(ctx["hero_id"]) == "mage", "RunContext inherits hero_id")
	expect(int(ctx["seed"]) == 4242, "RunContext inherits seed")
	expect(str(ctx["phase"]) == RunContext.PHASE_EXPLORE, "RunContext starts in explore")
	expect(RunContext.validate(ctx).is_empty(), "fresh RunContext validates")

	var d := RunContext.defaults()
	expect(d["schema_version"] == RunContext.SCHEMA_VERSION, "defaults carry schema version")
	expect(d["objectives"] is Array and d["resolved"] == false, "defaults have typed empty state")
	expect(RunContext.create(cfg)["run_id"] != "" and not cfg.has("phase"), "create does not mutate RunConfig")

	expect(RunContext.phase_index(RunContext.PHASE_BEACON) == 3, "phase order is beacon at index 3")
	expect(RunContext.can_transition(RunContext.PHASE_EXPLORE, RunContext.PHASE_OBJECTIVE), "forward transition allowed")
	expect(RunContext.can_transition(RunContext.PHASE_BEACON, RunContext.PHASE_HOLD), "beacon to hold allowed")
	expect(not RunContext.can_transition(RunContext.PHASE_EXPLORE, RunContext.PHASE_HOLD), "phase skipping denied")
	expect(not RunContext.can_transition(RunContext.PHASE_RESOLVED, RunContext.PHASE_EXPLORE), "resolved state cannot revive")
	expect(RunContext.can_transition(RunContext.PHASE_BEACON, RunContext.PHASE_EXPLORE), "beacon interrupt falls back to explore")
	expect(RunContext.can_transition(RunContext.PHASE_COUNTDOWN, RunContext.PHASE_RESOLVED), "countdown resolves")
	expect(not RunContext.can_transition("nonsense", RunContext.PHASE_EXPLORE), "unknown phase denied")

	var walk := RunContext.create(cfg)
	expect(RunContext.transition(walk, RunContext.PHASE_OBJECTIVE), "transition to objective succeeds")
	expect(RunContext.transition(walk, RunContext.PHASE_BEACON), "transition to beacon succeeds")
	walk["phase_elapsed"] = 12.0
	expect(RunContext.transition(walk, RunContext.PHASE_EXPLORE), "interrupt returns to explore")
	expect(float(walk["phase_elapsed"]) == 0.0, "transition resets phase elapsed")
	expect(not RunContext.transition(walk, RunContext.PHASE_LOBBY), "cannot fall back to lobby")
	expect(RunContext.transition(walk, RunContext.PHASE_RESOLVED), "abnormal path can resolve directly")
	expect(bool(walk["resolved"]), "resolved flag set on resolution")

	var broken := {"run_id": 99, "phase": "unknown", "interrupt_count": -4, "resolved": "yes", "objectives": "bad"}
	var fixed := RunContext.sanitize(broken)
	expect(str(fixed["run_id"]) == "", "wrong-typed run_id falls back")
	expect(str(fixed["phase"]) == RunContext.PHASE_LOBBY, "unknown phase falls back")
	expect(int(fixed["interrupt_count"]) == 0, "negative count falls back")
	expect(fixed["resolved"] == false, "wrong-typed resolved falls back")
	expect(fixed["objectives"] is Array, "wrong-typed objectives falls back")
	expect(RunContext.sanitize("not a dictionary")["run_id"] == "", "non-dictionary input is safe")
	expect(RunContext.validate(RunContext.sanitize(broken)).size() == 1, "sanitized empty context reports only missing run_id")

	var claimed := RunContext.create(cfg)
	expect(RunContext.claim_reward(claimed, "3:abc|4:rewa"), "first reward claim succeeds")
	expect(not RunContext.claim_reward(claimed, "3:abc|4:rewa"), "duplicate reward claim is denied")
	expect(not RunContext.claim_reward(claimed, ""), "empty reward key is denied")

	var with_objective := RunContext.create(cfg)
	with_objective["objectives"] = [{"id": "main", "state": "active"}]
	with_objective["active_objective_id"] = "main"
	expect(RunContext.validate(with_objective).is_empty(), "declared objective validates")
	with_objective["active_extraction_id"] = "ghost"
	expect(not RunContext.validate(with_objective).is_empty(), "undeclared extraction point rejected")


func _test_reward_snapshot() -> void:
	var key_a := RewardSnapshot.dedupe_key("run-1", "reward-a")
	var key_b := RewardSnapshot.dedupe_key("run-1", "reward-b")
	var key_c := RewardSnapshot.dedupe_key("run-2", "reward-a")
	expect(key_a != key_b and key_a != key_c and key_b != key_c, "composite keys are unique")
	expect(RewardSnapshot.dedupe_key("a|x", "y") != RewardSnapshot.dedupe_key("a", "x|y"), "separator inside ids cannot collide")
	expect(RewardSnapshot.dedupe_key("run-1", "reward-a") == key_a, "composite key is deterministic")

	var snap := RewardSnapshot.create("run-1", "reward-a", {"kind": "unlock"})
	expect(RewardSnapshot.validate(snap).is_empty(), "fresh snapshot validates")
	expect(str(snap["dedupe_key"]) == key_a, "snapshot stores recomputed key")
	var ledger: Dictionary = {}
	expect(RewardSnapshot.claim(ledger, snap), "first claim writes ledger")
	expect(not RewardSnapshot.claim(ledger, snap), "duplicate claim is idempotent")
	expect(ledger.size() == 1, "ledger has exactly one entry")
	expect(RewardSnapshot.is_claimed(ledger, "run-1", "reward-a"), "is_claimed finds the composite key")
	expect(not RewardSnapshot.is_claimed(ledger, "run-1", "reward-b"), "is_claimed rejects another reward")
	expect(not RewardSnapshot.is_claimed(ledger, "run-2", "reward-a"), "is_claimed rejects another run")

	var forged: Dictionary = snap.duplicate(true)
	forged["dedupe_key"] = "forged"
	expect(not RewardSnapshot.claim(ledger, forged), "forged dedupe key is rejected")
	expect(ledger.size() == 1, "forged snapshot does not pollute ledger")

	var rewards: Dictionary = {"legacy_reward": {"claimed": true}}
	expect(RewardSnapshot.merge_into_rewards(rewards, snap), "snapshot merges into legacy rewards ledger")
	expect(not RewardSnapshot.merge_into_rewards(rewards, snap), "merge is idempotent")
	expect(rewards.has("legacy_reward"), "legacy single-key entries survive migration")
	expect(rewards.size() == 2, "composite and legacy entries coexist")

	expect(RewardSnapshot.sanitize("bad").is_empty(), "non-dictionary snapshot is rejected")
	expect(RewardSnapshot.validate(RewardSnapshot.sanitize({"run_id": "r", "reward_id": "w"})).is_empty(), "sanitized snapshot validates")
	expect(RewardSnapshot.sanitize({"run_id": "r"}).is_empty(), "missing reward id is rejected")


func _test_challenge_definition() -> void:
	var trials := ChallengeDefinition.trials()
	expect(ChallengeDefinition.validate(trials).is_empty(), "builtin trial table validates")
	expect(trials.has("crimson_circulation"), "builtin table contains the real Semmelweis trial")
	var sem := ChallengeDefinition.definition_for(trials, "crimson_circulation")
	expect(str(sem["hero_id"]) == "semmelweis", "builtin trial binds Semmelweis")
	expect(ChallengeDefinition.definition_for(trials, "unknown").is_empty(), "unknown trial returns empty")

	var profile := SaveManager.defaults()
	expect(not ChallengeDefinition.can_use_trial(trials, profile, "semmelweis", "survival", ""), "locked hero denied in survival")
	expect(ChallengeDefinition.can_use_trial(trials, profile, "semmelweis", "challenge", "crimson_circulation"), "locked hero allowed in own trial")
	expect(not ChallengeDefinition.can_use_trial(trials, profile, "semmelweis", "challenge", "flame_calamity"), "locked hero denied in other trial")
	expect(not ChallengeDefinition.can_use_trial(trials, profile, "semmelweis", "survival", "crimson_circulation"), "trial permission is mode-bound")
	expect(not ChallengeDefinition.grant(trials, profile, "semmelweis", "challenge", "crimson_circulation", false), "failed trial cannot unlock")
	expect(ChallengeDefinition.grant(trials, profile, "semmelweis", "challenge", "crimson_circulation", true), "successful trial unlocks")
	expect(HeroUnlocks.is_unlocked(profile, "semmelweis"), "grant writes the existing profile schema")
	expect(ChallengeDefinition.grant(trials, profile, "semmelweis", "challenge", "crimson_circulation", true), "repeat grant is idempotent")
	expect((profile.unlocks.heroes as Array).count("semmelweis") == 1, "repeat grant does not duplicate unlock")
	expect(ChallengeDefinition.can_use_trial(trials, profile, "semmelweis", "challenge", "crimson_circulation"), "unlocked hero follows normal rules")

	var extended := ChallengeDefinition.with_trial(trials, "winter_road", {
		"hero_id": "perchta", "mode_id": "challenge",
		"unlock_id": "perchta", "reward_id": "hero_unlock:perchta",
	})
	expect(ChallengeDefinition.validate(extended).is_empty(), "table-driven addition validates")
	expect(not trials.has("winter_road"), "with_trial does not mutate the source table")
	expect(ChallengeDefinition.definition_for(extended, "winter_road")["hero_id"] == "perchta", "added trial is queryable")

	var bad := ChallengeDefinition.with_trial(trials, "broken", {
		"hero_id": "x", "mode_id": "challenge", "unlock_id": "y", "reward_id": "hero_unlock:semmelweis",
	})
	expect(not ChallengeDefinition.validate(bad).is_empty(), "invalid trial definition is rejected")

	var records := {"challenge_best": {"crimson_circulation:normal:v2": {"success": true}}}
	expect(ChallengeDefinition.has_durable_clear(trials, records, "crimson_circulation"), "durable clear is recoverable")
	expect(not ChallengeDefinition.has_durable_clear(trials, records, "flame_calamity"), "other challenge cannot recover a trial")


func _test_extraction_rules() -> void:
	expect(not ExtractionRules.PLACEHOLDER, "rules are frozen into the 1.2 baseline")
	expect(ExtractionRules.FREEZE_TAG != "", "rules carry a freeze tag")
	expect(ExtractionRules.BALANCE_VERIFIED == false, "rules are frozen as content baseline, not proven balance")
	var rules := ExtractionRules.defaults()
	expect(ExtractionRules.validate(rules).is_empty(), "default rules validate")
	expect(ExtractionRules.total_window(rules) > 0.0, "three-phase total window is computable")
	var overridden := ExtractionRules.with_overrides({"beacon_seconds": 12.0, "unknown_key": 1})
	expect(float(overridden["beacon_seconds"]) == 12.0, "known override applies")
	expect(not overridden.has("unknown_key"), "unknown override is ignored")
	expect(float(overridden["hold_seconds"]) == float(rules["hold_seconds"]), "other placeholders stay intact")
	expect(ExtractionRules.validate(ExtractionRules.with_overrides({"beacon_seconds": -1.0})).is_empty(), "negative duration is clamped by sanitize")
	var broken := ExtractionRules.sanitize({"beacon_seconds": "oops", "allow_early_extraction": "yes", "schema_version": 99})
	expect(float(broken["beacon_seconds"]) == float(rules["beacon_seconds"]), "bad duration falls back")
	expect(broken["allow_early_extraction"] == false, "bad bool falls back")
	expect(int(broken["schema_version"]) == ExtractionRules.SCHEMA_VERSION, "schema version is enforced")
	var contradictory := rules.duplicate(true)
	contradictory["allow_early_extraction"] = true
	expect(not ExtractionRules.validate(contradictory).is_empty(), "contradictory early-extraction flags are rejected")


func _test_existing_contracts() -> void:
	var a := RunConfig.create("survival", "industrial", "normal", "", "mage", 7)
	var b := RunConfig.create("survival", "industrial", "normal", "", "mage", 7)
	expect(int(a["seed"]) == int(b["seed"]), "existing RunConfig seed is unchanged")
	expect(str(a["run_id"]) != str(b["run_id"]), "existing RunConfig still guarantees unique run ids")
	expect(a.has("rules_version") and int(a["rules_version"]) == 2, "existing rules_version is unchanged")
	expect(a.keys().size() == 9, "WP1 did not add fields to the existing RunConfig")
	var fresh := SaveManager.defaults()
	expect(not HeroUnlocks.is_unlocked(fresh, "semmelweis"), "existing HeroUnlocks default is unchanged")
	expect(HeroUnlocks.can_use(fresh, "semmelweis", "challenge", "crimson_circulation"), "existing trial exemption is unchanged")
	expect(not HeroUnlocks.can_use(fresh, "semmelweis", "survival", ""), "existing denial path is unchanged")
