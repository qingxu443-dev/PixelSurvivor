extends SceneTree

## 六角色单木桩 DPS 横向对比。木桩固定不动、血量极高不会死，只看 10 秒造成伤害。
## 用法：godot --headless --path . --script res://tests/probes/hero_dps_probe.gd

const STEP := 0.05
var game: Node2D

const BUILDS := {
	"mage":     {"explode": 5, "bullet": 3, "blade": 3, "thunder": 3},
	"sniper":   {"charge": 5, "caliber": 3, "multi": 3, "drone": 3},
	"engineer": {"turret": 5, "smg": 3, "tesla": 3, "drone": 3},
	"warden":   {"orb": 5, "chill": 3, "well": 3, "ripple": 3},
	"knight":   {"slash": 5, "drain": 3, "valor": 3, "wave": 3},
	"phase":    {"riftblade": 5, "afterimage": 3, "rift": 3, "resonance": 3},
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	for hero in BUILDS:
		await _scenario(hero, BUILDS[hero])
	game.free()
	quit(0)

func _scenario(hero: String, skills: Dictionary) -> void:
	if is_instance_valid(game) and game.get_parent() != null:
		# 复用同一实例，只需重置
		pass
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
	for _i in 2: await process_frame
	game.set("skills", skills.duplicate())
	game.set("xp_need", 9999999)
	game.set("spawn_timer", 99999.0)
	game.set("ring_timer", 99999.0)
	game.set("max_hp", 99)
	game.set("hp", 99)

	var center: Vector2 = game.get("pos")
	var enemies: Array = game.get("enemies")
	enemies.clear()
	var dummy: Dictionary = game.call("spawn_fixed_entity", "grunt", center + Vector2(80, 0), 16.0)
	dummy["hp"] = 1.0e9
	dummy["max_life"] = 1.0e9
	var uid := int(dummy.get("uid", -1))
	var seconds := 10.0
	var steps := int(round(seconds / STEP))
	for _i in steps:
		game.set("spawn_timer", 99999.0)
		game.set("ring_timer", 99999.0)
		game.call("_process", STEP)
		# 清掉非固定敌人，避免接触伤害与干扰
		var es: Array = game.get("enemies")
		for j in range(es.size() - 1, -1, -1):
			if not bool(es[j].get("fixed", false)):
				es.remove_at(j)
		game.set("hp", 99)
		game.set("xp", 0.0)
		game.set("choosing", false)
	var dealt := 0.0
	for e in game.get("enemies"):
		if int(e.get("uid", -2)) == uid:
			dealt = 1.0e9 - float(e.get("hp", 0.0))
	print("[%s] dps=%7.1f  dmg=%8.0f" % [hero, dealt / seconds, dealt])
