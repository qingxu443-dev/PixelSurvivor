extends SceneTree

const ChallengeSkills = preload("res://data/challenge_skills.gd")
const Data = preload("res://data.gd")
const Relics1_2 = preload("res://systems/relics_1_2.gd")

var game: Node2D
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("REGRESSION FAILURE: " + label)

func _click_card(card_id: String) -> void:
	var offers: Array = game.get("cards")
	for index in offers.size():
		if str(offers[index].get("id", "")) == card_id:
			var buttons: Array = game.get("card_buttons")
			if index < buttons.size() and is_instance_valid(buttons[index]):
				buttons[index].pressed.emit()
			else:
				game.call("choose", offers[index])
			return
	_expect(false, "card not found: " + card_id)

func _new_run(mode: String, hero: String, map_id: String = "industrial", challenge: String = "breakout") -> void:
	game.set("mode_id", mode)
	game.set("hero", hero)
	game.set("map_id", map_id)
	game.set("difficulty_id", "normal")
	game.set("challenge_id", challenge)
	game.call("start_new_run")
	await process_frame
	_expect(not bool(game.get("choosing")), "run should start without a choice overlay")
	_expect(str(game.get("hero")) == hero, "selected hero should persist: " + hero)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# Main menu and all top-level navigation are exercised through real Button signals.
	_expect(bool(game.get("overlay").visible), "main menu overlay visible")
	_click_card("start_run")
	_expect(str(game.get("title").text).contains("选择作战模式"), "mode selection title")
	_click_card("mode:survival")
	_expect(str(game.get("title").text).contains("选择出战角色"), "hero selection title")
	_click_card("hero:mage")
	_expect(str(game.get("title").text).contains("选择战场区域"), "map selection title")
	_click_card("map:industrial")
	_expect(str(game.get("title").text).contains("选择作战难度"), "shared difficulty selection title")
	_click_card("difficulty:normal")
	_expect(not bool(game.get("choosing")), "survival selection reaches gameplay")

	# Pause / resume and two independent touch controls.
	game.call("toggle_pause")
	_expect(bool(game.get("paused")), "pause opens")
	_click_card("resume")
	_expect(not bool(game.get("paused")), "resume closes pause overlay")
	var safe: Rect2 = game.call("_safe_area_rect")
	var move_center := safe.position + Vector2(0.25, 0.60) * safe.size
	var old_position: Vector2 = game.get("pos")
	game.call("press", 11, move_center)
	game.call("drag", 11, move_center + Vector2(45, 0))
	game.call("_process", 0.25)
	game.call("release", 11)
	_expect((game.get("pos") as Vector2).distance_to(old_position) > 0.1, "movement touch input moves player")
	var aim_center: Vector2 = game.call("stick_center")
	game.call("press", 12, aim_center)
	game.call("drag", 12, aim_center + Vector2(40, 0))
	_expect((game.get("aim_stick") as Vector2).length() > 0.5, "aim touch input registers")
	game.call("release", 12)

	# Player attack, damage attribution and a real level-up choice.
	game.call("spawn_enemy", "grunt", game.get("pos") + Vector2(130, 0))
	var enemies: Array = game.get("enemies")
	var target: Dictionary = enemies.back()
	var target_hp := float(target.hp)
	game.set("aim_stick", Vector2.RIGHT)
	game.call("attack", 1.0)
	_expect(int(game.get("shot_count")) > 0, "player attack fires")
	game.call("hit", target, 25.0, "runtime_smoke")
	_expect(float(target.hp) < target_hp, "damage changes enemy health")
	_expect(float(game.get("damage_by_source").get("runtime_smoke", 0.0)) > 0.0, "damage source is recorded")
	game.set("xp", int(game.get("xp_need")))
	game.call("_process", 0.01)
	_expect(int(game.get("level")) >= 2, "experience opens level-up flow")
	_expect((game.get("cards") as Array).size() == 5, "level-up presents five choices")
	var exclusive_count := 0
	var common_count := 0
	for upgrade_offer in game.get("cards"):
		if str(upgrade_offer.get("tag", "")).begins_with("专属") or str(upgrade_offer.get("tag", "")).begins_with("角色专属"):
			exclusive_count += 1
		elif str(upgrade_offer.get("tag", "")) == "通用强化":
			common_count += 1
	_expect(exclusive_count == 2 and common_count == 3, "upgrade pool preserves two exclusive plus three common choices")
	game.set("choose_delay", 0.0)
	var before_skills: Dictionary = game.get("skills").duplicate(true)
	var upgrade_cards: Array = game.get("cards")
	game.call("choose", upgrade_cards[0])
	_expect((game.get("skills") as Dictionary).size() >= before_skills.size(), "upgrade choice resolves")
	game.call("open_chest")
	_expect(bool(game.get("choosing")) and bool(game.get("overlay").visible), "relic chest opens a visible choice overlay")
	var chest_cards: Array = game.get("cards")
	_expect(chest_cards.size() >= 2, "relic chest presents choices")
	var chest_choice := ""
	for chest_offer in chest_cards:
		if str(chest_offer.get("id", "")).begins_with("relic:"):
			chest_choice = str(chest_offer.id)
			break
	if chest_choice != "":
		_click_card(chest_choice)
		_expect((game.get("relics") as Dictionary).size() >= 1, "relic chest selection equips a relic")
	else:
		_click_card("skip_relic")

	# Unlimited relic inventory; when every relic and upgrade is exhausted, chest grants a 10s shield without opening UI.
	var all_relics: Dictionary = {}
	var all_relic_upgrades: Dictionary = {}
	var relic_ids: Array = load("res://data.gd").RELICS.keys()
	for relic_id in relic_ids:
		all_relics[relic_id] = 0.0
		all_relic_upgrades[relic_id] = 1
	# A consumed one-time relic leaves the run inventory and must be offered again.
	all_relics.erase("phoenix")
	game.set("relics", all_relics.duplicate(true))
	game.set("relic_upgrades", all_relic_upgrades.duplicate(true))
	# 1.2 藏品也填到叠加上限，让池里只剩 phoenix 一件可选。
	var full_state: Dictionary = {}
	for relic_id in Relics1_2.DEFINITIONS.keys():
		var def: Dictionary = Relics1_2.DEFINITIONS[relic_id]
		var rule := str(def.get("stack_rule", "none"))
		var entry := {"stacks": 1}
		if rule == "unique":
			entry["value"] = 1.0
		elif rule in ["additive_capped", "duration_extension"]:
			entry["value"] = float(def.get("stack_cap", 0.0))
		elif rule == "charge_limited":
			entry["charges"] = int(def.get("stack_cap", 4))
		full_state[relic_id] = entry
	game.set("relic_1_2_state", full_state.duplicate(true))
	game.set("choosing", false)
	game.get("overlay").visible = false
	game.call("open_chest")
	_expect((game.get("cards") as Array).any(func(card): return str(card.get("id", "")) == "relic:phoenix"), "consumed one-time relic can be acquired again")
	_click_card("relic:phoenix")
	_expect((game.get("relics") as Dictionary).has("phoenix"), "one-time relic reacquisition equips it again")
	all_relics["phoenix"] = 0.0
	# All distinct relics can coexist; crossing the old six-item boundary never opens a replacement flow.
	var twelve_owned: Dictionary = {}
	for relic_index in range(relic_ids.size() - 1):
		twelve_owned[str(relic_ids[relic_index])] = 0.0
	game.set("relics", twelve_owned)
	game.set("relic_upgrades", {})
	game.set("relic_1_2_state", {})
	game.set("choosing", false)
	game.get("overlay").visible = false
	game.call("grant_relic", str(relic_ids[relic_ids.size() - 1]))
	_expect((game.get("relics") as Dictionary).size() == relic_ids.size(), "all distinct relics coexist without a replacement prompt")
	_expect(not bool(game.get("choosing")) and not bool(game.get("overlay").visible), "granting the last relic does not open replacement UI")
	game.set("relics", all_relics)
	game.set("relic_upgrades", all_relic_upgrades)
	# 1.2 藏品用独立状态跟踪；把它们的叠加上限填满，才能等价于「全收集」。
	var full_1_2_state: Dictionary = {}
	for relic_id in Relics1_2.DEFINITIONS.keys():
		var def: Dictionary = Relics1_2.DEFINITIONS[relic_id]
		var rule := str(def.get("stack_rule", "none"))
		var entry := {"stacks": 1}
		if rule == "unique":
			entry["value"] = 1.0
			entry["charges"] = int(def.get("per_run_limit", 1))
		elif rule in ["additive_capped", "duration_extension"]:
			entry["value"] = float(def.get("stack_cap", 0.0))
		elif rule == "charge_limited":
			entry["charges"] = int(def.get("stack_cap", 4))
		full_1_2_state[relic_id] = entry
	game.set("relic_1_2_state", full_1_2_state)
	game.set("choosing", false)
	game.get("overlay").visible = false
	game.call("open_chest")
	_expect(not bool(game.get("choosing")) and not bool(game.get("overlay").visible), "fully collected relic chest does not open a choice overlay")
	_expect((game.get("chest_shields") as Array).size() == 1, "fully collected relic chest grants one fallback shield")
	game.set("chest_shields", [10.0])
	game.set("temp_hearts", [60.0])
	game.set("hp", 6)
	game.set("invincible", 0.0)
	game.set("invincible", 0.0)
	game.call("hurt_player", 1, "test_shield_priority")
	_expect((game.get("chest_shields") as Array).is_empty() and (game.get("temp_hearts") as Array).size() == 1 and int(game.get("hp")) == 6, "chest shield absorbs damage before temporary health")
	game.set("invincible", 0.0)
	game.call("hurt_player", 1, "test_temp_priority")
	_expect((game.get("temp_hearts") as Array).is_empty() and int(game.get("hp")) == 6, "temporary health absorbs damage before normal HP")
	game.set("invincible", 0.0)
	game.call("hurt_player", 1, "test_hp_priority")
	_expect(int(game.get("hp")) == 5, "normal HP is damaged only after shield layers are exhausted")
	game.set("chest_shields", [10.0])
	game.call("update_health", 10.1)
	_expect((game.get("chest_shields") as Array).is_empty(), "fallback shield expires after ten seconds")

	# Archive categories, pinned back navigation and vertically scrollable hero details.
	game.call("show_base")
	_click_card("codex")
	_click_card("codex_category:relics")
	_expect((game.get("cards") as Array).size() >= 13, "relic archive lists all relic entries")
	_expect(bool(game.get("pinned_back_button").visible), "archive back control remains pinned")
	_expect(int(game.get("card_scroll").horizontal_scroll_mode) == ScrollContainer.SCROLL_MODE_AUTO, "archive cards support horizontal scrolling")
	_expect(int(game.get("pinned_back_button").get_index()) < int(game.get("card_scroll").get_index()), "pinned back control is above the card scroller")
	game.get("pinned_back_button").pressed.emit()
	_click_card("codex_category:heroes")
	_click_card("codex_hero:phase")
	_expect(bool(game.get("detail_scroll").visible), "hero branch detail scroller is visible")
	_expect(int(game.get("detail_scroll").vertical_scroll_mode) == ScrollContainer.SCROLL_MODE_AUTO, "hero details support vertical scrolling")
	_expect(not bool(game.get("card_scroll").visible), "hero details replace horizontal cards")
	_expect((game.get("detail_list").get_child_count()) >= 6, "hero branches populate vertical detail list")
	var branch_count_before: int = int(game.get("detail_list").get_child_count())
	# 图鉴页顶部现在是"页头面板"，第 0 个子节点不再是分支按钮，
	# 必须按类型找第一个 Button，否则强转会拿到 null、emit 直接把协程打断。
	var first_branch_button: Button = null
	for child in game.get("detail_list").get_children():
		if child is Button:
			first_branch_button = child
			break
	_expect(first_branch_button != null, "hero branch rows are buttons")
	first_branch_button.pressed.emit()
	_expect(game.get("detail_list").get_child_count() > branch_count_before, "hero branch expands to show evolution details")
	game.get("pinned_back_button").pressed.emit()
	_expect(str(game.get("title").text).contains("角色总览"), "pinned back returns to hero roster")
	game.get("pinned_back_button").pressed.emit()
	_expect(str(game.get("title").text).contains("战术档案"), "pinned back returns to archive categories")
	_click_card("codex_category:enemies")
	_expect((game.get("cards") as Array).size() >= 10, "enemy archive includes base enemies and elite types")
	game.get("pinned_back_button").pressed.emit()
	_click_card("codex_category:bosses")
	_expect((game.get("cards") as Array).size() == 3, "boss archive lists three bosses")
	game.get("pinned_back_button").pressed.emit()
	_click_card("codex_category:world")
	_expect((game.get("cards") as Array).size() >= 12, "world archive lists maps, events and facilities")
	game.call("show_achievements")
	_expect((game.get("cards") as Array).size() >= 9, "achievement page includes detailed records route")
	_click_card("records")
	_expect(bool(game.get("overlay").visible), "records page opens")

	# Settings, touch-layout editor and backup creation/list.
	game.call("show_settings")
	_click_card("layout_editor")
	_expect(bool(game.get("detail_scroll").visible), "touch-layout editor detail scroller is visible")
	_expect((game.get("detail_list").get_child_count()) >= 9, "touch-layout editor exposes all controls and actions")
	game.call("_layout_editor_action", "aim_center")
	game.call("_layout_editor_action", "size_up")
	game.call("_layout_editor_action", "cancel")
	_expect(str(game.get("title").text).contains("系统设置"), "layout editor cancel returns to settings")
	_click_card("backup_create")
	_expect(str(game.get("info").text).begins_with("备份已创建："), "manual backup action creates a verified backup")
	_click_card("backup_restore")
	_expect(str(game.get("title").text).contains("备份"), "backup list opens")
	var backup_cards: Array = game.get("cards")
	var restore_id := ""
	for backup_offer in backup_cards:
		if str(backup_offer.get("id", "")).begins_with("restore_backup:"):
			restore_id = str(backup_offer.id)
			break
	_expect(restore_id != "", "manual backup appears in restore list")
	if restore_id != "":
		var saved_profile: Dictionary = game.get("profile").duplicate(true)
		var original_sfx := bool(saved_profile.settings.sfx)
		var changed_profile: Dictionary = game.get("profile").duplicate(true)
		changed_profile.settings.sfx = not original_sfx
		game.set("profile", changed_profile)
		game.call("_save_profile_checked")
		_expect(str(game.get("profile_write_error")) == "", "profile mutation before restore saves successfully")
		_click_card(restore_id)
		_expect(str(game.get("title").text).contains("确认恢复"), "backup restore requires confirmation")
		_click_card("confirm_restore")
		_expect(bool(game.get("profile").settings.sfx) == original_sfx, "confirmed backup restore reloads saved profile data")
		_click_card("backup_restore")
		_click_card(restore_id)
		_expect(str(game.get("title").text).contains("确认恢复"), "second restore also requires confirmation")
		_click_card("cancel_restore")
		_expect(str(game.get("title").text).contains("备份"), "backup restore can be cancelled safely")

	# Machine challenge enforces the engineer-only rule.
	game.call("show_main_menu")
	_click_card("start_run")
	_click_card("mode:challenge")
	_click_card("challenge:machine")
	_click_card("back_challenges")
	_expect(str(game.get("title").text).contains("挑战任务"), "challenge hero back returns to challenge list")
	_click_card("challenge:machine")
	_expect((game.get("cards") as Array).size() == 2, "machine challenge briefing offers begin and back")
	_click_card("challenge_begin")
	_expect(str(game.get("hero")) == "engineer" and str(game.get("title").text).contains("选择战场区域"), "machine challenge locks Engineer before map selection")
	_click_card("map:industrial")
	_expect(str(game.get("title").text).contains("选择作战难度"), "machine map selection reaches shared difficulty")
	_click_card("difficulty:normal")
	_expect(str(game.get("hero")) == "engineer" and str(game.get("mode_id")) == "challenge" and not bool(game.get("choosing")), "machine challenge starts with Engineer after shared difficulty")

	# Verify the five elite state-machine archetypes can all be instantiated.
	for elite_type in ["guardian", "charger", "shaman", "hunter", "devourer"]:
		var before := (game.get("enemies") as Array).size()
		game.call("spawn_enemy", "tank", game.get("pos") + Vector2(300, 0) + Vector2(0, before * 2), true, elite_type)
		var spawned: Array = game.get("enemies")
		_expect(spawned.size() > before and str(spawned.back().get("elite_type", "")) == elite_type, "elite archetype spawns: " + elite_type)

	# Boss warning / execution parity and weakpoint damage.
	await _new_run("survival", "sniper")
	game.call("spawn_boss")
	game.set("boss_spawned", true)
	var boss: Dictionary = (game.get("enemies") as Array).back()
	var weak_before := int(boss.get("weak_nodes", 0))
	game.call("update_enemies", 0.9)
	_expect(bool(boss.get("boss_warning", false)), "boss warning becomes active")
	_expect(not (boss.get("boss_attack_spec", []) as Array).is_empty(), "boss warning has a frozen attack specification")
	game.call("update_enemies", 1.2)
	_expect(not bool(boss.get("boss_warning", false)), "boss warning clears on execution")
	_expect(not (game.get("enemy_shots") as Array).is_empty(), "boss executes its telegraphed attack")
	if weak_before > 0:
		game.call("hit_weak_node", boss, 0, 1000.0, "runtime_smoke")
		_expect(int(boss.get("weak_nodes", weak_before)) < weak_before, "boss weakpoint can be broken")

	# All five event state machines reach their expected terminal or active states.
	await _new_run("survival", "mage", "industrial")
	game.set("active_event", "drop")
	game.set("event_state", "drop_warning")
	game.set("event_time", 1.0)
	game.set("event_pos", game.get("pos") + Vector2(220, 0))
	game.call("update_events", 5.0)
	_expect(str(game.get("event_state")) == "drop_ready", "drop event reaches pickup state")
	game.set("pos", game.get("event_pos"))
	game.call("update_events", 0.1)
	_expect(str(game.get("active_event")) == "", "drop event resolves on pickup")

	game.set("active_event", "storm")
	game.set("event_state", "storm_warning")
	game.set("event_time", 1.0)
	game.call("update_events", 1.1)
	_expect(bool(game.get("storm_active")), "storm event enters active state")
	game.call("update_events", 36.0)
	_expect(str(game.get("active_event")) == "" and not bool(game.get("storm_active")), "storm event resolves")

	game.set("active_event", "seal")
	game.set("event_state", "seal_warning")
	game.set("event_time", 1.0)
	game.set("event_pos", game.get("pos") + Vector2(240, 0))
	game.call("update_events", 5.1)
	_expect(str(game.get("event_state")) == "seal_ready", "seal event exposes its core")
	game.set("pos", game.get("event_pos"))
	game.call("update_events", 0.1)
	_expect(str(game.get("event_state")) == "seal_defense", "seal event starts defense")
	for seal_second in range(26):
		game.call("update_events", 1.0)
	_expect(int(game.get("event_waves_spawned")) == 3, "seal event completes all three defense waves")
	_expect(str(game.get("active_event")) == "" and not (game.get("chests") as Array).is_empty(), "seal defense produces reward chest")

	await _new_run("survival", "warden", "rift")
	game.set("active_event", "fracture")
	game.set("event_state", "fracture_warning")
	game.set("event_time", 1.0)
	game.set("event_pos", game.get("pos") + Vector2(230, 0))
	game.call("update_events", 3.1)
	_expect(str(game.get("event_state")) == "fracture_ready", "fracture event exposes portal")
	game.set("pos", game.get("event_pos"))
	game.call("update_events", 0.1)
	_expect(str(game.get("event_state")) == "fracture_ambush" or str(game.get("active_event")) == "", "fracture portal resolves and triggers ambush")
	if str(game.get("active_event")) != "":
		game.call("update_events", 46.0)
		_expect(str(game.get("active_event")) == "", "fracture ambush expires cleanly")

	await _new_run("survival", "knight")
	game.set("active_event", "bounty")
	game.set("event_state", "bounty")
	game.set("event_time", 1.0)
	var bounty_uid := int(game.call("spawn_elite"))
	game.set("event_target_uid", bounty_uid)
	game.call("update_events", 2.0)
	_expect(str(game.get("active_event")) == "", "bounty event expires and cleans up target")

	# Four facilities are tested with deterministic positions and costs.
	await _new_run("survival", "engineer")
	game.set("facility_nodes", [{"id":"altar","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.set("hp", 6)
	game.call("open_facility")
	_click_card("facility:altar_damage")
	_expect(is_equal_approx(float(game.get("temporary_damage_bonus")), 0.12), "altar damage trade grants timed damage bonus")
	_expect(bool((game.get("facility_nodes") as Array)[0].used), "altar is consumed once")
	game.set("facility_nodes", [{"id":"altar","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.set("hp", 6)
	game.call("open_facility")
	_click_card("facility:altar_area")
	_expect(is_equal_approx(float(game.get("temporary_area_bonus")), 0.15), "altar area trade grants timed area bonus")

	game.set("facility_nodes", [{"id":"repair","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.set("energy_fragments", 1)
	game.set("hp", 3)
	game.call("open_facility")
	_click_card("facility:repair_hp")
	_expect(int(game.get("energy_fragments")) == 0 and int(game.get("hp")) > 3, "repair facility spends shard and restores health")
	game.set("facility_nodes", [{"id":"repair","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.set("energy_fragments", 1)
	game.call("open_facility")
	_click_card("facility:repair_shield")
	_expect(int(game.get("energy_fragments")) == 0 and (game.get("temp_hearts") as Array).size() >= 2, "repair facility can exchange a shard for shield")

	game.set("facility_nodes", [{"id":"seal","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.call("open_facility")
	_click_card("facility:seal")
	_expect(bool(game.get("facility_seal_active")), "facility seal starts defense encounter")
	game.set("facility_seal_pos", game.get("pos"))
	game.set("facility_seal_timer", 21.0)
	game.set("facility_seal_wave_timer", 0.0)
	for seal_second in range(22):
		game.call("update_facilities", 1.0)
	_expect(int(game.get("facility_seal_waves")) == 2, "facility seal completes both defense waves")
	_expect(not bool(game.get("facility_seal_active")) and not (game.get("chests") as Array).is_empty(), "facility seal defense completes and grants reward chest")

	game.set("facility_nodes", [{"id":"warehouse","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.call("open_facility")
	_click_card("facility:warehouse_supply")
	_expect((game.get("temp_hearts") as Array).size() >= 1, "warehouse supply grants temporary health")
	game.set("facility_nodes", [{"id":"warehouse","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.call("open_facility")
	_click_card("facility:warehouse_experience")
	_expect(int(game.get("xp")) >= 12, "warehouse experience option grants experience")
	game.set("facility_nodes", [{"id":"warehouse","pos":game.get("pos") + Vector2(260,0),"used":false}])
	game.set("nearby_facility", 0)
	game.call("open_facility")
	_click_card("facility:warehouse_risk")
	var guard_uid := int(game.get("facility_guard_uid"))
	_expect(guard_uid >= 0, "warehouse risk option summons a guard")
	for guard in game.get("enemies"):
		if int(guard.get("uid", -1)) == guard_uid:
			guard.hp = 0.0
			break
	game.call("cleanup", 0.1)
	_expect(int(game.get("facility_guard_uid")) == -1 and not (game.get("chests") as Array).is_empty(), "warehouse guard defeat unlocks risk reward chest")

	# Defeating the actual boss through hit() and cleanup() must trigger the victory result.
	await _new_run("survival", "mage")
	game.call("spawn_boss")
	game.set("boss_spawned", true)
	var final_boss: Dictionary = (game.get("enemies") as Array).back()
	final_boss.hp = 1.0
	game.call("hit", final_boss, 100.0, "runtime_smoke")
	game.call("cleanup", 0.1)
	await process_frame
	_expect(bool(game.get("dead")), "run conclusion enters result state after queued outcome arbitration")
	_expect(bool((game.get("run_result") as Dictionary).get("success", false)), "run result records victory")
	_expect(str(game.get("title").text).contains("远征完成"), "victory result screen appears")
	_click_card("back_menu")
	_expect(str(game.get("title").text).contains("PIXEL SURVIVOR"), "result screen returns to main menu")

	# Unified challenge briefing, forced-role confirmation, map rules and shared difficulty flow.
	game.call("show_mode_select")
	_click_card("mode:challenge")
	_click_card("challenge:machine")
	_expect(str(game.get("title").text).contains("挑战简报"), "challenge selection opens a briefing before setup")
	_expect(str(game.get("info").text).contains("12:00"), "machine briefing states its failure deadline")
	_click_card("challenge_begin")
	_expect(str(game.get("hero")) == "engineer" and str(game.get("title").text).contains("选择战场区域"), "forced Engineer is locked without a role-pick screen")
	_click_card("map:rift")
	_expect(str(game.get("title").text).contains("选择作战难度"), "challenge map selection proceeds to shared difficulty")
	_expect((game.get("cards") as Array).size() == 4, "all three shared difficulties are available immediately")
	_click_card("difficulty:hard")
	_expect(str(game.get("hero")) == "engineer" and str(game.get("map_id")) == "rift" and str(game.get("difficulty_id")) == "hard" and not bool(game.get("choosing")), "machine setup starts with selected map and difficulty")

	# Free-role challenge keeps the role and map choices before the same difficulty screen.
	game.call("show_challenge_select")
	_click_card("challenge:breakout")
	_click_card("challenge_begin")
	_expect(str(game.get("title").text).contains("选择出战角色"), "free-role challenge offers character selection")
	_click_card("hero:sniper")
	_click_card("map:industrial")
	_expect(str(game.get("title").text).contains("选择作战难度"), "free-role challenge reaches shared difficulty after map")
	_click_card("difficulty:extreme")
	_expect(str(game.get("hero")) == "sniper" and str(game.get("difficulty_id")) == "extreme" and not bool(game.get("choosing")), "free-role challenge starts with chosen extreme difficulty")

	# Existing three challenge rating thresholds and reward tiers.
	game.set("mode_id", "challenge")
	game.set("challenge_id", "breakout")
	game.set("breakout_kill_time", 420.0)
	game.set("time", 510.0)
	game.set("boss_attack_player_hits", 2)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "gold", "breakout gold rating uses kill time, clear time and boss hit limit")
	game.set("breakout_kill_time", 480.0)
	game.set("time", 570.0)
	game.set("boss_attack_player_hits", 3)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "silver", "breakout silver rating uses its own thresholds")
	game.set("challenge_id", "trial")
	game.set("boss_kill_time", 120.0)
	game.set("boss_attack_player_hits", 2)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "gold", "trial gold rating uses final boss fight time and hit limit")
	game.set("boss_kill_time", 180.0)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "silver", "trial silver rating uses final boss fight time")
	game.set("challenge_id", "machine")
	game.set("boss_kill_time", 90.0)
	game.set("run_hp_damage", 2)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "gold", "machine gold rating uses core fight time and HP loss")
	game.set("run_hp_damage", 3)
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "silver", "machine silver remains available when gold HP condition is missed")
	_expect(str(game.call("calculate_challenge_rating", false).tier) == "failed", "failed challenges never receive a rating")
	var gold_rewards: Array = game.call("build_challenge_reward_events", "gold")
	_expect(gold_rewards.size() == 5, "gold rating generates clear, three badge tiers and one title reward")

	# Machine challenge uses a separate six-branch pool and leaves the normal Engineer data untouched.
	game.set("mode_id", "challenge")
	game.set("challenge_id", "machine")
	game.set("hero", "engineer")
	var machine_pool: Dictionary = game.call("active_skill_data")
	_expect(machine_pool.exclusive.size() == 6 and machine_pool.exclusive.has("guardian") and not machine_pool.exclusive.has("smg"), "machine challenge has six branches and replaces the normal-attack branch")
	var machine_evolution_count := 0
	for machine_branch in machine_pool.evolutions:
		machine_evolution_count += machine_pool.evolutions[machine_branch].size()
	_expect(machine_evolution_count == 12, "machine challenge has twelve isolated evolutions")
	_expect(Data.CHARACTERS.engineer.exclusive.has("smg"), "normal Engineer retains the original SMG branch outside the challenge")
	_expect(machine_pool.evolutions.guardian.has("mc_guardian_fortress") and machine_pool.evolutions.guardian.has("mc_guardian_emergency"), "guardian has two challenge-only evolutions")

	# Phase-dodge segment intersection and performance-rating gates.
	var crossing_attack := {"origin":Vector2(50, -50), "direction":Vector2(0, 1), "length":100.0, "width":20.0}
	_expect(bool(game.call("phase_attack_path_intersects", Vector2(0, 0), Vector2(100, 0), crossing_attack)), "phase dash detects an interior segment crossing")
	var miss_attack := {"origin":Vector2(50, 40), "direction":Vector2(0, 1), "length":100.0, "width":10.0}
	_expect(not bool(game.call("phase_attack_path_intersects", Vector2(0, 0), Vector2(100, 0), miss_attack)), "phase dash rejects a path outside the danger lane")
	game.set("challenge_id", "phase_dodge")
	game.set("phase_dodge_state", {"effective_crossings":6,"exposure_count":0,"attack_hits":4})
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "bronze", "phase dodge bronze requires six effective crossings")
	game.set("phase_dodge_state", {"effective_crossings":10,"exposure_count":2,"attack_hits":3})
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "silver", "phase dodge silver requires ten crossings and two exposures")
	game.set("phase_dodge_state", {"effective_crossings":14,"exposure_count":3,"attack_hits":2})
	_expect(str(game.call("calculate_challenge_rating", true).tier) == "gold", "phase dodge gold requires fourteen crossings, three exposures and at most two hits")
	_expect((game.call("build_challenge_reward_events", "clear") as Array).size() == 1, "a clear without bronze still unlocks the first-clear reward")

	# Same-frame result arbitration: death > timeout > victory.
	game.set("hp", 6)
	game.set("pending_run_result", {})
	game.call("finish_run", false, "挑战超时")
	game.call("finish_run", true, "Boss 已击败")
	_expect(str((game.get("pending_run_result") as Dictionary).reason) == "挑战超时", "timeout takes precedence over same-frame victory")
	game.set("pending_run_result", {})
	game.set("hp", 0)
	game.call("finish_run", false, "挑战超时")
	_expect(str((game.get("pending_run_result") as Dictionary).reason) == "玩家阵亡", "player death takes precedence over timeout")
	game.set("pending_run_result", {})
	game.set("hp", 6)

	if failures.is_empty():
		print("INTERACTIVE REGRESSION PASS: menu, archive, settings, touch, combat, upgrades, pause, challenge setup, boss, events, facilities, result")
		quit(0)
	else:
		push_error("INTERACTIVE REGRESSION FAILED: %d checks" % failures.size())
		quit(1)
