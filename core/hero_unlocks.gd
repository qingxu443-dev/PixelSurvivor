extends RefCounted
class_name HeroUnlocks

## Centralized hero permission policy. A locked character's trial exception is
## valid only for the exact challenge context; UI visibility is never authority.
##
## 1.2 起三名「试炼解锁」角色共用同一套规则：
##   完成自己的专属试炼 → 永久解锁该角色；
##   未解锁时，只有在自己的试炼关卡里才能使用（试炼本身就是解锁途径）。

const TRIAL_MODE := "challenge"

## 角色 → 专属解锁试炼的固定映射。新增试炼解锁角色时只改这一张表。
const TRIAL_CHALLENGES := {
	"semmelweis": "crimson_circulation",
	"peschta": "winter_return",
	"lappland": "moonhunt",
}


## 该角色的专属试炼 ID；不是试炼解锁角色则返回空串。
static func trial_for(hero_id: String) -> String:
	return str(TRIAL_CHALLENGES.get(hero_id, ""))


static func is_unlocked(profile: Dictionary, hero_id: String) -> bool:
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", [])
	return heroes.has(hero_id)


## 所有已解锁角色 ID。`profile.unlocks.heroes` 是解锁状态的**唯一权威**，
## 任何界面、存档迁移、统计都从这里取，不要各自再存一份真值。
static func unlocked_heroes(profile: Dictionary) -> Array:
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Variant = unlocks.get("heroes", [])
	if not (heroes is Array):
		return []
	return (heroes as Array).duplicate()


static func can_use(profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String) -> bool:
	if is_unlocked(profile, hero_id):
		return true
	# 未解锁的角色只能在自己的专属试炼里使用。
	var trial := trial_for(hero_id)
	return trial != "" and mode_id == TRIAL_MODE and challenge_id == trial


## 某场试炼是否已有成功记录。
static func has_successful_trial_record(records: Dictionary, challenge_id: String = "crimson_circulation") -> bool:
	if challenge_id == "":
		return false
	var best: Dictionary = records.get("challenge_best", {})
	for key in best:
		if not str(key).begins_with(challenge_id + ":"):
			continue
		var record: Dictionary = best[key]
		if bool(record.get("success", false)):
			return true
	return false


## 撤销解锁。只用于「已授予但档案写入失败」的回滚：
## 解锁状态的写入/撤销都收敛在本文件，调用点不再各自 erase 具体角色 ID。
static func revoke(profile: Dictionary, hero_id: String) -> bool:
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", [])
	if not heroes.has(hero_id):
		return false
	heroes.erase(hero_id)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	return true


## 通关专属试炼后授予角色。未通关、或不是自己的试炼，都不授予。
static func grant_after_trial(profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String, success: bool) -> bool:
	if not success or mode_id != TRIAL_MODE:
		return false
	var trial := trial_for(hero_id)
	if trial == "" or challenge_id != trial:
		return false
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero_id):
		heroes.append(hero_id)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	return true
