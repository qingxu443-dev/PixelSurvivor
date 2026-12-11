extends RefCounted

## 1.2 WP1 — 通用「新角色专属解锁挑战」定义表。
## 目的：把 core/hero_unlocks.gd 里硬编码的单角色试炼豁免泛化成表驱动契约，
## 供 WP9 的《冬林归途》《月下狩场》复用，避免复制第三套挑战框架。
## 本文件不改动既有 HeroUnlocks 的四个 API，旧模式行为保持不变。
## 当前只登记仓库中真实存在的塞梅尔维斯《猩红循环》，不预注册未实现角色。

const Unlocks = preload("res://core/hero_unlocks.gd")

const SCHEMA_VERSION := 1
const TRIAL_MODE := "challenge"

const BUILTIN_TRIALS := {
	"crimson_circulation": {
		"hero_id": "semmelweis",
		"mode_id": TRIAL_MODE,
		"unlock_id": "semmelweis",
		"reward_id": "hero_unlock:semmelweis",
	},
}

const REQUIRED_KEYS: Array = ["hero_id", "mode_id", "unlock_id", "reward_id"]


static func trials() -> Dictionary:
	return BUILTIN_TRIALS.duplicate(true)


## 纯函数：返回扩充后的新表，不修改入参、不依赖全局可变状态。
static func with_trial(base: Dictionary, challenge_id: String, definition: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	out[challenge_id] = definition.duplicate(true)
	return out


static func definition_for(trials: Dictionary, challenge_id: String) -> Dictionary:
	if not trials.has(challenge_id):
		return {}
	var d: Variant = trials[challenge_id]
	if not (d is Dictionary):
		return {}
	return d.duplicate(true)


static func validate(trials: Dictionary) -> Array:
	var problems: Array = []
	var seen_rewards: Dictionary = {}
	var seen_heroes: Dictionary = {}
	for id in trials.keys():
		var challenge_id := str(id)
		var d: Variant = trials[id]
		if not (d is Dictionary):
			problems.append("%s is not a dictionary" % challenge_id)
			continue
		var def: Dictionary = d
		for key in REQUIRED_KEYS:
			if str(def.get(key, "")) == "":
				problems.append("%s missing %s" % [challenge_id, str(key)])
		if str(def.get("hero_id", "")) != str(def.get("unlock_id", "")):
			problems.append("%s hero/unlock mismatch" % challenge_id)
		var reward_id := str(def.get("reward_id", ""))
		if reward_id != "" and seen_rewards.has(reward_id):
			problems.append("duplicate reward_id %s" % reward_id)
		seen_rewards[reward_id] = true
		var hero_id := str(def.get("hero_id", ""))
		if hero_id != "" and seen_heroes.has(hero_id):
			problems.append("duplicate hero_id %s" % hero_id)
		seen_heroes[hero_id] = true
	return problems


## 未解锁角色只允许进入自己的专属挑战；已解锁角色遵循正常模式规则。
static func can_use_trial(trials: Dictionary, profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String) -> bool:
	if Unlocks.is_unlocked(profile, hero_id):
		return true
	if not trials.has(challenge_id):
		return false
	var d: Variant = trials[challenge_id]
	if not (d is Dictionary):
		return false
	return str(d.get("hero_id", "")) == hero_id and str(d.get("mode_id", "")) == mode_id


## 首通成功后永久解锁；重复结算幂等，失败/错误上下文不解锁。
static func grant(trials: Dictionary, profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String, success: bool) -> bool:
	if not success or not trials.has(challenge_id):
		return false
	var d: Variant = trials[challenge_id]
	if not (d is Dictionary):
		return false
	if str(d.get("hero_id", "")) != hero_id or str(d.get("mode_id", "")) != mode_id:
		return false
	if Unlocks.is_unlocked(profile, hero_id):
		return true
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if heroes.has(hero_id):
		return true
	heroes.append(hero_id)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	return true


## 从既有 records 的 challenge_best 判断是否有可恢复的通关记录。
static func has_durable_clear(trials: Dictionary, records: Dictionary, challenge_id: String) -> bool:
	if not trials.has(challenge_id):
		return false
	var best: Dictionary = records.get("challenge_best", {})
	var prefix := challenge_id + ":"
	for key in best.keys():
		if not str(key).begins_with(prefix):
			continue
		var record: Variant = best[key]
		if record is Dictionary and bool(record.get("success", false)):
			return true
	return false
