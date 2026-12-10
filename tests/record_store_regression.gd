extends SceneTree

const Store = preload("res://systems/record_store.gd")
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("RECORD STORE REGRESSION FAILURE: " + label)

func _initialize() -> void:
	# Legacy best records with a known difficulty migrate into the new dimensioned key.
	var legacy := {
		"schema_version": 1,
		"survival": {},
		"infinite": {},
		"challenge": {
			"breakout:v1": {"challenge_id":"breakout","difficulty_id":"hard","rules_version":1,"success":true,"time":420.0},
			"trial:v1": {"challenge_id":"trial","rules_version":1,"success":true,"time":510.0}
		}
	}
	_expect(Store._migrate_legacy_challenges(legacy), "legacy challenge migration reports a change")
	_expect((legacy.challenge_best as Dictionary).has("breakout:hard:v1"), "known legacy difficulty maps to a challenge/difficulty/rules key")
	_expect((legacy.legacy_unclassified as Dictionary).has("trial:v1"), "legacy result without difficulty remains unclassified")
	_expect((legacy.challenge as Dictionary).has("breakout:v1"), "migration preserves the original legacy key")

	# One result writes best, recent, totals and unique rewards into a pure data object.
	var result := {
		"run_id":"run-a",
		"mode_id":"challenge",
		"challenge_id":"breakout",
		"difficulty_id":"normal",
		"rules_version":2,
		"success":true,
		"rating_tier":"silver",
		"time":480.0,
		"reward_events":[{"reward_id":"breakout:normal:silver","unlock_id":"badge_breakout_silver"}]
	}
	var data := Store.apply_challenge_result(Store.defaults(), result)
	var key := "breakout:normal:v2"
	var totals_key := "breakout:normal"
	_expect((data.challenge_best as Dictionary).has(key), "challenge best is dimensioned by challenge, difficulty and rules")
	_expect((data.challenge_recent as Dictionary).get(key, []).size() == 1, "first result enters recent history")
	_expect(int((data.challenge_totals as Dictionary)[totals_key].attempts) == 1, "first result increments attempts once")
	_expect((data.challenge_rewards as Dictionary).has("breakout:normal:silver"), "rating reward is recorded by unique reward id")
	_expect((data.challenge_unlocks as Dictionary).has("badge_breakout_silver"), "global badge unlock is recorded independently from per-difficulty rewards")

	# Challenge starts are counted once per unique run ID.
	var started := Store.apply_challenge_start(Store.defaults(), {"run_id":"start-a","challenge_id":"breakout","difficulty_id":"normal","rules_version":2,"started_at":100.0})
	started = Store.apply_challenge_start(started, {"run_id":"start-a","challenge_id":"breakout","difficulty_id":"normal","rules_version":2,"started_at":100.0})
	_expect(int((started.challenge_totals as Dictionary)[totals_key].starts) == 1, "duplicate start event does not increment starts")
	_expect((started.challenge_totals as Dictionary)[totals_key].started_run_ids.size() == 1, "start idempotency keeps one run identity")

	# Abandoning a challenge is tracked separately and never counts as a finished attempt.
	var abandoned := Store.apply_challenge_abandon(Store.defaults(), {"run_id":"abandon-a","challenge_id":"breakout","difficulty_id":"normal","rules_version":2,"success":false,"reason":"主动撤离"})
	abandoned = Store.apply_challenge_abandon(abandoned, {"run_id":"abandon-a","challenge_id":"breakout","difficulty_id":"normal","rules_version":2,"success":false,"reason":"主动撤离"})
	_expect(int((abandoned.challenge_totals as Dictionary)[totals_key].abandons) == 1, "abandon is counted separately and idempotently")
	_expect(int((abandoned.challenge_totals as Dictionary)[totals_key].get("attempts", 0)) == 0, "abandon does not count as a finished attempt")
	_expect((abandoned.challenge_recent as Dictionary).get(key, []).is_empty(), "abandon does not enter the recent finished-run history")

	# Re-submitting the same run ID must not duplicate attempts, recent entries or rewards.
	var duplicate := Store.apply_challenge_result(data, result)
	_expect((duplicate.challenge_recent as Dictionary).get(key, []).size() == 1, "duplicate run does not duplicate recent history")
	_expect(int((duplicate.challenge_totals as Dictionary)[totals_key].attempts) == 1, "duplicate run does not increment attempts")
	_expect((duplicate.challenge_rewards as Dictionary).size() == 1, "duplicate run does not duplicate reward unlocks")

	# Higher rating replaces the best; a separate difficulty remains independent.
	var better := result.duplicate(true)
	better["run_id"] = "run-b"
	better["rating_tier"] = "gold"
	better["time"] = 500.0
	better["reward_events"] = [{"reward_id":"breakout:normal:gold","unlock_id":"title_breakout"}]
	data = Store.apply_challenge_result(data, better)
	_expect(str((data.challenge_best as Dictionary)[key].rating_tier) == "gold", "higher rating replaces lower-rated best even with a slower clear")
	var hard := result.duplicate(true)
	hard["run_id"] = "run-c"
	hard["difficulty_id"] = "hard"
	data = Store.apply_challenge_result(data, hard)
	_expect((data.challenge_best as Dictionary).has("breakout:hard:v2"), "each difficulty keeps a separate best result")

	# Recent history is capped at ten summaries per challenge/difficulty.
	var recent_data := Store.defaults()
	for index in range(12):
		var run := result.duplicate(true)
		run["run_id"] = "recent-%d" % index
		recent_data = Store.apply_challenge_result(recent_data, run)
	_expect((recent_data.challenge_recent as Dictionary).get(key, []).size() == 10, "recent history retains only the latest ten runs")

	if failures.is_empty():
		print("RECORD STORE REGRESSION PASS: migration, difficulty keys, best, recent-10, idempotent rewards")
		quit(0)
	else:
		push_error("RECORD STORE REGRESSION FAILED: %d checks" % failures.size())
		quit(1)
