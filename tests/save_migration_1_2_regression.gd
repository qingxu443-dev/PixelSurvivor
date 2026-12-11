extends SceneTree

## 1.2 WP10 — 加法式存档迁移、可逆性、幂等与 1.1 兼容性回归。

const Migration = preload("res://core/save_migration_1_2.gd")
const SaveManager = preload("res://systems/save_manager.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("SAVE MIGRATION FAILURE: " + label)


func _v2_profile() -> Dictionary:
	var p := SaveManager.defaults()
	p["custom_legacy_key"] = {"keep": true, "count": 7}
	return p


func _initialize() -> void:
	_test_compatibility()
	_test_additive_upgrade()
	_test_idempotence_and_rollback()
	_test_trial_recording()
	_test_unlock_mirror()
	_test_corrupt_handling()
	if failures.is_empty():
		print("SAVE MIGRATION 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("SAVE MIGRATION 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_compatibility() -> void:
	expect(SaveManager.SCHEMA_VERSION == 2, "1.1 save manager is still schema v2")
	var v2 := _v2_profile()
	expect(int(v2["schema_version"]) == 2, "legacy profile is v2")
	expect(Migration.needs_upgrade(v2), "legacy profile needs the 1.2 additive upgrade")
	expect(Migration.PAUSE_POLICY == "pause_on_background", "background pause policy is explicit")
	expect(Migration.CONTRACT_VERSION == 1, "1.2 namespace has its own contract version")


func _test_additive_upgrade() -> void:
	var v2 := _v2_profile()
	var original := JSON.stringify(v2)
	var upgraded := Migration.upgrade(v2)
	expect(JSON.stringify(v2) == original, "upgrade does not mutate the input profile")
	expect(int(upgraded["schema_version"]) == 2, "main schema version stays at 2")
	expect(not Migration.needs_upgrade(upgraded), "upgraded profile is current")
	expect(Migration.validate(upgraded).is_empty(), "upgraded profile validates: " + str(Migration.validate(upgraded)))
	expect(upgraded.has(Migration.NAMESPACE), "1.2 namespace is present")
	for key in v2.keys():
		expect(JSON.stringify(upgraded[key]) == JSON.stringify(v2[key]), "legacy key preserved: " + str(key))
	var section: Dictionary = upgraded[Migration.NAMESPACE]
	expect(int(section["contract_version"]) == Migration.CONTRACT_VERSION, "contract version recorded")
	expect(int(section["extraction"]["runs"]) == 0, "extraction stats start at zero")
	expect((section["hero_1_2"]["unlocked"] as Array).is_empty(), "no new hero is auto-unlocked")
	expect(not (upgraded["unlocks"]["heroes"] as Array).has(HeroSpec.PESCHTA_ID), "legacy unlocks array is untouched")
	expect(not (upgraded["unlocks"]["heroes"] as Array).has(HeroSpec.LAPPLAND_ID), "legacy unlocks array is untouched for both heroes")
	expect(upgraded["custom_legacy_key"]["keep"] == true, "unknown legacy keys survive migration")
	var summary := Migration.summary(upgraded)
	expect(int(summary["extraction_runs"]) == 0 and int(summary["trial_count"]) == 0, "summary reports a clean 1.2 state")


func _test_idempotence_and_rollback() -> void:
	var v2 := _v2_profile()
	var once := Migration.upgrade(v2)
	once[Migration.NAMESPACE]["extraction"]["runs"] = 4
	var twice := Migration.upgrade(once)
	expect(int(twice[Migration.NAMESPACE]["extraction"]["runs"]) == 4, "re-upgrade keeps user data")
	expect(not Migration.needs_upgrade(twice), "re-upgrade is still current")
	expect(Migration.validate(twice).is_empty(), "re-upgraded profile validates")
	var restored := Migration.rollback(twice)
	expect(not restored.has(Migration.NAMESPACE), "rollback removes the 1.2 namespace")
	expect(int(restored["schema_version"]) == 2, "rollback keeps schema v2")
	for key in v2.keys():
		expect(JSON.stringify(restored[key]) == JSON.stringify(v2[key]), "rollback preserves legacy key: " + str(key))
	expect(Migration.needs_upgrade(restored), "rolled-back profile is a plain v2 profile again")


func _test_trial_recording() -> void:
	var p := Migration.upgrade(_v2_profile())
	p = Migration.record_trial(p, HeroSpec.CHALLENGE_WINTER_RETURN, false, 0.0)
	p = Migration.record_trial(p, HeroSpec.CHALLENGE_WINTER_RETURN, true, 210.0)
	p = Migration.record_trial(p, HeroSpec.CHALLENGE_WINTER_RETURN, true, 260.0)
	var section: Dictionary = p[Migration.NAMESPACE]
	var entry: Dictionary = section["challenge_progress"][HeroSpec.CHALLENGE_WINTER_RETURN]
	expect(int(entry["attempts"]) == 3, "every attempt is counted")
	expect(bool(entry["cleared"]), "a clear is recorded")
	expect(is_equal_approx(float(entry["best_time"]), 210.0), "best time keeps the faster clear")
	expect(int(section["extraction"]["runs"]) == 3, "extraction run count follows attempts")
	expect(int(section["extraction"]["successes"]) == 2, "successes are counted")
	expect(int(section["extraction"]["failures"]) == 1, "failures are counted")
	expect(Migration.validate(p).is_empty(), "profile validates after trial recording")
	expect(not (p["unlocks"]["heroes"] as Array).has(HeroSpec.PESCHTA_ID), "trial record alone does not unlock the hero")
	var loss := Migration.upgrade(_v2_profile())
	loss = Migration.record_trial(loss, HeroSpec.CHALLENGE_MOONHUNT, false, 300.0)
	expect(not bool(loss[Migration.NAMESPACE]["challenge_progress"][HeroSpec.CHALLENGE_MOONHUNT].get("cleared", false)), "failed trial is not marked cleared")


## 解锁只有一处真值：profile.unlocks.heroes（经 HeroUnlocks 读写），
## 1.2 命名空间的 hero_1_2.unlocked 必须是它的派生镜像。
func _test_unlock_mirror() -> void:
	var p := Migration.upgrade(_v2_profile())
	expect((p[Migration.NAMESPACE]["hero_1_2"]["unlocked"] as Array).is_empty(), "mirror starts empty when no 1.2 hero is unlocked")
	expect(Migration.unlocked_heroes(p).is_empty(), "authority reports no unlocked 1.2 hero")
	# 走唯一写入口：HeroUnlocks 授予佩施塔。
	expect(HeroUnlocks.grant_after_trial(p, HeroSpec.PESCHTA_ID, "challenge", HeroSpec.CHALLENGE_WINTER_RETURN, true), "grant goes through the single unlock interface")
	p = Migration.upgrade(p)
	expect((p["unlocks"]["heroes"] as Array).has(HeroSpec.PESCHTA_ID), "authority array holds the unlock")
	expect((p[Migration.NAMESPACE]["hero_1_2"]["unlocked"] as Array).has(HeroSpec.PESCHTA_ID), "mirror follows the authority")
	expect(Migration.validate(p).is_empty(), "profile validates once mirror matches authority")
	expect(Migration.unlocked_heroes(p).has(HeroSpec.PESCHTA_ID), "derived reader agrees with the authority")
	# ensure() 就地写回，调用方无需接收返回值。
	var live := p.duplicate(true)
	HeroUnlocks.revoke(live, HeroSpec.PESCHTA_ID)
	Migration.ensure(live)
	expect((live[Migration.NAMESPACE]["hero_1_2"]["unlocked"] as Array).is_empty(), "ensure() drops a revoked hero from the mirror")
	expect(Migration.validate(live).is_empty(), "rollback keeps the profile valid")
	# 手工改镜像（模拟旧的第二套真值）必须被校验抓出来。
	var stale := p.duplicate(true)
	stale[Migration.NAMESPACE]["hero_1_2"]["unlocked"] = []
	expect(not Migration.validate(stale).is_empty(), "a stale mirror is rejected instead of trusted")
	expect(int(Migration.summary(p)["hero_1_2_unlocked"]) == 1, "summary counts the authority, not the mirror")


func _test_corrupt_handling() -> void:
	var empty: Dictionary = {}
	var fixed := Migration.upgrade(empty)
	expect(fixed.has(Migration.NAMESPACE), "empty profile still gains the namespace")
	expect(not Migration.validate(fixed).is_empty(), "empty profile reports missing v2 schema")
	var wrong_type := _v2_profile()
	wrong_type[Migration.NAMESPACE] = "corrupted"
	var repaired := Migration.upgrade(wrong_type)
	expect(repaired[Migration.NAMESPACE] is Dictionary, "corrupted namespace is rebuilt")
	expect(Migration.validate(repaired).is_empty(), "repaired profile validates")
	var partial := Migration.upgrade(_v2_profile())
	partial[Migration.NAMESPACE].erase("extraction")
	var filled := Migration.upgrade(partial)
	expect((filled[Migration.NAMESPACE]["extraction"] as Dictionary).has("runs"), "missing nested section is filled")
	var bad_hero := Migration.upgrade(_v2_profile())
	bad_hero[Migration.NAMESPACE]["hero_1_2"]["unlocked"] = ["unknown_hero"]
	expect(not Migration.validate(bad_hero).is_empty(), "unknown 1.2 hero id is rejected")
	var power := Migration.upgrade(_v2_profile())
	power[Migration.NAMESPACE]["permanent_power"] = 10
	expect(not Migration.validate(power).is_empty(), "permanent power growth is rejected")
