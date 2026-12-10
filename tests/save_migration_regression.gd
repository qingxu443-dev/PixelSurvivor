extends SceneTree

const Save = preload("res://systems/save_manager.gd")
const PROFILE_PATH := "user://profile.json"

var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("SAVE MIGRATION REGRESSION FAILURE: " + label)

func _write(path: String, value: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_expect(false, "fixture file can be created: " + path)
		return
	file.store_string(value)
	file.flush()
	file.close()

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _initialize() -> void:
	_remove(PROFILE_PATH)
	var legacy := {
		"schema_version": 1,
		"content_version": 1,
		"custom_user_field": "preserve-me",
		"settings": {"sfx": false},
		"unlocks": {"heroes": ["mage"]}
	}
	_write(PROFILE_PATH, JSON.stringify(legacy))
	var migrated: Dictionary = Save.load_profile()
	_expect(not Save.write_protected, "valid legacy profile is not write-protected")
	_expect(int(migrated.get("schema_version", 0)) == 2, "legacy profile migrates to schema v2")
	_expect(int(migrated.get("content_version", 0)) == 2, "legacy profile advances content version")
	_expect(str(migrated.get("custom_user_field", "")) == "preserve-me", "unknown top-level field survives migration")
	_expect(not bool(migrated.settings.get("sfx", true)), "existing user setting survives migration")
	_expect((migrated.unlocks.heroes as Array).has("mage"), "existing hero unlock survives migration")
	_expect(migrated.settings.has("touch_layout"), "missing current settings receive defaults")
	_expect(Save.save_profile(migrated), "migrated profile can be saved through the protected atomic writer")
	var disk_profile = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
	_expect(disk_profile is Dictionary and int(disk_profile.get("schema_version", 0)) == 2, "migrated profile is persisted to disk")

	var corrupt := "{not valid json"
	_write(PROFILE_PATH, corrupt)
	var safe_defaults: Dictionary = Save.load_profile()
	_expect(Save.write_protected, "corrupt profile enables write protection")
	_expect(FileAccess.get_file_as_string(PROFILE_PATH) == corrupt, "corrupt profile bytes remain untouched")
	_expect(not Save.save_profile(safe_defaults), "save is rejected while profile is write-protected")
	_expect(FileAccess.get_file_as_string(PROFILE_PATH) == corrupt, "rejected save does not overwrite corrupt profile")

	var future := {"schema_version": 999, "future_field": "keep"}
	var future_text := JSON.stringify(future)
	_write(PROFILE_PATH, future_text)
	Save.load_profile()
	_expect(Save.write_protected, "future profile schema enables write protection")
	_expect(FileAccess.get_file_as_string(PROFILE_PATH) == future_text, "future-version profile remains untouched")
	_remove(PROFILE_PATH)

	if failures.is_empty():
		print("SAVE MIGRATION REGRESSION PASS: additive migration, unknown-field preservation, corrupt/future read-only protection")
		quit(0)
	else:
		print("SAVE MIGRATION REGRESSION FAIL: %d checks" % failures.size())
		quit(1)
