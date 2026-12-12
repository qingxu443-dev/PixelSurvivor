extends SceneTree

## 1.2 短乐句（jingle）回归（batch 10）。
##
## 验三层：
## 1. 选曲表：6 条 jingle 登记完整、cue 不重复、文件都在 res://assets/audio/sfx 下且能加载；
## 2. 规则：优先级抢占、冷却、同级不打断、BGM 压低；
## 3. 接线：main.gd 建出独立播放器、六个触发点真的调了 play_jingle。
## 不验听感与曲目情绪是否贴切 —— 那需要人耳，见 docs/AUDIO_1_2_JINGLES.md。

const Jingle12 = preload("res://systems/jingle_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("JINGLES 1.2 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# ---- 1. 表与素材 ----
	expect(Jingle12.validate().is_empty(), "登记表校验通过：%s" % [str(Jingle12.validate())])
	var keys: Array = Jingle12.keys()
	expect(keys.size() == 6, "6 条 jingle（实际 %d）" % keys.size())
	var expected := ["jingle_boss_intro", "jingle_chest", "jingle_defeat",
		"jingle_levelup", "jingle_unlock", "jingle_victory"]
	expect(keys == expected, "键名与预期一致：%s" % [str(keys)])

	var loaded := 0
	var total_len := 0.0
	for id in keys:
		var e: Dictionary = Jingle12.entry(str(id))
		var path := str(e.get("file", ""))
		expect(FileAccess.file_exists(path), "素材存在：" + path)
		var stream = load(path) if ResourceLoader.exists(path) else null
		expect(stream != null, "能加载：" + str(id))
		if stream != null:
			loaded += 1
			var length := float(stream.get_length())
			total_len += length
			# 表里的 length 是写文档时量的，允许 0.08 秒偏差（转码编码器会微调尾部）。
			expect(absf(length - Jingle12.length(str(id))) <= 0.08,
				"时长与表一致 %s（%.2f vs %.2f）" % [str(id), length, Jingle12.length(str(id))])
			expect(length > 0.3 and length < 2.2, "jingle 时长在 0.3~2.2 秒：" + str(id))
	expect(loaded == 6, "6 条全部可加载（实际 %d）" % loaded)
	expect(total_len > 5.0 and total_len < 9.0, "总时长约 7.5 秒（%.2f）" % total_len)

	# 每条都引用包内原文件名，便于回溯来源
	for id in keys:
		expect(str(Jingle12.entry(str(id)).get("source", "")).begins_with("music-jingles/"),
			"来源可回溯：" + str(id))

	# ---- 2. 规则 ----
	expect(Jingle12.priority("jingle_victory") > Jingle12.priority("jingle_levelup"), "通关压过升级")
	expect(Jingle12.priority("jingle_defeat") == Jingle12.priority("jingle_victory"), "通关/失败同级最高")
	expect(Jingle12.priority("jingle_boss_intro") > Jingle12.priority("jingle_chest"), "首领登场压过开箱")
	expect(Jingle12.priority("jingle_chest") == 3, "开箱是最软的一条")

	# 空闲：任何一条都能播
	for id in keys:
		expect(Jingle12.should_play("", 0.0, str(id)), "空闲时能播：" + str(id))
	# 未知 id 一律不播
	expect(not Jingle12.should_play("", 0.0, "nope"), "未知 id 不播")
	# 冷却内：同级/低级不打断
	expect(not Jingle12.should_play("jingle_levelup", 0.05, "jingle_chest"), "低优先级刚起音不抢播")
	# 冷却外：高优先级可以抢
	expect(Jingle12.should_play("jingle_levelup", 0.40, "jingle_victory"), "通关可以打断升级")
	# 同级不互相打断
	expect(not Jingle12.should_play("jingle_levelup", 0.60, "jingle_chest"), "低级不打断高级")
	expect(not Jingle12.should_play("jingle_unlock", 0.60, "jingle_unlock"), "同级不打断同级")
	# 已经放完（超过表内时长）就当作空闲
	expect(Jingle12.should_play("jingle_chest", 2.0, "jingle_levelup"), "前一条放完即可接播")
	# 正在播未知 key：按空闲处理，避免卡死
	expect(Jingle12.should_play("legacy_key", 0.02, "jingle_chest"), "未知在播 key 不阻塞")

	# BGM 压低
	expect(Jingle12.bgm_duck_db(-16.0, false) == -16.0, "没 jingle 时 BGM 不动")
	expect(Jingle12.bgm_duck_db(-16.0, true) == -16.0 + Jingle12.DUCK_DB, "有 jingle 时压低 9 dB")
	expect(Jingle12.DUCK_DB < 0.0, "压低值是负的增益")

	# ---- 3. 接线 ----
	var src := FileAccess.get_file_as_string("res://main.gd")
	for cue in ["jingle_levelup", "jingle_chest", "jingle_unlock", "jingle_boss_intro"]:
		expect(src.contains("play_jingle(\"%s\")" % cue), "main.gd 有调用点：" + cue)
	expect(src.contains("play_jingle(\"jingle_victory\" if success else \"jingle_defeat\")"),
		"局终按成败分叉选曲")
	expect(src.contains("_setup_jingles()"), "setup_audio 里调了 _setup_jingles")
	expect(src.contains("_update_jingle(delta)"), "_process 里每帧推进 jingle")
	expect(src.count("play_jingle(") >= 7, "play_jingle 调用点数量合理（%d）" % src.count("play_jingle("))

	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	expect(game.jingle_player != null, "独立 jingle 播放器建出来了")
	expect(game.jingle_streams.size() == 6, "6 条 jingle 都进了流表（%d）" % game.jingle_streams.size())
	if game.jingle_player != null:
		expect(game.jingle_player.bus == "Music" or game.jingle_player.bus == "MUSIC" or game.jingle_player.bus == "Master",
			"jingle 走音乐总线：" + str(game.jingle_player.bus))
		expect(game.jingle_player.volume_db <= 0.0, "默认不增益")

	# 真的能播：开箱那条最短，播完不会卡在 key 上
	game.set("settings_sfx", true)
	game.set("choosing", false)
	game.set("paused", false)
	game.set("dead", false)
	game.call("play_jingle", "jingle_levelup")
	expect(game.jingle_key == "jingle_levelup", "播完记录在 key 上")
	expect(game.jingle_player.playing, "音频真的在走")
	# 正在响升级时再要开箱（更低）：不打断，key 不变
	game.call("play_jingle", "jingle_chest")
	expect(game.jingle_key == "jingle_levelup", "低优先级被正在响的挡住")
	# 通关可以直接抢
	game.call("play_jingle", "jingle_victory")
	expect(game.jingle_key == "jingle_victory", "高优先级抢播成功")
	expect(game.bgm_player != null, "BGM 播放器存在，才谈得上压低")
	if game.bgm_player != null:
		game.set("bgm_player", game.bgm_player)
		game.call("_update_jingle", 0.016)
		expect(game.bgm_player.volume_db < -16.0, "jingle 响时 BGM 被压低（%.1f）" % game.bgm_player.volume_db)
	# 关音效 → 不播
	game.set("settings_sfx", false)
	game.set("jingle_key", "")
	game.call("play_jingle", "jingle_unlock")
	expect(game.jingle_key == "", "关音效后不播 jingle")

	game.free()
	_report()


func _report() -> void:
	if failures.is_empty():
		print("JINGLES 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("JINGLES 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
