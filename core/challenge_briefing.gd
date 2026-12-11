extends RefCounted

## 1.2 关卡简报：为每种模式与每个挑战生成「目标 / 失败条件 / 机制 / 操作引导」。
##
## 目的（用户 2026-12-11 要求）：限时类关卡必须像《猩红循环》那样，在暂停界面
## 直接讲清楚机制和通关目标，并给出可照做的引导，避免玩家"看不出该干什么"
## 以及"机制太难根本做不到"。
##
## 简报内容全部来自数据（ModeRegistry / ExtractionRules / ChallengeFramework），
## 不在 UI 里硬编码；简报里的数字由 tests/challenge_briefing_regression.gd
## 与实际运行器常量对账，防止文案与实现漂移。

const ModeRegistry = preload("res://core/mode_registry.gd")
const ExtractionRules = preload("res://core/extraction_rules.gd")
const ChallengeFramework = preload("res://core/challenge_framework.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")

## 猩红循环：机制与难度调平后的真实数值（与 challenges/crimson_circulation_runner.gd 一致）。
const CRIMSON := {
	"node_cost": 12,
	"repair_cost": 8,
	"hold_seconds": 0.6,
	"return_interval": 6,
	"return_amount": 3,
	"return_cap": 36,
	"hazard_start": 210,
	"boss_at": 200,
	"time": 330,
}

const EXTRACTION := {
	"mechanics": [
		"1) 目标装置：地图另一侧有一台信标终端，靠近后按「交互」完成主任务。主任务未完成前撤离点不会开放。",
		"2) 撤离平台：完成任务后，撤离台亮起。站在撤离台上按「交互」启动信标。",
		"3) 信标启动：需要持续待在撤离区内，中途离开只会暂停进度，不会清零。",
		"4) 守点：信标启动后进入守点阶段，必须一直待在撤离区内；离开会中断守点。",
		"5) 全局倒计时：守点完成后进入倒计时，此时仍需留在撤离区；倒计时结束时你仍在区内才算撤离成功。",
		"6) 敌潮：撤离阶段敌人生成压力随阶段递增，但撤离区范围内永远不会刷怪，可以放心守点。",
	],
	"guidance": [
		"先清主任务再回撤离台，别在没任务时提前占位，白挨一轮怪。",
		"启动信标前先把周围的杂兵清掉，守点阶段要打 30 秒，站着不动必死。",
		"血量偏低时先绕开污染/精英圈，守点区本身安全，可以随时回位。",
		"撤离倒计时阶段不要贪输出，留在区内才算成功，打不打完怪不影响撤离。",
	],
}

const CRIMSON_BRIEFING := {
	"mechanics": [
		"1) 血液是唯一资源：命中与击杀积累血液，血液同时也是你的生命来源。",
		"2) 循环节点：地图上有三个节点，靠近并保持 %.1f 秒即可激活，首次消耗 %d 血液，节点被打破后重新激活只要 %d 血液。" % [CRIMSON["hold_seconds"], CRIMSON["node_cost"], CRIMSON["repair_cost"]],
		"3) 回流：同时激活两个节点后，每 %.0f 秒回流 %d 点血液，整局最多累计 %d 点。" % [CRIMSON["return_interval"], CRIMSON["return_amount"], CRIMSON["return_cap"]],
		"4) 节点加成：心脏提高血液获取，左血管延长领域，右血管扩大术阵。",
		"5) 血红污染：%d 秒后开始出现，地面会先给预警，注意读地面提示并走开；血红之域可以清除当前污染区。" % CRIMSON["hazard_start"],
		"6) 无脉之核：%d 秒登场，会切断节点、释放血液喷涌，并蓄力发动可被攻击打断的逆向循环；三个节点全部激活可削弱首次逆向循环。" % CRIMSON["boss_at"],
	],
	"guidance": [
		"开局先去点最近的一个节点（只要 %d 血液），能早点拿到回流和加成。" % CRIMSON["node_cost"],
		"节点被打断不用慌，重新激活只花 %d 血液，比第一次便宜一半。" % CRIMSON["repair_cost"],
		"Boss 登场前尽量把三个节点都点起来，血量低时优先补血而不是硬打。",
		"逆向循环蓄力时集中火力打断，错过一次要多打一轮血。",
		"倒计时结束前击败无脉之核即可通关并永久解锁塞梅尔维斯；失败可以随时重试。",
	],
}

const WINTER_RETURN_BRIEFING := {
	"mechanics": [
		"1) 唯一伙伴：无名旅伴是一个实体，不会分裂；守誓 / 引猎 / 猎杀三种形态共享生命与雪恨。",
		"2) 形态循环：主动技能按「守誓 → 引猎 → 猎杀」固定顺序切换，切换不重置生命也不清空雪恨。",
		"3) 承伤：守誓形态替佩施塔承担部分伤害，单次上限是伙伴最大生命的 15%，伙伴被打败会休眠。",
		"4) 雪恨：命中、承伤与完成形态循环都会积累雪恨，雪恨用于召回休眠的伙伴。",
		"5) 猎印：引猎形态可以给敌人挂猎印，猎印目标受到额外伤害；猎印不改变 Boss 的仇恨与阶段。",
		"6) 关卡目标：在 5:00 倒计时结束前击败枯冠猎主，且佩施塔存活。",
	],
	"guidance": [
		"先完成守誓形态的基础循环熟悉机制：形态切换键就是主动技能键。",
		"伙伴被打败后别急着救，用雪恨攒够再召回，召唤出来是守誓形态。",
		"引猎形态负责拉怪和挂猎印，猎杀形态负责输出，按局面选形态而不是一直切。",
		"Boss 阶段用引猎牵制、猎杀输出，别让伙伴单独站在 Boss 面前。",
		"首通永久解锁佩施塔；重复通关只记录成绩，不重复发放解锁奖励。",
	],
}

const MOONHUNT_BRIEFING := {
	"mechanics": [
		"1) 四枚浮游刃：刃会自己索敌并追击，手动指定集火目标即可让四刃同时打同一个目标。",
		"2) 刃痕：连续命中同一目标会叠刃痕，满层后伤害提升并可触发进化效果。",
		"3) 猎印：命中有几率挂上猎印，猎印目标受到额外伤害；猎印不影响 Boss 的阶段脚本。",
		"4) 月痕：命中与击杀积累月痕，月痕用于开启群刃解放。",
		"5) 群刃解放：月痕满时主动释放，四刃同时进入爆发形态，持续期间伤害与覆盖都大幅提升。",
		"6) 关卡目标：在 5:00 倒计时结束前击败狩场主宰，且拉普兰德存活。",
	],
	"guidance": [
		"开局先让四刃自动索敌清杂兵，别急着指定集火目标。",
		"遇到精英或 Boss 再指定集火，手动集火是四刃一起转火，别浪费在杂兵上。",
		"刃痕靠连续命中叠层，打断一次就重新累计，所以尽量让四刃打同一个目标。",
		"群刃解放留给 Boss 阶段，日常用普通循环攒月痕。",
		"首通永久解锁拉普兰德；重复通关只记录成绩，不重复发放解锁奖励。",
	],
}


static func _generic_challenge_briefing(challenge_id: String, definition: Dictionary) -> Dictionary:
	var mechanics: Array = []
	var guidance: Array = []
	var role := str(definition.get("hero_id", ""))
	if role != "":
		mechanics.append("限定角色：%s，其他角色无法进入本挑战。" % role)
	if bool(definition.get("map_fixed", false)):
		mechanics.append("固定地图：%s，布局与关键节点固定，可重复练习。" % str(definition.get("map_id", "")))
	var limit := float(definition.get("time", -1.0))
	if limit > 0.0:
		mechanics.append("时限：%.0f 秒（%s），超时判定失败。" % [limit, _mmss(limit)])
	if int(definition.get("kills", -1)) > 0:
		mechanics.append("击杀目标：累计击败 %d 名敌人。" % int(definition.get("kills", 0)))
	if int(definition.get("waves", 0)) > 0:
		mechanics.append("波次目标：完成 %d 波精英攻势。" % int(definition.get("waves", 0)))
	if definition.has("boss_at"):
		mechanics.append("Boss 登场：%.0f 秒（%s）。" % [float(definition.get("boss_at", 0.0)), _mmss(float(definition.get("boss_at", 0.0)))])
	mechanics.append("失败条件：%s" % str(definition.get("failure", "玩家死亡。")))
	mechanics.append("独立结算：挑战模式有独立计时、评级与纪录，不影响常规生存的进度。")
	mechanics.append("评级：达成条件即可拿到银章 / 金章评级与徽记，只做展示，不提供属性加成。")
	guidance.append("先读一遍机制与目标，再决定起手路线；目标没达成前不要贪输出。")
	guidance.append("时限关卡先确认剩余时间，必要时放弃次要目标保命。")
	guidance.append("失败不扣除任何永久进度，可立刻重试。")
	return {"mechanics": mechanics, "guidance": guidance}


static func _mmss(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


static func briefing_for(mode_id: String, challenge_id: String) -> Dictionary:
	if mode_id == "challenge" and challenge_id != "":
		var definition: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		if definition.is_empty():
			return {}
		var brief := _generic_challenge_briefing(challenge_id, definition)
		if challenge_id == "crimson_circulation":
			brief = CRIMSON_BRIEFING.duplicate(true)
			brief["objective"] = str(definition.get("objective", ""))
			brief["failure"] = str(definition.get("failure", ""))
		elif challenge_id == HeroSpec.CHALLENGE_WINTER_RETURN:
			brief = WINTER_RETURN_BRIEFING.duplicate(true)
			brief["objective"] = str(definition.get("objective", ""))
			brief["failure"] = str(definition.get("failure", ""))
		elif challenge_id == HeroSpec.CHALLENGE_MOONHUNT:
			brief = MOONHUNT_BRIEFING.duplicate(true)
			brief["objective"] = str(definition.get("objective", ""))
			brief["failure"] = str(definition.get("failure", ""))
		return {
			"title": "%s · 试炼规则" % str(definition.get("name", challenge_id)),
			"objective": str(definition.get("objective", "")),
			"failure": str(definition.get("failure", "")),
			"mechanics": brief["mechanics"],
			"guidance": brief["guidance"],
			"available": bool(definition.get("available", true)),
		}
	if mode_id == "extraction":
		var mode: Dictionary = ModeRegistry.MODES.get("extraction", {})
		var rules := ExtractionRules.defaults()
		var mechanics: Array = []
		for line in EXTRACTION["mechanics"]:
			mechanics.append(str(line))
		mechanics.append("时限参数（当前占位值）：信标 %.0f 秒，守点 %.0f 秒，全局倒计时 %.0f 秒，撤离区半径 %.0f px。" % [
			float(rules["beacon_seconds"]), float(rules["hold_seconds"]),
			float(rules["countdown_seconds"]), float(rules["hold_radius"])])
		return {
			"title": "%s · 关卡机制" % str(mode.get("name", "限时撤离")),
			"objective": "完成主任务，启动信标，守住撤离点，并在全局倒计时结束前完成撤离。",
			"failure": "玩家阵亡，或全局倒计时结束时你不在撤离区内。",
			"mechanics": mechanics,
			"guidance": EXTRACTION["guidance"].duplicate(),
			"available": true,
		}
	var mode_def: Dictionary = ModeRegistry.MODES.get(mode_id, {})
	if mode_def.is_empty():
		return {}
	var mechanics: Array = []
	var guidance: Array = []
	if mode_id == "survival":
		mechanics.append("20 分钟后进入终局，击败地图 Boss 获胜；时间耗尽未击败 Boss 判定失败。")
		mechanics.append("地图设施可消耗能量碎片换取强化，精英宝箱与藏品不受持有上限限制。")
		mechanics.append("角色专属分支每 3 级开放一次进化二选一，同一分支的两种进化在一局内互斥。")
		guidance.append("前期优先升级通用强化与专属分支，后期再补藏品。")
		guidance.append("终局前留一次清场机会，Boss 战不要在残血时开打。")
		guidance.append("没有可选藏品时会自动给 10 秒护盾兜底，不用担心空手。")
	elif mode_id == "infinite":
		mechanics.append("每 5 分钟进入一个新阶段，敌人生成压力与精英概率随阶段递增。")
		mechanics.append("没有自动的 Boss 清除条件，唯一结束方式是死亡或主动撤离。")
		mechanics.append("阶段切换时会额外刷出精英，弹药与血量要提前留好。")
		guidance.append("按当前阶段的压力安排升级顺序，不要跳过关键分支。")
		guidance.append("阶段切换前后各清一次场，别在切换瞬间被围。")
		guidance.append("主动撤离会结算为失败，但不会损失任何永久进度。")
	elif mode_id == "challenge":
		mechanics.append("挑战模式包含 %d 个独立关卡，各自拥有目标、失败条件、时限与专属规则。" % ModeRegistry.CHALLENGES.size())
		mechanics.append("每个挑战独立结算与独立评级，成绩、徽记和称号只做展示，不提供永久属性。")
		mechanics.append("部分挑战限定角色与固定地图；未解锁的角色只能通过自己的专属试炼获得。")
		guidance.append("进入关卡前先在暂停界面查看「关卡简报」，确认目标与机制再开打。")
		guidance.append("限时挑战优先完成主目标，支线目标可以放弃。")
		guidance.append("失败不会扣除永久进度，随时可以重来。")
	else:
		mechanics.append("%s" % str(mode_def.get("desc", "")))
		guidance.append("按当前阶段的压力安排升级顺序，不要跳过关键分支。")
	return {
		"title": "%s · 关卡机制" % str(mode_def.get("name", mode_id)),
		"objective": str(mode_def.get("desc", "")),
		"failure": "玩家阵亡即失败。",
		"mechanics": mechanics,
		"guidance": guidance,
		"available": true,
	}


## 尚未开放的挑战简报（两个 1.2 专属试炼已实装并转入正式关卡，此处现在为空）。
static func upcoming_challenge_briefings() -> Array:
	var out: Array = []
	var trials := ChallengeFramework.definitions()
	for challenge_id in [HeroSpec.CHALLENGE_WINTER_RETURN, HeroSpec.CHALLENGE_MOONHUNT]:
		var definition: Dictionary = trials.get(challenge_id, {})
		if definition.is_empty():
			continue
		if ModeRegistry.CHALLENGES.has(challenge_id):
			continue
		var payload := WINTER_RETURN_BRIEFING if challenge_id == HeroSpec.CHALLENGE_WINTER_RETURN else MOONHUNT_BRIEFING
		out.append({
			"challenge_id": challenge_id,
			"title": "%s · 试炼规则" % str(definition.get("display_name", challenge_id)),
			"objective": "在 5:00 倒计时结束前击败关卡首领，且角色存活；首通永久解锁该角色。",
			"failure": "玩家死亡，或 05:00 倒计时结束时首领仍存活。",
			"mechanics": payload["mechanics"],
			"guidance": payload["guidance"],
			"available": false,
		})
	return out


static func text_for(mode_id: String, challenge_id: String) -> String:
	var brief := briefing_for(mode_id, challenge_id)
	if brief.is_empty():
		return ""
	var lines: Array = []
	lines.append("【通关目标】")
	lines.append(str(brief.get("objective", "")))
	if str(brief.get("failure", "")) != "":
		lines.append("")
		lines.append("【失败条件】")
		lines.append(str(brief["failure"]))
	var mechanics: Array = brief.get("mechanics", [])
	if not mechanics.is_empty():
		lines.append("")
		lines.append("【机制详解】")
		for line in mechanics:
			lines.append(str(line))
	var guidance: Array = brief.get("guidance", [])
	if not guidance.is_empty():
		lines.append("")
		lines.append("【操作引导】")
		for line in guidance:
			lines.append("· " + str(line))
	return "\n".join(lines)


static func upcoming_texts() -> Array:
	var out: Array = []
	for brief in upcoming_challenge_briefings():
		var lines: Array = []
		lines.append("【通关目标】")
		lines.append(str(brief["objective"]))
		lines.append("")
		lines.append("【失败条件】")
		lines.append(str(brief["failure"]))
		lines.append("")
		lines.append("【机制详解】")
		for line in brief["mechanics"]:
			lines.append(str(line))
		lines.append("")
		lines.append("【操作引导】")
		for line in brief["guidance"]:
			lines.append("· " + str(line))
		out.append({"challenge_id": str(brief["challenge_id"]), "title": str(brief["title"]), "text": "\n".join(lines)})
	return out
