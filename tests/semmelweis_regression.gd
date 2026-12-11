extends SceneTree

## SEM-001..SEM-015, limited to what headless can actually prove.
## Covers the seventh character's data table, the blood economy, the
## sacrifice safety rules, the domain loop, rune caps and cooldowns, the six
## branches at their milestone levels, and per-run cleanup. Real-device
## touch, visual layering and frame time stay out of scope.

const Data = preload("res://data.gd")

var game: Node2D
var failures: Array[String] = []
var checks := 0

func _expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("SEMMELWEIS FAILURE: " + label)

func _boot(hero: String = "semmelweis") -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	# This suite tests unlocked Semmelweis combat mechanics; the dedicated
	# hero-unlock suite independently verifies the locked/trial permission gate.
	if hero == "semmelweis":
		var test_profile: Dictionary = game.get("profile")
		var unlocks: Dictionary = test_profile.get("unlocks", {})
		var heroes: Array = unlocks.get("heroes", []).duplicate()
		if not heroes.has("semmelweis"):
			heroes.append("semmelweis")
		unlocks["heroes"] = heroes
		test_profile["unlocks"] = unlocks
		game.set("profile", test_profile)
	game.call("start_new_run")

func _enemy(uid: int, hp: float = 12.0) -> Dictionary:
	return {"uid": uid, "hp": hp, "max_life": hp, "pos": Vector2(60, 60), "size": 12.0, "elite": false, "boss": false}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# SEM-001: the seventh character is registered with the full branch table.
	_expect(Data.CHARACTERS.has("semmelweis"), "semmelweis exists in the character table")
	_expect(Data.CHARACTERS.size() == 9, "six original characters plus semmelweis plus the two 1.2 heroes")
	var sem: Dictionary = Data.CHARACTERS.get("semmelweis", {})
	_expect(sem.get("code", "") == "BLOOD", "character code is BLOOD")
	_expect(str(sem.get("color", "")) == "c94b63", "theme colour matches the spec")
	_expect(float(sem.get("range", 0.0)) == 260.0, "targeting range is 260")
	var exclusive: Dictionary = sem.get("exclusive", {})
	var evolutions: Dictionary = sem.get("evolutions", {})
	_expect(exclusive.size() == 6, "six exclusive branches")
	_expect(evolutions.size() == 6, "six evolution groups")
	for branch in exclusive.keys():
		_expect(evolutions.has(branch), "branch %s declares evolutions" % branch)
		_expect((evolutions.get(branch, {}) as Dictionary).size() == 2, "branch %s has exactly two evolutions" % branch)

	_boot()

	# SEM-002: HP=1 with a full pool never opens and never spends.
	game.set("hp", 1)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	_expect(float(game.get("sem_domain_time")) == 0.0, "HP=1 does not open the domain")
	_expect(int(game.get("hp")) == 1, "HP=1 keeps its last hit point")
	_expect(float(game.get("sem_blood")) == 100.0, "HP=1 keeps the full blood pool")

	# SEM-003: HP=2 spends exactly one point and opens the domain.
	game.set("hp", 2)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	_expect(float(game.get("sem_domain_time")) > 0.0, "HP=2 opens the domain")
	_expect(int(game.get("hp")) == 1, "sacrifice costs 1 HP")
	_expect(float(game.get("sem_blood")) == 0.0, "opening empties the pool")
	_expect(int(game.get("run_hp_damage")) == 0, "sacrifice is not recorded as enemy damage")
	_expect(int(game.get("run_damage_taken")) == 0, "sacrifice is not recorded as damage taken")
	_expect(int(game.get("sem_sacrifice_hp")) == 1, "sacrifice has its own counter")
	_expect(int(game.get("sem_domains_opened")) == 1, "domain open count tracks the run")

	# SEM-004: shields do not pay the cost and are not consumed.
	_boot()
	game.set("hp", 3)
	game.set("temp_hearts", [10.0])
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	_expect(int(game.get("hp")) == 2, "a timed heart does not absorb the sacrifice")
	_expect((game.get("temp_hearts") as Array).size() == 1, "the shield count is unchanged")

	# SEM-005: sacrifice never triggers death or injury relics.
	_boot()
	game.set("relics", {"phoenix": 0.0, "stasis": 0.0, "shell": 0.0})
	game.set("hp", 2)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	_expect((game.get("relics") as Dictionary).has("phoenix"), "phoenix is not consumed by sacrifice")
	_expect((game.get("relics") as Dictionary).has("stasis"), "stasis is not triggered by sacrifice")
	_expect(float(game.get("freeze_time")) == 0.0, "sacrifice does not freeze the room")

	# SEM-006: one blood gain per target per cooldown window.
	_boot()
	var target := _enemy(11)
	game.set("sem_blood", 0.0)
	game.call("_sem_bolt_landed", target)
	_expect(float(game.get("sem_blood")) == 3.0, "a bolt hit grants 3 blood")
	game.call("_sem_bolt_landed", target)
	_expect(float(game.get("sem_blood")) == 3.0, "a second hit inside the window grants nothing")
	game.call("semmelweis_skills", 0.7)
	game.call("_sem_bolt_landed", target)
	_expect(float(game.get("sem_blood")) == 6.0, "the 0.6 s cooldown expires")

	# SEM-007: kill tiers are exclusive, not additive.
	_boot()
	game.set("sem_blood", 0.0)
	game.call("_sem_on_kill", {"elite": true, "boss": false})
	_expect(float(game.get("sem_blood")) == 10.0, "an elite kill grants 10, not 3 plus 10")
	game.call("_sem_on_kill", {"elite": false, "boss": true})
	_expect(float(game.get("sem_blood")) == 28.0, "a boss kill grants 18")
	game.call("_sem_on_kill", {"elite": false, "boss": false})
	_expect(float(game.get("sem_blood")) == 31.0, "an ordinary kill grants 3")

	# SEM-008: while the domain is open nothing refills the pool.
	_boot()
	game.set("hp", 4)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	var before_blood := float(game.get("sem_blood"))
	game.call("_sem_bolt_landed", _enemy(21))
	game.call("_sem_on_kill", {"elite": false, "boss": false})
	_expect(float(game.get("sem_blood")) == before_blood, "domain-time hits and kills grant no blood")
	_expect(int(game.get("sem_domain_kills")) == 1, "domain kills are counted for the finale")

	# SEM-009: 8.5 s baseline, +1 s at Lv5/8/10, hard cap 11.5 s.
	# 1.0 版本把基础时长从 8.0 提到 8.5（上限 11.5），用于补足她在长局里的压制力。
	_expect(is_equal_approx(float(game.call("_sem_domain_duration")), 8.5), "base duration is 8.5 seconds")
	game.set("skills", {"red_domain": 5})
	_expect(is_equal_approx(float(game.call("_sem_domain_duration")), 9.5), "Lv5 adds one second")
	game.set("skills", {"red_domain": 10})
	_expect(is_equal_approx(float(game.call("_sem_domain_duration")), 11.5), "Lv10 caps at 11.5 seconds")
	_expect(is_equal_approx(float(game.call("_sem_pulse_interval")), 0.9), "Lv9 shortens the pulse interval")
	game.set("skills", {})
	_expect(is_equal_approx(float(game.call("_sem_pulse_interval")), 1.0), "base pulse interval is 1 second")

	# SEM-010: rune caps and per-target cooldown.
	game.set("skills", {"spreading": 0})
	_expect(int(game.call("_sem_rune_cap")) == 24, "base rune cap is 24")
	game.set("skills", {"spreading": 9})
	_expect(int(game.call("_sem_rune_cap")) == 30, "Lv9 raises the cap to 30")
	game.set("skills", {"spreading": 10})
	_expect(int(game.call("_sem_rune_cap")) == 36, "Lv10 raises the cap to 36")
	game.set("skills", {"spreading": 7})
	_expect(is_equal_approx(float(game.call("_sem_rune_interval")), 1.0), "Lv7 shortens the rune cooldown")
	game.set("skills", {"spreading": 3})
	_expect(is_equal_approx(float(game.call("_sem_rune_interval")), 1.2), "base rune cooldown is 1.2 seconds")

	# Runes only exist inside the domain and obey the per-target window.
	_boot()
	game.set("skills", {"spreading": 3})
	game.set("hp", 4)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	game.set("sem_runes", [])
	game.set("sem_rune_cd", {})
	game.call("_sem_spawn_rune", _enemy(31))
	game.call("_sem_spawn_rune", _enemy(31))
	_expect((game.get("sem_runes") as Array).size() == 1, "one rune per target inside the window")
	game.call("_sem_spawn_rune", _enemy(32))
	_expect((game.get("sem_runes") as Array).size() == 2, "a different target gets its own rune")
	# Runes no longer vanish outside the domain: a weaker copy still spawns.
	game.set("sem_domain_time", 0.0)
	game.set("sem_runes", [])
	game.call("_sem_spawn_rune", _enemy(33))
	_expect((game.get("sem_runes") as Array).size() == 1, "a weaker rune spawns outside the domain")

	# SEM-011: branch milestones change the expected values.
	_boot()
	game.set("skills", {})
	_expect(is_equal_approx(float(game.call("_sem_hit_blood")), 3.0), "base bolt hit grants 3")
	game.set("skills", {"circulation": 1})
	_expect(is_equal_approx(float(game.call("_sem_hit_blood")), 4.0), "circulation Lv1 raises the hit gain to 4")
	game.set("skills", {"circulation": 1, "evo_fast_cycle": 1})
	_expect(is_equal_approx(float(game.call("_sem_hit_blood")), 6.0), "fast cycle adds 2 on top")
	_expect(is_equal_approx(float(game.call("_sem_hit_cd")), 0.50), "fast cycle pins the cooldown at 0.50")
	game.set("skills", {"circulation": 6})
	_expect(is_equal_approx(float(game.call("_sem_hit_cd")), 0.52), "circulation Lv6 lowers the cooldown to 0.52")
	game.set("skills", {"circulation": 9})
	_expect(is_equal_approx(float(game.call("_sem_hit_cd")), 0.46), "circulation Lv9 lowers the cooldown to 0.46")
	# Every level of circulation does something: the multiplier applies even
	# on levels without a named milestone.
	game.set("skills", {"circulation": 3})
	game.set("sem_blood", 0.0)
	game.call("_sem_add_blood", 10.0)
	_expect(is_equal_approx(float(game.get("sem_blood")), 11.5), "circulation Lv3 grants a 15 percent blood multiplier")

	game.set("skills", {"sacrifice": 2})
	game.set("hp", 3)
	_expect(is_equal_approx(float(game.call("_sem_low_hp_bonus")), 1.10), "sacrifice Lv2 adds 10 percent at 3 HP")
	game.set("skills", {"sacrifice": 6})
	_expect(is_equal_approx(float(game.call("_sem_low_hp_bonus")), 1.22), "sacrifice Lv6 stacks to 22 percent")
	game.set("skills", {"sacrifice": 6, "evo_danger_bloom": 1})
	_expect(is_equal_approx(float(game.call("_sem_low_hp_bonus")), 1.42), "danger bloom adds 20 percent")
	game.set("hp", 5)
	_expect(is_equal_approx(float(game.call("_sem_low_hp_bonus")), 1.0), "the low-HP bonus is inert above 3 HP")

	game.set("skills", {})
	var base_radius := float(game.call("_sem_domain_radius"))
	game.set("skills", {"red_domain": 7})
	_expect(float(game.call("_sem_domain_radius")) > base_radius, "domain radius grows with milestones")
	game.set("skills", {"red_domain": 7, "evo_broad_rite": 1})
	var broad_radius := float(game.call("_sem_domain_radius"))
	game.set("skills", {"red_domain": 7, "evo_high_pulse": 1})
	_expect(float(game.call("_sem_domain_radius")) < broad_radius, "high pulse trades radius for damage")

	# SEM-011: sacrifice recovery rules.
	_boot()
	game.set("hp", 3)
	game.set("skills", {})
	game.set("sem_domain_kills", 40)
	game.call("_sem_domain_recovery", 0)
	_expect(int(game.get("hp")) == 3, "no recovery without the sacrifice branch")
	game.set("skills", {"sacrifice": 1})
	game.call("_sem_domain_recovery", 0)
	_expect(int(game.get("hp")) == 4, "sacrifice Lv1 recovers 1 HP at 12 domain kills")
	game.set("hp", 3)
	game.set("skills", {"sacrifice": 1, "evo_danger_bloom": 1})
	game.call("_sem_domain_recovery", 0)
	_expect(int(game.get("hp")) == 3, "danger bloom removes recovery")
	game.set("hp", 3)
	game.set("skills", {"sacrifice": 3, "evo_blood_pact": 1})
	game.set("sem_domain_kills", 0)
	game.call("_sem_domain_recovery", 5)
	_expect(int(game.get("hp")) == 4, "blood pact recovers 1 HP when the blast hits five")

	# Recovery is capped at 2 HP per domain even when both rules fire.
	game.set("hp", 2)
	game.set("skills", {"sacrifice": 10})
	game.set("sem_domain_kills", 25)
	game.set("sem_domain_is_first", true)
	game.set("sem_extra_recover_used", false)
	game.call("_sem_domain_recovery", 0)
	_expect(int(game.get("hp")) == 4, "a domain restores at most 2 HP")

	# The main attack really fires the blood bolt instead of falling through.
	_boot()
	game.set("skills", {})
	game.set("shots", [])
	game.call("main_attack", Vector2.RIGHT)
	var fired: Array = game.get("shots")
	_expect(fired.size() == 1, "one bolt leaves the barrel at level 0")
	_expect(fired.size() > 0 and bool(fired[0].get("sem_bolt", false)), "the bolt carries the blood-hit flag")
	_expect(fired.size() > 0 and str(fired[0].get("source_id", "")) == "sem_bolt", "bolt damage source is sem_bolt")
	_expect(is_equal_approx(float(fired[0].get("pierce", 0.0)), 2.0), "base bolt pierces two enemies")
	game.set("skills", {"coagulation": 3, "evo_twin_clot": 1})
	game.set("shots", [])
	game.call("main_attack", Vector2.RIGHT)
	var twin: Array = game.get("shots")
	_expect(twin.size() == 2, "twin clot adds a second bolt")
	_expect(is_equal_approx(float(twin[0].get("pierce", 0.0)), 3.0), "coagulation Lv3 adds one pierce")

	# 领域外的血溅与弱化术阵：这两个机制决定"不开领域也能清群"。
	_boot()
	var near := _enemy(61, 100.0)
	var neighbour := _enemy(62, 100.0)
	near.pos = Vector2(100, 100)
	neighbour.pos = Vector2(120, 100)
	game.set("enemies", [near, neighbour])
	game.set("sem_blood", 0.0)
	game.call("_sem_bolt_landed", near, 10.0)
	_expect(float(neighbour.hp) < 100.0, "a bolt splashes nearby enemies outside the domain")
	_expect(is_equal_approx(float(game.get("sem_blood")), 3.0), "splash damage itself grants no blood")

	_boot()
	game.set("skills", {"spreading": 1})
	game.set("sem_domain_time", 0.0)
	game.set("sem_runes", [])
	game.set("sem_rune_cd", {})
	game.call("_sem_spawn_rune", _enemy(71))
	_expect((game.get("sem_runes") as Array).size() == 1, "runes also spawn outside the domain")
	_expect(int(game.call("_sem_rune_cap")) == 8, "outside-domain rune cap is 8")
	_expect(float(game.call("_sem_rune_interval")) > 1.2, "outside-domain runes are slower")

	# SEM-015: a fresh run clears every piece of state.
	game.set("sem_blood", 66.0)
	game.set("sem_domain_time", 3.0)
	game.set("sem_sacrifice_hp", 4)
	game.set("sem_domains_opened", 2)
	game.set("sem_runes", [{"pos": Vector2.ZERO, "delay": 0.2, "radius": 30.0, "amount": 1.0, "done": false}])
	game.set("sem_pools", [{"pos": Vector2.ZERO, "time": 1.0, "tick": 0.0, "radius": 20.0, "amount": 1.0, "hits": {}}])
	_boot()
	_expect(float(game.get("sem_blood")) == 0.0, "blood resets on a new run")
	_expect(float(game.get("sem_domain_time")) == 0.0, "domain timer resets")
	_expect(int(game.get("sem_sacrifice_hp")) == 0, "sacrifice counter resets")
	_expect(int(game.get("sem_domains_opened")) == 0, "domain open count resets")
	_expect((game.get("sem_runes") as Array).is_empty(), "runes are cleared")
	_expect((game.get("sem_pools") as Array).is_empty(), "blood pools are cleared")

	# Character isolation: another hero never accrues blood, even if a shared
	# helper is called directly.
	_boot("mage")
	game.set("sem_blood", 0.0)
	game.call("_sem_bolt_landed", _enemy(41))
	game.call("_sem_on_kill", {"elite": true, "boss": false})
	_expect(float(game.get("sem_blood")) == 0.0, "no other character accrues blood")

	# Integration: a real bolt hit pays blood and the domain actually bites.
	_boot()
	game.set("enemies", [])
	game.call("spawn_enemy", "grunt", Vector2(900, 900))
	var dummy: Dictionary = (game.get("enemies") as Array)[0]
	dummy.pos = Vector2(game.get("pos")) + Vector2(60, 0)
	dummy.hp = 9999.0
	dummy.max_life = 9999.0
	game.set("enemies", [dummy])
	game.set("hp", 5)
	game.set("sem_blood", 0.0)
	game.set("shots", [])
	game.call("main_attack", Vector2.RIGHT)
	for i in 12:
		game.call("update_shots", 0.02)
	_expect(float(game.get("sem_blood")) >= 3.0, "a real bolt hit pays blood")

	var hp_before := float(dummy.hp)
	game.set("hp", 5)
	game.set("sem_blood", 100.0)
	game.call("semmelweis_skills", 0.016)
	for i in 200:
		game.call("semmelweis_skills", 0.05)
	_expect(float(dummy.hp) < hp_before, "domain pulses damage a nearby enemy")
	_expect(float(game.get("sem_domain_time")) == 0.0, "the domain closes after its full duration")
	_expect(float(game.get("sem_blood")) >= 20.0, "closing the domain keeps blood for the next cycle")

	# The Crimson Circulation trial depends on an empty pool after every domain
	# because nodes consume blood; its economy must not inherit the leftover.
	_boot()
	game.set("hp", 4)
	game.set("sem_blood", 100.0)
	game.set("crimson_runner", load("res://challenges/crimson_circulation_runner.gd").new())
	game.call("_sem_try_open_domain")
	game.call("_sem_close_domain")
	_expect(float(game.get("sem_blood")) == 0.0, "the trial keeps the empty-pool rule after a domain")
	game.set("crimson_runner", null)

	# Menu and codex surfaces pick the seventh entry up without extra wiring.
	game.set("mode_id", "survival")
	game.call("show_heroes")
	await process_frame
	_expect((game.get("cards") as Array).size() >= 8, "hero roster lists seven characters plus back")
	game.call("show_hero_overview", "semmelweis")
	await process_frame
	_expect(str(game.get("hero")) != "", "hero overview keeps a valid selection")

	if failures.is_empty():
		print("SEMMELWEIS REGRESSION PASSED (%d assertions)" % checks)
		quit(0)
	else:
		print("SEMMELWEIS REGRESSION FAIL: %d checks" % failures.size())
		quit(1)
