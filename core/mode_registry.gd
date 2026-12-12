extends RefCounted

## Challenge definitions. Section 8.10.9 of the 1.0 design asks that identity,
## role/map restriction, difficulty reference, timer, spawn parameters, upgrade
## pool, rating conditions and reward ids all live in the challenge config, so a
## new challenge is data plus its own module rather than another branch inside
## main.gd. Boss AI and the per-challenge gameplay loops stay in their own
## files; only the declarative parts live here.
##
## Rating condition format: {"m": <metric name>, "op": ">=", "v": <number>}.
## A tier with an empty condition list is reached by clearing the main goal.
## `rating_metrics()` in main.gd produces every metric referenced below.

const MODES := {
	"survival": {"name":"常规生存", "desc":"20 分钟后进入终局，击败地图 Boss 获胜。", "target":1200.0},
	"infinite": {"name":"无限模式", "desc":"每 5 分钟进入新阶段，直到死亡或主动撤离。", "target":-1.0},
	"challenge": {"name":"挑战模式", "desc":"选择特殊规则与明确目标，独立结算。", "target":-1.0},
	"extraction": {"name":"限时撤离", "desc":"完成主任务，启动信标，守住撤离点并在全局倒计时结束前撤离。", "target":900.0}
}
const CHALLENGES := {
	"breakout": {
		"available":true, "name":"限时突围",
		"desc":"10 分钟内击败 120 名敌人，并击败随后出现的悬赏 Boss。",
		"objective":"在 10 分钟内累计击败 120 名敌人，并击败悬赏 Boss。",
		"failure":"玩家死亡或 10:00 倒计时结束。",
		"time":600.0, "kills":120, "elite":true, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"timer",
		"pool":"",
		"rating":{
			"bronze":[],
			"silver":[{"m":"breakout_kill_time","op":">=","v":0},{"m":"breakout_kill_time","op":"<=","v":480},{"m":"time","op":"<=","v":570}],
			"gold":[{"m":"breakout_kill_time","op":">=","v":0},{"m":"breakout_kill_time","op":"<=","v":420},{"m":"time","op":"<=","v":510},{"m":"boss_attack_player_hits","op":"<=","v":2}]
		},
		"rewards":{"archive":"challenge_archive_breakout","badge":"badge_breakout","title":"title_breakout"}
	},
	"trial": {
		"available":true, "name":"精英试炼",
		"desc":"完成五波精英攻势，并击败第五波后出现的最终 Boss。",
		"objective":"依次完成五波精英攻势（每波敌人数递增），击败最终 Boss。",
		"failure":"玩家死亡；无独立时间限制。",
		"time":-1.0, "waves":5, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"waves",
		"pool":"",
		"rating":{
			"bronze":[],
			"silver":[{"m":"boss_kill_time","op":">=","v":0},{"m":"boss_kill_time","op":"<=","v":180}],
			"gold":[{"m":"boss_kill_time","op":">=","v":0},{"m":"boss_kill_time","op":"<=","v":120},{"m":"boss_attack_player_hits","op":"<=","v":2}]
		},
		"rewards":{"archive":"challenge_archive_trial","badge":"badge_trial","title":"title_trial"}
	},
	"machine": {
		"available":true, "name":"机械军团",
		"desc":"仅限工程师；部署召唤物并在 12 分钟内击败机械核心。",
		"objective":"工程师无法使用常规主攻击，依靠召唤物完成战斗；机械核心于 9:00 出现。",
		"failure":"玩家死亡或 12:00 倒计时结束。",
		"time":720.0, "kills":-1, "engineer_only":true, "hero_id":"engineer", "map_id":"", "map_fixed":false, "hud":"timer",
		"pool":"machine",
		"rating":{
			"bronze":[],
			"silver":[{"m":"boss_kill_time","op":">=","v":0},{"m":"boss_kill_time","op":"<=","v":120}],
			"gold":[{"m":"boss_kill_time","op":">=","v":0},{"m":"boss_kill_time","op":"<=","v":90},{"m":"hp_damage","op":"<=","v":2}]
		},
		"rewards":{"archive":"challenge_archive_machine","badge":"badge_machine","title":"title_machine"}
	},
	"phase_dodge": {
		"available":true, "name":"极限闪避",
		"desc":"相位行者专属；通过精准相位穿越积累破绽，9 分钟内击败裂隙猎手。",
		"objective":"击败 6:30 登场的裂隙猎手；精准穿越是高收益路线，不是通关硬门槛。",
		"failure":"玩家死亡或 9:00 倒计时结束。",
		"time":540.0, "boss_at":390.0, "hero_id":"phase", "map_id":"rift", "map_fixed":true, "hud":"phase",
		"pool":"phase_dodge",
		"rating":{
			"bronze":[{"m":"effective_crossings","op":">=","v":6}],
			"silver":[{"m":"effective_crossings","op":">=","v":10},{"m":"exposure_count","op":">=","v":2}],
			"gold":[{"m":"effective_crossings","op":">=","v":14},{"m":"exposure_count","op":">=","v":3},{"m":"attack_hits","op":"<=","v":2}]
		},
		"rewards":{"archive":"challenge_archive_phase_dodge","badge":"badge_phase_dodge","title":"title_phase_dodge"}
	},
	"crimson_circulation": {
		"available":true, "name":"猩红循环",
		"desc":"塞梅尔维斯专属五分钟角色解锁试炼；重建血液循环并击败无脉之核。",
		"objective":"在 5:30 倒计时结束前击败无脉之核；首次通关永久解锁塞梅尔维斯。",
		"failure":"玩家死亡，或 05:30 倒计时结束时无脉之核仍存活。",
		"time":330.0, "boss_at":200.0, "hero_id":"semmelweis", "map_id":"crimson_clinic", "map_fixed":true, "hud":"crimson",
		"pool":"crimson_circulation",
		"rating":{
			"bronze":[],
			"silver":[{"m":"crimson_nodes_activated","op":">=","v":2},{"m":"crimson_contamination_damage","op":"<=","v":8}],
			"gold":[{"m":"crimson_nodes_activated","op":">=","v":3},{"m":"crimson_boss_interrupts","op":">=","v":1},{"m":"crimson_contamination_damage","op":"<=","v":4}]
		},
		"rewards":{"archive":"challenge_archive_crimson_circulation","badge":"badge_crimson_circulation","title":"title_crimson_circulation","hero_unlock":"semmelweis"},
	},
	# ===== 1.2 两名新角色的专属解锁试炼 =====
	"winter_return": {
			"available":true, "name":"冬林归途",
			"desc":"佩施塔专属五分钟角色解锁试炼；点亮三处枯枝节点，唤起枯冠猎主。",
			"objective":"在 5:00 倒计时结束前击败枯冠猎主；首次通关永久解锁佩施塔。",
			"failure":"玩家死亡，或 05:00 倒计时结束时枯冠猎主仍存活。",
			"time":300.0, "boss_at":210.0, "hero_id":"peschta", "map_id":"winter_forest", "map_fixed":true, "hud":"trial",
			"pool":"winter_return",
			"trial":{"node_count":3,"node_label":"枯枝节点","boss_name":"枯冠猎主","boss_hp":1400.0,"boss_at":210.0,"node_spread":420.0,"node_radius":58.0,"guard_kind":"枯枝守卫","corruption_count":2,"stability_decay":0.020},
			"rating":{
				"bronze":[],
				"silver":[{"m":"trial_nodes_activated","op":">=","v":2},{"m":"trial_boss_time","op":"<=","v":90.0}],
				"gold":[{"m":"trial_nodes_activated","op":">=","v":3},{"m":"trial_boss_time","op":"<=","v":60.0}]
			},
			"rewards":{"archive":"challenge_archive_winter_return","badge":"badge_winter_return","title":"title_winter_return","hero_unlock":"peschta"}
		},
		"moonhunt": {
			"available":true, "name":"月下狩场",
			"desc":"拉普兰德专属五分钟角色解锁试炼；四段压制之后斩落狩场主宰。",
			"objective":"在 5:00 倒计时结束前击败狩场主宰；首次通关永久解锁拉普兰德。",
			"failure":"玩家死亡，或 05:00 倒计时结束时狩场主宰仍存活。",
			"time":300.0, "boss_at":180.0, "hero_id":"lappland", "map_id":"moon_hunt", "map_fixed":true, "hud":"trial",
			"pool":"moonhunt",
			"trial":{"node_count":4,"node_label":"猎场信标","boss_name":"狩场主宰","boss_hp":1500.0,"boss_at":180.0,"node_spread":440.0,"node_radius":58.0,"guard_kind":"裂面猎手","corruption_count":2,"stability_decay":0.022},
			"rating":{
				"bronze":[],
				"silver":[{"m":"trial_nodes_activated","op":">=","v":3},{"m":"trial_boss_time","op":"<=","v":90.0}],
				"gold":[{"m":"trial_nodes_activated","op":">=","v":4},{"m":"trial_boss_time","op":"<=","v":60.0}]
			},
			"rewards":{"archive":"challenge_archive_moonhunt","badge":"badge_moonhunt","title":"title_moonhunt","hero_unlock":"lappland"}
	},
	"flame_calamity": {
		"available":true, "name":"火焰灾厄",
		"desc":"爆炎术师专属；摧毁三处灾厄火种并击败烬灾之心。",
		"objective":"摧毁三处火种；7:00 烬灾之心登场，剩余火种会为其提供防护。",
		"failure":"玩家死亡或 10:00 倒计时结束。",
		"time":600.0, "boss_at":420.0, "hero_id":"mage", "map_id":"wastes", "map_fixed":true, "hud":"flame",
		"pool":"flame_calamity",
		"rating":{
			"bronze":[{"m":"fast_seeds","op":">=","v":1},{"m":"extinguish_success","op":"<=","v":2}],
			"silver":[{"m":"mid_seeds","op":">=","v":2},{"m":"extinguish_success","op":"<=","v":1}],
			"gold":[{"m":"gold_seeds","op":">=","v":3},{"m":"extinguish_success","op":"==","v":0},{"m":"env_hp","op":"<=","v":3}]
		},
		"rewards":{"archive":"challenge_archive_flame_calamity","badge":"badge_flame_calamity","title":"title_flame_calamity"}
	},
	# ===== 1.2 撤离规则变体挑战（预案 9.1 / 32.1）=====
	# 这三个变体复用限时撤离流程，通过 challenge_id 携带规则差异。
	"zero_supply": {
		"available":true, "name":"零物资撤离",
		"desc":"开局不携带额外临时补给，完成主任务并在限时内撤离。",
		"objective":"在无额外开局补给的情况下完成主任务并成功撤离。",
		"failure":"玩家死亡、超时或关键目标失败。",
		"time":900.0, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"timer",
		"pool":"",
		"extraction_variant":true, "variant":"zero_supply",
		"rating":{
			"bronze":[],
			"silver":[{"m":"extraction_time","op":"<=","v":720.0}],
			"gold":[{"m":"extraction_time","op":"<=","v":600.0},{"m":"hp_damage","op":"<=","v":3}]
		},
		"rewards":{"archive":"challenge_archive_zero_supply","badge":"badge_zero_supply","title":"title_zero_supply"}
	},
	"high_risk_recovery": {
		"available":true, "name":"高危回收",
		"desc":"精英出现频率与任务区威胁提高，高价值物资集中于高风险路线。",
		"objective":"至少带出一项高价值回收物并成功撤离。",
		"failure":"玩家死亡、超时，或未能带出任何高价值回收物。",
		"time":900.0, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"timer",
		"pool":"",
		"extraction_variant":true, "variant":"high_risk",
		"rating":{
			"bronze":[{"m":"high_value_carried","op":">=","v":1}],
			"silver":[{"m":"high_value_carried","op":">=","v":2},{"m":"elite_kills","op":">=","v":4}],
			"gold":[{"m":"high_value_carried","op":">=","v":3},{"m":"elite_kills","op":">=","v":6}]
		},
		"rewards":{"archive":"challenge_archive_high_risk_recovery","badge":"badge_high_risk_recovery","title":"title_high_risk_recovery"}
	},
	"signal_silence": {
		"available":true, "name":"信号静默",
		"desc":"关闭部分自动扫描与远距离标记；主任务、生命与危险预警保留。",
		"objective":"在信息受限的情况下完成主任务并撤离。",
		"failure":"玩家死亡、超时或任务关键目标失败。",
		"time":900.0, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"timer",
		"pool":"",
		"extraction_variant":true, "variant":"signal_silence",
		"rating":{
			"bronze":[],
			"silver":[{"m":"extraction_time","op":"<=","v":720.0}],
			"gold":[{"m":"extraction_time","op":"<=","v":600.0},{"m":"hp_damage","op":"<=","v":4}]
		},
		"rewards":{"archive":"challenge_archive_signal_silence","badge":"badge_signal_silence","title":"title_signal_silence"}
	}
}
const MAPS := {
	"industrial": {"name":"废弃工业区", "desc":"机械精英活跃；周期性危险电区。", "rule":"电区会在地面预警后短暂放电。", "color":"68758c"},
	"wastes": {"name":"灼热荒原", "desc":"灼烧地带与火焰事件；持续移动更安全。", "rule":"每隔一段时间出现灼热地带。", "color":"b66b3d", "modes":["survival","infinite","challenge"]},
	"rift": {"name":"相位遗迹", "desc":"空间裂隙改变战场位置与敌群路线。", "rule":"裂隙周期性牵引附近单位。", "color":"7863b5", "modes":["survival","infinite","challenge"]},
	"city": {"name":"失控城区", "desc":"街道被路障与监控切成碎块；巡逻密度高于工业区。", "rule":"城区街网更窄，敌人波次更密，适合短促交战。", "color":"8d7f5e", "modes":["extraction"]},
	"crimson_clinic": {"name":"猩红医疗设施", "desc":"失控的血液循环实验场。", "rule":"激活循环节点，清理血红污染并击败无脉之核。", "color":"8e354c", "modes":["challenge"]},
	"winter_forest": {"name":"冬季腐化森林", "desc":"枯木与冻土之间，旧日的守誓仍在这里徘徊。", "rule":"点亮枯枝节点，唤起枯冠猎主。", "color":"7d8f86", "modes":["challenge"]},
	"moon_hunt": {"name":"月下猎场", "desc":"月光下的开阔猎场，刃痕在空气里留下轨迹。", "rule":"撑过四段压制，斩落狩场主宰。", "color":"5f7fa8", "modes":["challenge"]}
}


## 某模式可选的地图：没写 modes 的地图对所有模式开放（工业区就是这么用的）。
static func maps_for(mode_id: String) -> Array:
	var out: Array = []
	for id in MAPS:
		var modes: Array = MAPS[id].get("modes", [])
		if modes.is_empty() or modes.has(mode_id):
			out.append(str(id))
	return out
const DIFFICULTIES := {
	"normal": {"name":"普通", "hp":1.0, "damage":1.0, "pressure":1.0},
	"hard": {"name":"困难", "hp":1.25, "damage":1.15, "pressure":1.15},
	"extreme": {"name":"极限", "hp":1.5, "damage":1.3, "pressure":1.3}
}

static func mode_ids() -> Array:
	return MODES.keys()

## Returns the upgrade pool id for a challenge, or "" when it uses the global
## character table. Keeps pool selection out of main.gd branching.
static func pool_for(challenge_id: String) -> String:
	return str(CHALLENGES.get(challenge_id, {}).get("pool", ""))

## Reward ids derive from the challenge config so a new challenge never needs a
## new branch in the reward builder.
static func reward_ids(challenge_id: String) -> Dictionary:
	return CHALLENGES.get(challenge_id, {}).get("rewards", {})

## Declarative rating tiers. Missing tiers simply cannot be reached.
static func rating_tiers(challenge_id: String) -> Dictionary:
	return CHALLENGES.get(challenge_id, {}).get("rating", {})

## Evaluates one tier's condition list against a metrics dictionary. An empty
## list means "clearing the main goal is enough".
static func tier_met(challenge_id: String, tier: String, metrics: Dictionary) -> bool:
	var spec: Array = rating_tiers(challenge_id).get(tier, [])
	if spec.is_empty():
		return rating_tiers(challenge_id).has(tier)
	for condition in spec:
		var key := str(condition.get("m", ""))
		var op := str(condition.get("op", ">="))
		var expected := float(condition.get("v", 0.0))
		# A metric the run never recorded cannot satisfy a condition. This is
		# what keeps "kill time >= 0" from passing on a challenge that never
		# involved a boss kill.
		if not metrics.has(key):
			return false
		var actual := float(metrics.get(key, 0.0))
		match op:
			">=":
				if actual < expected: return false
			"<=":
				if actual > expected: return false
			">":
				if actual <= expected: return false
			"<":
				if actual >= expected: return false
			"==":
				if not is_equal_approx(actual, expected): return false
			_:
				return false
	return true

## Highest satisfied tier, or "clear" when the main goal is done but no bonus
## condition is met. Callers still check success before using this.
static func best_tier(challenge_id: String, metrics: Dictionary) -> String:
	if tier_met(challenge_id, "gold", metrics):
		return "gold"
	if tier_met(challenge_id, "silver", metrics):
		return "silver"
	if tier_met(challenge_id, "bronze", metrics):
		return "bronze"
	return "clear"

## Every challenge must declare the parts the design doc makes mandatory, so a
## half-added challenge fails loudly in tests instead of silently misbehaving.
static func config_problems() -> Array:
	var problems: Array = []
	for id in CHALLENGES:
		var item: Dictionary = CHALLENGES[id]
		for key in ["name", "desc", "objective", "failure", "time", "hud"]:
			if not item.has(key):
				problems.append("%s missing %s" % [str(id), key])
		if not item.has("rating") or not item.has("rewards"):
			problems.append("%s missing rating/rewards" % str(id))
		if not item.has("pool"):
			problems.append("%s missing pool" % str(id))
		var tiers: Dictionary = item.get("rating", {})
		for tier in ["bronze", "silver", "gold"]:
			if not tiers.has(tier):
				problems.append("%s missing %s tier" % [str(id), tier])
		var rewards: Dictionary = item.get("rewards", {})
		for key in ["archive", "badge", "title"]:
			if str(rewards.get(key, "")) == "":
				problems.append("%s missing reward %s" % [str(id), key])
		var hero := str(item.get("hero_id", ""))
		if hero != "" and str(item.get("pool", "")) == "":
			problems.append("%s restricts a hero but has no pool" % str(id))
	return problems
