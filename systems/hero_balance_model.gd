extends RefCounted

## 1.2 角色数值平衡模型。
##
## 用仓库**真实公式**复算九名角色的理论输出，判断新角色是否偏弱：
##   power() = 12 × (1 + 0.10 × min(通用伤害等级, 5))
##   bp(分支) = power() × (1 + 0.12 × (n-1) + 0.20 × floor(n/5))
##   普攻间隔与伤害系数取自 main.gd:main_attack() / attack()。
##
## 两个指标：
##   single_dps —— 所有伤害打在同一个目标上的持续 DPS（衡量单体压制）；
##   spread_dps —— 一轮内分散到多个目标的总 DPS（衡量清群与覆盖）。
## 数值全部为 PLACEHOLDER，DEC 冻结与实机验证前不得当最终值。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")

const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false
const POWER_BASE := 12.0
const DAMAGE_STEP := 0.10
const DAMAGE_CAP := 5
const BP_STEP := 0.12
const BP_AWAKEN := 0.20

## 既有七名角色：间隔、伤害系数、每轮命中目标数。
## 系数与 main.gd 的 main_attack() 保持一致，1 级时 bp 分支等级为 0。
const EXISTING := {
	"mage": {"interval": 0.65, "coefficient": 1.00, "branch": "bullet", "targets": 3},
	"sniper": {"interval": 1.50, "coefficient": 4.00, "branch": "charge", "targets": 1},
	"engineer": {"interval": 0.28, "coefficient": 0.55, "branch": "smg", "targets": 2},
	"warden": {"interval": 0.90, "coefficient": 0.68, "branch": "orb", "targets": 2},
	"knight": {"interval": 0.82, "coefficient": 2.20, "branch": "slash", "targets": 1},
	"phase": {"interval": 0.85, "coefficient": 0.92, "branch": "riftblade", "targets": 1},
	"semmelweis": {"interval": 0.90, "coefficient": 1.00, "branch": "coagulation", "targets": 2},
}


static func power(damage_level: int = 0) -> float:
	return POWER_BASE * (1.0 + DAMAGE_STEP * float(mini(damage_level, DAMAGE_CAP)))


static func bp(branch_level: int, damage_level: int = 0) -> float:
	var n := maxi(branch_level, 0)
	return power(damage_level) * (1.0 + BP_STEP * float(maxi(n - 1, 0)) + BP_AWAKEN * float(int(n / 5)))


static func _entry(entry: Dictionary, damage_level: int, branch_level: int) -> Dictionary:
	var interval := float(entry["interval"])
	var per_cycle := bp(branch_level, damage_level) * float(entry["coefficient"])
	var targets := maxi(int(entry["targets"]), 1)
	return {
		"single_dps": per_cycle / maxf(interval, 0.01),
		"spread_dps": per_cycle * float(targets) / maxf(interval, 0.01),
		"interval": interval,
		"targets": targets,
	}


## 一名角色的理论输出。level: 分支等级；damage_level: 通用伤害强化等级。
static func evaluate(hero_id: String, level: int = 0, damage_level: int = 0) -> Dictionary:
	if EXISTING.has(hero_id):
		return _entry(EXISTING[hero_id], damage_level, level)
	var balance: Dictionary = HeroSpec.BALANCE.get(hero_id, {})
	if balance.is_empty():
		return {}
	if hero_id == HeroSpec.PESCHTA_ID:
		var base := bp(level, damage_level) * float(balance["attack_coefficient"])
		var companion := bp(level, damage_level) * float(balance["companion_attack_coefficient"])
		var interval := float(balance["attack_interval"])
		var companion_interval := float(balance["companion_attack_interval"])
		var marked := base * (1.0 + float(balance["mark_bonus"]))
		return {
			"single_dps": base / interval + companion / companion_interval,
			"spread_dps": base / interval + companion / companion_interval,
			"interval": interval,
			"targets": 1,
			"base_dps": base / interval,
			"companion_dps": companion / companion_interval,
			"marked_dps": marked / interval,
		}
	if hero_id == HeroSpec.LAPPLAND_ID:
		var blades := int(balance["blade_count"])
		var coefficient := float(balance["blade_coefficient"])
		var interval := float(balance["attack_interval"])
		# 四枚刃是四发独立弹体，每发各打一个目标：一轮总伤害 = bp × 系数 × 刃数。
		# 全部集中在一个目标时每目标伤害最高，分散时每目标伤害被摊薄，
		# 但**总输出不变**，所以 single 与 spread 的总 DPS 相同。
		var per_cycle := bp(level, damage_level) * coefficient * float(blades)
		var burst_per_cycle := bp(level, damage_level) * float(balance["burst_coefficient"]) * float(blades)
		var burst_interval := float(balance["burst_interval"])
		var total := per_cycle / maxf(interval, 0.01)
		return {
			"single_dps": total,
			"spread_dps": total,
			"per_target_dps": total / float(blades),
			"interval": interval,
			"targets": blades,
			"base_dps": total,
			"burst_dps": burst_per_cycle / maxf(burst_interval, 0.01),
		}
	return {}


## 既有七名角色的数值区间，用于判断新角色是否落在同档。
static func existing_band(metric: String = "single_dps") -> Dictionary:
	var values: Array = []
	for hero_id in EXISTING:
		values.append(float(evaluate(hero_id).get(metric, 0.0)))
	values.sort()
	var total := 0.0
	for v in values:
		total += float(v)
	return {
		"min": float(values[0]),
		"max": float(values[values.size() - 1]),
		"median": float(values[int(values.size() / 2)]),
		"mean": total / float(values.size()),
		"count": values.size(),
	}


static func table() -> Dictionary:
	var out: Dictionary = {}
	for hero_id in EXISTING:
		out[hero_id] = evaluate(hero_id)
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		out[hero_id] = evaluate(hero_id)
	return out


## 新角色不得弱于既有角色的下沿，也不得高于上沿的 1.35 倍（避免新角色超模）。
static func validate() -> Array:
	var problems: Array = []
	var band := existing_band("single_dps")
	var spread_band := existing_band("spread_dps")
	for hero_id in [HeroSpec.PESCHTA_ID, HeroSpec.LAPPLAND_ID]:
		var result := evaluate(hero_id)
		if result.is_empty():
			problems.append("%s has no balance model" % str(hero_id))
			continue
		var single := float(result["single_dps"])
		var spread := float(result["spread_dps"])
		if single < float(band["min"]):
			problems.append("%s single-target dps %.2f is below the existing minimum %.2f" % [str(hero_id), single, float(band["min"])])
		if single > float(band["max"]) * 1.35:
			problems.append("%s single-target dps %.2f overshoots the existing maximum" % [str(hero_id), single])
		if spread < float(spread_band["min"]):
			problems.append("%s spread dps %.2f is below the existing minimum %.2f" % [str(hero_id), spread, float(spread_band["min"])])
		if spread > float(spread_band["max"]) * 1.35:
			problems.append("%s spread dps %.2f overshoots the existing maximum" % [str(hero_id), spread])
	return problems
