extends RefCounted

const PATH := "user://profile.json"
const BACKUP_DIR := "user://backups"
const SCHEMA_VERSION := 2
const MAX_BACKUPS := 3

static var write_protected := false
static var last_error := ""

static func defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"content_version": 2,
		"settings": {"sfx": true, "vibration": true, "music_volume": 0.7, "sfx_volume": 0.7, "ui_volume": 0.8, "music_muted": false, "sfx_enabled": true, "joystick_scale": 1.0, "joystick_offset": [0.0, 0.0], "touch_layout": {"version": 1, "aim_center": [0.90, 0.82], "move_center": [0.25, 0.60], "pause_center": [0.92, 0.17], "facility_center": [0.17, 0.17], "move_scale": 1.0, "pause_scale": 1.0, "facility_scale": 1.0}},
		"unlocks": {"heroes": ["mage", "sniper", "engineer", "warden", "knight", "phase"], "maps": ["industrial", "wastes", "rift"], "challenges": ["breakout", "trial", "machine", "phase_dodge", "flame_calamity"]},
		"codex": {"heroes": [], "skills": [], "relics": [], "enemies": [], "enemies_encountered": [], "elites": [], "elites_encountered": [], "bosses": [], "bosses_encountered": []},
		"achievements": [],
		"stats": {"runs": 0, "wins": 0, "kills": 0, "elite_kills": 0, "boss_kills": 0, "heroes_used": [], "max_level": 0, "damage_dealt": 0.0, "damage_taken": 0, "hp_damage": 0, "shield_gained": 0, "shield_absorbed": 0, "shield_expired": 0, "shield_overflow": 0, "boss_attack_hits": 0, "boss_weakpoint_breaks": 0, "boss_phase_times": {}, "boss_kill_times_best": {}, "control_attempts": 0, "control_effective": 0, "control_by_source": {}, "damage_by_source": {}, "damage_by_relic": {}, "combo_triggers": {}, "healing": 0, "healing_by_source": {}}
	}

static func _parse_json(raw: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return null
	return parser.data

static func load_profile() -> Dictionary:
	write_protected = false
	last_error = ""
	if not FileAccess.file_exists(PATH):
		return defaults()
	var raw := FileAccess.get_file_as_string(PATH)
	var parsed = _parse_json(raw)
	if not parsed is Dictionary:
		return _protect("档案 JSON 损坏；原文件已保留，写入保护已启用。")
	var profile: Dictionary = parsed.duplicate(true)
	var version := int(profile.get("schema_version", 0))
	if version > SCHEMA_VERSION:
		return _protect("档案版本高于当前版本；为避免降级覆盖，已启用只读保护。")
	if version < 0:
		return _protect("档案版本无效；原文件已保留。")
	# v1 -> v2 is additive: retain unknown keys and merge only missing defaults.
	var base := defaults()
	for key in base:
		if not profile.has(key):
			profile[key] = base[key].duplicate(true) if base[key] is Dictionary or base[key] is Array else base[key]
	for section in ["settings", "unlocks", "codex", "stats"]:
		if not profile[section] is Dictionary:
			profile[section] = base[section].duplicate(true)
		for key in base[section]:
			if not profile[section].has(key):
				profile[section][key] = base[section][key].duplicate(true) if base[section][key] is Dictionary or base[section][key] is Array else base[section][key]
	profile["schema_version"] = SCHEMA_VERSION
	profile["content_version"] = maxi(int(profile.get("content_version", 1)), 2)
	return profile

static func _protect(message: String) -> Dictionary:
	write_protected = true
	last_error = message
	return defaults()

static func save_profile(profile: Dictionary) -> bool:
	if write_protected:
		last_error = "档案处于只读保护状态；拒绝覆盖原文件。"
		return false
	var candidate := profile.duplicate(true)
	candidate["schema_version"] = SCHEMA_VERSION
	candidate["content_version"] = maxi(int(candidate.get("content_version", 2)), 2)
	return _write_dictionary(PATH, candidate, true)

static func _write_dictionary(path: String, value: Dictionary, keep_backup: bool) -> bool:
	var serialized := JSON.stringify(value)
	var tmp := path + ".tmp"
	var rollback := path + ".rollback"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		last_error = "无法创建临时档案。"
		return false
	file.store_string(serialized)
	file.flush()
	file.close()
	var tmp_text := FileAccess.get_file_as_string(tmp)
	var tmp_parsed = _parse_json(tmp_text)
	# Verify exact bytes were written, then verify the file is valid JSON with the expected schema.
	var tmp_valid := tmp_text == serialized and tmp_parsed is Dictionary
	if tmp_valid:
		tmp_valid = int(tmp_parsed.get("schema_version", -1)) == SCHEMA_VERSION
		for section in ["settings", "unlocks", "codex", "stats"]:
			if not tmp_parsed.get(section) is Dictionary:
				tmp_valid = false
				break
	if not tmp_valid:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		last_error = "临时档案校验失败；原档案未更改。"
		return false
	if keep_backup and FileAccess.file_exists(path):
		if not _create_verified_backup(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
			last_error = "原档案备份未通过字节校验；取消写入。"
			return false
	var absolute_path := ProjectSettings.globalize_path(path)
	var absolute_tmp := ProjectSettings.globalize_path(tmp)
	var absolute_rollback := ProjectSettings.globalize_path(rollback)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(rollback):
			DirAccess.remove_absolute(absolute_rollback)
		var move_old := DirAccess.rename_absolute(absolute_path, absolute_rollback)
		if move_old != OK:
			DirAccess.remove_absolute(absolute_tmp)
			last_error = "无法保护当前档案；取消替换。"
			return false
	var replace_result := DirAccess.rename_absolute(absolute_tmp, absolute_path)
	if replace_result != OK:
		if FileAccess.file_exists(rollback):
			DirAccess.rename_absolute(absolute_rollback, absolute_path)
		last_error = "新档案替换失败；已尝试恢复原档案。"
		return false
	if FileAccess.file_exists(rollback):
		DirAccess.remove_absolute(absolute_rollback)
		if path == PATH:
			_prune_backups()
	last_error = ""
	return true

static func _create_verified_backup(source_path: String) -> bool:
	var backup_dir_absolute := ProjectSettings.globalize_path(BACKUP_DIR)
	if not DirAccess.dir_exists_absolute(backup_dir_absolute):
		var make_dir_result := DirAccess.make_dir_recursive_absolute(backup_dir_absolute)
		if make_dir_result != OK and not DirAccess.dir_exists_absolute(backup_dir_absolute):
			return false
	var original := FileAccess.get_file_as_bytes(source_path)
	if original.is_empty() and FileAccess.get_file_as_string(source_path) != "":
		return false
	var stamp := str(Time.get_unix_time_from_system())
	var backup_path := BACKUP_DIR.path_join(stamp + "_auto.json")
	var backup := FileAccess.open(backup_path, FileAccess.WRITE)
	if backup == null:
		return false
	backup.store_buffer(original)
	backup.flush()
	backup.close()
	if FileAccess.get_file_as_bytes(backup_path) != original:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		return false
	return true

static func _prune_backups() -> void:
	var dir := DirAccess.open(BACKUP_DIR)
	if dir == null:
		return
	var names: Array[String] = []
	dir.list_dir_begin()
	var item := dir.get_next()
	while item != "":
		if not dir.current_is_dir() and item.ends_with(".json"):
			names.append(item)
		item = dir.get_next()
	dir.list_dir_end()
	names.sort()
	while names.size() > MAX_BACKUPS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_DIR.path_join(names.pop_front())))

static func create_manual_backup() -> String:
	var backup_dir_absolute := ProjectSettings.globalize_path(BACKUP_DIR)
	if not DirAccess.dir_exists_absolute(backup_dir_absolute):
		var make_dir_result := DirAccess.make_dir_recursive_absolute(backup_dir_absolute)
		if make_dir_result != OK and not DirAccess.dir_exists_absolute(backup_dir_absolute):
			last_error = "无法创建备份目录（错误码 %d）。" % make_dir_result
			return ""
	if not FileAccess.file_exists(PATH):
		if not save_profile(defaults()):
			last_error = "当前档案不存在，且无法初始化档案：" + last_error
			return ""
	var source := FileAccess.get_file_as_bytes(PATH)
	if source.is_empty():
		last_error = "当前档案为空，无法创建手动备份。"
		return ""
	var stamp := str(Time.get_unix_time_from_system()) + "_" + str(Time.get_ticks_usec())
	var name := stamp + "_manual.json"
	var backup_path := BACKUP_DIR.path_join(name)
	var file := FileAccess.open(backup_path, FileAccess.WRITE)
	if file == null:
		last_error = "无法创建备份文件（错误码 %d）。" % FileAccess.get_open_error()
		return ""
	file.store_buffer(source)
	file.flush()
	file.close()
	if FileAccess.get_file_as_bytes(backup_path) != source:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		last_error = "手动备份字节校验失败。"
		return ""
	_prune_backups()
	last_error = ""
	return name

static func list_backups() -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(BACKUP_DIR)
	if dir == null:
		return result
	dir.list_dir_begin()
	var item := dir.get_next()
	while item != "":
		if not dir.current_is_dir() and item.ends_with(".json"):
			result.append(item)
		item = dir.get_next()
	dir.list_dir_end()
	result.sort()
	result.reverse()
	return result

static func restore_backup(name: String) -> bool:
	if name.contains("/") or name.contains("\\") or not name.ends_with(".json"):
		return false
	var backup_path := BACKUP_DIR.path_join(name)
	if not FileAccess.file_exists(backup_path):
		return false
	var parsed = _parse_json(FileAccess.get_file_as_string(backup_path))
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) > SCHEMA_VERSION:
		return false
	# Keep the current file intact unless a verified backup of it exists first.
	if FileAccess.file_exists(PATH) and not _create_verified_backup(PATH):
		last_error = "恢复前无法验证当前档案副本；已取消恢复。"
		return false
	var restored: Dictionary = parsed.duplicate(true)
	var base := defaults()
	for key in base:
		if not restored.has(key):
			restored[key] = base[key].duplicate(true) if base[key] is Dictionary or base[key] is Array else base[key]
	for section in ["settings", "unlocks", "codex", "stats"]:
		if not restored[section] is Dictionary:
			restored[section] = base[section].duplicate(true)
		for key in base[section]:
			if not restored[section].has(key):
				restored[section][key] = base[section][key].duplicate(true) if base[section][key] is Dictionary or base[section][key] is Array else base[section][key]
	restored["schema_version"] = SCHEMA_VERSION
	restored["content_version"] = 2
	var restored_ok := _write_dictionary(PATH, restored, false)
	if restored_ok:
		write_protected = false
		last_error = ""
	return restored_ok
