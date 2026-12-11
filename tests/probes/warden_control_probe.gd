extends SceneTree

## 引力使控制链专项探针：打印伤害来源分布，确认"控制→压缩爆发"闭环是否生效。
const STEP := 0.05
var game: Node2D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", "warden")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	if profile.is_empty(): profile = {"schema_version":2,"settings":{"sfx":false},"unlocks":{},"codex":{},"achievements":[],"stats":{}}
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has("warden"): heroes.append("warden")
	unlocks["heroes"] = heroes; profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	for _i in 2: await process_frame
	game.set("skills", {"orb":5,"chill":5,"well":5,"ripple":5})
	game.set("xp_need", 9999999)
	game.set("spawn_timer", 99999.0); game.set("ring_timer", 99999.0)
	game.set("max_hp", 99); game.set("hp", 99)
	game.set("run_damage_total", 0.0); game.set("run_control_effective", 0)
	var center: Vector2 = game.get("pos")
	for i in 24:
		var radius := 50.0 + float(i % 6) * 18.0
		var e: Dictionary = game.call("spawn_fixed_entity", "grunt", center + Vector2.RIGHT.rotated(TAU*float(i)/24.0)*radius, 12.0)
		e.hp = 1.0e9; e.max_life = 1.0e9
	game.set("choosing", false)
	var steps := int(round(20.0/STEP))
	for _i in steps:
		game.set("spawn_timer", 99999.0); game.set("ring_timer", 99999.0); game.set("choosing", false)
		game.call("_process", STEP)
		game.set("hp", 99); game.set("xp", 0.0); game.set("spawn_timer", 99999.0)
	var by_source: Dictionary = game.get("damage_by_source")
	print("=== warden damage_by_source ===")
	var keys := by_source.keys()
	keys.sort()
	for k in keys:
		print("  %-24s %.0f" % [str(k), float(by_source[k])])
	print("total=%.0f control_effective=%d" % [float(game.get("run_damage_total")), int(game.get("run_control_effective"))])
	game.free(); quit(0)
