extends SceneTree

## 1.2 循环底噪回归（batch 9）。
##
## 验两层：
## 1. 纯计算：距离衰减曲线、分贝映射、最近声源挑选、淡入淡出步进；
## 2. 接线：main.gd 建出了两条底噪播放器，撤离模式下有无人机/设施时目标增益会抬起来，
##    暂停与关音效时目标归零，且音量与增益单调对应。
## 不验听感 —— 混音归真机。

const LoopAmbience = preload("res://systems/loop_ambience_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("LOOP AMBIENCE 1.2 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# ---- 1. 纯计算 ----
	var voices: Array = LoopAmbience.voices()
	expect(voices.has("drone") and voices.has("hum"), "两条底噪都登记了")
	expect(LoopAmbience.sfx_key("drone") == "foe_drone_approach", "无人机用 foe_drone_approach")
	expect(LoopAmbience.sfx_key("hum") == "world_facility_hum", "设施用 world_facility_hum")
	expect(LoopAmbience.TICK > 0.0 and LoopAmbience.TICK <= 0.25, "刷新节流在 10 Hz 量级")
	expect(LoopAmbience.FADE_TIME >= 0.15 and LoopAmbience.FADE_TIME <= 1.0, "淡变时长合理")

	var drone := LoopAmbience.spec("drone")
	var full := float(drone.get("full", 0.0))
	var reach := float(drone.get("range", 0.0))
	expect(LoopAmbience.gain_at("drone", 0.0) == 1.0, "贴身满增益")
	expect(LoopAmbience.gain_at("drone", full) == 1.0, "内圈边界仍满增益")
	expect(LoopAmbience.gain_at("drone", reach) == 0.0, "外圈边界静音")
	expect(LoopAmbience.gain_at("drone", reach * 2.0) == 0.0, "更远仍静音")
	expect(LoopAmbience.gain_at("drone", -5.0) == 1.0, "负距离按贴身处理")
	var mid := LoopAmbience.gain_at("drone", (full + reach) * 0.5)
	expect(mid > 0.0 and mid < 1.0, "中间带是线性衰减（%.3f）" % mid)
	expect(LoopAmbience.gain_at("drone", (full + reach) * 0.25) > mid, "越近越响")

	var loud := LoopAmbience.gain_to_db("drone", 1.0)
	var quiet := LoopAmbience.gain_to_db("drone", 0.4)
	var silent := LoopAmbience.gain_to_db("drone", 0.0)
	expect(loud > quiet and quiet > silent, "分贝随增益单调")
	expect(silent > -80.0, "零增益给 floor 而不是负无穷")

	# 最近声源
	var points: Array = [Vector2(500, 0), Vector2(60, 0), {"pos": Vector2(20, 0)}]
	var near := LoopAmbience.nearest(Vector2.ZERO, points)
	expect(int(near.get("index", -1)) == 2, "字典形式的声源也能参与挑选")
	expect(LoopAmbience.target_gain("drone", Vector2.ZERO, []) == 0.0, "没有声源就是 0")
	expect(LoopAmbience.target_gain("drone", Vector2.ZERO, points) == 1.0, "最近的那台决定响度")
	expect(LoopAmbience.target_gain("drone", Vector2.ZERO, [Vector2(4000, 0)]) == 0.0, "全在范围外就是 0")

	# 淡变
	expect(LoopAmbience.approach(0.0, 1.0, LoopAmbience.FADE_TIME) == 1.0, "一个淡变时长走满")
	expect(LoopAmbience.approach(0.0, 1.0, 0.0) == 0.0, "零步长不动")
	var half := LoopAmbience.approach(0.0, 1.0, LoopAmbience.FADE_TIME * 0.5)
	expect(half > 0.4 and half < 0.6, "半程约一半（%.3f）" % half)
	expect(LoopAmbience.approach(1.0, 0.0, LoopAmbience.FADE_TIME * 0.5) < 0.6, "下落方向也平滑")
	expect(LoopAmbience.is_audible(0.5) and not LoopAmbience.is_audible(0.0), "静音阈值")

	# ---- 2. 接线 ----
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	expect(game.ambience_players.size() >= 2, "两条底噪播放器都建出来了")
	for voice in LoopAmbience.voices():
		var player: AudioStreamPlayer = game.ambience_players.get(str(voice), null)
		expect(player != null, "有播放器：" + str(voice))
		if player != null:
			expect(player.stream != null, "有音频流：" + str(voice))
			expect(player.stream.get("loop") == true, "流是循环的：" + str(voice))
			expect(player.bus == "SFX" or player.bus == "Master", "走音效总线：" + str(voice))

	# 撤离模式 + 附近无人机 → 目标抬起来
	game.set("mode_id", "extraction")
	game.set("choosing", false)
	game.set("paused", false)
	game.set("dead", false)
	game.enemies = []
	game.fx = []
	expect(game.call("_ambience_points", "drone").is_empty(), "没有无人机就没有声源点")
	game.enemies.append({"kind": "tracking_drone", "pos": game.pos + Vector2(40, 0), "hp": 10.0})
	expect(game.call("_ambience_points", "drone").size() == 1, "活着的无人机会被收进来")
	game.enemies.append({"kind": "tracking_drone", "pos": game.pos + Vector2(60, 0), "hp": 0.0})
	expect(game.call("_ambience_points", "drone").size() == 1, "已死的无人机不算声源")
	# 只有撤离模式启用无人机底噪
	game.set("mode_id", "survival")
	expect(game.call("_ambience_points", "drone").is_empty(), "非撤离模式不启用无人机底噪")
	game.set("mode_id", "extraction")

	# 跑几拍淡入，增益应当上来
	for i in 12:
		game.call("_update_ambience", 0.05)
	expect(float(game.ambience_gain.get("drone", 0.0)) > 0.3, "无人机底噪淡入（%.3f）" % float(game.ambience_gain.get("drone", 0.0)))
	var drone_player: AudioStreamPlayer = game.ambience_players.get("drone", null)
	expect(drone_player != null and drone_player.playing, "淡入后确实在播")

	# 暂停 → 目标归零并淡出
	game.set("paused", true)
	for i in 20:
		game.call("_update_ambience", 0.05)
	expect(float(game.ambience_gain.get("drone", 0.0)) <= LoopAmbience.SILENT, "暂停后淡到无声")
	expect(not drone_player.playing, "无声就停播放器，不空转")
	game.set("paused", false)

	# 关音效 → 同样归零
	for i in 12:
		game.call("_update_ambience", 0.05)
	game.set("settings_sfx", false)
	for i in 20:
		game.call("_update_ambience", 0.05)
	expect(float(game.ambience_gain.get("drone", 0.0)) <= LoopAmbience.SILENT, "关音效后淡到无声")
	game.set("settings_sfx", true)

	# 设施运转 → hum 有目标；全静默设施 → 无声源
	game.set("facility_sites", [{"kind": "power_node", "pos": game.pos + Vector2(30, 0), "state": "idle"}])
	expect(game.call("_ambience_points", "hum").is_empty(), "待激活设施不发声")
	game.set("facility_sites", [{"kind": "power_node", "pos": game.pos + Vector2(30, 0), "state": "operating"}])
	expect(game.call("_ambience_points", "hum").size() == 1, "运转中的设施发声")
	for i in 12:
		game.call("_update_ambience", 0.05)
	expect(float(game.ambience_gain.get("hum", 0.0)) > 0.3, "设施底噪淡入（%.3f）" % float(game.ambience_gain.get("hum", 0.0)))

	game.free()
	_report()


func _report() -> void:
	if failures.is_empty():
		print("LOOP AMBIENCE 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("LOOP AMBIENCE 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
