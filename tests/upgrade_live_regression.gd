extends SceneTree

## "纸面升级"回归：验证过去会被阈值封顶吃掉的三个分支
## 在封顶等级之后依然有真实数值变化（drain / parry / afterimage）。
## 配合 upgrade_audit.py 的静态检查一起覆盖。

var game: Node2D
var checks := 0
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("UPGRADE LIVE FAIL: " + label)

func _boot(hero: String) -> void:
	game.set("mode_id", "survival")
	game.set("hero", hero)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")

func _enemy() -> Dictionary:
	return {"kind": "grunt", "elite": false, "pos": Vector2(400, 300), "uid": -1}

func _ghost() -> Array:
	return [{"pos": Vector2(400, 300), "dir": Vector2.RIGHT, "wait": 0.0}]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# --- knight.drain: 旧公式 Lv6 就到 24 杀封顶，Lv7-10 完全空级 ---
	_boot("knight")
	game.set("skills", {"drain": 6})
	game.set("hp", 5)
	game.set("max_hp", 5)
	game.set("drain_count", 28)
	game.call("on_kill", _enemy())
	_expect(int(game.get("drain_count")) == 29, "drain Lv6: 29 kills is below the 30-kill threshold")
	game.set("drain_count", 30)
	game.call("on_kill", _enemy())
	_expect(int(game.get("drain_count")) == 0, "drain Lv6: 30 kills triggers heal")
	game.set("skills", {"drain": 10})
	game.set("drain_count", 21)
	game.call("on_kill", _enemy())
	_expect(int(game.get("drain_count")) == 0, "drain Lv10: 22 kills triggers heal (was identical to Lv6)")

	# --- knight.parry: 旧公式 Lv4 就到 6 秒封顶，Lv5-10 完全空级 ---
	_boot("knight")
	game.set("skills", {"parry": 4})
	game.call("knight_skills", 0.02)
	var cd4 := float(game.get("parry_cooldown"))
	game.set("skills", {"parry": 10})
	game.set("parry_cooldown", 0.0)
	game.call("knight_skills", 0.02)
	var cd10 := float(game.get("parry_cooldown"))
	_expect(cd4 > cd10, "parry cooldown keeps shrinking past Lv4 (%.1f -> %.1f)" % [cd4, cd10])

	# --- phase.afterimage: 旧公式 Lv2 后残影数量封顶，伤害读的是 riftblade ---
	_boot("phase")
	game.set("skills", {"afterimage": 3, "riftblade": 1})
	game.set("phase_afterimages", _ghost())
	game.set("shots", [])
	game.call("attack", 0.02)
	var ghosts3: Array = (game.get("shots") as Array).filter(
		func(s): return str(s.get("source_id", "")) == "phase_afterimage")
	_expect(ghosts3.size() > 0, "afterimage Lv3 fires ghost blades")
	var dmg3 := float(ghosts3[0].get("amount", 0.0)) if ghosts3.size() > 0 else 0.0
	game.set("skills", {"afterimage": 10, "riftblade": 1})
	game.set("phase_afterimages", _ghost())
	game.set("shots", [])
	game.call("attack", 0.02)
	var ghosts10: Array = (game.get("shots") as Array).filter(
		func(s): return str(s.get("source_id", "")) == "phase_afterimage")
	_expect(ghosts10.size() > 0, "afterimage Lv10 fires ghost blades")
	var dmg10 := float(ghosts10[0].get("amount", 0.0)) if ghosts10.size() > 0 else 0.0
	_expect(dmg10 > dmg3, "afterimage Lv10 blades hit harder than Lv3 (%.2f -> %.2f)" % [dmg3, dmg10])

	game.free()
	if failures.is_empty():
		print("UPGRADE LIVE REGRESSION PASSED (%d assertions)" % checks)
		quit(0)
	else:
		print("UPGRADE LIVE REGRESSION FAILED: %d checks" % failures.size())
		quit(1)
