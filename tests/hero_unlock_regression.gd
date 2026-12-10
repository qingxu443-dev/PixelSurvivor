extends SceneTree

const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const SaveManager = preload("res://systems/save_manager.gd")

var failures: Array[String] = []

func expect(value: bool, label: String) -> void:
	if not value:
		failures.append(label)
		push_error("HERO UNLOCK FAILURE: " + label)

func _initialize() -> void:
	var profile := SaveManager.defaults()
	expect(not HeroUnlocks.is_unlocked(profile, "semmelweis"), "Semmelweis is locked in a fresh profile")
	expect(HeroUnlocks.has_successful_trial_record({"challenge_best":{"crimson_circulation:normal:v2":{"success":true}}}), "successful trial record can recover a pending unlock")
	expect(not HeroUnlocks.has_successful_trial_record({"challenge_best":{"crimson_circulation:normal:v2":{"success":false}}}), "failed trial record cannot recover an unlock")
	expect(not HeroUnlocks.has_successful_trial_record({"challenge_best":{"phase_dodge:normal:v2":{"success":true}}}), "another challenge record cannot unlock Semmelweis")
	expect(not HeroUnlocks.can_use(profile, "semmelweis", "survival", ""), "locked Semmelweis is denied in survival")
	expect(not HeroUnlocks.can_use(profile, "semmelweis", "infinite", ""), "locked Semmelweis is denied in infinite")
	expect(not HeroUnlocks.can_use(profile, "semmelweis", "challenge", "phase_dodge"), "locked Semmelweis is denied in other challenges")
	expect(not HeroUnlocks.can_use(profile, "semmelweis", "challenge", ""), "locked Semmelweis is denied without the trial id")
	expect(HeroUnlocks.can_use(profile, "semmelweis", "challenge", "crimson_circulation"), "exact trial context grants temporary use")
	expect(not HeroUnlocks.grant_after_trial(profile, "semmelweis", "survival", "", true), "survival cannot grant Semmelweis")
	expect(not HeroUnlocks.grant_after_trial(profile, "semmelweis", "challenge", "crimson_circulation", false), "failed trial cannot grant Semmelweis")
	expect(not HeroUnlocks.is_unlocked(profile, "semmelweis"), "failed or invalid clear leaves hero locked")
	expect(HeroUnlocks.grant_after_trial(profile, "semmelweis", "challenge", "crimson_circulation", true), "valid clear grants Semmelweis")
	expect(HeroUnlocks.is_unlocked(profile, "semmelweis"), "valid clear persists in profile data")
	expect(HeroUnlocks.grant_after_trial(profile, "semmelweis", "challenge", "crimson_circulation", true), "repeat grant is idempotent")
	expect((profile.unlocks.heroes as Array).count("semmelweis") == 1, "repeat clear does not duplicate unlock")
	expect(HeroUnlocks.can_use(profile, "semmelweis", "survival", ""), "unlocked Semmelweis can enter survival")
	expect(HeroUnlocks.can_use(profile, "semmelweis", "infinite", ""), "unlocked Semmelweis can enter infinite")
	expect(HeroUnlocks.can_use(profile, "semmelweis", "challenge", "phase_dodge"), "unlocked Semmelweis follows normal mode rules")
	if failures.is_empty():
		print("HERO UNLOCK REGRESSION PASS")
		quit(0)
	else:
		print("HERO UNLOCK REGRESSION FAILED: %d" % failures.size())
		quit(1)
