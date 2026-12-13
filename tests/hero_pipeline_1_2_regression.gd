extends SceneTree

## 1.2 新角色战斗管线回归：证明佩施塔与拉普兰德的普攻、伙伴、浮游刃、
## 资源与形态循环都是真在跑的，而不是只把数据登记进表里。

const Data = preload("res://data.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const LapplandBlades = preload("res://systems/lappland_blades.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("HERO PIPELINE 1.2 FAILURE: " + label)


func _boot(hero: String) -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty():
		profile = {"schema_version": 2, "settings": {"sfx": false}, "unlocks": {"heroes": []}, "codex": {}, "achievements": [], "stats": {}}
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero): heroes.append(hero)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("choosing", false)


func _enemy(uid: int, at: Vector2 = Vector2(60, 60), hp: float = 1.0e6) -> Dictionary:
	return {"uid": uid, "kind": "grunt", "hp": hp, "max_life": hp, "pos": at, "size": 12.0,
		"elite": false, "boss": false, "slow_time": 0.0, "slow": 0.0, "burn_time": 0.0,
		"combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0, "shield_time": 0.0,
		"shield_hp": 0.0, "blade_cd": 0.0, "rift_cd": 0.0}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	_test_character_table()
	await _test_peschta()
	await _test_lappland()
	_test_branch_levels_are_live()

	game.free()
	if failures.is_empty():
		print("HERO PIPELINE 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO PIPELINE 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_character_table() -> void:
	_expect(Data.CHARACTERS.has("peschta"), "Peschta is in the character table")
	_expect(Data.CHARACTERS.has("lappland"), "Lappland is in the character table")
	_expect((Data.CHARACTERS["peschta"].exclusive as Dictionary).size() == 6, "Peschta has six branches")
	_expect((Data.CHARACTERS["lappland"].exclusive as Dictionary).size() == 6, "Lappland has six branches")
	_expect((Data.CHARACTERS["peschta"].evolutions as Dictionary).size() == 6, "Peschta evolutions cover every branch")
	_expect((Data.CHARACTERS["lappland"].evolutions as Dictionary).size() == 6, "Lappland evolutions cover every branch")
	# 1.1 的七名角色必须一字未动。
	for hero_id in ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis"]:
		_expect(Data.CHARACTERS.has(hero_id), "existing hero %s is intact" % hero_id)
		_expect((Data.CHARACTERS[hero_id].exclusive as Dictionary).size() == 6, "existing hero %s keeps six branches" % hero_id)


func _test_peschta() -> void:
	_boot("peschta")
	var companion: Dictionary = game.get("peschta_companion")
	_expect(not companion.is_empty(), "the companion exists at run start")
	_expect(int(companion["entity_count"]) == 1, "exactly one companion entity")
	_expect(str(companion["form"]) == "guard", "the companion starts in guard form")
	_expect(PeschtaCompanion.validate(companion).is_empty(), "the companion state validates")

	# 普攻：荆棘飞刃自动投向最近敌人。
	var enemies: Array = game.get("enemies")
	enemies.clear()
	enemies.append(_enemy(5001, Vector2(game.get("pos").x + 120.0, game.get("pos").y)))
	game.set("shots", [])
	game.call("main_attack", Vector2.RIGHT)
	var shots: Array = game.get("shots")
	var thorns := 0
	for s in shots:
		if str(s.get("source_id", "")) == "peschta_thorn":
			thorns += 1
	_expect(thorns == 1, "Peschta throws exactly one thorn blade per attack")
	if thorns == 1:
		var blade: Dictionary = shots[0]
		_expect(float(blade["amount"]) > 0.0, "the thorn blade carries damage")
		_expect(int(blade["pierce"]) == 1, "the blade has no bonus pierce without the evolution")

	# 承伤：守誓形态替玩家分担伤害，伙伴掉血并积累雪恨。
	var before_hp := int(game.get("hp"))
	var companion_hp_before := float(companion["hp"])
	game.set("invincible", 0.0)
	game.call("hurt_player", 4, "enemy_contact")
	_expect(float(companion["hp"]) < companion_hp_before, "the companion absorbs part of the damage")
	_expect(float(companion["resource"]) > 0.0, "absorbing damage grants vengeance resource")
	_expect(int(game.get("hp")) > before_hp - 4, "the player takes fewer than four points from an absorbed hit")

	# 形态循环：守誓 → 引猎 → 猎杀 → 守誓，且不重置生命与雪恨。
	var hp_snapshot := float(companion["hp"])
	var resource_snapshot := float(companion["resource"])
	var form := str(companion["form"])
	PeschtaCompanion.cycle_form(companion)
	_expect(str(companion["form"]) != form, "the companion can change form")
	_expect(float(companion["hp"]) == hp_snapshot, "changing form preserves companion hp")
	_expect(float(companion["resource"]) == resource_snapshot, "changing form preserves the resource")
	# 玩家主动指定形态：只改职责，不重置生命/雪恨；同形态与休眠形态都会被拒绝。
	var manual_hp := float(companion["hp"])
	_expect(PeschtaCompanion.set_form(companion, "hunt"), "player can set the hunt form directly")
	_expect(str(companion["form"]) == "hunt", "manual form switch lands on hunt")
	_expect(float(companion["hp"]) == manual_hp, "manual switch preserves companion hp")
	_expect(not PeschtaCompanion.set_form(companion, "hunt"), "re-selecting the same form is a no-op")
	_expect(not PeschtaCompanion.set_form(companion, "unknown"), "unknown form is rejected")
	_expect(not PeschtaCompanion.finale_ready(companion), "finale is not ready without the evolution")

	# 休眠与召回：雪恨不足不能召回，足够后召回并回到守誓形态。
	PeschtaCompanion.damage_companion(companion, 1.0e6)
	_expect(bool(companion["dormant"]) and int(companion["entity_count"]) == 0, "a lethal hit makes the companion dormant")
	_expect(not PeschtaCompanion.recall(companion), "recall fails without enough resource")
	PeschtaCompanion.add_resource(companion, 200.0)
	_expect(PeschtaCompanion.recall(companion), "recall succeeds once the resource is enough")
	_expect(int(companion["entity_count"]) == 1 and str(companion["form"]) == "guard", "recall restores exactly one entity in guard form")
	_expect(not PeschtaCompanion.recall(companion), "recall cannot be triggered twice")


func _test_lappland() -> void:
	_boot("lappland")
	var state: Dictionary = game.get("lappland_state")
	_expect(not state.is_empty(), "the blade state exists at run start")
	_expect((state["blades"] as Array).size() == 4, "Lappland has exactly four blades")
	_expect(LapplandBlades.validate(state).is_empty(), "the blade state validates")

	# 普攻：四枚刃各自投射。
	var enemies: Array = game.get("enemies")
	enemies.clear()
	enemies.append(_enemy(6001, Vector2(game.get("pos").x + 140.0, game.get("pos").y)))
	enemies.append(_enemy(6002, Vector2(game.get("pos").x + 180.0, game.get("pos").y + 60.0)))
	# R3：四刃按各自计时器出手，玩家普攻不再一次性齐射。
	for blade in state["blades"]:
		blade["timer"] = 0.0
	game.set("shots", [])
	game.call("lappland_skills", 0.05)
	var shots: Array = game.get("shots")
	var blades := 0
	for s in shots:
		if str(s.get("source_id", "")) == "lappland_blade":
			blades += 1
	_expect(blades == 4, "Lappland fires one projectile per blade (%d)" % blades)

	# 命中：叠刃痕、累积月痕。
	var before_trace := float(state["moon_trace"])
	game.call("lappland_on_hit", 0, 6001, false)
	_expect(int((state["blades"] as Array)[0]["hit_streak"]) == 1, "a blade hit stacks its streak")
	_expect(float(state["moon_trace"]) > before_trace, "a blade hit grants moon trace")

	# 群刃解放：月痕满时释放，并进入爆发窗口。
	state["moon_trace"] = float(state["moon_trace_cap"])
	_expect(LapplandBlades.start_burst(state), "the burst fires when moon trace is full")
	_expect(float(state["burst_time"]) > 0.0, "the burst opens a damage window")
	_expect(float(state["moon_trace"]) < float(state["moon_trace_cap"]), "the burst consumes moon trace")
	_expect(not LapplandBlades.start_burst(state), "the burst cannot be re-triggered while active")
	# 爆发期间单刃伤害高于常态。
	var burst_damage := LapplandBlades.blade_damage(state, 12.0)
	state["burst_time"] = 0.0
	var normal_damage := LapplandBlades.blade_damage(state, 12.0)
	_expect(burst_damage > normal_damage, "the burst raises blade damage")

	# 幻刃不产生月痕与刃痕。
	var state2: Dictionary = LapplandBlades.create({"dispersion": 3}, {"star_swarm": true})
	LapplandBlades.spawn_phantom(state2)
	var phantom_id := -1
	for blade in state2["blades"]:
		if bool(blade.get("phantom", false)):
			phantom_id = int(blade["blade_id"])
	_expect(phantom_id >= 0, "the phantom blade is created")
	var trace_before := float(state2["moon_trace"])
	var result := LapplandBlades.on_hit(state2, phantom_id, "x", false)
	_expect(float(state2["moon_trace"]) == trace_before, "a phantom blade grants no moon trace")
	_expect(int(result["streak"]) == 0, "a phantom blade grants no blade streak")


func _test_branch_levels_are_live() -> void:
	# 分支等级必须真的改变战斗数值，而不是只有文案。
	_boot("peschta")
	var companion: Dictionary = game.get("peschta_companion")
	var base_damage := PeschtaCompanion.attack_damage(companion, 12.0)
	PeschtaCompanion.sync(companion, {"thorn_hunt": 1}, {}, {"thorn_hunt_01": true})
	var raised_damage := PeschtaCompanion.attack_damage(companion, 12.0)
	_expect(raised_damage > base_damage, "thorn hunt node raises companion damage")
	var base_gain := PeschtaCompanion.resource_from_companion_damage(50.0, companion)
	PeschtaCompanion.sync(companion, {"blood_echo": 1}, {}, {"blood_echo_01": true})
	_expect(PeschtaCompanion.resource_from_companion_damage(50.0, companion) > base_gain,
		"blood echo node raises the resource per damage")
	var base_cost := PeschtaCompanion.recall_cost(companion)
	PeschtaCompanion.sync(companion, {"nameless_vessel": 1}, {}, {"nameless_vessel_02": true})
	_expect(PeschtaCompanion.recall_cost(companion) < base_cost, "nameless vessel node lowers the recall cost")

	_boot("lappland")
	var state: Dictionary = game.get("lappland_state")
	var base := LapplandBlades.blade_damage(state, 12.0)
	state["levels"]["blades"] = 5
	_expect(LapplandBlades.blade_damage(state, 12.0) > base, "blade levels raise blade damage")
	state["levels"]["moon_trace"] = 4
	_expect(LapplandBlades.moon_trace_cap(state) > 100.0, "moon trace levels raise the resource cap")
	state["levels"]["hunt_mark"] = 5
	_expect(LapplandBlades.mark_seconds(state) > 3.0, "hunt mark levels lengthen the mark")
