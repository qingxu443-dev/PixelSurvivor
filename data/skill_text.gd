extends RefCounted

const SemRules = preload("res://systems/semmelweis_rules.gd")

## 技能升级文本的唯一来源。
##
## 卡片上显示两段：`data.gd` 里的一句机制说明，加上这里算出的"下一级"增量。
## 所有数字都从 main.gd 的公式抄过来，改数值时必须同步改这里 ——
## tests/skill_text_regression.gd 会检查每个分支 1~10 级都有文本、
## 关键阈值（3 级进化、5/10 级觉醒）不落在空串上。
##
## delta(id, lv) 描述的是"从 lv 级升到 lv+1 级"实际获得的东西。
## lv 传 0 表示还没学，返回的是解锁时的效果。

static func delta(id: String, lv: int) -> String:
	var nxt := lv + 1
	match id:
		# ---------------- 爆炎术师 ----------------
		"explode":
			if nxt >= 10:
				return "爆炸半径 +2，伤害 +12%"
			return "爆炸半径 +%d，伤害 +12%%" % int(round(_explode_radius(nxt) - _explode_radius(lv)))
		"bullet":
			if nxt <= 7:
				return "火球 %d→%d 发，单发伤害 +12%%" % [maxi(lv, 1), nxt]
			return "单发伤害 +12%（已是 7 发）"
		"blade":
			if nxt <= 8:
				return "环绕火球 %d→%d 颗，伤害 +12%%" % [maxi(lv, 0), nxt]
			return "环伤 +12%（已是 8 颗）"
		"thunder":
			return "轰击间隔 %.2f→%.2fs，伤害 +12%%" % [_thunder_interval(lv), _thunder_interval(nxt)]
		"burn":
			if nxt <= 10:
				return "火海半径 +3（%d），伤害 +12%%" % int(32.0 + minf(nxt * 3.0, 30.0))
			return "火海伤害 +12%"
		"corona":
			if nxt <= 8:
				return "热浪半径 +6（%d），伤害 +12%%" % int(65.0 + minf(nxt * 6.0, 50.0))
			return "热浪伤害 +12%"
		# ---------------- 轨道狙击手 ----------------
		"charge":
			return "主炮伤害 +12%（每 5 级额外 +20%）"
		"caliber":
			return "光束宽度 +%.1f，伤害 +8%%" % (_caliber_width(nxt) - _caliber_width(lv))
		"multi":
			if nxt <= 4:
				return "副光束 %d→%d 道" % [mini(lv, 4), nxt]
			return "副光束伤害 +10%"
		"drone":
			return "僚机间隔 %.2f→%.2fs，伤害 +12%%" % [_drone_interval(lv), _drone_interval(nxt)]
		"mine":
			return "地雷伤害 +12%，上限 12 枚"
		"orbital":
			return "卫星炮伤害 +12%，每 4 秒一次"
		# ---------------- 星舰工程师 ----------------
		"turret":
			var have := _turret_count(lv)
			var want := _turret_count(nxt)
			if want > have:
				return "炮台 %d→%d 门，伤害 +12%%" % [have, want]
			return "炮台伤害 +12%"
		"smg":
			if nxt <= 4:
				return "子弹 %d→%d 发，单发伤害 +12%%" % [maxi(lv, 0), nxt]
			return "单发伤害 +12%（已是 4 发）"
		"tesla":
			var have_t := _tesla_count(lv)
			var want_t := _tesla_count(nxt)
			if want_t > have_t:
				return "电塔 %d→%d 座，电场 +4" % [have_t, want_t]
			return "电场半径 +4，伤害 +12%"
		"repair":
			return "维修间隔 -0.3s，站内持续回血"
		"drone":
			return "无人机伤害 +12%"
		"overload":
			return "过载伤害 +12%，每 4 秒触发"
		# ---------------- 引力使 ----------------
		"orb":
			if nxt <= 9:
				return "爆开半径 +4（%d），伤害 +12%%" % int(34.0 + minf(nxt * 4.0, 36.0))
			return "爆开伤害 +12%"
		"chill":
			return "减速 +4 个百分点（上限 75%%），持续 +0.2s；对减速敌人加伤 +14%%（当前 +%d%%）" % (14 * nxt)
		"well":
			if nxt <= 7:
				return "引力井半径 +7（%d），伤害 +20%%，牵引力增强" % int(55.0 + minf(nxt * 7.0, 50.0))
			return "引力井伤害 +20%"
		"ripple":
			if nxt <= 9:
				return "震波半径 +8（%d），伤害 +12%%，坍缩爆发增强" % int(90.0 + minf(nxt * 8.0, 70.0))
			return "震波伤害 +12%"
		"lance":
			return "长矛宽度 +2，伤害 +12%"
		"singularity":
			return "奇点伤害 +12%，同时牵引"
		# ---------------- 星刃卫士 ----------------
		"slash":
			return "斩击距离 +%d，伤害 +12%%" % int(round(_slash_reach(nxt) - _slash_reach(lv)))
		"drain":
			var need := maxi(42 - 2 * nxt, 22)
			return "回血所需击杀 %d→%d 次" % [maxi(42 - 2 * lv, 22), need]
		"valor":
			return "满血线以上伤害 +4 个百分点（当前 +%d%%）" % int(12 + 4 * nxt)
		"wave":
			if nxt <= 6:
				return "剑气穿透 +1（当前 %d）" % (2 + nxt)
			return "剑气伤害 +12%"
		"dash":
			return "突进伤害 +12%，每 4.5 秒一次"
		"parry":
			return "架势冷却 %.1f→%.1fs" % [_parry_cooldown(lv), _parry_cooldown(nxt)]
		# ---------------- 相位行者 ----------------
		"riftblade":
			if nxt <= 3:
				return "飞刃 %d→%d 枚" % [maxi(lv, 0) + 1, nxt + 1]
			return "飞刃伤害 +12%"
		"afterimage":
			if nxt <= 2:
				return "残影飞刃 %d→%d 道，伤害 +8%%" % [maxi(lv, 0) + 1, nxt + 1]
			return "残影飞刃伤害 +8%%（当前 +%d%%）" % (8 * nxt)
		"rift":
			return "裂隙半径 +5，伤害 +12%"
		"resonance":
			return "穿梭距离 +15，爆发伤害 +25 个百分点"
		"phase_guard":
			return "护壳时长 +0.04s（当前 %.2fs）" % (0.45 + 0.04 * nxt)
		"dimension_hunt":
			return "追猎伤害 +12%，优先标记精英与 Boss"
		# ---------------- 塞梅尔维斯 ----------------
		"coagulation":
			return SemRules.level_effect("coagulation", maxi(nxt, 1))
		"red_domain":
			return SemRules.level_effect("red_domain", maxi(nxt, 1))
		"circulation":
			return SemRules.level_effect("circulation", maxi(nxt, 1))
		"sacrifice":
			return SemRules.level_effect("sacrifice", maxi(nxt, 1))
		"spreading":
			return SemRules.level_effect("spreading", maxi(nxt, 1))
		"finale":
			return SemRules.level_effect("finale", maxi(nxt, 1))
		# ---------------- 佩施塔 ----------------
		"vow_guard":
			return "守誓承伤比例 +5 个百分点（当前 %.0f%%）" % (50.0 + 5.0 * float(nxt - 1))
		"lure_path":
			return "诱饵半径 +15 px，猎印持续 +1 秒（当前 %d px / %d 秒）" % [120 + 15 * (nxt - 1), 4 + (nxt - 1)]
		"thorn_hunt":
			return "旅伴攻击伤害 +15%%（当前 +%d%%）" % (15 * (nxt - 1))
		"blood_echo":
			return "雪恨上限 +15 点（当前 %d 点）" % (100 + 15 * (nxt - 1))
		"nameless_vessel":
			return "旅伴生命 +20%%，召回消耗 -5 点（当前消耗 %d 点）" % maxi(45 - 5 * (nxt - 1), 35)
		"winter_finale":
			return "完成形态循环额外获得 %d 点雪恨" % (6 * (nxt - 1))
		# ---------------- 拉普兰德 ----------------
		"blades":
			return "浮游刃伤害 +12%%（当前 +%d%%）" % (12 * (nxt - 1))
		"fracture":
			return "刃痕上限 +1 层（当前 %d 层）" % (3 + (nxt - 1))
		"hunt_mark":
			return "猎印触发率 +3 个百分点，持续 +0.5 秒（当前 +%d%% / %.1f 秒）" % [3 * (nxt - 1), 3.0 + 0.5 * float(nxt - 1)]
		"dispersion":
			return "群刃解放持续 +1 秒（当前 %.0f 秒）" % (6.0 + float(nxt - 1))
		"moon_trace":
			return "月痕上限 +10 点，获取 +10%%（当前上限 %d 点）" % (100 + 10 * (nxt - 1))
		"night_judgment":
			return "群刃解放结算倍率 +12%%（当前 x%.2f）" % (1.0 + 0.12 * float(nxt - 1))
	return ""


## 图鉴里展开一条分支时显示的一行，说明这一级实际在做什么。
static func summary(id: String, lv: int) -> String:
	if lv <= 0:
		return "未学习 · " + delta(id, 0)
	return "Lv.%d · %s" % [lv, _milestone_note(id, lv)]


## 里程碑说明：把"每级小加成"和"关键等级"分开，玩家不用翻十张卡。
static func _milestone_note(id: String, lv: int) -> String:
	match id:
		"explode":
			return "爆炸半径 %.0f px" % _explode_radius(lv)
		"bullet":
			return "火球 %d 发" % (mini(lv, 6) + 1)
		"blade":
			return "环绕火球 %d 颗" % mini(lv, 8)
		"thunder":
			return "每 %.2f 秒轰击 1 次" % _thunder_interval(lv)
		"burn":
			return "火海半径 %.0f px" % (32.0 + minf(lv * 3.0, 30.0))
		"corona":
			return "热浪半径 %.0f px" % (65.0 + minf(lv * 6.0, 50.0))
		"charge":
			return "主炮伤害 +%d%%" % int(round((0.12 * maxi(lv - 1, 0) + 0.2 * int(lv / 5.0)) * 100.0))
		"caliber":
			return "光束宽度 %.1f px" % _caliber_width(lv)
		"multi":
			return "副光束 %d 道" % mini(lv, 4)
		"drone":
			return "僚机每 %.2f 秒一发" % _drone_interval(lv)
		"mine":
			return "地雷伤害 +%d%%" % int(12 * (lv - 1))
		"orbital":
			return "每次 %.0f 伤害" % (5.0 * (1.0 + 0.12 * maxi(lv - 1, 0)))
		"turret":
			return "炮台 %d 门" % _turret_count(lv)
		"smg":
			return "子弹 %d 发" % (mini(lv, 3) + 1)
		"tesla":
			return "电塔 %d 座 · 电场 %.0f px" % [_tesla_count(lv), 55.0 + minf(lv * 4.0, 35.0)]
		"repair":
			return "每 %.1f 秒维修一次" % maxf(5.0 - lv * 0.3, 2.0)
		"overload":
			return "每 4 秒一次协同打击"
		"orb":
			return "爆开半径 %.0f px" % (34.0 + minf(lv * 4.0, 36.0))
		"chill":
			return "减速 +%d%%，对减速敌人 +%d%% 伤害" % [int(4 * lv), 14 * lv]
		"well":
			return "引力井半径 %.0f px" % (55.0 + minf(lv * 7.0, 50.0))
		"ripple":
			return "震波半径 %.0f px" % (90.0 + minf(lv * 8.0, 70.0))
		"lance":
			return "长矛宽度 %d px" % (12 + lv * 2)
		"singularity":
			return "每 7 秒牵引并灼烧 1 个目标"
		"slash":
			return "斩击距离 %.0f px" % _slash_reach(lv)
		"drain":
			return "每 %d 次击杀回 1 血" % maxi(42 - 2 * lv, 22)
		"valor":
			return "高血伤害 +%d%%" % int(12 + 4 * lv)
		"wave":
			return "剑气穿透 %d" % (2 + mini(lv, 6))
		"dash":
			return "每 4.5 秒突进一次"
		"parry":
			return "架势冷却 %.1f 秒" % _parry_cooldown(lv)
		"riftblade":
			return "飞刃 %d 枚" % (mini(lv, 2) + 1)
		"afterimage":
			return "残影 %d 道 · 飞刃 +%d%%" % [mini(lv, 2) + 1, 8 * lv]
		"rift":
			return "裂隙半径 %.0f px" % (54.0 + lv * 4.0)
		"resonance":
			return "穿梭 %.0f px · 爆发 +%d%%" % [180.0 + 15.0 * lv, int(25 * lv)]
		"phase_guard":
			return "护壳 %.2f 秒" % (0.45 + 0.04 * lv)
		"dimension_hunt":
			return "标记 4.5 秒 · 处决 %.0f" % (2.0 * (1.0 + 0.12 * maxi(lv - 1, 0)))
		"coagulation":
			return "飞弹 %.2f× · 穿透 %d" % [SemRules.branch_mult(lv, 1.0), 3 if lv >= 3 else 2]
		"red_domain":
			return "半径 %.0f px · %.1f 秒 · 脉冲 %.2f×" % [SemRules.domain_radius(lv, false, false), SemRules.domain_duration(lv),
				SemRules.branch_mult(lv, 1.0) * SemRules.PULSE_COEFF]
		"circulation":
			return "命中 %d Blood / %.2fs · 收益 +%d%%（不治疗）" % [int(SemRules.hit_blood(lv, false)), SemRules.hit_cooldown(lv, false),
				int(round((SemRules.blood_multiplier(lv) - 1.0) * 100.0))]
		"sacrifice":
			return "HP≤50%% 增伤 +%d%% · 恢复 %d 杀" % [int(round((SemRules.LOW_HP_BONUS[maxi(lv, 1) - 1]) * 100.0)), SemRules.recovery_need(lv)]
		"spreading":
			return "术阵 %.0f px · 上限 %d · 共鸣 %.0f%%" % [SemRules.rune_radius(lv, true), SemRules.rune_cap(lv, true),
				100.0 * float(SemRules.RESONANCE_CAP[maxi(lv, 1) - 1])]
		"finale":
			return "爆发 %.2f× · 半径 %.0f px" % [SemRules.branch_mult(lv, 1.0) * SemRules.FINALE_COEFF, SemRules.finale_radius(lv)]
		# ---------------- 佩施塔 ----------------
		"vow_guard":
			return "守誓承伤 %.0f%%" % (50.0 + 5.0 * float(maxi(lv - 1, 0)))
		"lure_path":
			return "诱饵半径 %d px" % (120 + 15 * maxi(lv - 1, 0))
		"thorn_hunt":
			return "旅伴攻击 +%d%%" % (15 * maxi(lv - 1, 0))
		"blood_echo":
			return "雪恨上限 %d 点" % (100 + 15 * maxi(lv - 1, 0))
		"nameless_vessel":
			return "召回消耗 %d 点" % maxi(45 - 5 * maxi(lv - 1, 0), 35)
		"winter_finale":
			return "循环奖励 %d 雪恨" % (6 * maxi(lv - 1, 0))
		# ---------------- 拉普兰德 ----------------
		"blades":
			return "浮游刃伤害 +%d%%" % (12 * maxi(lv - 1, 0))
		"fracture":
			return "刃痕上限 %d 层" % (3 + maxi(lv - 1, 0))
		"hunt_mark":
			return "猎印 +%.0f%% / %.1f 秒" % [10.0 + 3.0 * float(maxi(lv - 1, 0)), 3.0 + 0.5 * float(maxi(lv - 1, 0))]
		"dispersion":
			return "群刃解放 %.0f 秒" % (6.0 + float(maxi(lv - 1, 0)))
		"moon_trace":
			return "月痕上限 %d 点" % (100 + 10 * maxi(lv - 1, 0))
		"night_judgment":
			return "爆发结算 x%.2f" % (1.0 + 0.12 * float(maxi(lv - 1, 0)))
	return ""


# ---- 与 main.gd 公式一一对应的辅助函数 -------------------------------------

static func _explode_radius(lv: int) -> float:
	var n := float(lv)
	return 22.0 + 55.0 * n / (n + 5.0)

static func _thunder_interval(lv: int) -> float:
	if lv <= 0:
		return 2.4
	var n := float(lv)
	return 2.4 - 1.5 * n / (n + 6.0)

static func _caliber_width(lv: int) -> float:
	var c := float(lv)
	return 8.0 + 24.0 * c / (c + 6.0)

static func _drone_interval(lv: int) -> float:
	if lv <= 0:
		return 1.8
	var n := float(lv)
	return 1.8 - 0.9 * n / (n + 6.0)

static func _turret_count(lv: int) -> int:
	return 1 + mini(int((lv + 1) / 2.0), 5)

static func _tesla_count(lv: int) -> int:
	return 1 + mini(int(lv / 3.0), 3)

static func _slash_reach(lv: int) -> float:
	var n := float(lv)
	return 58.0 + 40.0 * n / (n + 5.0)

static func _sem_domain_radius(lv: int) -> float:
	var mult := 1.0
	if lv >= 2: mult += 0.08
	if lv >= 4: mult += 0.08
	if lv >= 7: mult += 0.08
	return 145.0 * mult

static func _sem_domain_duration(lv: int) -> float:
	var total := 8.5
	if lv >= 5: total += 1.0
	if lv >= 8: total += 1.0
	if lv >= 10: total += 1.0
	return total

static func _sem_hit_cd(lv: int) -> float:
	if lv >= 9: return 0.46
	if lv >= 6: return 0.52
	return 0.60

static func _sem_recover_need(lv: int) -> int:
	if lv >= 8: return 8
	if lv >= 4: return 10
	return 12

static func _sem_low_hp_pct(lv: int) -> int:
	var bonus := 0.02 * float(lv)
	if lv >= 2: bonus += 0.06
	if lv >= 6: bonus += 0.04
	return int(round(bonus * 100.0))

static func _parry_cooldown(lv: int) -> float:
	return maxf(8.0 - 0.5 * float(lv), 3.0)
