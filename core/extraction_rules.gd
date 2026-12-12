extends RefCounted

## 1.2 WP1 — 限时撤离规则的可调配置契约。
## 1.2 收尾：本常量的数值已冻结为 1.2 内容基线（FREEZE_TAG），
## 冻结口径与来源见 docs/NUMBERS_1_2_BASELINE.md 的 EXT-01~08。
## BALANCE_VERIFIED 仍为 false：基线定稿不等于实机平衡结论。

const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false
const SCHEMA_VERSION := 1

const DEFAULT_RULES := {
	"schema_version": SCHEMA_VERSION,
	"beacon_seconds": 8.0,
	"hold_seconds": 30.0,
	"countdown_seconds": 90.0,
	"hold_radius": 96.0,
	"beacon_interrupt_resets_progress": false,
	"require_main_objective_for_extraction": true,
	"allow_early_extraction": false,
	"reward_id_prefix": "extraction",
}

const DURATION_KEYS: Array = ["beacon_seconds", "hold_seconds", "countdown_seconds", "hold_radius"]
const BOOL_KEYS: Array = [
	"beacon_interrupt_resets_progress",
	"require_main_objective_for_extraction",
	"allow_early_extraction",
]


static func defaults() -> Dictionary:
	return DEFAULT_RULES.duplicate(true)


## 冻结后的配置层用本函数覆盖占位值；只接受已知键，未知键被忽略。
static func with_overrides(overrides: Dictionary) -> Dictionary:
	var rules := defaults()
	for key in rules.keys():
		if overrides.has(key):
			rules[key] = overrides[key]
	return sanitize(rules)


static func sanitize(raw: Variant) -> Dictionary:
	var rules := defaults()
	if not (raw is Dictionary):
		return rules
	var src: Dictionary = raw
	for key in DURATION_KEYS:
		if src.has(key) and (src[key] is int or src[key] is float):
			var candidate := float(src[key])
			if candidate > 0.0:
				rules[key] = candidate
	for key in BOOL_KEYS:
		if src.has(key) and src[key] is bool:
			rules[key] = src[key]
	if src.has("reward_id_prefix") and src["reward_id_prefix"] is String:
		rules["reward_id_prefix"] = src["reward_id_prefix"]
	rules["schema_version"] = SCHEMA_VERSION
	return rules


static func validate(rules: Dictionary) -> Array:
	var problems: Array = []
	if int(rules.get("schema_version", 0)) != SCHEMA_VERSION:
		problems.append("schema_version mismatch")
	for key in DURATION_KEYS:
		if float(rules.get(key, 0.0)) <= 0.0:
			problems.append("%s must be positive" % str(key))
	for key in BOOL_KEYS:
		if not (rules.get(key, false) is bool):
			problems.append("%s must be bool" % str(key))
	if str(rules.get("reward_id_prefix", "")) == "":
		problems.append("reward_id_prefix is empty")
	if bool(rules.get("allow_early_extraction", false)) and bool(rules.get("require_main_objective_for_extraction", true)):
		problems.append("early extraction conflicts with required main objective")
	return problems


## 三段时间模型的总时长占位值，仅供 HUD 布局与测试估算，不是最终数值。
static func total_window(rules: Dictionary) -> float:
	return float(rules.get("beacon_seconds", 0.0)) + float(rules.get("hold_seconds", 0.0)) + float(rules.get("countdown_seconds", 0.0))
