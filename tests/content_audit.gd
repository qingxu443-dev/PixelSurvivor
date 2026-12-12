extends SceneTree

const Data = preload("res://data.gd")
const Modes = preload("res://core/mode_registry.gd")
const Catalog = preload("res://data/content_catalog.gd")
const SaveManager = preload("res://systems/save_manager.gd")
const Art = preload("res://art.gd")

func _initialize() -> void:
	var errors: Array[String] = []
	if Data.CHARACTERS.size() != 9: errors.append("expected 9 characters")
	var art_textures: Dictionary = Art.build()
	var sem_sheet = art_textures.get("semmelweis_sheet")
	var sem_portrait = art_textures.get("semmelweis_portrait")
	if sem_sheet == null:
		errors.append("Semmelweis sprite atlas missing")
	else:
		if sem_sheet.get_width() != 128 or sem_sheet.get_height() != 20:
			errors.append("Semmelweis atlas must contain eight 16x20 frames")
		var sem_pixels: Image = sem_sheet.get_image()
		# 7 号是横躺的阵亡帧，像素天然比站立帧少，不参与"空帧"下限。
		for frame in range(7):
			var opaque := 0
			for y in range(20):
				for x in range(16):
					if sem_pixels.get_pixel(frame * 16 + x, y).a > 0.0: opaque += 1
			if opaque < 35: errors.append("Semmelweis pose frame %d is empty" % frame)
	if sem_portrait == null or sem_portrait.get_width() != 64 or sem_portrait.get_height() != 80:
		errors.append("Semmelweis 64x80 portrait missing or malformed")
	var branch_total := 0
	var evolution_total := 0
	for hero_id in Data.CHARACTERS:
		var hero_data = Data.CHARACTERS[hero_id]
		branch_total += hero_data.exclusive.size()
		for branch_id in hero_data.exclusive:
			var choices: Dictionary = hero_data.evolutions.get(branch_id, {})
			if choices.size() != 2: errors.append("expected two evolutions for %s.%s" % [hero_id, branch_id])
			evolution_total += choices.size()
	if branch_total != 54: errors.append("expected 54 exclusive branches; found %d" % branch_total)
	if evolution_total != 108: errors.append("expected 108 evolution candidates; found %d" % evolution_total)
	if Data.RELICS.size() != 31: errors.append("expected 31 relics (13 base + 18 1.2); found %d" % Data.RELICS.size())
	if SaveManager.SCHEMA_VERSION != 2: errors.append("expected save schema v2")
	for key in ["enemies_encountered", "elites_encountered", "bosses_encountered"]:
		if not SaveManager.defaults().codex.has(key): errors.append("codex encounter field missing: " + key)
	if Data.COMMON.size() != 14: errors.append("expected 14 common upgrades")
	if Modes.MODES.size() != 4: errors.append("expected 4 modes")
	if not Modes.MODES.has("extraction"): errors.append("expected the 1.2 extraction mode")
	var extraction_mode: Dictionary = Modes.MODES.get("extraction", {})
	if float(extraction_mode.get("target", 0.0)) <= 0.0: errors.append("extraction mode needs a positive time target")
	if Modes.MAPS.size() != 7: errors.append("expected 7 maps (6 base + 失控城区)")
	if not Modes.MAPS.has("city"): errors.append("expected the 1.2 失控城区 map")
	if not Modes.maps_for("extraction").has("city") or not Modes.maps_for("extraction").has("industrial"): errors.append("extraction must offer 废弃工业区 and 失控城区")
	if Modes.maps_for("extraction").size() != 2: errors.append("extraction map list must be exactly two maps, got %d" % Modes.maps_for("extraction").size())
	if Modes.maps_for("survival").has("city"): errors.append("失控城区 must not appear in survival")
	if Modes.CHALLENGES.size() != 11: errors.append("expected 11 challenge definitions (8 base + 3 extraction variants)")
	var visible_challenges := Modes.CHALLENGES.keys().filter(func(id): return bool(Modes.CHALLENGES[id].get("available", true))).size()
	if visible_challenges != 11: errors.append("expected all eleven challenges to be visible, got %d" % visible_challenges)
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
