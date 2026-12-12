extends RefCounted

## 1.2 WP8 — 通用「新角色专属解锁挑战」运行框架。
## 复用既有《猩红循环》(challenges/crimson_circulation_runner.gd) 的单控制器范式：
## 一个 ChallengeRunController 管状态机与胜负判定，敌人/节点脚本不自行判胜。
## 本层只做数据状态机，不创建 Node、不绘制、不播放音频，供《冬林归途》
## 《月下狩场》共用，禁止复制第三套挑战框架（预案 99.18 / 103.12）。

const ChallengeDefinition = preload("res://core/challenge_definition.gd")
const RewardSnapshot = preload("res://core/reward_snapshot.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")

const SCHEMA_VERSION := 1
const PLACEHOLDER := true
const PHASE_BRIEFING := "briefing"
const PHASE_RUNNING := "running"
const PHASE_RESOLVED := "resolved"

## 《冬林归途》与《月下狩场》共用框架但各有自己的阶段表，不再共用一张 0/60/135/220。
const TIMELINES := {
	"winter_return": {
		"total_seconds": 300.0,
		"stages": [
			{"id": "lost", "label": "迷途", "start": 0.0},
			{"id": "broken", "label": "断枝", "start": 60.0},
			{"id": "return", "label": "归林", "start": 135.0},
			{"id": "final", "label": "终局", "start": 220.0},
		],
	},
	"moonhunt": {
		"total_seconds": 300.0,
		"stages": [
			{"id": "moonrise", "label": "月起", "start": 0.0},
			{"id": "flare", "label": "燃痕", "start": 45.0},
			{"id": "pursuit", "label": "逐影", "start": 105.0},
			{"id": "final", "label": "狩场", "start": 180.0},
		],
	},
}

## 兼容旧引用：默认时间轴仍是冬林归途。
const TIMELINE := {
	"total_seconds": 300.0,
	"stages": [
		{"id": "lost", "label": "迷途", "start": 0.0},
		{"id": "broken", "label": "断枝", "start": 60.0},
		{"id": "return", "label": "归林", "start": 135.0},
		{"id": "final", "label": "终局", "start": 220.0},
	],
}


static func definitions() -> Dictionary:
	var trials := ChallengeDefinition.trials()
	trials = ChallengeDefinition.with_trial(trials, HeroSpec.CHALLENGE_WINTER_RETURN, {
		"hero_id": HeroSpec.PESCHTA_ID,
		"mode_id": ChallengeDefinition.TRIAL_MODE,
		"unlock_id": HeroSpec.PESCHTA_ID,
		"reward_id": "hero_unlock:" + HeroSpec.PESCHTA_ID,
		"display_name": "冬林归途",
		"timeline": "winter_return",
	})
	trials = ChallengeDefinition.with_trial(trials, HeroSpec.CHALLENGE_MOONHUNT, {
		"hero_id": HeroSpec.LAPPLAND_ID,
		"mode_id": ChallengeDefinition.TRIAL_MODE,
		"unlock_id": HeroSpec.LAPPLAND_ID,
		"reward_id": "hero_unlock:" + HeroSpec.LAPPLAND_ID,
		"display_name": "月下狩场",
		"timeline": "moonhunt",
	})
	return trials


static func create(run_id: String, challenge_id: String, trials: Dictionary = {}) -> Dictionary:
	var table: Dictionary = definitions() if trials.is_empty() else trials
	var definition := ChallengeDefinition.definition_for(table, challenge_id)
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": run_id,
		"challenge_id": challenge_id,
		"definition": definition,
		"trials": table.duplicate(true),
		"phase": PHASE_BRIEFING,
		"elapsed": 0.0,
		"stage_index": 0,
		"controller_count": 1,
		"nodes": [],
		"enemies": [],
		"marks": [],
		"temporary_buffs": [],
		"events": [],
		"resolution": {},
		"ledger": {},
		"disposed": false,
	}


static func validate(state: Dictionary) -> Array:
	var problems: Array = []
	if int(state.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	if str(state.get("run_id", "")) == "":
		problems.append("run_id is empty")
	var definition: Dictionary = state.get("definition", {})
	if definition.is_empty():
		problems.append("unknown challenge id")
	if int(state.get("controller_count", 0)) != 1:
		problems.append("exactly one ChallengeRunController is allowed")
	if not [PHASE_BRIEFING, PHASE_RUNNING, PHASE_RESOLVED].has(str(state.get("phase", ""))):
		problems.append("unknown challenge phase")
	if float(state.get("elapsed", -1.0)) < 0.0:
		problems.append("negative elapsed time")
	return problems


static func timeline_for(timeline_id: String) -> Dictionary:
	return (TIMELINES.get(timeline_id, TIMELINE) as Dictionary)


static func timeline_of(state: Dictionary) -> String:
	var definition: Dictionary = state.get("definition", {})
	var tid := str(definition.get("timeline", "winter_return"))
	return tid if TIMELINES.has(tid) else "winter_return"


static func stage_at(elapsed: float, timeline_id: String = "winter_return") -> int:
	var index := 0
	var stages: Array = timeline_for(timeline_id)["stages"]
	for i in range(stages.size()):
		if elapsed >= float(stages[i]["start"]):
			index = i
	return index


static func begin(state: Dictionary) -> bool:
	if str(state.get("phase", "")) != PHASE_BRIEFING or bool(state.get("disposed", false)):
		return false
	state["phase"] = PHASE_RUNNING
	state["elapsed"] = 0.0
	state["stage_index"] = 0
	(state["events"] as Array).append("challenge_started")
	return true


static func update(state: Dictionary, delta: float) -> Array:
	var emitted: Array = []
	if str(state.get("phase", "")) != PHASE_RUNNING or delta <= 0.0:
		return emitted
	state["elapsed"] = float(state["elapsed"]) + delta
	var index := stage_at(float(state["elapsed"]), timeline_of(state))
	if index != int(state.get("stage_index", 0)):
		state["stage_index"] = index
		emitted.append("stage_changed")
	if float(state["elapsed"]) >= float(timeline_for(timeline_of(state))["total_seconds"]):
		emitted.append("time_expired")
	for event in emitted:
		(state["events"] as Array).append(event)
	return emitted


## 单一结算入口：成功永久解锁 + 首通奖励幂等；失败不解锁；重复结算返回首次结果。
static func resolve(state: Dictionary, profile: Dictionary, success: bool, reason_id: String = "clear") -> Dictionary:
	if not (state.get("resolution", {}) as Dictionary).is_empty():
		var first: Dictionary = (state["resolution"] as Dictionary).duplicate(true)
		first["reward_claimed"] = false
		first["repeat"] = true
		return first
	var definition: Dictionary = state["definition"]
	var trials: Dictionary = state.get("trials", definitions())
	var hero_id := str(definition.get("hero_id", ""))
	var challenge_id := str(state.get("challenge_id", ""))
	var heroes: Array = (profile.get("unlocks", {}) as Dictionary).get("heroes", [])
	var was_unlocked: bool = heroes.has(hero_id)
	var unlocked := false
	if success and not definition.is_empty():
		unlocked = ChallengeDefinition.grant(trials, profile, hero_id, str(definition.get("mode_id", "")), challenge_id, true)
	var claimed := false
	var snapshot := RewardSnapshot.create(str(state["run_id"]), str(definition.get("reward_id", "invalid")))
	if success and unlocked and not was_unlocked:
		claimed = RewardSnapshot.claim(state["ledger"], snapshot)
	state["phase"] = PHASE_RESOLVED
	var resolution := {
		"schema_version": SCHEMA_VERSION,
		"run_id": str(state["run_id"]),
		"challenge_id": challenge_id,
		"success": success,
		"reason_id": reason_id,
		"hero_id": hero_id,
		"unlocked": unlocked,
		"reward_claimed": claimed,
		"repeat": false,
		"dedupe_key": str(snapshot["dedupe_key"]),
		"stage_index": int(state.get("stage_index", 0)),
		"elapsed": float(state.get("elapsed", 0.0)),
	}
	state["resolution"] = resolution.duplicate(true)
	(state["events"] as Array).append("challenge_resolved")
	return resolution


static func can_use(profile: Dictionary, hero_id: String, mode_id: String, challenge_id: String) -> bool:
	return ChallengeDefinition.can_use_trial(definitions(), profile, hero_id, mode_id, challenge_id)


static func drain_events(state: Dictionary) -> Array:
	var out: Array = (state["events"] as Array).duplicate()
	(state["events"] as Array).clear()
	return out


## 退出挑战时清理节点、敌人、猎印、临时强化与计时器，防止跨局残留。
static func dispose(state: Dictionary) -> void:
	state["nodes"] = []
	state["enemies"] = []
	state["marks"] = []
	state["temporary_buffs"] = []
	state["elapsed"] = 0.0
	state["stage_index"] = 0
	state["phase"] = PHASE_RESOLVED
	(state["events"] as Array).clear()
	state["disposed"] = true
