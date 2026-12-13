extends RefCounted

## 1.2 成就系统扩展 —— 预案 9.2 / 32.2 的成就候选清单。
##
## 成就条件必须由实际游戏事件记录，不得通过 UI 文本或结算动画状态推断。
## 解锁写入幂等：重复触发不重复发奖。成就奖励以图鉴/称号/外观/档案为主，
## 不提供永久战斗属性加成。
##
## 本文件只承载「定义 + 判定纯函数」，不创建 Node、不绘制。判定输入是
## profile（永久档案）与可选的单局结果 result；返回应新解锁的成就 ID 列表。

const SCHEMA_VERSION := 1

## 全部成就定义。value 是 description 之外的机读判定所需元数据（多为空，
## 复杂条件在 _check 里按 id 分支判定）。
const DEFINITIONS := {
	# —— 既有 8 项（1.1 保留，命名不变）——
	"first_run":      {"name": "初次出击", "group": "基础"},
	"first_win":      {"name": "首次胜利", "group": "基础"},
	"hundred_kills":  {"name": "百人斩", "group": "战斗"},
	"thousand_kills": {"name": "千人斩", "group": "战斗"},
	"level_ten":      {"name": "构筑成形", "group": "构筑"},
	"first_elite":    {"name": "精英猎手", "group": "战斗"},
	"first_boss":     {"name": "终局清除", "group": "战斗"},
	"all_heroes":     {"name": "全员出战", "group": "构筑"},
	# —— 1.2 新增 11 项（预案 32.2 撤离/挑战成就）——
	"first_extraction":       {"name": "首次离区", "group": "撤离"},
	"industrial_patrol":      {"name": "工业巡检", "group": "地图"},
	"city_silence":           {"name": "城区静默", "group": "地图"},
	"high_value_recovery":    {"name": "高危回收", "group": "撤离"},
	"last_moment":            {"name": "最后一刻", "group": "撤离"},
	"rapid_action":           {"name": "快速行动", "group": "撤离"},
	"no_side_clear":          {"name": "无支线通关", "group": "撤离"},
	"full_search":            {"name": "全面搜查", "group": "探索"},
	"elite_cleanup":          {"name": "精英清理", "group": "战斗"},
	"beacon_guard":           {"name": "信标守卫", "group": "撤离"},
	"zero_supply_expert":     {"name": "零物资专家", "group": "挑战", "hidden": true},
	"high_risk_contractor":   {"name": "高危承包人", "group": "挑战"},
	"silent_operation":       {"name": "静默行动", "group": "挑战"},
	"all_rounder":            {"name": "多面手", "group": "构筑"},
	"damage_less_record":     {"name": "无损记录", "group": "撤离", "hidden": true},
	# —— 1.2 Boss 终结（撤离模式两名主题 Boss，按 boss_id 累计）——
	"furnace_overseer_kill":  {"name": "监管者终结", "group": "战斗"},
	"warden_zero_kill":       {"name": "零号终结", "group": "战斗", "hidden": true},
}


## 按组聚合，供成就界面分组展示。
static func groups() -> Dictionary:
	var out := {}
	for id in DEFINITIONS.keys():
		var g := str(DEFINITIONS[id].get("group", "其他"))
		if not out.has(g):
			out[g] = []
		(out[g] as Array).append(id)
	return out


## 校验定义完整性。
static func validate_definitions() -> Array:
	var problems: Array = []
	for id in DEFINITIONS.keys():
		var def: Dictionary = DEFINITIONS[id]
		if str(def.get("name", "")) == "":
			problems.append("%s missing name" % str(id))
		if str(def.get("group", "")) == "":
			problems.append("%s missing group" % str(id))
	return problems


## 返回「本局结束时、永久累计满足后」应新解锁的成就 ID（幂等：已解锁不重复返回）。
## profile：永久档案；result：可选单局结果字典（含 mode_id/challenge_id/map_id/
## success/kills/time/elite_kills/side_missions_done/side_missions_total/high_value_carried/
## beacon_failed/no_side_used/final_stage_extracted 等）。
static func evaluate(profile: Dictionary, result: Dictionary = {}) -> Array:
	var already: Array = profile.get("achievements", [])
	var out: Array = []
	var stats: Dictionary = profile.get("stats", {})
	# —— 累计型（不依赖单局 result）——
	if int(stats.get("runs", 0)) >= 1 and not already.has("first_run"):
		out.append("first_run")
	if int(stats.get("wins", 0)) >= 1 and not already.has("first_win"):
		out.append("first_win")
	if int(stats.get("kills", 0)) >= 100 and not already.has("hundred_kills"):
		out.append("hundred_kills")
	if int(stats.get("kills", 0)) >= 1000 and not already.has("thousand_kills"):
		out.append("thousand_kills")
	if int(stats.get("max_level", 0)) >= 10 and not already.has("level_ten"):
		out.append("level_ten")
	if int(stats.get("elite_kills", 0)) > 0 and not already.has("first_elite"):
		out.append("first_elite")
	if int(stats.get("boss_kills", 0)) > 0 and not already.has("first_boss"):
		out.append("first_boss")
	# 两名 1.2 主题 Boss：按 boss_id 累计击杀，不依赖地图或模式字段。
	var defeated: Dictionary = stats.get("bosses_defeated", {})
	if int(defeated.get("furnace_overseer", 0)) > 0 and not already.has("furnace_overseer_kill"):
		out.append("furnace_overseer_kill")
	if int(defeated.get("warden_zero_ai", 0)) > 0 and not already.has("warden_zero_kill"):
		out.append("warden_zero_kill")
	var heroes_used: Array = stats.get("heroes_used", [])
	if heroes_used.size() >= 9 and not already.has("all_heroes"):
		out.append("all_heroes")
	# —— 单局型（依赖 result）——
	if result.is_empty():
		return _dedupe(out, already)
	var success := bool(result.get("success", false))
	var mode_id := str(result.get("mode_id", ""))
	var challenge_id := str(result.get("challenge_id", ""))
	var map_id := str(result.get("map_id", ""))
	var archive: Dictionary = profile.get("codex", {})
	if success and mode_id == "extraction":
		var extraction_wins := int(archive.get("extraction_wins", 0))
		if extraction_wins >= 1 and not already.has("first_extraction"):
			out.append("first_extraction")
		if bool(result.get("final_stage_extracted", false)) and not already.has("last_moment"):
			out.append("last_moment")
		if bool(result.get("high_value_carried", false)) and not already.has("high_value_recovery"):
			out.append("high_value_recovery")
		if bool(result.get("no_side_used", false)) and not already.has("no_side_clear"):
			out.append("no_side_clear")
		if bool(result.get("all_sides_done", false)) and not already.has("full_search"):
			out.append("full_search")
		if bool(result.get("beacon_never_failed", false)) and not already.has("beacon_guard"):
			out.append("beacon_guard")
		if bool(result.get("damage_less", false)) and not already.has("damage_less_record"):
			out.append("damage_less_record")
		if bool(result.get("rapid_action", false)) and not already.has("rapid_action"):
			out.append("rapid_action")
		if map_id == "industrial" and bool(result.get("main_done", false)) and not already.has("industrial_patrol"):
			out.append("industrial_patrol")
	if int(result.get("elite_kills", 0)) >= 5 and not already.has("elite_cleanup"):
		out.append("elite_cleanup")
	# 撤离变体挑战成就
	if success and challenge_id == "zero_supply" and not already.has("zero_supply_expert"):
		out.append("zero_supply_expert")
	if success and challenge_id == "high_risk_recovery" and not already.has("high_risk_contractor"):
		out.append("high_risk_contractor")
	if success and challenge_id == "signal_silence" and not already.has("silent_operation"):
		out.append("silent_operation")
	# 多面手：每名角色至少成功撤离一次
	var heroes_extracted: Array = archive.get("heroes_extracted", [])
	if heroes_extracted.size() >= 9 and not already.has("all_rounder"):
		out.append("all_rounder")
	return _dedupe(out, already)


static func _dedupe(ids: Array, already: Array) -> Array:
	var out: Array = []
	for id in ids:
		if not already.has(id) and not out.has(id):
			out.append(str(id))
	return out
