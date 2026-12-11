extends SceneTree

## 1.1 角色平衡回归（塞梅除外）：锁定引力使控制特化链与三名偏弱角色的补强数值。
## 只测 headless 能证明的数值与触发，不测手感/实机。

const Data = preload("res://data.gd")
const ModeRegistry = preload("res://core/mode_registry.gd")

var game: Node2D
var failures: Array[String] = []
var checks := 0

func _expect(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)
		push_error("BALANCE FAILURE: " + label)

func _boot(hero: String) -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty():
		profile = {"schema_version": 2, "settings": {"sfx": false}, "unlocks": {}, "codex": {}, "achievements": [], "stats": {}}
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has(hero): heroes.append(hero)
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("choosing", false)

func _enemy(uid: int, slowed: bool = false, at: Vector2 = Vector2(60, 60)) -> Dictionary:
	return {"uid": uid, "kind": "grunt", "hp": 1.0e7, "max_life": 1.0e7, "pos": at,
		"size": 12.0, "elite": false, "boss": false,
		"slow_time": 1.0 if slowed else 0.0, "slow": 0.4 if slowed else 0.0,
		"burn_time": 0.0, "combo_cd": 0.0, "electro_cd": 0.0, "stasis_cd": 0.0,
		"rift_cd": 0.0, "shield_time": 0.0, "shield_hp": 0.0, "blade_cd": 0.0}

func _damage_of(e: Dictionary, amount: float, source: String) -> float:
	var before := float(e.hp)
	game.call("hit", e, amount, source, false, false)
	return before - float(e.hp)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# ===== 引力使：控制特化 =====
	_boot("warden")

	# chill 减速加伤 0.08/级 -> 0.14/级
	game.set("skills", {"chill": 5})
	var d_normal := _damage_of(_enemy(1, false), 100.0, "warden_orbital")
	var d_slowed := _damage_of(_enemy(2, true), 100.0, "warden_orbital")
	_expect(is_equal_approx(d_normal, 100.0), "unslowed target takes base damage")
	_expect(d_slowed > 160.0, "chill Lv5: slowed target takes >160% (old rule gave 140%)")
	_expect(d_slowed < 190.0, "chill bonus stays bounded below +90%")
	game.set("skills", {"chill": 1})
	var d1 := _damage_of(_enemy(3, true), 100.0, "warden_orbital")
	_expect(d1 > 108.0 and d1 < 122.0, "chill Lv1 gives ~14% (old rule gave 8%)")

	# 引力井牵引力 35 -> 58：强制触发 well 后读 zone.pull
	game.set("skills", {"well": 3})
	game.set("timers", {})
	var center: Vector2 = game.get("pos")
	var near_enemy := _enemy(10, false, center + Vector2(120, 0))
	var arr: Array = game.get("enemies")
	arr.clear()
	arr.append(near_enemy)
	game.set("zones", [])
	game.call("warden_skills", 10.0)
	var zones: Array = game.get("zones")
	_expect(zones.size() >= 1, "gravity well spawns a zone")
	if zones.size() >= 1:
		_expect(is_equal_approx(float(zones[0].get("pull", 0.0)), 58.0), "well pull is 58 (old 35)")

	# 引力波压缩闭环：ripple 命中被减速敌人后追加 warden_compression 伤害
	game.set("skills", {"chill": 3, "ripple": 3})
	game.set("timers", {})
	arr.clear()
	var slowed_target := _enemy(20, true, center + Vector2(40, 0))
	arr.append(slowed_target)
	var by_before: Dictionary = (game.get("damage_by_source") as Dictionary).duplicate(true)
	game.call("warden_skills", 10.0)
	var by_after: Dictionary = game.get("damage_by_source")
	var compression := float(by_after.get("warden_compression", 0.0)) - float(by_before.get("warden_compression", 0.0))
	_expect(compression > 0.0, "ripple on slowed target triggers compression burst")

	# 引力弹自带强减速 0.35 -> 0.42
	game.set("skills", {"orb": 5})
	game.set("timers", {})
	game.set("shots", [])
	game.call("main_attack", Vector2.RIGHT)
	var shots: Array = game.get("shots")
	var orbital_slow := -1.0
	for s in shots:
		if str(s.get("source_id", "")) == "warden_orbital":
			orbital_slow = float(s.get("slow", 0.0)); break
	_expect(is_equal_approx(orbital_slow, 0.42), "orb projectile slow is 0.42 (old 0.35)")

	# ===== 骑士：近战清群补强 =====
	_boot("knight")
	# 剑气 1.2 -> 1.5：读 wave 弹体 amount / bp("wave")
	game.set("skills", {"slash": 3, "wave": 3})
	game.set("shots", [])
	game.call("knight_slash", Vector2.RIGHT)
	var wave_amount := 0.0
	for s in game.get("shots"):
		if str(s.get("source_id", "")) == "warden_wave":
			wave_amount = float(s.get("amount", 0.0)); break
	var wave_bp := float(game.call("bp", "wave"))
	_expect(absf(wave_amount / wave_bp - 1.5) < 0.01, "knight wave multiplier is 1.5 (old 1.2)")

	# 斩击基础倍率 2.0 -> 2.2：扇形内敌人受到的伤害
	game.set("skills", {"slash": 5})
	var slash_target := _enemy(30, false, Vector2(game.get("pos").x + 30.0, game.get("pos").y))
	arr = game.get("enemies"); arr.clear(); arr.append(slash_target)
	var slash_dmg := _damage_of(slash_target, 1.0, "probe_noop") # placeholder
	# 直接调用斩击，读目标掉血
	var before_hp := float(slash_target.hp)
	game.call("knight_slash", Vector2.RIGHT)
	var dealt := before_hp - float(slash_target.hp)
	var slash_bp := float(game.call("bp", "slash"))
	_expect(dealt > slash_bp * 2.1, "knight slash multiplier >=2.2 (old 2.0)")

	# ===== 相位：飞刃 0.8 -> 0.92 =====
	_boot("phase")
	game.set("skills", {"riftblade": 4})
	game.set("shots", [])
	game.set("phase_charge", 0.0) # 避免走穿梭分支
	game.call("main_attack", Vector2.RIGHT)
	var blade_amount := 0.0
	for s in game.get("shots"):
		if str(s.get("source_id", "")) == "phase_riftblade":
			blade_amount = float(s.get("amount", 0.0)); break
	var blade_bp := float(game.call("bp", "riftblade"))
	_expect(absf(blade_amount / blade_bp - 0.92) < 0.01, "phase riftblade multiplier is 0.92 (old 0.8)")

	# ===== 难度未动：hard/extreme 保持原倍率，整体难度不被拉低 =====
	var diff: Dictionary = ModeRegistry.DIFFICULTIES
	_expect(is_equal_approx(float(diff.get("hard", {}).get("hp", 0.0)), 1.25), "hard difficulty HP intact")
	_expect(is_equal_approx(float(diff.get("extreme", {}).get("hp", 0.0)), 1.5), "extreme difficulty HP intact")

	game.free()
	if failures.is_empty():
		print("HERO BALANCE REGRESSION PASSED (%d assertions)" % checks)
	else:
		print("HERO BALANCE REGRESSION FAIL: %d/%d" % [failures.size(), checks])
		for f in failures: print("  - " + f)
	quit(0 if failures.is_empty() else 1)
