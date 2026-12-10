extends RefCounted

const MODE_SURVIVAL := "survival"
const MODE_INFINITE := "infinite"
const MODE_CHALLENGE := "challenge"

static func create(mode_id: String, map_id: String, difficulty_id: String, challenge_id: String, hero_id: String, seed_value: int) -> Dictionary:
	return {
		"mode_id": mode_id,
		"map_id": map_id,
		"difficulty_id": difficulty_id,
		"challenge_id": challenge_id,
		"hero_id": hero_id,
		"seed": seed_value,
		"rules_version": 1,
		"started_at": Time.get_unix_time_from_system()
	}
