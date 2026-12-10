extends RefCounted

const MODE_SURVIVAL := "survival"
const MODE_INFINITE := "infinite"
const MODE_CHALLENGE := "challenge"
const RULES_VERSION := 2

static func create(mode_id: String, map_id: String, difficulty_id: String, challenge_id: String, hero_id: String, seed_value: int) -> Dictionary:
	var run_id := "%d-%d" % [int(Time.get_unix_time_from_system()), seed_value]
	return {
		"run_id": run_id,
		"mode_id": mode_id,
		"map_id": map_id,
		"difficulty_id": difficulty_id,
		"challenge_id": challenge_id,
		"hero_id": hero_id,
		"seed": seed_value,
		"rules_version": RULES_VERSION,
		"started_at": Time.get_unix_time_from_system()
	}
