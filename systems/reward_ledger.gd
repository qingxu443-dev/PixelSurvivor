extends RefCounted

## 1.2 WP9 — 奖励账本、藏品选择与已确认规则的只读守卫。
##
## 已确认规则（用户裁决，不得修改）：
##   1) 藏品无持有上限；
##   2) 无可选藏品时给 10 秒护盾兜底；
##   3) 承伤顺序：护盾 > 临时生命 > 生命；
##   4) 不引入永久战力成长。
## 本文件不改写 main.gd 的实战结算实现，只提供数据层账本与一致性检查，
## 让 WP6/WP8 的结算可以复用同一套 run_id + reward_id 复合去重键。

const RewardSnapshot = preload("res://core/reward_snapshot.gd")

const SCHEMA_VERSION := 1
const SHIELD_FALLBACK_SECONDS := 10.0
const DAMAGE_ORDER: Array = ["shield", "temp_health", "health"]
const RELIC_CAP := -1  # -1 表示无上限；刻意不设正整数上限


static func create(run_id: String) -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": run_id,
		"rewards": {},
		"legacy_rewards": {},
		"relics": [],
		"shields": [],
		"permanent_power": 0,
	}


static func validate(ledger: Dictionary) -> Array:
	var problems: Array = []
	if int(ledger.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if str(ledger.get("run_id", "")) == "":
		problems.append("run_id is empty")
	if not (ledger.get("rewards", {}) is Dictionary):
		problems.append("rewards is not a dictionary")
	if not (ledger.get("relics", []) is Array):
		problems.append("relics is not an array")
	if int(ledger.get("permanent_power", 0)) != 0:
		problems.append("permanent power growth is forbidden")
	for shield in ledger.get("shields", []):
		if not (shield is Dictionary) or float((shield as Dictionary).get("duration", 0.0)) != SHIELD_FALLBACK_SECONDS:
			problems.append("fallback shield duration must be exactly 10 seconds")
	return problems


## 一次奖励发放：复合键入账 + 可选藏品入库。重复 reward_id 不二次发放。
static func grant_relic(ledger: Dictionary, relic_id: String, reward_id: String) -> Dictionary:
	var result := {"granted": false, "duplicate": false, "relic_id": relic_id}
	var snapshot := RewardSnapshot.create(str(ledger["run_id"]), reward_id, {"relic_id": relic_id})
	if RewardSnapshot.is_claimed(ledger["rewards"], str(ledger["run_id"]), reward_id):
		result["duplicate"] = true
		return result
	if not RewardSnapshot.claim(ledger["rewards"], snapshot):
		return result
	(ledger["relics"] as Array).append(relic_id)
	result["granted"] = true
	result["dedupe_key"] = str(snapshot["dedupe_key"])
	return result


## 藏品候选：不做数量上限裁剪。候选为空时返回 10 秒护盾兜底。
static func relic_candidates(ledger: Dictionary, pool: Array) -> Array:
	var owned: Dictionary = {}
	for relic in ledger.get("relics", []):
		owned[str(relic)] = true
	var out: Array = []
	for relic_id in pool:
		if not owned.has(str(relic_id)):
			out.append(str(relic_id))
	return out


static func fallback_shield() -> Dictionary:
	return {
		"type": "shield",
		"duration": SHIELD_FALLBACK_SECONDS,
		"reason": "no_relic_candidates",
	}


static func offer_relic_choice(ledger: Dictionary, pool: Array) -> Dictionary:
	var candidates := relic_candidates(ledger, pool)
	if not candidates.is_empty():
		return {"kind": "relic", "candidates": candidates, "shield": null}
	var shield := fallback_shield()
	(ledger["shields"] as Array).append(shield)
	return {"kind": "shield", "candidates": [], "shield": shield}


## 承伤顺序的纯数据镜像，仅供 HUD / 回归测试核对，不替代 main.gd 的实战结算。
## state: {"shield": float 护盾剩余秒数, "temp_health": int, "health": int}
static func damage_preview(state: Dictionary, amount: float) -> Dictionary:
	var remaining: float = maxf(amount, 0.0)
	var absorbed: Dictionary = {"shield": 0.0, "temp_health": 0.0, "health": 0.0}
	var shield_charges: int = 1 if float(state.get("shield", 0.0)) > 0.0 else 0
	if shield_charges > 0 and remaining > 0.0:
		absorbed["shield"] = remaining
		remaining = 0.0
	if remaining > 0.0:
		var temp: int = maxi(int(state.get("temp_health", 0)), 0)
		var used: int = mini(temp, int(ceil(remaining)))
		absorbed["temp_health"] = float(used)
		remaining = maxf(remaining - float(used), 0.0)
	if remaining > 0.0:
		absorbed["health"] = remaining
	return {
		"order": DAMAGE_ORDER.duplicate(),
		"absorbed": absorbed,
		"shield_consumed": shield_charges > 0,
		"permanent_power_delta": 0,
	}


## 与 1.1 的单键 reward 账本共存：复合键写入不覆盖旧条目。
static func merge_legacy(ledger: Dictionary, legacy: Dictionary) -> int:
	var merged := 0
	for key in legacy.keys():
		if not (ledger["legacy_rewards"] as Dictionary).has(key):
			(ledger["legacy_rewards"] as Dictionary)[key] = (legacy[key] as Variant)
			merged += 1
	return merged


static func claim_reward(ledger: Dictionary, reward_id: String, payload: Dictionary = {}) -> bool:
	var snapshot := RewardSnapshot.create(str(ledger["run_id"]), reward_id, payload)
	return RewardSnapshot.merge_into_rewards(ledger["rewards"], snapshot)
