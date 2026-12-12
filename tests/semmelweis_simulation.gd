extends SceneTree

## 塞梅尔维斯数值模拟（非 CI 步骤）：把 systems/semmelweis_rules.gd 的规则
## 在固定假设下算成可对比的表，写入 docs/SIMMELWEIS_BALANCE_SIM.md 的数据段。
## 只做"规则自洽检查 + 量级对比"，不等同实战平衡结论。

const SemRules = preload("res://systems/semmelweis_rules.gd")

const POWER := 10.0
const MAX_HP := 100.0

func _initialize() -> void:
	var rows: Array = []
	rows.append("| 赤域等级 | 脉冲间隔(s) | 领域半径(px) | 单脉冲伤害 | 脉冲 DPS（不吃共鸣） | 领域时长(s) |")
	rows.append("|---|---|---|---|---|---|")
	for level in range(1, 11):
		var interval := SemRules.pulse_interval(level)
		var radius := SemRules.domain_radius(level, false, false, 1.0)
		var pulse := SemRules.pulse_damage(level, POWER, false, false, 0, MAX_HP, MAX_HP, false)
		var dps := pulse / maxf(interval, 0.01)
		rows.append("| %d | %.2f | %.0f | %.2f | %.2f | %.1f |" % [level, interval, radius, pulse, dps, SemRules.domain_duration(level)])

	rows.append("")
	rows.append("| 牺牲等级 | 低血(<50%)加成 | 低血终局伤害 | 满血终局伤害 | 恢复需求(次命中) |")
	rows.append("|---|---|---|---|---|")
	for level in range(1, 11):
		var low := SemRules.low_hp_multiplier(level, MAX_HP * 0.35, MAX_HP, false)
		var finale_low := SemRules.finale_damage(5, POWER, 10, level, MAX_HP * 0.35, MAX_HP, false)
		var finale_full := SemRules.finale_damage(5, POWER, 10, level, MAX_HP, MAX_HP, false)
		rows.append("| %d | +%.0f%% | %.2f | %.2f | %d |" % [level, (low - 1.0) * 100.0, finale_low, finale_full, SemRules.recovery_need(level)])

	rows.append("")
	rows.append("| 扩散等级 | 域内符文半径 | 域内符文间隔(s) | 域外符文间隔(s) | 符文伤害(域内) | 符文上限(域内) |")
	rows.append("|---|---|---|---|---|---|")
	for level in range(1, 11):
		rows.append("| %d | %.0f | %.2f | %.2f | %.2f | %d |" % [
			level,
			SemRules.rune_radius(level, true, 1.0),
			SemRules.rune_interval(level, true),
			SemRules.rune_interval(level, false),
			SemRules.rune_damage(level, POWER, true),
			SemRules.rune_cap(level, true),
		])

	rows.append("")
	rows.append("| 循环等级 | 命中回血 | 命中冷却(s) | 击杀回血(普通/精英) | 血倍率 |")
	rows.append("|---|---|---|---|---|")
	for level in range(1, 11):
		rows.append("| %d | %.2f | %.2f | %.2f / %.2f | %.2f |" % [
			level,
			SemRules.hit_blood(level, false),
			SemRules.hit_cooldown(level, false),
			SemRules.kill_blood("normal", level, false),
			SemRules.kill_blood("elite", level, false),
			SemRules.blood_multiplier(level),
		])

	var problems: Array = SemRules.validate()
	print("SEM SIM VALIDATE: ", "OK" if problems.is_empty() else str(problems))
	for line in rows:
		print(line)
	print("SEM SIM DONE")
	quit(0)
