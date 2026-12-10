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

	if failures.is_empty():
		print("RECORD STORE DISK REGRESSION PASS: on-disk migration, legacy preservation, corrupt/future read-only protection")
		quit(0)
	else:
		print("RECORD STORE DISK REGRESSION FAIL: %d checks" % failures.size())
		quit(1)
