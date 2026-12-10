extends RefCounted

const PATH := "user://records.json"
const BACKUP_DIR := "user://record_backups"
const MAX_BACKUPS := 3

static var last_error := ""
static var write_protected := false

static func defaults() -> Dictionary:
	return {"survival": {}, "infinite": {}, "challenge": {}}

static func load_all() -> Dictionary:
	last_error = ""
	write_protected = false
	if not FileAccess.file_exists(PATH):
		return defaults()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		write_protected = true
		last_error = "纪录文件损坏；原文件已保留，拒绝覆盖。"
		return defaults()
	var result: Dictionary = parsed.duplicate(true)
	for key in defaults():
		if not result.get(key) is Dictionary:
			result[key] = {}
	return result

static func submit(result: Dictionary) -> Dictionary:
	var data := load_all()
	if write_protected:
		return data
	var mode := str(result.get("mode_id", "survival"))
	if not data.has(mode) or not data[mode] is Dictionary:
		data[mode] = {}
	var key := ""
	if mode == "challenge":
		key = str(result.get("challenge_id", "all")) + ":v" + str(result.get("rules_version", 1))
	elif mode == "infinite":
		key = str(result.get("map_id", "all"))
	else:
		key = str(result.get("map_id", "all")) + ":" + str(result.get("difficulty_id", "normal")) + ":" + str(result.get("hero_id", "all"))
	var old: Dictionary = data[mode].get(key, {})
	var better := false
	if mode == "infinite":
		better = float(result.get("time", 0.0)) > float(old.get("time", 0.0))
	elif mode == "challenge" or mode == "survival":
		better = bool(result.get("success", false)) and (not bool(old.get("success", false)) or float(result.get("time", 999999.0)) < float(old.get("time", 999999.0)))
	if better:
		data[mode][key] = result.duplicate(true)
		_save(data)
	return data

static func _save(data: Dictionary) -> bool:
	if write_protected:
		last_error = "纪录文件处于只读保护状态；拒绝覆盖原文件。"
		return false
	var serialized := JSON.stringify(data)
	var tmp := PATH + ".tmp"
	var rollback := PATH + ".rollback"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		last_error = "无法创建纪录临时文件。"
		return false
	file.store_string(serialized)
	file.flush()
	file.close()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	if not parsed is Dictionary or JSON.stringify(parsed) != serialized:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		last_error = "纪录临时文件校验失败。"
		return false
	if FileAccess.file_exists(PATH):
		if not _backup_current():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
			last_error = "当前纪录备份校验失败；取消写入。"
			return false
		var old_move := DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(rollback))
		if old_move != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
			last_error = "无法保护当前纪录文件。"
			return false
	var replace := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(PATH))
	if replace != OK:
		if FileAccess.file_exists(rollback):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(rollback), ProjectSettings.globalize_path(PATH))
		last_error = "纪录替换失败；已尝试恢复原文件。"
		return false
	if FileAccess.file_exists(rollback):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rollback))
	_prune_backups()
	last_error = ""
	return true

static func _backup_current() -> bool:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP_DIR)) != OK:
		return false
	var original := FileAccess.get_file_as_bytes(PATH)
	var name := str(Time.get_unix_time_from_system()) + "_records.json"
	var backup_path := BACKUP_DIR.path_join(name)
	var file := FileAccess.open(backup_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(original)
	file.flush()
	file.close()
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
		if not dir.current_is_dir() and item.ends_with("_records.json"):
			names.append(item)
		item = dir.get_next()
	dir.list_dir_end()
	names.sort()
	while names.size() > MAX_BACKUPS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_DIR.path_join(names.pop_front())))
