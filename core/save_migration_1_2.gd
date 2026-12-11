extends RefCounted

## 1.2 WP10 — 存档加法式迁移与暂停/后台状态契约。
##
## 兼容性结论（WP0 复核 + 本 WP 实测）：
##   systems/save_manager.gd 的 SCHEMA_VERSION 固定为 2，load_profile() 对
##   version > SCHEMA_VERSION 会直接进只读保护，tests/content_audit.gd 也断言
##   schema_version == 2。因此 **1.2 不能把主档案版本改成 3**。
##   本层改用独立的 `profile_1_2` 命名空间做加法式迁移：
##     - 1.1 读取时忽略未知键，旧档完全可用；
##     - 1.2 读取时补默认值，不覆盖任何既有字段；
##     - 迁移可逆（rollback），且可重复执行（幂等）。
## 本文件是纯函数层，不触碰 user:// 文件、不绕过 SaveManager 的备份/校验流程。
##
## 角色解锁的归属（1.2 修定，勿再分叉）：
##   唯一权威 = `profile.unlocks.heroes`，只经 core/hero_unlocks.gd 读写；
##   `profile_1_2.hero_1_2.unlocked` 是它的**派生镜像**，仅用于 1.2 统计/导出/自检，
##   每次 upgrade()/ensure() 从权威重算，绝不反向写回旧数组。

const SaveManager = preload("res://systems/save_manager.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const HeroUnlocksApi = preload("res://core/hero_unlocks.gd")

const NAMESPACE := "profile_1_2"
const CONTRACT_VERSION := 1
const PAUSE_POLICY := "pause_on_background"


static func defaults() -> Dictionary:
	return {
		"contract_version": CONTRACT_VERSION,
		"pause_policy": PAUSE_POLICY,
		"extraction": {
			"runs": 0,
			"successes": 0,
			"failures": 0,
			"best_time": 0.0,
			"last_run_id": "",
		},
		"hero_1_2": {
			"unlocked": [],
			"trial_best": {},
		},
		"challenge_progress": {},
		"reward_ledger": {},
		"pending_migrations": [],
	}


static func needs_upgrade(profile: Dictionary) -> bool:
	var section: Variant = profile.get(NAMESPACE, null)
	if not (section is Dictionary):
		return true
	return int((section as Dictionary).get("contract_version", 0)) != CONTRACT_VERSION


## 1.2 两名角色当前是否已解锁。直接问权威（HeroUnlocks），不读镜像。
static func unlocked_heroes(profile: Dictionary) -> Array:
	var out: Array = []
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		if HeroUnlocksApi.is_unlocked(profile, hero_id):
			out.append(hero_id)
	return out


## 返回新字典，不修改入参。缺失字段只补默认值，绝不覆盖已有值。
static func upgrade(profile: Dictionary) -> Dictionary:
	var out: Dictionary = profile.duplicate(true)
	var base: Dictionary = defaults()
	var section: Dictionary = out.get(NAMESPACE, {}) if out.get(NAMESPACE, {}) is Dictionary else {}
	var merged: Dictionary = section.duplicate(true)
	for key in base.keys():
		if not merged.has(key):
			merged[key] = base[key].duplicate(true) if base[key] is Dictionary or base[key] is Array else base[key]
	# 嵌套区块同样只补缺失键。
	for group in ["extraction", "hero_1_2"]:
		if not (merged.get(group) is Dictionary):
			merged[group] = base[group].duplicate(true)
		for key in (base[group] as Dictionary).keys():
			if not (merged[group] as Dictionary).has(key):
				(merged[group] as Dictionary)[key] = (base[group] as Dictionary)[key]
	merged["contract_version"] = CONTRACT_VERSION
	# 解锁镜像是派生值，不是用户数据，所以这里覆盖它是正确行为。
	(merged["hero_1_2"] as Dictionary)["unlocked"] = unlocked_heroes(out)
	out[NAMESPACE] = merged
	return out


## 就地迁移：把 upgrade() 的结果写回调用方持有的 profile（Dictionary 是引用类型）。
## 主流程在加载档案、以及每次授予/回滚解锁后调用它，保证镜像与权威同步。
static func ensure(profile: Dictionary) -> void:
	var upgraded := upgrade(profile)
	profile.clear()
	for key in upgraded.keys():
		profile[key] = upgraded[key]


## 回退到纯 v2 档案：移除 1.2 命名空间，其余字段逐字节保留。
static func rollback(profile: Dictionary) -> Dictionary:
	var out: Dictionary = profile.duplicate(true)
	out.erase(NAMESPACE)
	return out


static func validate(profile: Dictionary) -> Array:
	var problems: Array = []
	if int(profile.get("schema_version", 0)) != SaveManager.SCHEMA_VERSION:
		problems.append("main schema_version must stay at %d for 1.1 compatibility" % SaveManager.SCHEMA_VERSION)
	var section: Variant = profile.get(NAMESPACE, null)
	if not (section is Dictionary):
		problems.append("missing %s namespace" % NAMESPACE)
		return problems
	var s: Dictionary = section
	if int(s.get("contract_version", 0)) != CONTRACT_VERSION:
		problems.append("contract_version mismatch")
	if not (s.get("extraction", {}) is Dictionary) or not (s.get("hero_1_2", {}) is Dictionary):
		problems.append("1.2 sections are malformed")
	if not (s.get("challenge_progress", {}) is Dictionary) or not (s.get("reward_ledger", {}) is Dictionary):
		problems.append("1.2 progress sections are malformed")
	var unlocked: Array = (s.get("hero_1_2", {}) as Dictionary).get("unlocked", [])
	for hero_id in unlocked:
		if not [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID].has(str(hero_id)):
			problems.append("unknown 1.2 hero id %s" % str(hero_id))
	# 镜像必须等于权威：先跑 upgrade()/ensure() 再校验，绝不让两处说法不一致。
	if unlocked != unlocked_heroes(profile):
		problems.append("hero_1_2.unlocked is a derived mirror and is out of sync with unlocks.heroes")
	if s.has("permanent_power"):
		problems.append("permanent power growth is forbidden")
	return problems


## 记录一次试炼尝试与其时长（1.2 统计用）。本函数只写成绩，**不授予也不撤销解锁**：
## 角色的解锁/回滚一律走 HeroUnlocks.grant_after_trial / revoke，避免出现第二套真值。
static func record_trial(profile: Dictionary, challenge_id: String, success: bool, time: float) -> Dictionary:
	var out: Dictionary = upgrade(profile)
	var section: Dictionary = out[NAMESPACE]
	var progress: Dictionary = (section.get("challenge_progress", {}) as Dictionary).duplicate(true)
	var entry: Dictionary = progress.get(challenge_id, {}) if progress.get(challenge_id, {}) is Dictionary else {}
	entry["attempts"] = int(entry.get("attempts", 0)) + 1
	if success:
		entry["cleared"] = true
		var best := float(entry.get("best_time", 0.0))
		if best <= 0.0 or time < best:
			entry["best_time"] = time
	progress[challenge_id] = entry
	section["challenge_progress"] = progress
	var extraction: Dictionary = section["extraction"]
	extraction["runs"] = int(extraction.get("runs", 0)) + 1
	if success:
		extraction["successes"] = int(extraction.get("successes", 0)) + 1
	else:
		extraction["failures"] = int(extraction.get("failures", 0)) + 1
	return out


static func summary(profile: Dictionary) -> Dictionary:
	if not (profile.get(NAMESPACE, {}) is Dictionary):
		return {}
	var s: Dictionary = profile[NAMESPACE]
	return {
		"contract_version": int(s.get("contract_version", 0)),
		"pause_policy": str(s.get("pause_policy", "")),
		"extraction_runs": int((s.get("extraction", {}) as Dictionary).get("runs", 0)),
		"trial_count": (s.get("challenge_progress", {}) as Dictionary).size(),
		"hero_1_2_unlocked": unlocked_heroes(profile).size(),
	}
