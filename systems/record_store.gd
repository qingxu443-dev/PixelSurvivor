extends RefCounted

const PATH := "user://records.json"
const BACKUP_DIR := "user://record_backups"
const MAX_BACKUPS := 3
const SCHEMA_VERSION := 2
const RECENT_LIMIT := 10
const RATING_ORDER := {"clear": 0, "bronze": 1, "silver": 2, "gold": 3}

static var last_error := ""
static var write_protected := false

static func defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"survival": {},
		"infinite": {},
		# Keep the old key intact for backward compatibility and inspection.
		"challenge": {},
		"challenge_best": {},
		"challenge_recent": {},
		"challenge_rewards": {},
		"challenge_unlocks": {},
		"challenge_totals": {},
		"legacy_unclassified": {}
	}

static func load_all() -> Dictionary:
	last_error = ""
	write_protected = false
	if not FileAccess.file_exists(PATH):
		return defaults()
	var parser := JSON.new()
	var parse_error := parser.parse(FileAccess.get_file_as_string(PATH))
	var parsed = parser.data
	if parse_error != OK:
		parsed = null
	if not parsed is Dictionary:
		write_protected = true
		last_error = "纪录文件损坏；原文件已保留，拒绝覆盖。"
		return defaults()
	var result: Dictionary = parsed.duplicate(true)
	var version := int(result.get("schema_version", 0))
	if version > SCHEMA_VERSION:
		write_protected = true
		last_error = "纪录文件版本高于当前版本；已启用只读保护。"
		return defaults()
	if version < 0:
		write_protected = true
		last_error = "纪录文件版本无效；原文件已保留。"
		return defaults()
	var base := defaults()
	for key in base:
		if key == "schema_version":
			continue
		if not result.has(key) or not result[key] is Dictionary:
			result[key] = base[key].duplicate(true)
	var migrated := _migrate_legacy_challenges(result)
	result["schema_version"] = SCHEMA_VERSION
	if version < SCHEMA_VERSION or migrated:
		if not _save(result):
			write_protected = true
			if last_error == "":
				last_error = "纪录迁移保存失败；原文件保持不变。"
	return result

static func _challenge_key(result: Dictionary) -> String:
	return "%s:%s:v%d" % [
		str(result.get("challenge_id", "unknown")),
		str(result.get("difficulty_id", "normal")),
		int(result.get("rules_version", 1))
	]

static func _challenge_totals_key(result: Dictionary) -> String:
	return "%s:%s" % [str(result.get("challenge_id", "unknown")), str(result.get("difficulty_id", "normal"))]

static func _rating_rank(result: Dictionary) -> int:
	return int(RATING_ORDER.get(str(result.get("rating_tier", "clear")), 0))

static func _is_better_challenge(candidate: Dictionary, previous: Dictionary) -> bool:
	if previous.is_empty():
		return true
	var candidate_success := bool(candidate.get("success", false))
	var previous_success := bool(previous.get("success", false))
	if candidate_success != previous_success:
		return candidate_success
	if not candidate_success:
		return float(candidate.get("time", 0.0)) > float(previous.get("time", 0.0))
	var candidate_rank := _rating_rank(candidate)
	var previous_rank := _rating_rank(previous)
	if candidate_rank != previous_rank:
		return candidate_rank > previous_rank
	return float(candidate.get("time", 999999.0)) < float(previous.get("time", 999999.0))

static func _challenge_summary(result: Dictionary) -> Dictionary:
	var summary := {}
	var fields := [
		"run_id", "challenge_id", "difficulty_id", "rules_version", "seed",
		"hero_id", "map_id", "success", "reason", "time", "kills", "level",
		"rating_tier", "rating_conditions", "boss_kill_time", "boss_attack_player_hits",
		"hp_damage", "damage_dealt", "damage_taken", "relic_ids", "relic_upgrades",
		"upgrade_ids", "challenge_metrics", "started_at", "finished_at"
	]
	for field in fields:
		if result.has(field):
			summary[field] = result[field].duplicate(true) if result[field] is Dictionary or result[field] is Array else result[field]
	return summary

static func _migrate_legacy_challenges(data: Dictionary) -> bool:
	var legacy: Dictionary = data.get("challenge", {})
	var best: Dictionary = data.get("challenge_best", {})
	var unclassified: Dictionary = data.get("legacy_unclassified", {})
	var changed := false
	for legacy_key in legacy:
		var old_result = legacy[legacy_key]
		if not old_result is Dictionary:
			unclassified[str(legacy_key)] = old_result
			changed = true
			continue
		var challenge_id := str(old_result.get("challenge_id", str(legacy_key).split(":")[0]))
		var difficulty_id := str(old_result.get("difficulty_id", ""))
		if difficulty_id not in ["normal", "hard", "extreme"]:
			if not unclassified.has(str(legacy_key)):
				unclassified[str(legacy_key)] = old_result.duplicate(true)
				changed = true
			continue
		var normalized: Dictionary = old_result.duplicate(true)
		normalized["challenge_id"] = challenge_id
		normalized["difficulty_id"] = difficulty_id
		normalized["rules_version"] = int(normalized.get("rules_version", 1))
		var new_key := _challenge_key(normalized)
		var previous: Dictionary = best.get(new_key, {})
		if _is_better_challenge(normalized, previous):
			best[new_key] = normalized
			changed = true
	data["challenge_best"] = best
	data["legacy_unclassified"] = unclassified
	return changed

static func apply_challenge_start(data: Dictionary, config: Dictionary) -> Dictionary:
	var updated := data.duplicate(true)
	var key := _challenge_totals_key(config)
	var totals: Dictionary = updated.get("challenge_totals", {})
	var total: Dictionary = totals.get(key, {"starts":0, "attempts":0, "clears":0, "last_result":{}})
	var run_id := str(config.get("run_id", ""))
	var started_ids: Array = total.get("started_run_ids", [])
	if run_id != "" and started_ids.has(run_id):
		return updated
	total["starts"] = int(total.get("starts", 0)) + 1
	total["last_started_at"] = config.get("started_at", Time.get_unix_time_from_system())
	total["last_run_id"] = run_id
	if run_id != "":
		started_ids.append(run_id)
		while started_ids.size() > 20:
			started_ids.pop_front()
	total["started_run_ids"] = started_ids
	totals[key] = total
	updated["challenge_totals"] = totals
	return updated

static func register_challenge_start(config: Dictionary) -> bool:
	var data := load_all()
	if write_protected:
		return false
	var updated := apply_challenge_start(data, config)
	if JSON.stringify(updated) == JSON.stringify(data):
		return true
	return _save(updated)

static func apply_challenge_result(data: Dictionary, result: Dictionary) -> Dictionary:
	var updated := data.duplicate(true)
	var key := _challenge_key(result)
	var run_id := str(result.get("run_id", ""))
	var recent: Dictionary = updated.get("challenge_recent", {})
	var history: Array = recent.get(key, [])
	if run_id != "":
		for old_summary in history:
			if str(old_summary.get("run_id", "")) == run_id:
				return updated
	var summary := _challenge_summary(result)
	history.append(summary)
	while history.size() > RECENT_LIMIT:
		history.pop_front()
	recent[key] = history
	updated["challenge_recent"] = recent
	var best: Dictionary = updated.get("challenge_best", {})
	var previous: Dictionary = best.get(key, {})
	if _is_better_challenge(result, previous):
		best[key] = result.duplicate(true)
	updated["challenge_best"] = best
	var totals: Dictionary = updated.get("challenge_totals", {})
	var totals_key := _challenge_totals_key(result)
	var total: Dictionary = totals.get(totals_key, {"starts": 0, "attempts": 0, "clears": 0, "last_result": {}})
	total["attempts"] = int(total.get("attempts", 0)) + 1
	if bool(result.get("success", false)):
		total["clears"] = int(total.get("clears", 0)) + 1
	total["last_result"] = summary
	totals[totals_key] = total
	updated["challenge_totals"] = totals
	var rewards: Dictionary = updated.get("challenge_rewards", {})
	var unlocks: Dictionary = updated.get("challenge_unlocks", {})
	for reward in result.get("reward_events", []):
		if not reward is Dictionary:
			continue
		var reward_id := str(reward.get("reward_id", ""))
		if reward_id == "" or rewards.has(reward_id):
			continue
		var reward_record: Dictionary = reward.duplicate(true)
		reward_record["claimed"] = true
		rewards[reward_id] = reward_record
		var unlock_id := str(reward.get("unlock_id", ""))
		if unlock_id != "" and not unlocks.has(unlock_id):
			unlocks[unlock_id] = reward.duplicate(true)
	updated["challenge_rewards"] = rewards
	updated["challenge_unlocks"] = unlocks
	return updated

static func apply_challenge_abandon(data: Dictionary, result: Dictionary) -> Dictionary:
	var updated := data.duplicate(true)
	var key := _challenge_totals_key(result)
	var totals: Dictionary = updated.get("challenge_totals", {})
	var total: Dictionary = totals.get(key, {"starts":0, "attempts":0, "clears":0, "abandons":0, "last_result":{}})
	var run_id := str(result.get("run_id", ""))
	var abandoned_ids: Array = total.get("abandoned_run_ids", [])
	if run_id != "" and abandoned_ids.has(run_id):
		return updated
	total["abandons"] = int(total.get("abandons", 0)) + 1
	total["last_abandon"] = _challenge_summary(result)
	if run_id != "":
		abandoned_ids.append(run_id)
		while abandoned_ids.size() > 20:
			abandoned_ids.pop_front()
	total["abandoned_run_ids"] = abandoned_ids
	totals[key] = total
	updated["challenge_totals"] = totals
	return updated

static func register_challenge_abandon(result: Dictionary) -> bool:
	var data := load_all()
	if write_protected:
		return false
	var updated := apply_challenge_abandon(data, result)
	if JSON.stringify(updated) == JSON.stringify(data):
		return true
	return _save(updated)

static func submit(result: Dictionary) -> Dictionary:
	var data := load_all()
	if write_protected:
		return data
	var mode := str(result.get("mode_id", "survival"))
	if mode == "challenge":
		var updated := apply_challenge_result(data, result)
		if JSON.stringify(updated) != JSON.stringify(data):
			_save(updated)
		return updated
	if not data.has(mode) or not data[mode] is Dictionary:
		data[mode] = {}
	var key := ""
	if mode == "infinite":
		key = str(result.get("map_id", "all"))
	else:
		key = str(result.get("map_id", "all")) + ":" + str(result.get("difficulty_id", "normal")) + ":" + str(result.get("hero_id", "all"))
	var old: Dictionary = data[mode].get(key, {})
	var better := false
	if mode == "infinite":
		better = float(result.get("time", 0.0)) > float(old.get("time", 0.0))
	else:
		better = bool(result.get("success", false)) and (not bool(old.get("success", false)) or float(result.get("time", 999999.0)) < float(old.get("time", 999999.0)))
	if better:
		data[mode][key] = result.duplicate(true)
		_save(data)
	return data

static func _save(data: Dictionary) -> bool:
	if write_protected:
		last_error = "纪录文件处于只读保护状态；拒绝覆盖原文件。"
		return false
	var candidate := data.duplicate(true)
	candidate["schema_version"] = SCHEMA_VERSION
	var serialized := JSON.stringify(candidate)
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
	if not parsed is Dictionary or FileAccess.get_file_as_string(tmp) != serialized:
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
		# A failed replacement must not leave a stray temp file behind, or the
		# next attempt would validate against stale bytes.
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		last_error = "纪录替换失败；已尝试恢复原文件。"
		return false
	if FileAccess.file_exists(rollback):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rollback))
	_prune_backups()
	last_error = ""
	return true

static func _backup_current() -> bool:
	var backup_dir_absolute := ProjectSettings.globalize_path(BACKUP_DIR)
	if not DirAccess.dir_exists_absolute(backup_dir_absolute):
		var make_dir_result := DirAccess.make_dir_recursive_absolute(backup_dir_absolute)
		if make_dir_result != OK and not DirAccess.dir_exists_absolute(backup_dir_absolute):
			return false
	var original := FileAccess.get_file_as_bytes(PATH)
	var name := str(Time.get_unix_time_from_system()) + "_" + str(Time.get_ticks_usec()) + "_records.json"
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
