extends SceneTree

## 验证 sfx() 的按 key 并发与优先级抢占在真实 game 实例里生效。
var game: Node2D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	var mgr = game.get("audio_mgr")
	# 连续触发 6 次 pickup（并发上限 2），检查 active_count 不超过 2
	for i in 6:
		game.call("sfx", "pickup")
	print("PROBE pickup active=%d (limit 2)" % mgr.call("active_count", "pickup"))
	# 触发 hurt（高优先级）应能抢占
	game.call("sfx", "hurt")
	print("PROBE hurt active=%d" % mgr.call("active_count", "hurt"))
	# 直接核对纯逻辑层抢占（headless 下播放器 playing 行为不代表真机）
	print("PROBE preempt hurt<-pickup = '%s'" % mgr.call("preempt_candidate", "hurt", ["pickup", "hit"]))
	game.free()
	quit(0)
