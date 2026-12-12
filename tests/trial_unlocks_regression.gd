extends SceneTree

## 1.2 专属试炼与解锁回归。
## 校验《冬林归途》《月下狩场》可玩、首通解锁、试炼解锁规则回到原设计，
## 并且未解锁角色只在自己的试炼里可用。

const ModeRegistry = preload("res://core/mode_registry.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const TrialRunner = preload("res://challenges/trial_runner.gd")
const Briefing = preload("res://core/challenge_briefing.gd")
const SaveManager = preload("res://systems/save_manager.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("TRIAL UNLOCK FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	_test_registry()
	_test_unlock_policy()
	_test_locked_card_routing()
	await _test_trial_runner()
	await _test_winter_return_flow()
	await _test_moonhunt_flow()

	game.free()
	if failures.is_empty():
		print("TRIAL UNLOCK REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("TRIAL UNLOCK REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_registry() -> void:
	expect(ModeRegistry.CHALLENGES.size() == 11, "eleven challenges are registered (8 base + 3 extraction variants)")
	for challenge_id in ["winter_return", "moonhunt"]:
		expect(ModeRegistry.CHALLENGES.has(challenge_id), "trial %s is registered" % challenge_id)
		var entry: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		expect(str(entry.get("hero_id", "")) != "", "trial %s forces a hero" % challenge_id)
		expect(float(entry.get("time", 0.0)) > 0.0, "trial %s has a time limit" % challenge_id)
		expect((entry.get("trial", {}) as Dictionary).size() >= 5, "trial %s carries its node and boss parameters" % challenge_id)
		expect(ModeRegistry.MAPS.has(str(entry.get("map_id", ""))), "trial %s uses a registered map" % challenge_id)
	expect(HeroUnlocks.trial_for("peschta") == "winter_return", "Peschta unlocks through winter return")
	expect(HeroUnlocks.trial_for("lappland") == "moonhunt", "Lappland unlocks through moon hunt")
	expect(HeroUnlocks.trial_for("semmelweis") == "crimson_circulation", "Semmelweis still unlocks through the crimson trial")


func _test_unlock_policy() -> void:
	var profile: Dictionary = {"unlocks": {"heroes": ["mage"]}}
	expect(not HeroUnlocks.is_unlocked(profile, "peschta"), "Peschta starts locked")
	expect(not HeroUnlocks.can_use(profile, "peschta", "survival", ""), "a locked hero cannot be used in survival")
	expect(not HeroUnlocks.can_use(profile, "peschta", "challenge", "moonhunt"), "a locked hero cannot be used in another trial")
	expect(HeroUnlocks.can_use(profile, "peschta", "challenge", "winter_return"), "a locked hero is usable inside its own trial")
	expect(not HeroUnlocks.grant_after_trial(profile, "peschta", "challenge", "winter_return", false), "a failed trial grants nothing")
	expect(not HeroUnlocks.is_unlocked(profile, "peschta"), "a failed trial leaves the hero locked")
	expect(HeroUnlocks.grant_after_trial(profile, "peschta", "challenge", "winter_return", true), "a cleared trial unlocks the hero")
	expect(HeroUnlocks.is_unlocked(profile, "peschta"), "the hero is permanently unlocked after the trial")
	expect(HeroUnlocks.can_use(profile, "peschta", "survival", ""), "an unlocked hero can be used anywhere")
	expect(not HeroUnlocks.grant_after_trial(profile, "lappland", "challenge", "winter_return", true), "clearing another trial grants nothing")
	expect(not HeroUnlocks.grant_after_trial(profile, "mage", "challenge", "winter_return", true), "non-trial heroes are never granted")
	expect(HeroUnlocks.has_successful_trial_record({"challenge_best": {"winter_return:normal:v2": {"success": true}}}, "winter_return"),
		"a stored trial record is detected")
	expect(not HeroUnlocks.has_successful_trial_record({"challenge_best": {"winter_return:normal:v2": {"success": false}}}, "winter_return"),
		"a failed trial record is not counted")


## 锁定卡片必须按角色 ID 找到自己的试炼（曾只写死塞梅尔维斯，另两名角色点了没反应）。
func _test_locked_card_routing() -> void:
	game.set("profile", SaveManager.defaults())
	game.set("mode_id", "survival")
	game.set("challenge_id", "")
	game.set("hero", "mage")
	game.call("show_heroes")
	var locked_cards := {}
	for card in game.get("cards"):
		locked_cards[str(card.get("id", ""))] = card
	expect(locked_cards.has("hero_locked:peschta"), "locked Peschta gets a locked card")
	expect(locked_cards.has("hero_locked:lappland"), "locked Lappland gets a locked card")
	var peschta_desc := str((locked_cards.get("hero_locked:peschta", {}) as Dictionary).get("desc", ""))
	var lappland_desc := str((locked_cards.get("hero_locked:lappland", {}) as Dictionary).get("desc", ""))
	expect(peschta_desc.contains("冬林归途"), "Peschta's locked card names its own trial")
	expect(lappland_desc.contains("月下狩场"), "Lappland's locked card names its own trial")

	game.call("choose", {"id":"hero_locked:peschta"})
	expect(str(game.get("mode_id")) == "challenge", "Peschta's locked card switches to challenge mode")
	expect(str(game.get("challenge_id")) == "winter_return", "Peschta's locked card opens the winter return trial")

	game.set("mode_id", "survival")
	game.set("challenge_id", "")
	game.call("show_heroes")
	game.call("choose", {"id":"hero_locked:lappland"})
	expect(str(game.get("challenge_id")) == "moonhunt", "Lappland's locked card opens the moon hunt trial")

	# 直接进局受阻时的提示也必须按角色取值，不能固定写塞梅尔维斯。
	game.set("profile", SaveManager.defaults())
	game.set("mode_id", "survival")
	game.set("challenge_id", "")
	game.set("hero", "peschta")
	game.call("start_new_run")
	var notice := str(game.get("message"))
	expect(notice.contains("佩施塔"), "the redirect notice names Peschta")
	expect(notice.contains("冬林归途"), "the redirect notice names Peschta's trial")
	expect(not notice.contains("塞梅尔维斯"), "the redirect notice is not hardcoded to Semmelweis")
	expect(str(game.get("challenge_id")) == "winter_return", "a locked Peschta is redirected to its own trial")


func _test_trial_runner() -> void:
	var state := TrialRunner.create("winter_return", "peschta", {"node_count": 3, "boss_name": "枯冠猎主", "boss_at": 210.0, "guard_enabled": false})
	expect(TrialRunner.validate(state).is_empty(), "a fresh trial validates")
	TrialRunner.place_nodes(state, Vector2(800, 600))
	expect((state["nodes"] as Array).size() == 3, "three nodes are placed")
	expect(TrialRunner.nearest_node(state, Vector2(800, 600), 58.0) == -1, "no node is in range at the centre")
	var first_node: Dictionary = state["nodes"][0]
	var result := TrialRunner.activate_node(state, str(first_node["id"]))
	expect(bool(result["activated"]), "the node activates")
	expect(int(result["count"]) == 1, "the activation counter advances")
	var again := TrialRunner.activate_node(state, str(first_node["id"]))
	expect(not bool(again["activated"]), "the same node cannot be activated twice")
	expect(int(again["count"]) == 1, "the counter is idempotent")
	expect(not TrialRunner.all_active(state), "one node is not enough")
	for node in state["nodes"]:
		TrialRunner.activate_node(state, str(node["id"]))
	expect(TrialRunner.all_active(state), "all nodes active unlocks the boss")
	var events := TrialRunner.tick(state, 0.016, 10.0)
	expect(events.has("boss_ready"), "the boss is summoned once every node is lit")
	expect(TrialRunner.tick(state, 0.016, 10.0).is_empty(), "the boss is not summoned twice")
	var late := TrialRunner.create("moonhunt", "lappland", {"node_count": 2, "boss_name": "狩场主宰", "boss_at": 180.0, "guard_enabled": false})
	expect(TrialRunner.tick(late, 0.016, 200.0).has("boss_ready"), "the boss appears at the fallback time even without nodes")


func _boot_trial(challenge_id: String, hero: String) -> void:
	game.set("mode_id", "challenge")
	game.set("challenge_id", challenge_id)
	game.set("hero", hero)
	game.set("map_id", str(ModeRegistry.CHALLENGES[challenge_id].get("map_id", "industrial")))
	game.set("difficulty_id", "normal")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty():
		profile = {"schema_version": 2, "settings": {"sfx": false}, "unlocks": {"heroes": []}, "codex": {}, "achievements": [], "stats": {}}
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("choosing", false)


func _activate_all_nodes() -> void:
	var state: Dictionary = game.get("trial_state")
	for node in state.get("nodes", []):
		var node_id := str(node.get("id", ""))
		var result := TrialRunner.activate_node(state, node_id)
		# 正式配置带守卫精英：测试里直接判定守卫倒下，等价于玩家清掉守卫。
		if bool(result.get("guard", false)):
			TrialRunner.resolve_guard_defeated(state, node_id)


func _kill_boss() -> void:
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)):
			enemy["hp"] = 0.0
	game.call("cleanup", 0.016)


func _test_winter_return_flow() -> void:
	_boot_trial("winter_return", "peschta")
	var state: Dictionary = game.get("trial_state")
	expect(not state.is_empty(), "the winter return trial is initialised")
	expect((state["nodes"] as Array).size() == 3, "the trial places three nodes")
	expect(TrialRunner.validate(state).is_empty(), "the trial state validates")

	# 靠近节点后交互按钮出现并能点亮节点。
	var node_pos: Vector2 = state["nodes"][1]["pos"]
	game.set("pos", node_pos)
	game.call("update_facilities", 0.016)
	expect(int(game.get("nearby_trial_node")) == 1, "the node the player stands on is detected")
	expect(not bool(game.get("facility_button").visible) == false, "the interaction button appears next to a node")
	game.call("open_facility")
	# 正式配置下首次交互会先召出守卫精英：这里直接判定守卫倒下，等价于玩家清掉它。
	var node_id := str(state["nodes"][1]["id"])
	if bool((state["nodes"] as Array)[1].get("guard_alive", false)):
		TrialRunner.resolve_guard_defeated(state, node_id)
	expect(int(state["nodes_activated"]) == 1, "interacting lights the node")
	expect(bool(state["nodes"][1]["active"]), "the lit node is marked active")

	# 全部点亮后首领登场。
	_activate_all_nodes()
	game.call("_update_trial", 0.016)
	expect(bool(game.get("boss_spawned")), "the boss appears once every node is lit")
	var boss_found := false
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)):
			boss_found = true
			expect(str(enemy.get("boss_name", "")) == "枯冠猎主", "the winter boss is named 枯冠猎主")
	expect(boss_found, "the boss entity exists")

	# 击杀首领即通关并解锁角色。
	_kill_boss()
	game.call("_update_trial", 0.016)
	expect(bool(game.get("pending_run_result").get("success", false)), "defeating the boss clears the trial")
	game.call("resolve_pending_run_end")
	await process_frame
	var profile: Dictionary = game.get("profile")
	expect(HeroUnlocks.is_unlocked(profile, "peschta"), "clearing the trial permanently unlocks Peschta")
	var result: Dictionary = game.get("run_result")
	expect(str(result.get("reason_id", "")) == "cleared", "the trial records a cleared result")
	expect(int(result.get("challenge_metrics", {}).get("trial_nodes_activated", 0)) == 3, "the trial records the activated node count")


func _test_moonhunt_flow() -> void:
	_boot_trial("moonhunt", "lappland")
	var state: Dictionary = game.get("trial_state")
	expect((state["nodes"] as Array).size() == 4, "the moon hunt trial places four beacons")
	_activate_all_nodes()
	game.call("_update_trial", 0.016)
	expect(bool(game.get("boss_spawned")), "the moon boss appears once every beacon is lit")
	var boss_name := ""
	for enemy in game.get("enemies"):
		if bool(enemy.get("boss", false)):
			boss_name = str(enemy.get("boss_name", ""))
	expect(boss_name == "狩场主宰", "the moon boss is named 狩场主宰")
	_kill_boss()
	game.call("_update_trial", 0.016)
	game.call("resolve_pending_run_end")
	await process_frame
	expect(HeroUnlocks.is_unlocked(game.get("profile"), "lappland"), "clearing the moon hunt permanently unlocks Lappland")


func _test_briefings() -> void:
	for challenge_id in ["winter_return", "moonhunt"]:
		var brief := Briefing.briefing_for("challenge", challenge_id)
		expect(not brief.is_empty(), "trial %s has a briefing" % challenge_id)
		expect((brief.get("mechanics", []) as Array).size() >= 4, "trial %s explains the mechanics" % challenge_id)
		expect((brief.get("guidance", []) as Array).size() >= 3, "trial %s gives guidance" % challenge_id)
		expect(str(brief.get("objective", "")) != "", "trial %s states the objective" % challenge_id)
