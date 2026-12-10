extends SceneTree

## VFX-011..020: 第二批 —— 施法瞬间、近战挥砍、角色标志性技能。
##
## 第一组测的是"素材能不能摊平并画出来"，这一组测的是"接进去了没有"：
## 每个接入点都要真的往 fx 里放对应 id，方向要传对，节流不能把同一帧的
## 多发吞掉，也不能一整轮一个都不放。

const VfxLibrary = preload("res://systems/vfx_library.gd")

const NEW_CLIPS := [
	"arcane_cast", "blink_dash", "blood_nova", "fire_cast",
	"fireball_impact", "gravity_well", "greatsword_sweep", "muzzle_flash",
	"plasma_impact", "railgun_shot",
]

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("VFX SKILLS FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_library()
	await _check_cast()
	await _check_melee()
	await _check_skills()
	if failures.is_empty():
		print("VFX SKILLS REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("VFX SKILLS REGRESSION FAILED: %d" % failures.size())
		quit(1)


func _check_library() -> void:
	var found: Array = VfxLibrary.ids()
	for id in NEW_CLIPS:
		_expect(found.has(id), "effect folder present: " + id)
		var clip = VfxLibrary.clip(id)
		_expect(clip != null, "clip loads: " + id)
		if clip == null:
			continue
		_expect(clip.regions.size() >= 7, "%s has multiple frames (%d)" % [id, clip.regions.size()])
		_expect(clip.total > 0.3 and clip.total < 3.2, "%s duration is sane (%.2fs)" % [id, clip.total])
		_expect(clip.texture != null, "%s resolved a sheet texture" % id)
		_expect(clip.pivot.x >= 0.0 and clip.pivot.x <= clip.size.x, "%s pivot x in canvas" % id)
		_expect(clip.pivot.y >= 0.0 and clip.pivot.y <= clip.size.y, "%s pivot y in canvas" % id)


func _new_game(hero: String) -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", hero)
	game.call("start_new_run")
	await process_frame
	return game


func _count(game: Node2D, id: String) -> int:
	var n := 0
	for entry in game.get("fx"):
		if str(entry.get("id", "")) == id:
			n += 1
	return n


## 手搓一个完整敌人字典。spawn_enemy() 会拒绝在玩家 180 像素内生成
## （它会把位置镜像出去，还是太近就直接 return），所以测试没法用它造
## "站在玩家旁边挨一发"的目标；字段照抄 spawn_enemy 的那一份，少一个
## hit() 里就会抛错。
func _dummy_enemy(game: Node2D, uid: int) -> Dictionary:
	return {
		"uid": uid, "kind": "grunt", "pos": Vector2(game.get("pos")) + Vector2(10, 0),
		"hp": 500.0, "max_life": 500.0, "elite": false, "speed": 0.0, "size": 12.0,
		"blade_cd": 0.0, "seen": true, "aim": Vector2.ZERO, "timer": 0.0, "state": 0,
		"slow": 0.0, "slow_time": 0.0, "slow_source": "", "stun": 0.0, "stun_source": "",
		"elite_type": "", "boss": false, "boss_phase": 1, "boss_timer": 2.0,
		"shield_time": 0.0, "shield_hp": 0.0, "devoured_xp": 0, "burn_time": 0.0,
		"combo_cd": 0.0, "orbit_cd": 0.0, "prism_cd": 0.0, "rift_cd": 0.0,
		"electro_cd": 0.0, "stasis_cd": 0.0, "maintenance_stamp": -99.0,
		"hunt_echo_cd": 0.0, "cooperative_mark_time": 0.0, "cooperative_mark_cd": 0.0,
		"taunt_pos": Vector2.ZERO, "taunt_uid": "", "taunt_time": 0.0, "taunt_attack_cd": 0.0,
	}

func _check_cast() -> void:
	var game := await _new_game("mage")

	# 1. 法师：火焰施法贴图落在手前方，而不是套在身上。
	#    fire_cast 是 64x64 的环形火焰，居中放大时会和角色自带的队伍色圆环
	#    叠成一圈"护盾"。这里守住两点：贴图存在，且推得足够远、缩得足够小，
	#    圆心到角色中心的距离大于它的半径 —— 环不再包围身体。
	game.set("fx", [])
	game.set("time", 10.0)
	var at: Vector2 = game.get("pos")
	game.call("vfx_cast", "mage", Vector2.RIGHT)
	var cast := _count(game, "fire_cast")
	_expect(cast == 1, "mage cast spawns fire_cast (%d)" % cast)
	if cast == 1:
		var entry: Dictionary = game.get("fx")[0]
		var offset := Vector2(entry.get("pos", Vector2.ZERO)) - at
		_expect(offset.x > 8.0 and absf(offset.y) < 1.0, "cast is pushed along aim (%s)" % offset)
		_expect(absf(float(entry.get("angle", 0.0))) < 0.001, "round cast keeps angle 0")
		var scale := float(entry.get("scale", 1.0))
		var radius := 32.0 * scale
		_expect(offset.length() > radius, "cast ring clears the hero (offset %.1f > radius %.1f)" % [offset.length(), radius])

	# 2. 狙击手：railgun 是长条，必须跟着朝向旋转。
	game.set("hero", "sniper")
	game.set("fx", [])
	game.call("vfx_cast", "sniper", Vector2.DOWN)
	var rail := _count(game, "railgun_shot")
	_expect(rail == 1, "sniper cast spawns railgun_shot (%d)" % rail)
	if rail == 1:
		var entry: Dictionary = game.get("fx")[0]
		_expect(absf(float(entry.get("angle", 0.0)) - PI * 0.5) < 0.01, "railgun rotates to aim")

	# 3. 骑士没有施法贴图，走的是挥砍那一路。
	game.set("fx", [])
	game.call("vfx_cast", "knight", Vector2.RIGHT)
	_expect((game.get("fx") as Array).is_empty(), "knight keeps its cast slot empty")

	# 4. 没有朝向就不放：站桩时不该有炮口闪光乱闪。
	game.set("fx", [])
	game.set("time", 30.0)
	game.call("vfx_cast", "mage", Vector2.ZERO)
	_expect((game.get("fx") as Array).is_empty(), "zero aim spawns no cast")

	# 5. 节流按角色独立：工程师 0.28 秒一发，同帧连调只放一个。
	game.set("fx", [])
	game.set("time", 60.0)
	game.call("vfx_cast", "engineer", Vector2.RIGHT)
	game.call("vfx_cast", "engineer", Vector2.RIGHT)
	_expect(_count(game, "muzzle_flash") == 1, "engineer cast is throttled within 0.22s")
	# 换一个角色不受上一条影响。
	game.call("vfx_cast", "warden", Vector2.RIGHT)
	_expect(_count(game, "arcane_cast") == 1, "warden cast is not blocked by engineer")

	game.queue_free()
	await process_frame


func _check_melee() -> void:
	var game := await _new_game("knight")
	game.set("fx", [])
	game.set("time", 10.0)
	game.call("knight_slash", Vector2.RIGHT)
	var cuts := _count(game, "greatsword_sweep")
	_expect(cuts == 1, "knight slash spawns greatsword_sweep (%d)" % cuts)
	if cuts == 1:
		var entry: Dictionary = game.get("fx")[-1]
		_expect(absf(float(entry.get("angle", 0.0))) < 0.01, "slash follows aim angle")
	var arc := 0
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "arc":
			arc += 1
	_expect(arc == 1, "procedural arc still draws as the exact hitbox")

	# 朝下挥砍时贴图也要转 90 度，否则永远横着。
	game.set("fx", [])
	game.call("knight_slash", Vector2.DOWN)
	var rotated := false
	for entry in game.get("fx"):
		if str(entry.get("id", "")) == "greatsword_sweep" and absf(float(entry.get("angle", 0.0)) - PI * 0.5) < 0.01:
			rotated = true
	_expect(rotated, "slash rotates with a downward swing")

	game.queue_free()
	await process_frame


func _check_skills() -> void:
	# 1. 相位冲刺：轨迹贴在起点到终点的中点，长度跟着位移走。
	var game := await _new_game("phase")
	game.set("fx", [])
	game.set("time", 10.0)
	var start: Vector2 = game.get("pos")
	game.call("phase_dash", Vector2.RIGHT)
	var dashes := _count(game, "blink_dash")
	_expect(dashes == 1, "phase dash spawns blink_dash (%d)" % dashes)
	if dashes == 1:
		var entry: Dictionary = game.get("fx")[-1]
		_expect(Vector2(entry.get("pos", Vector2.ZERO)).x > start.x, "dash trail sits ahead of the start")
	game.queue_free()
	await process_frame

	# 2. 塞梅尔维斯：日域展开时放血红新星。
	game = await _new_game("semmelweis")
	game.set("fx", [])
	game.set("hp", 5)
	game.call("_sem_try_open_domain")
	_expect(_count(game, "blood_nova") == 1, "blood domain spawns blood_nova (%d)" % _count(game, "blood_nova"))
	game.queue_free()
	await process_frame

	# 3. 引力球落地：等离子爆点只属于这一种弹体。
	game = await _new_game("warden")
	game.set("fx", [])
	# 自动攻击在本函数之前已经跑过几帧，可能已经把 plasma_impact 的节流
	# 槽位用掉。断言要测的是"命中会不会播"，所以先把槽位清空。
	game.set("_vfx_cd", {})
	game.set("time", 500.0)
	var foe: Dictionary = _dummy_enemy(game, 7001)
	game.set("enemies", [foe])
	game.set("shots", [{
		"pos": Vector2(foe.pos), "vel": Vector2.ZERO, "life": 1.0, "amount": 8.0, "pierce": 1,
		"blast": 40.0, "slow": 0.0, "size": 9.0, "color": Color.WHITE, "fire": false,
		"done": {}, "anchor_bonus": false, "source_id": "warden_orbital",
		"attack_cycle_id": 0, "allow_combo_triggers": false,
	}])
	game.call("update_shots", 0.016)
	_expect(_count(game, "plasma_impact") == 1, "warden orb blast spawns plasma_impact (%d)" % _count(game, "plasma_impact"))

	# 4. 普通弹体不能借用等离子爆点，否则每一发小枪都像手雷。
	game.set("fx", [])
	game.set("_vfx_cd", {})
	game.set("enemies", [_dummy_enemy(game, 7002)])
	game.set("shots", [{
		"pos": Vector2(foe.pos), "vel": Vector2.ZERO, "life": 1.0, "amount": 8.0, "pierce": 1,
		"blast": 0.0, "slow": 0.0, "size": 4.0, "color": Color.WHITE, "fire": false,
		"done": {}, "anchor_bonus": false, "source_id": "engineer_smg",
		"attack_cycle_id": 0, "allow_combo_triggers": false,
	}])
	game.call("update_shots", 0.016)
	_expect(_count(game, "plasma_impact") == 0, "plain bullet does not use plasma_impact")

	# 5. 法师火焰弹：爆燃贴图，且不是等离子。
	game.set("fx", [])
	game.set("_vfx_cd", {})
	game.set("enemies", [_dummy_enemy(game, 7003)])
	game.set("shots", [{
		"pos": Vector2(foe.pos), "vel": Vector2.ZERO, "life": 1.0, "amount": 8.0, "pierce": 1,
		"blast": 0.0, "slow": 0.0, "size": 5.0, "color": Color.WHITE, "fire": true,
		"done": {}, "anchor_bonus": false, "source_id": "mage_bullet",
		"attack_cycle_id": 0, "allow_combo_triggers": false,
	}])
	game.call("update_shots", 0.016)
	_expect(_count(game, "fireball_impact") == 1, "fire shot spawns fireball_impact (%d)" % _count(game, "fireball_impact"))

	game.queue_free()
	await process_frame
