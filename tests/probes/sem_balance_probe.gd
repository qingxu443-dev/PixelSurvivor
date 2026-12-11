extends SceneTree

## 塞梅尔维斯压力探针：固定 20 秒、30 只杂兵围场，观察血液节奏与领域频率。
## 不参与回归套件，只输出数据，用 --script 直接跑。

const Data = preload("res://data.gd")

var game: Node2D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	_scenario("bare", {})
	_scenario("mid", {"coagulation": 5, "circulation": 5, "spreading": 5, "red_domain": 5, "sacrifice": 5})
	game.free()
	quit(0)

func _scenario(label: String, skills: Dictionary) -> void:
	game.set("mode_id", "survival")
	game.set("hero", "semmelweis")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	var profile: Dictionary = game.get("profile")
	var unlocks: Dictionary = profile.get("unlocks", {})
	var heroes: Array = unlocks.get("heroes", []).duplicate()
	if not heroes.has("semmelweis"): heroes.append("semmelweis")
	unlocks["heroes"] = heroes
	profile["unlocks"] = unlocks
	game.set("profile", profile)
	game.call("start_new_run")
	game.set("skills", skills)
	game.set("xp_need", 9999999)
	game.set("max_hp", 99)
	game.set("hp", 99)

	var enemies: Array = game.get("enemies")
	enemies.clear()
	for i in 30:
		game.call("spawn_enemy", "grunt", Vector2.RIGHT.rotated(TAU * float(i) / 30.0) * (110.0 + float(i % 4) * 28.0) + Vector2(game.get("pos")))
	enemies = game.get("enemies")
	for e in enemies:
		e.hp = 60.0
		e.max_life = 60.0

	var marks := [0.0, 5.0, 10.0, 20.0]
	var next_mark := 0
	for step in 1000:
		game.call("_process", 0.02)
		var t := float(step + 1) * 0.02
		if next_mark < marks.size() and t >= marks[next_mark]:
			print("[%s] t=%.0fs blood=%.0f domains=%d kills=%d hp=%d alive=%d" % [
				label, marks[next_mark], float(game.get("sem_blood")),
				int(game.get("sem_domains_opened")), int(game.get("kills")),
				int(game.get("hp")), (game.get("enemies") as Array).size()])
			next_mark += 1
