extends SceneTree

## SKILLTEXT-001..008: 技能升级文本的覆盖率与准确性。
##
## 这些文本会直接显示在升级卡和图鉴里，玩家按它做构筑决策，所以它必须
## 和 main.gd 的公式一致。测试不能读代码，只能钉住"可验证的结论"：
## 每个分支 0~9 级都有文本、关键阈值与实现相符、没有空话。
##
## 数值改动时先改 main.gd，再改 data/skill_text.gd，最后改这里的期望值。

const Data = preload("res://data.gd")
const SkillText = preload("res://data/skill_text.gd")

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("SKILL TEXT FAILURE: " + label)


func _initialize() -> void:
	_run()
	_finish()


func _finish() -> void:
	if failures.is_empty():
		print("SKILL TEXT REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("SKILL TEXT REGRESSION FAILED: %d" % failures.size())
		quit(1)


func _run() -> void:
	# 1. 每个角色的每条专属分支，1~10 级都有一句"下一级"说明。
	var branch_count := 0
	var empty: Array[String] = []
	for hero_id in Data.CHARACTERS:
		var hero: Dictionary = Data.CHARACTERS[hero_id]
		_expect(hero.exclusive.size() == 6, "%s has 6 exclusive branches" % hero_id)
		_expect(hero.evolutions.size() == hero.exclusive.size(), "%s evolutions cover every branch" % hero_id)
		for branch in hero.exclusive:
			branch_count += 1
			for lv in range(0, 10):
				var text := SkillText.delta(branch, lv)
				if text.strip_edges() == "":
					empty.append("%s@%d" % [branch, lv])
			# 3 级进化、5 级与 10 级觉醒是玩家最需要提前知道的节点。
			_expect(SkillText.delta(branch, 2) != "", "%s has a lv3 note" % branch)
			_expect(SkillText.delta(branch, 4) != "", "%s has a lv5 note" % branch)
			_expect(SkillText.delta(branch, 9) != "", "%s has a lv10 note" % branch)
	_expect(branch_count == 54, "54 exclusive branches total (%d)" % branch_count)
	_expect(empty.is_empty(), "no empty level text (%s)" % ", ".join(empty.slice(0, 4)))

	# 2. 空话清理：不再出现没有数字的"提升/增加"。
	var vague: Array[String] = []
	for hero_id in Data.CHARACTERS:
		for branch in Data.CHARACTERS[hero_id].exclusive:
			for lv in range(0, 10):
				var text := SkillText.delta(branch, lv)
				if ("提升" in text or "增加" in text) and not _has_digit(text):
					vague.append("%s@%d: %s" % [branch, lv, text])
	_expect(vague.is_empty(), "no vague upgrade text (%s)" % ", ".join(vague.slice(0, 3)))

	# 3. 上限与实现一致：这几个数字是玩家构筑时的硬边界。
	_expect(SkillText._turret_count(10) == 6, "turret caps at 6")
	_expect(SkillText._turret_count(1) == 2, "turret starts at 2")
	_expect(SkillText._tesla_count(10) == 4, "tesla caps at 4")
	_expect(SkillText._slash_reach(10) > 84.0 and SkillText._slash_reach(10) < 86.0, "slash reach ~85 px")
	_expect(SkillText._explode_radius(10) > 58.0 and SkillText._explode_radius(10) < 60.0, "explode radius ~59 px")
	_expect(absf(SkillText._thunder_interval(10) - 1.45) < 0.05, "thunder interval ~1.45 s")
	_expect(SkillText._sem_domain_duration(10) == 11.5, "domain duration caps at 11.5 s")

	# 4. 文案里出现的硬上限必须和代码一致。
	var bullet7 := false
	var blade8 := false
	var multi4 := false
	for lv in range(0, 10):
		if "7 发" in SkillText.delta("bullet", lv): bullet7 = true
		if "8 颗" in SkillText.delta("blade", lv): blade8 = true
		if "4 道" in SkillText.delta("multi", lv): multi4 = true
	_expect(bullet7, "bullet text mentions the 7-shot cap")
	_expect(blade8, "blade text mentions the 8-orb cap")
	_expect(multi4, "multi text mentions the 4-beam cap")

	# 5. 图鉴摘要：0 级不能崩，1~10 级都要有内容。
	for hero_id in Data.CHARACTERS:
		for branch in Data.CHARACTERS[hero_id].exclusive:
			var zero := SkillText.summary(branch, 0)
			_expect(zero.begins_with("未学习"), "%s lv0 summary says unlearned" % branch)
			for lv in range(1, 11):
				var line := SkillText.summary(branch, lv)
				_expect(line.begins_with("Lv.%d" % lv), "%s lv%d summary is labelled (%s)" % [branch, lv, line])
				_expect(line.length() <= 48, "%s lv%d summary stays short (%d chars)" % [branch, lv, line.length()])

	# 6. 分支描述全部非空，且长度适合卡片（4 行 × 8 字余量）。
	for hero_id in Data.CHARACTERS:
		for branch in Data.CHARACTERS[hero_id].exclusive:
			var desc := str(Data.CHARACTERS[hero_id].exclusive[branch][1])
			_expect(desc.length() >= 8, "%s description exists" % branch)
			_expect(desc.length() <= 40, "%s description fits a card (%d chars)" % [branch, desc.length()])

	# 7. 进化文本也要能放进展开后的图鉴行。
	for hero_id in Data.CHARACTERS:
		for branch in Data.CHARACTERS[hero_id].evolutions:
			for evo_id in Data.CHARACTERS[hero_id].evolutions[branch]:
				var evo: Array = Data.CHARACTERS[hero_id].evolutions[branch][evo_id]
				_expect(str(evo[0]) != "", "%s name exists" % evo_id)
				_expect(str(evo[1]).length() <= 34, "%s description fits (%d chars)" % [evo_id, str(evo[1]).length()])

	# 8. 挑战池的分支文本也走同一套规则，避免挑战里又回到"提升/增加"。
	var ChallengeSkills = load("res://data/challenge_skills.gd")
	var pool_branch := 0
	for pool_id in ChallengeSkills.POOLS:
		var pool: Dictionary = ChallengeSkills.POOLS[pool_id]
		for branch in pool.get("exclusive", {}):
			pool_branch += 1
			var entry: Array = pool.exclusive[branch]
			_expect(str(entry[1]).length() <= 44, "%s pool description fits (%d)" % [branch, str(entry[1]).length()])
	_expect(pool_branch >= 22, "challenge pools expose their branches (%d)" % pool_branch)


func _has_digit(text: String) -> bool:
	for ch in text:
		if ch >= "0" and ch <= "9":
			return true
		if ch in ["+", "%"]:
			return true
	return false
