extends SceneTree

## 六角色横向强度探针（群怪综合，塞梅除外单独基准）。
## 统一中期构筑：主攻 5 级 + 代表辅助 3 级，无进化；30 只 600 血杂兵环绕 50~170px，20 秒。
## 读 run_damage_total 累计伤害与 run_control_effective 有效控制，避免"看剩余血量"的统计陷阱。
## 用法：godot --headless --path . --script res://tests/probes/hero_strength_probe.gd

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
	game.set("run_damage_total", 0.0)
	game.set("run_control_effective", 0)

	var center: Vector2 = game.get("pos")
	var enemies: Array = game.get("enemies")
	enemies.clear()
	for i in 30:
		var radius := 55.0 + float(i % 6) * 22.0
		var e: Dictionary = game.call("spawn_fixed_entity", "grunt", center + Vector2.RIGHT.rotated(TAU * float(i) / 30.0) * radius, 12.0)
		e.hp = 1.0e9
		e.max_life = 1.0e9

	var seconds := 20.0
	var steps := int(round(seconds / STEP))
	game.set("choosing", false)
	for _i in steps:
		game.set("spawn_timer", 99999.0)
		game.set("ring_timer", 99999.0)
		game.set("choosing", false)
		game.call("_process", STEP)
		game.set("hp", 99)
		game.set("xp", 0.0)
		game.set("spawn_timer", 99999.0)
	var dealt := float(game.get("run_damage_total"))
	var control := int(game.get("run_control_effective"))
	print("[%s] dmg=%6.0f dps=%5.1f ctrl=%3d" % [hero, dealt, dealt / seconds, control])
