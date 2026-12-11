extends RefCounted

## 1.2 WP1 — 奖励快照与 run_id + reward_id 复合去重键。
## 纯数据层，不直接写 user:// 档案；账本由调用方持有并交给既有
## systems/record_store.gd 的原子替换流程持久化。
## 长度前缀编码保证复合键单射，避免 id 内含分隔符造成歧义。

const SCHEMA_VERSION := 1


static func dedupe_key(run_id: String, reward_id: String) -> String:
	return "%d:%s|%d:%s" % [run_id.length(), run_id, reward_id.length(), reward_id]


static func create(run_id: String, reward_id: String, payload: Dictionary = {}) -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": run_id,
		"reward_id": reward_id,
		"dedupe_key": dedupe_key(run_id, reward_id),
		"payload": payload.duplicate(true),
	}


static func sanitize(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var src: Dictionary = raw
	var run_id := str(src.get("run_id", ""))
	var reward_id := str(src.get("reward_id", ""))
	if run_id == "" or reward_id == "":
		return {}
	var out := create(run_id, reward_id)
	var payload: Variant = src.get("payload", {})
	if payload is Dictionary:
		out["payload"] = payload.duplicate(true)
	return out


static func validate(snapshot: Dictionary) -> Array:
	var problems: Array = []
	if int(snapshot.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	var run_id := str(snapshot.get("run_id", ""))
	var reward_id := str(snapshot.get("reward_id", ""))
	if run_id == "":
		problems.append("run_id is empty")
	if reward_id == "":
		problems.append("reward_id is empty")
	var expected := dedupe_key(run_id, reward_id)
	if str(snapshot.get("dedupe_key", "")) != expected:
		problems.append("dedupe_key does not match ids")
	if not (snapshot.get("payload", {}) is Dictionary):
		problems.append("payload is not a dictionary")
	return problems


## 幂等写入：同一复合键只入账一次。ledger 为引用类型，写入对调用方可见。
static func claim(ledger: Dictionary, snapshot: Dictionary) -> bool:
	if not validate(snapshot).is_empty():
		return false
	var key := str(snapshot["dedupe_key"])
	if ledger.has(key):
		return false
	ledger[key] = snapshot.duplicate(true)
	return true


static func is_claimed(ledger: Dictionary, run_id: String, reward_id: String) -> bool:
	return ledger.has(dedupe_key(run_id, reward_id))


## 与既有 challenge_rewards 账本（按 reward_id 单键）互操作：
## 复合键写入时不覆盖旧单键条目，便于旧档平滑迁移。
static func merge_into_rewards(rewards: Dictionary, snapshot: Dictionary) -> bool:
	if not validate(snapshot).is_empty():
		return false
	var key := str(snapshot["dedupe_key"])
	if rewards.has(key):
		return false
	var record: Dictionary = snapshot.duplicate(true)
	record["claimed"] = true
	rewards[key] = record
	return true
