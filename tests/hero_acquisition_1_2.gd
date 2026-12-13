extends SceneTree

## batch 25：真实获取链路审计（不只构造效果）。
## 用玩家实际会走的 level_up() → show_cards() → choose() 链路，把佩施塔与
## 拉普兰德的 6 条分支各升到 3 级，再从真实候选里选中进化卡，证明 24 条进化
## 都能被“玩家”拿到、能写进 skills、能同步进战斗状态，并且升级卡结构没被破坏。
## 最后做一次存档往返：进化记录、角色解锁、挑战进度必须落盘且可读回。

const Data = preload("res://data.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const SaveManager = preload("res://systems/save_manager.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const LapplandBlades = preload("res://systems/lappland_blades.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO ACQUISITION FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	await _audit_hero("peschta")
	await _audit_hero("lappland")
	await _audit_save_roundtrip()

	game.free()
	if failures.is_empty():
		print("HERO ACQUISITION REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO ACQUISITION REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _boot(hero: String) -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty():
		profile = {"schema_version": 2, "settings": {"sfx": false}, "unlocks": {"heroes": []},
			"codex": {}, "achievements": [], "stats": {}}
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero): heroes.append(hero)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("choosing", false)
	game.set("choose_delay", 0.0)
	game.set("skills", {})
	var enemies: Array = game.get("enemies")
	enemies.clear()


func _cards() -> Array:
	return game.get("cards") as Array


func _offer_by_id(id: String) -> Dictionary:
	for card in _cards():
		if str(card.get("id", "")) == id:
			return card
	return {}


func _find_evolution_card(branch: String, evolutions: Dictionary) -> Dictionary:
	var choices: Dictionary = evolutions.get(branch, {})
	for card in _cards():
		var card_id := str(card.get("id", ""))
		if choices.has(card_id) and not (game.get("skills") as Dictionary).has(card_id):
			return card
	return {}


func _find_branch_card(branch: String, exclusive: Dictionary) -> Dictionary:
	for card in _cards():
		var card_id := str(card.get("id", ""))
		if exclusive.has(card_id):
			return card
		if HeroSpec.node_branch(card_id) == branch:
			return card
	return {}


func _find_common_card() -> Dictionary:
	for card in _cards():
		if str(card.get("tag", "")) == "通用强化":
			return card
	return {}


## 用真实升级链路把一条分支推到 3 级，再从真实候选里二选一。
## 返回 {"taken": 选中项, "offered": 同屏出现过的全部选项}。
func _acquire_branch(hero: String, branch: String, evolutions: Dictionary, exclusive: Dictionary) -> Dictionary:
	var choices: Dictionary = evolutions.get(branch, {})
	var guard := 0
	while guard < 80:
		guard += 1
		game.set("xp", 999999.0)
		game.call("level_up")
		game.set("choose_delay", 0.0)
		var cards := _cards()
		expect(cards.size() == 5, "%s always offers five cards while acquiring %s" % [hero, branch])
		var offered: Array[String] = []
		for card in cards:
			var card_id := str(card.get("id", ""))
			if choices.has(card_id) and not bool((game.get("skills") as Dictionary).has(card_id)):
				offered.append(card_id)
		if not offered.is_empty():
			# 同分支两条进化必须并排出现，玩家才能二选一。
			expect(offered.size() == 2, "%s: branch %s offers both evolutions side by side" % [hero, branch])
			var evo_card := _find_evolution_card(branch, evolutions)
			var evo_id := str(evo_card.get("id", ""))
			var level_before := int(game.call("lv", branch))
			game.call("choose", evo_card)
			expect(bool((game.get("skills") as Dictionary).has(evo_id)), "%s: choosing the real card grants %s" % [hero, evo_id])
			expect(int(game.call("lv", evo_id)) == 1, "%s: %s is recorded as owned" % [hero, evo_id])
			expect(int(game.call("lv", branch)) == level_before, "%s: evolution does not raise %s branch level" % [hero, branch])
			print("ACQUISITION: %s branch=%s offered=%s taken=%s at run level %d" % [hero, branch, str(offered), evo_id, int(game.get("level"))])
			return {"taken": evo_id, "offered": offered}
		if int(game.call("lv", branch)) < 3:
			var branch_card := _find_branch_card(branch, exclusive)
			if not branch_card.is_empty():
				game.call("choose", branch_card)
				continue
		var common := _find_common_card()
		expect(not common.is_empty(), "%s: a common card exists to keep leveling" % hero)
		if common.is_empty():
			return {}
		game.call("choose", common)
	expect(false, "%s: branch %s never offered its evolution" % [hero, branch])
	return {}


func _audit_hero(hero: String) -> void:
	_boot(hero)
	var character: Dictionary = Data.CHARACTERS[hero]
	var exclusive: Dictionary = character["exclusive"]
	var evolutions: Dictionary = character["evolutions"]
	var taken: Array[String] = []
	var offered_total: Array[String] = []
	for branch in evolutions.keys():
		var result := _acquire_branch(hero, str(branch), evolutions, exclusive)
		if not result.is_empty():
			taken.append(str(result["taken"]))
			for evo_id in (result["offered"] as Array):
				if not offered_total.has(str(evo_id)): offered_total.append(str(evo_id))
	expect(int(game.call("lv", str(evolutions.keys()[0]))) >= 3, "%s: branch leveling uses the real pipeline" % hero)
	# 单局规则：每个分支只能二选一，所以本局入手 6 条；12 条必须都真实出现在候选里。
	expect(taken.size() == 6, "%s: one evolution per branch is taken in a run (got %d)" % [hero, taken.size()])
	expect(offered_total.size() == 12, "%s: all twelve evolutions really appear in offers (got %d)" % [hero, offered_total.size()])

	# 已选分支不会再刷出另一条进化：互斥由真实抽取链路保证，不是只写在数据里。
	for i in 6:
		game.set("xp", 999999.0)
		game.call("level_up")
		game.set("choose_delay", 0.0)
		for card in _cards():
			var card_id := str(card.get("id", ""))
			var duplicate := false
			for branch in evolutions.keys():
				if (evolutions[branch] as Dictionary).has(card_id):
					duplicate = true
			if duplicate:
				expect(false, "%s: a second evolution from an owned branch reappears (%s)" % [hero, card_id])
		var common := _find_common_card()
		if not common.is_empty(): game.call("choose", common)

	var live: Dictionary = game.call("peschta_evolutions") if hero == "peschta" else game.call("lappland_evolutions")
	var live_count := 0
	for key in live.keys():
		if bool(live[key]): live_count += 1
	expect(live_count == 6, "%s: the live evolution table reflects the six picks" % hero)

	if hero == "peschta":
		game.call("peschta_skills", 0.016)
		var companion: Dictionary = game.get("peschta_companion")
		var state_evo: Dictionary = companion.get("evolutions", {})
		var state_count := 0
		for key in state_evo.keys():
			if bool(state_evo[key]): state_count += 1
		expect(state_count == 6, "peschta: companion state syncs every acquired evolution")
		expect(PeschtaCompanion.validate(companion).is_empty(), "peschta: companion state stays valid after acquisition")
	else:
		game.call("lappland_skills", 0.016)
		var state: Dictionary = game.get("lappland_state")
		var state_evo: Dictionary = state.get("evolutions", {})
		var state_count := 0
		for key in state_evo.keys():
			if bool(state_evo[key]): state_count += 1
		expect(state_count == 6, "lappland: blade state syncs every acquired evolution")
		expect(LapplandBlades.validate(state).is_empty(), "lappland: blade state stays valid after acquisition")


func _audit_save_roundtrip() -> void:
	# 复用上一位角色（拉普兰德）的存档态：24 条进化 + 3 级节点都在 skills 里，
	# 且 choose() 每次都会写 profile.codex.skills。
	var profile: Dictionary = game.get("profile")
	var codex: Dictionary = profile.get("codex", {})
	var seen: Array = codex.get("skills", [])
	# 每分支二选一，实际入手的是字典顺序的第一条。
	var expected := ["moonlit_combo", "deep_fracture", "blood_echo_field", "star_swarm", "eclipse_backlash", "blade_finale",
		"vow_guard_01", "lure_path_03", "thorn_hunt_03", "blood_echo_03", "nameless_vessel_03", "winter_finale_03"]
	for id in expected:
		expect(seen.has(id), "save: codex records %s picked during a real run" % id)
	# 角色解锁与挑战进度：写入 → 落盘 → 读回。
	HeroUnlocks.grant_after_trial(profile, "peschta", "challenge", "winter_return", true)
	var challenges: Dictionary = profile.get("challenge", {})
	challenges["winter_return"] = {"cleared": true, "best_time": 123.0, "rating": "gold"}
	profile["challenge"] = challenges
	# 测试进程会写真实 user://profile.json，先留底，结束前原样还原，避免污染其它套件。
	var profile_path := "user://profile.json"
	var had_profile := FileAccess.file_exists(profile_path)
	var original_text := FileAccess.get_file_as_string(profile_path) if had_profile else ""
	expect(SaveManager.save_profile(profile), "save: profile with unlock and challenge progress writes successfully")
	var loaded: Dictionary = SaveManager.load_profile()
	expect(HeroUnlocks.is_unlocked(loaded, "peschta"), "save: hero unlock survives the roundtrip")
	var loaded_seen: Array = loaded.get("codex", {}).get("skills", [])
	expect(loaded_seen.has("moonlit_combo"), "save: evolution codex entry survives the roundtrip")
	expect(loaded_seen.has("vow_guard_03"), "save: node codex entry survives the roundtrip")
	var loaded_challenge: Dictionary = loaded.get("challenge", {}).get("winter_return", {})
	expect(bool(loaded_challenge.get("cleared", false)), "save: challenge progress survives the roundtrip")
	expect(str(loaded_challenge.get("rating", "")) == "gold", "save: challenge rating survives the roundtrip")
	if had_profile:
		var restore := FileAccess.open(profile_path, FileAccess.WRITE)
		if restore != null:
			restore.store_string(original_text)
			restore.close()
	elif FileAccess.file_exists(profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
