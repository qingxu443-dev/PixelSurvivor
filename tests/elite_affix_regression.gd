extends SceneTree

## 1.2 WP7 — 精英词缀回归（预案 §5.2 / §21.2）。
## 硬约束：最多两个词缀；禁配表不许通过；多个增援不许叠加；
## 同种子同词缀；奖励按威胁等级给，不按词缀数量继续加。

const EliteAffixes = preload("res://systems/elite_affixes.gd")
const Director = preload("res://systems/encounter_director.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("ELITE AFFIX FAILURE: " + label)


func _initialize() -> void:
	_catalog_and_limits()
	_forbidden_combinations()
	_roll_is_always_legal()
	_modifiers_and_reward_tier()
	_director_affix_state()

	if failures.is_empty():
		print("ELITE AFFIX REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("ELITE AFFIX REGRESSION FAILED (%d/%d)" % [failures.size(), assertions])
		for failure in failures:
			print("  - " + failure)
		quit(1)


func _catalog_and_limits() -> void:
	expect(EliteAffixes.ids().size() >= 5, "affix catalog has at least five entries")
	expect(EliteAffixes.MAX_AFFIXES == 2, "max two affixes per elite")
	expect(EliteAffixes.MAX_TIER == 3, "three threat tiers")
	expect((EliteAffixes.validate([]) as Array).is_empty(), "no affix is a legal combo")
	expect((EliteAffixes.validate(["armored"]) as Array).is_empty(), "single affix is legal")
	expect((EliteAffixes.validate(["armored", "stealth"]) as Array).is_empty(), "compatible pair is legal")
	var too_many := EliteAffixes.validate(["armored", "stealth", "reinforce"])
	expect(not too_many.is_empty(), "three affixes are rejected")
	var dup := EliteAffixes.validate(["swift", "swift"])
	expect(not dup.is_empty(), "duplicate affix is rejected")
	var unknown := EliteAffixes.validate(["nonexistent"])
	expect(not unknown.is_empty(), "unknown affix is rejected")
	for id in EliteAffixes.ids():
		expect(EliteAffixes.name_of(str(id)) != str(id), "affix has a readable name: " + str(id))
		expect(not EliteAffixes.tags_of(str(id)).is_empty(), "affix carries tags: " + str(id))


func _forbidden_combinations() -> void:
	# 预案 §21.2 的两类禁配：高机动 + 无预警爆发；隐身 + 无法反制的设施破坏。
	expect(not EliteAffixes.compatible("swift", "berserk"), "swift + berserk is forbidden")
	expect(not EliteAffixes.compatible("berserk", "swift"), "forbidden pair is order independent")
	expect(not EliteAffixes.compatible("stealth", "sabotage"), "stealth + sabotage is forbidden")
	expect(not EliteAffixes.compatible("reinforce", "reinforce"), "reinforce cannot stack with itself")
	expect(not EliteAffixes.compatible("armored", "armored"), "same affix twice is rejected")
	var report := EliteAffixes.compatibility_report()
	expect((report["failures"] as Array).is_empty(), "compatibility table self-check: " + str(report["failures"]))
	expect(int(report["checked"]) == EliteAffixes.ids().size() * EliteAffixes.ids().size(), "compatibility table checked every ordered pair")


func _roll_is_always_legal() -> void:
	var state := {"state": 12345}
	var rolls := 0
	var two_affix_rolls := 0
	var legal := true
	for _i in range(300):
		var rolled := EliteAffixes.roll(state)
		rolls += 1
		if rolled.size() > EliteAffixes.MAX_AFFIXES or rolled.is_empty():
			legal = false
			break
		if not (EliteAffixes.validate(rolled) as Array).is_empty():
			legal = false
			break
		if rolled.size() == 2:
			two_affix_rolls += 1
	expect(legal, "300 rolls all produce legal combos")
	expect(rolls == 300, "every roll returns a result")
	expect(two_affix_rolls > 0, "some rolls produce a two-affix elite")
	var again := {"state": 12345}
	var first := EliteAffixes.roll(again)
	var replay := {"state": 12345}
	var second := EliteAffixes.roll(replay)
	expect(first == second, "same state replays the same affixes")
	expect(int(again["state"]) == int(replay["state"]), "roll advances the state deterministically")


func _modifiers_and_reward_tier() -> void:
	var armored := EliteAffixes.modifiers(["armored"])
	expect(float(armored["damage_taken"]) < 1.0, "armored reduces damage taken")
	expect(float(armored["speed"]) < 1.0, "armored trades speed for protection")
	var swift := EliteAffixes.modifiers(["swift"])
	expect(float(swift["speed"]) > 1.0, "swift raises speed")
	var combo := EliteAffixes.modifiers(["armored", "swift"])
	expect(is_equal_approx(float(combo["speed"]), float(armored["speed"]) * float(swift["speed"])), "speed multipliers stack multiplicatively")
	expect(float(combo["threat"]) <= 2.6, "threat multiplier is capped")
	var reinforce := EliteAffixes.modifiers(["reinforce"])
	expect(int(reinforce["adds"]) >= 1, "reinforce brings adds")
	expect(int(EliteAffixes.modifiers(["reinforce", "swift"])["adds"]) == int(reinforce["adds"]), "only one reinforce contribution is counted")
	var sabotage := EliteAffixes.modifiers(["sabotage"])
	expect(float(sabotage["pad_pressure"]) > 0.0, "sabotage affects the pad")
	# 奖励按等级，不按词缀数量无限叠加。
	expect(EliteAffixes.tier([]) == 1, "no affix is tier 1")
	expect(EliteAffixes.tier(["armored"]) == 2, "one affix is tier 2")
	expect(EliteAffixes.tier(["armored", "swift"]) == 3, "two affixes are tier 3")
	expect(EliteAffixes.reward_multiplier([]) < EliteAffixes.reward_multiplier(["armored"]), "higher tier earns more")
	expect(EliteAffixes.reward_multiplier(["armored", "swift"]) == EliteAffixes.MAX_REWARD_MULTIPLIER, "tier 3 reward is capped")
	expect(EliteAffixes.label(["armored", "swift"]).contains("装甲外壳"), "label lists affix names")


func _director_affix_state() -> void:
	var a := Director.create("run-affix", 777)
	var b := Director.create("run-affix", 777)
	expect((a["affix_state"] as Dictionary).has("state"), "director carries affix_state")
	expect(int(a["affix_state"]["state"]) == int(b["affix_state"]["state"]), "same seed starts the same affix state")
	var state_a: Dictionary = Director.drain_affix_state(a)
	var pick_a := EliteAffixes.roll(state_a)
	a["affix_state"] = state_a
	var state_b: Dictionary = Director.drain_affix_state(b)
	var pick_b := EliteAffixes.roll(state_b)
	b["affix_state"] = state_b
	expect(pick_a == pick_b, "same seed rolls the same affixes")
	expect(int(a["affix_state"]["state"]) == int(b["affix_state"]["state"]), "affix states stay in lockstep")
	Director.dispose(a)
	expect(int(a["affix_state"]["state"]) == absi(777) + 7, "dispose resets affix state")
