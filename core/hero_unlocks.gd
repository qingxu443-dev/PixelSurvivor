extends RefCounted
class_name HeroUnlocks

## Centralized hero permission policy. A locked Semmelweis trial exception is
## valid only for the exact challenge context; UI visibility is never authority.

const SEMMELWEIS_ID := "semmelweis"
const TRIAL_MODE := "challenge"
const TRIAL_CHALLENGE := "crimson_circulation"

static func is_unlocked(profile: Dictionary, hero_id: String) -> bool:
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", [])
	return heroes.has(hero_id)

static func can_use(profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String) -> bool:
	if is_unlocked(profile, hero_id):
		return true
	return hero_id == SEMMELWEIS_ID and mode_id == TRIAL_MODE and challenge_id == TRIAL_CHALLENGE


static func has_successful_trial_record(records: Dictionary) -> bool:
	var best: Dictionary = records.get("challenge_best", {})
	for key in best:
		if not str(key).begins_with(TRIAL_CHALLENGE + ":"):
			continue
		var record: Dictionary = best[key]
		if bool(record.get("success", false)):
			return true
	return false

static func grant_after_trial(profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String, success: bool) -> bool:
	if not success or hero_id != SEMMELWEIS_ID or mode_id != TRIAL_MODE or challenge_id != TRIAL_CHALLENGE:
		return false
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero_id):
		heroes.append(hero_id)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	return true
