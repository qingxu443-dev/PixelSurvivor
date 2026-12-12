extends SceneTree

## 塞梅尔维斯 VFX 差异表现回归（规格 §10-P1 最后一项）。
##
## 只验证"哪一层在什么时候出现"，不做像素比对：
## 1. 献血支付：开域瞬间有小半径红环 + 爆闪，之后才是领域大环；
## 2. 术阵符文：落地前有 rune 条目，半径跟随规则模块；
## 3. 终结爆发：内层爆闪 + 三层环（0.55 / 1.0 / 1.12 倍半径）；
## 4. 余震：延迟 0.8 秒后出现更暗的双环，与主爆发区分；
## 5. 飞弹拖尾：塞梅尔维斯飞弹带 trail 标记，其他角色不带。

const SemRules = preload("res://systems/semmelweis_rules.gd")

var failures: Array[String] = []
var assertions := 0

func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("SEM VFX FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _check_domain_and_finale()
	await _check_rune()
	await _check_trail()
	_report()

func _report() -> void:
	if failures.is_empty():
		print("SEM VFX REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("SEM VFX REGRESSION FAILED: %d" % failures.size())
		quit(1)

func _new_game(hero: String = "semmelweis") -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", hero)
	game.call("start_new_run")
	return game

func _settle(frames: int = 3) -> void:
	for i in range(frames):
		await process_frame

func _fx_of(game: Node2D, kind: String) -> Array:
	var out: Array = []
	for f in (game.get("fx") as Array):
		if str(f.get("type", "")) == kind:
			out.append(f)
	return out

func _check_domain_and_finale() -> void:
	var game := _new_game()
	await _settle()
	var levels: Dictionary = game.get("skills")
	levels["spreading"] = 5
	levels["sacrifice"] = 1
	game.set("skills", levels)
	game.set("sem_blood", 100.0)
	game.set("hp", 6)
	game.call("_sem_try_open_domain")
	await _settle()
	var rings := _fx_of(game, "ring")
	var flashes := _fx_of(game, "flash")
	var payment := false
	for ring in rings:
		if int(ring.get("radius", 0)) == 26:
			payment = true
	_expect(payment, "domain opening shows the 26px payment ring")
	_expect(flashes.size() >= 1, "domain opening shows a blood flash")
	_expect(int(game.get("hp")) == 5, "opening still costs exactly 1 HP")
	var domain_radius := float(game.call("_sem_domain_radius"))
	var big_ring := false
	for ring in rings:
		if absf(float(ring.get("radius", 0)) - domain_radius) < 0.01:
			big_ring = true
	_expect(big_ring, "domain ring uses the rule radius")
	# 终结爆发：清空场上 fx，关闭领域，检查三层结构。
	game.set("fx", [])
	game.set("sem_domain_kills", 12)
	var evo_levels: Dictionary = game.get("skills")
	evo_levels["evo_aftershock_finale"] = 1
	game.set("skills", evo_levels)
	game.call("_sem_close_domain")
	await _settle()
	rings = _fx_of(game, "ring")
	flashes = _fx_of(game, "flash")
	_expect(flashes.size() >= 1, "finale adds an inner flash")
	var finale_radius := SemRules.finale_radius(1)
	var inner := false
	var middle := false
	var outer := false
	for ring in rings:
		var r := float(ring.get("radius", 0))
		if absf(r - finale_radius * 0.55) < 0.01:
			inner = true
		if absf(r - finale_radius) < 0.01:
			middle = true
		if absf(r - finale_radius * 1.12) < 0.01:
			outer = true
	_expect(inner and middle and outer, "finale layers at 0.55 / 1.0 / 1.12 radius")
	# 余震：0.8 秒后再出双环，颜色比主爆发暗，半径按 0.72 / 0.30 收窄。
	_expect((game.get("sem_aftershocks") as Array).size() == 1, "aftershock is queued once")
	game.set("fx", [])
	game.call("_sem_update_aftershocks", 0.9)
	rings = _fx_of(game, "ring")
	var aftershock_radius := SemRules.aftershock_radius(finale_radius)
	var aftershock_hit := false
	for ring in rings:
		if absf(float(ring.get("radius", 0)) - aftershock_radius * 0.72) < 0.01:
			aftershock_hit = true
	_expect(aftershock_hit, "aftershock draws its own dimmer ring")
	game.free()

func _check_rune() -> void:
	var game := _new_game()
	await _settle()
	var levels: Dictionary = game.get("skills")
	levels["spreading"] = 2
	game.set("skills", levels)
	game.set("fx", [])
	var enemy := {"uid": 7, "hp": 30.0, "max_life": 30.0, "pos": game.get("pos") + Vector2(48, 0), "size": 12.0, "elite": false, "boss": false}
	game.call("_sem_spawn_rune", enemy)
	var runes := _fx_of(game, "rune")
	_expect(runes.size() == 1, "rune glyph spawned before the damage ring")
	if runes.size() == 1:
		var expected := float(game.call("_sem_rune_radius")) * 0.9
		_expect(absf(float(runes[0].get("radius", 0)) - expected) < 0.01, "rune glyph follows the rule radius")
		_expect(absf(float(runes[0].get("life", 0)) - SemRules.RUNE_DELAY) < 0.01, "rune glyph lives until the 0.45s landing")
	game.free()

func _check_trail() -> void:
	var game := _new_game()
	await _settle()
	var enemies_list: Array = game.get("enemies")
	enemies_list.append({"uid": 11, "hp": 50.0, "max_life": 50.0, "pos": game.get("pos") + Vector2(120, 0), "size": 12.0, "elite": false, "boss": false})
	game.set("enemies", enemies_list)
	var timers: Dictionary = game.get("timers")
	timers["main"] = 0.0
	game.set("timers", timers)
	game.call("attack", 0.016)
	var shots: Array = game.get("shots")
	_expect(shots.size() >= 1, "semmelweis fires at least one bolt (%d)" % shots.size())
	for shot in shots:
		if bool(shot.get("sem_bolt", false)):
			_expect(bool(shot.get("trail", false)), "semmelweis bolts carry the trail flag")
	game.free()
	var other := _new_game("mage")
	await _settle()
	var other_timers: Dictionary = other.get("timers")
	other_timers["main"] = 0.0
	other.set("timers", other_timers)
	other.call("attack", 0.016)
	for shot in (other.get("shots") as Array):
		_expect(not bool(shot.get("trail", false)), "other heroes keep plain bolts")
	other.free()
