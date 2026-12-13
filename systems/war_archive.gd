extends RefCounted

## 1.2 局外战区档案 —— 预案 10 / 23.3 的轻量级战区档案。
##
## 只记录统计与解锁，不做永久属性升级树、每日登录资源、体力门槛、
## 失败扣减或刷材料经济。历史摘要设上限、按时间淘汰，但永久解锁与
## 成就永不被淘汰。
##
## 本文件承载档案数据结构的读写纯函数，不创建 Node、不绘制。

const SCHEMA_VERSION := 1
## 历史摘要上限：超出时淘汰最旧记录，防止存档膨胀。
const HISTORY_LIMIT := 20


## 在 profile 里初始化档案命名空间（幂等）。
static func ensure(profile: Dictionary) -> Dictionary:
	if not profile.has("war_archive"):
		profile["war_archive"] = _blank()
	var archive: Variant = profile["war_archive"]
	if not (archive is Dictionary):
		profile["war_archive"] = _blank()
		archive = profile["war_archive"]
	var a: Dictionary = archive
	if int(a.get("schema_version", 0)) != SCHEMA_VERSION:
		a["schema_version"] = SCHEMA_VERSION
	for key in ["total_entries", "extraction_success", "extraction_fail", "map_best", "missions_main", "missions_side", "elite_kills", "boss_kills", "resources_total", "resources_best", "resources_best_run", "hero_runs", "hero_extractions", "history"]:
		if not a.has(key):
			a[key] = _blank()[key]
	return a


static func _blank() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"total_entries": 0,
		"extraction_success": 0,
		"extraction_fail": 0,
		"map_best": {},
		"missions_main": 0,
		"missions_side": 0,
		"elite_kills": 0,
		"boss_kills": 0,
		"resources_total": 0,
		# §10 局外档案：不只是累计回收，还要能回答"我最好的一局带回多少"。
		"resources_best": 0,
		"resources_best_run": {},
		"hero_runs": {},
		"hero_extractions": {},
		"history": [],
	}


## 记录一次远征结束。result 含 mode_id/challenge_id/map_id/success/hero/
## time/kills/elite_kills/boss_kills/resources_carried/main_done/side_done 等。
## 返回该局写入的历史摘要条目（或空字典表示未记录，如放弃局）。
static func record(profile: Dictionary, result: Dictionary) -> Dictionary:
	var a := ensure(profile)
	a["total_entries"] = int(a["total_entries"]) + 1
	var success := bool(result.get("success", false))
	var mode_id := str(result.get("mode_id", ""))
	if mode_id == "extraction":
		if success:
			a["extraction_success"] = int(a["extraction_success"]) + 1
		else:
			a["extraction_fail"] = int(a["extraction_fail"]) + 1
	var map_id := str(result.get("map_id", ""))
	var time := float(result.get("time", 0.0))
	var map_best: Dictionary = a.get("map_best", {})
	if map_id != "" and success:
		if not map_best.has(map_id) or float(map_best[map_id]) < time:
			map_best[map_id] = time
	a["map_best"] = map_best
	if bool(result.get("main_done", false)):
		a["missions_main"] = int(a["missions_main"]) + 1
	if bool(result.get("side_done", false)):
		a["missions_side"] = int(a["missions_side"]) + 1
	a["elite_kills"] = int(a["elite_kills"]) + int(result.get("elite_kills", 0))
	a["boss_kills"] = int(a["boss_kills"]) + int(result.get("boss_kills", 0))
	var carried := int(result.get("resources_carried", 0))
	a["resources_total"] = int(a["resources_total"]) + carried
	if carried > int(a.get("resources_best", 0)):
		a["resources_best"] = carried
		a["resources_best_run"] = {
			"map": map_id,
			"mode": mode_id,
			"hero": str(result.get("hero", "")),
			"time": time,
			"resources": carried,
			"success": success,
		}
	var hero := str(result.get("hero", ""))
	var hero_runs: Dictionary = a.get("hero_runs", {})
	hero_runs[hero] = int(hero_runs.get(hero, 0)) + 1
	a["hero_runs"] = hero_runs
	if success and mode_id == "extraction":
		var hero_ex: Dictionary = a.get("hero_extractions", {})
		hero_ex[hero] = int(hero_ex.get(hero, 0)) + 1
		a["hero_extractions"] = hero_ex
	var history: Array = a.get("history", [])
	history.append({
		"map": map_id,
		"mode": mode_id,
		"challenge": str(result.get("challenge_id", "")),
		"hero": hero,
		"time": time,
		"kills": int(result.get("kills", 0)),
		"success": success,
	})
	while history.size() > HISTORY_LIMIT:
		history.pop_front()
	a["history"] = history
	profile["war_archive"] = a
	return a


## 某角色的撤离成功率（0.0~1.0），无记录返回 -1.0。
static func hero_extraction_rate(profile: Dictionary, hero_id: String) -> float:
	var a := ensure(profile)
	var runs: Dictionary = a.get("hero_runs", {})
	var ex: Dictionary = a.get("hero_extractions", {})
	var total := int(runs.get(hero_id, 0))
	if total <= 0:
		return -1.0
	return float(int(ex.get(hero_id, 0))) / float(total)


## 校验档案结构完整性。
static func validate(profile: Dictionary) -> Array:
	var problems: Array = []
	if not profile.has("war_archive"):
		return problems
	var a: Variant = profile["war_archive"]
	if not (a is Dictionary):
		problems.append("war_archive is not a dictionary")
		return problems
	var archive: Dictionary = a
	var history: Array = archive.get("history", [])
	if history.size() > HISTORY_LIMIT:
		problems.append("war_archive history exceeds limit")
	return problems
