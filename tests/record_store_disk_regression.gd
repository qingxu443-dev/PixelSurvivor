extends SceneTree

const Store = preload("res://systems/record_store.gd")
const RECORDS_PATH := "user://records.json"

var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("RECORD STORE DISK REGRESSION FAILURE: " + label)

func _write(value: String) -> void:
	var file := FileAccess.open(RECORDS_PATH, FileAccess.WRITE)
	if file == null:
		_expect(false, "records fixture can be created")
		return
	file.store_string(value)
	file.flush()
	file.close()

func _remove() -> void:
	if FileAccess.file_exists(RECORDS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS_PATH))

func _initialize() -> void:
	print("RECORD STORE DISK: starting fixture cleanup")
	_remove()
	var legacy := {
		"schema_version": 1,
		"survival": {},
		"infinite": {},
		"challenge": {
			"breakout:v1": {"challenge_id":"breakout","difficulty_id":"hard","rules_version":1,"success":true,"time":420.0},
			"trial:v1": {"challenge_id":"trial","rules_version":1,"success":true,"time":510.0}
		},
		"custom_legacy_field": "preserve-me"
	}
	print("RECORD STORE DISK: writing legacy fixture")
	_write(JSON.stringify(legacy))
	print("RECORD STORE DISK: calling load_all for legacy migration")
	var migrated: Dictionary = Store.load_all()
	print("RECORD STORE DISK: legacy load_all returned; write_protected=", Store.write_protected, " last_error=", Store.last_error)
	_expect(not Store.write_protected, "valid legacy records are not write-protected")
	_expect((migrated.challenge_best as Dictionary).has("breakout:hard:v1"), "on-disk legacy best migrates to difficulty key")
	_expect((migrated.legacy_unclassified as Dictionary).has("trial:v1"), "on-disk legacy record without difficulty remains unclassified")
	_expect((migrated.challenge as Dictionary).has("breakout:v1"), "original legacy record key remains available")
	_expect(str(migrated.get("custom_legacy_field", "")) == "preserve-me", "unknown legacy field survives migration")
	print("RECORD STORE DISK: verifying migrated file")
	var disk_migrated = JSON.parse_string(FileAccess.get_file_as_string(RECORDS_PATH))
	_expect(disk_migrated is Dictionary and int(disk_migrated.get("schema_version", 0)) == 2, "migration is persisted as schema v2")

	print("RECORD STORE DISK: checking corrupt-file protection")
	var corrupt := "corrupt-records-json"
	_write(corrupt)
	var safe_defaults: Dictionary = Store.load_all()
	_expect(Store.write_protected, "corrupt records enable write protection")
	_expect(FileAccess.get_file_as_string(RECORDS_PATH) == corrupt, "corrupt records bytes remain untouched")
	_expect(not Store._save(safe_defaults), "writes are rejected while records are write-protected")
	_expect(FileAccess.get_file_as_string(RECORDS_PATH) == corrupt, "rejected write does not overwrite corrupt records")

	print("RECORD STORE DISK: checking future-schema protection")
	var future_text := JSON.stringify({"schema_version": 999, "future_field": true})
	_write(future_text)
	Store.load_all()
	_expect(Store.write_protected, "future records schema enables write protection")
	_expect(FileAccess.get_file_as_string(RECORDS_PATH) == future_text, "future-version records remain untouched")
	_remove()

	print("RECORD STORE DISK: forcing a replacement failure")
	_write(JSON.stringify({"schema_version": 2, "sentinel": "keep"}))
	var blocked_dir := ProjectSettings.globalize_path(RECORDS_PATH)
	if FileAccess.file_exists(RECORDS_PATH):
		DirAccess.remove_absolute(blocked_dir)
	_expect(DirAccess.make_dir_recursive_absolute(blocked_dir) == OK, "blocking directory is created on the record path")
	Store.write_protected = false
	Store.last_error = ""
	var blocked_saved := Store._save({"sentinel": "new"})
	_expect(not blocked_saved, "save fails when the record path cannot be replaced")
	_expect(Store.last_error != "", "a failed replacement reports an error")
	_expect(DirAccess.dir_exists_absolute(blocked_dir), "failed replacement leaves the blocking entry intact")
	_expect(not FileAccess.file_exists(RECORDS_PATH + ".tmp"), "failed replacement removes the temp file")

	print("RECORD STORE DISK: reward write fails cleanly and recovers")
	var reward_events: Array = []
	for tier in ["clear", "bronze", "silver", "gold", "gold_title"]:
		reward_events.append({
			"reward_id": "phase_dodge:normal:" + str(tier),
			"unlock_id": "unlock_phase_dodge_" + str(tier),
			"challenge_id": "phase_dodge", "difficulty_id": "normal",
			"tier": str(tier), "run_id": "disk-fail"
		})
	var disk_result := {
		"mode_id": "challenge", "run_id": "disk-fail", "challenge_id": "phase_dodge",
		"difficulty_id": "normal", "rules_version": 2, "success": true, "time": 200.0,
		"rating_tier": "gold", "reward_events": reward_events
	}
	Store.last_error = ""
	Store.submit(disk_result)
	_expect(Store.last_error != "", "a failed reward write reports an error instead of silently dropping it")
	_expect(DirAccess.dir_exists_absolute(blocked_dir), "failed reward write leaves the record path untouched")
	DirAccess.remove_absolute(blocked_dir)
	_expect(not DirAccess.dir_exists_absolute(blocked_dir), "blocking directory is cleaned up")
	Store.last_error = ""
	var recovered: Dictionary = Store.submit(disk_result)
	_expect(Store.last_error == "", "the same write succeeds once the obstruction is gone")
	_expect(int((recovered.get("challenge_rewards", {}) as Dictionary).size()) == 5, "retry keeps all five reward rows in memory")
	var recovered_disk = JSON.parse_string(FileAccess.get_file_as_string(RECORDS_PATH))
	_expect(recovered_disk is Dictionary, "recovered records file is valid json")
	_expect(int((recovered_disk.get("challenge_rewards", {}) as Dictionary).size()) == 5, "all five reward rows reach disk after recovery")
	_expect(int((recovered_disk.get("challenge_unlocks", {}) as Dictionary).size()) == 5, "all five unlocks reach disk after recovery")
	_remove()

	if failures.is_empty():
		print("RECORD STORE DISK REGRESSION PASS: on-disk migration, legacy preservation, corrupt/future read-only protection, replacement failure isolation, reward write recovery")
		quit(0)
	else:
		print("RECORD STORE DISK REGRESSION FAIL: %d checks" % failures.size())
		quit(1)
