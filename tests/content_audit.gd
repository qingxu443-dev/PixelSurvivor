extends SceneTree

const Data = preload("res://data.gd")
const Modes = preload("res://core/mode_registry.gd")
const Catalog = preload("res://data/content_catalog.gd")
const SaveManager = preload("res://systems/save_manager.gd")

func _initialize() -> void:
	var errors: Array[String] = []
	if Data.CHARACTERS.size() != 7: errors.append("expected 7 characters")
	var branch_total := 0
	var evolution_total := 0
	for hero_id in Data.CHARACTERS:
		var hero_data = Data.CHARACTERS[hero_id]
		branch_total += hero_data.exclusive.size()
		for branch_id in hero_data.exclusive:
			var choices: Dictionary = hero_data.evolutions.get(branch_id, {})
			if choices.size() != 2: errors.append("expected two evolutions for %s.%s" % [hero_id, branch_id])
			evolution_total += choices.size()
	if branch_total != 42: errors.append("expected 42 exclusive branches; found %d" % branch_total)
	if evolution_total != 84: errors.append("expected 84 evolution candidates; found %d" % evolution_total)
	if Data.RELICS.size() != 13: errors.append("expected 13 relics")
	if SaveManager.SCHEMA_VERSION != 2: errors.append("expected save schema v2")
	for key in ["enemies_encountered", "elites_encountered", "bosses_encountered"]:
		if not SaveManager.defaults().codex.has(key): errors.append("codex encounter field missing: " + key)
	if Data.COMMON.size() != 14: errors.append("expected 14 common upgrades")
	if Modes.MODES.size() != 3: errors.append("expected 3 modes")
	if Modes.MAPS.size() != 3: errors.append("expected 3 maps")
	if Modes.CHALLENGES.size() != 5: errors.append("expected 5 challenge definitions")
	var visible_challenges := Modes.CHALLENGES.keys().filter(func(id): return bool(Modes.CHALLENGES[id].get("available", true))).size()
	if visible_challenges != 5: errors.append("expected all five challenges to be visible after the 1.0 pass, got %d" % visible_challenges)
	if Catalog.COMBO_EVOLUTIONS.size() != 8: errors.append("expected 8 combo evolutions")
	if Catalog.ELITES.size() != 5: errors.append("expected 5 elite archetypes")
	if Catalog.BOSSES.size() != 3: errors.append("expected 3 map bosses")
	if Catalog.EVENTS.size() != 5: errors.append("expected 5 dynamic events")
	if Catalog.FACILITIES.size() != 4: errors.append("expected 4 map facilities")
	for id in Data.COMMON:
		if int(Data.COMMON[id].max) > 5: errors.append("upgrade cap too high: " + id)
	for combo_id in Catalog.COMBO_EVOLUTIONS:
		var requirements = Catalog.COMBO_EVOLUTIONS[combo_id].requires
		var compatible = false
		for hero_id in Data.CHARACTERS:
			var branches = Data.CHARACTERS[hero_id].exclusive
			if requirements.all(func(req): return branches.has(req)): compatible = true
		if not compatible: errors.append("combo has no compatible hero: " + combo_id)
	for boss_id in Catalog.BOSSES:
		var boss = Catalog.BOSSES[boss_id]
		if boss.get("attack_pattern", "").is_empty(): errors.append("boss attack pattern missing: " + boss_id)
		if int(boss.get("weakness_nodes", 0)) < 1: errors.append("boss weak nodes missing: " + boss_id)
	for key in ["sfx", "vibration", "joystick_scale"]:
		if not SaveManager.defaults().settings.has(key): errors.append("settings default missing: " + key)
	if errors.is_empty(): print("CONTENT AUDIT PASS")
	else:
		for err in errors: push_error(err)
	quit(0 if errors.is_empty() else 1)
