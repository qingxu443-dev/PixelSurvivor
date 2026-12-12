extends SceneTree

## 1.2 音频回归：逐挑战 BGM 档案、环境底噪、新角色/新敌人音效映射。
## 不依赖音频硬件：只检查表、路径、事件映射与 autoload 接线点。

const RunAudio = preload("res://systems/run_audio_1_2.gd")
const ModeRegistry = preload("res://core/mode_registry.gd")

var failures: Array = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _init() -> void:
	_check_challenge_coverage()
	_check_bgm_assets()
	_check_sfx_assets()
	_check_event_mapping()
	_check_autoload_wiring()
	if failures.is_empty():
		print("AUDIO 1.2 REGRESSION PASS: %d challenges, %d sfx keys" % [ModeRegistry.CHALLENGES.size(), RunAudio.SFX_PATHS_1_2.size()])
		quit(0)
		return
	for failure in failures:
		printerr("AUDIO 1.2 FAILURE: " + str(failure))
	printerr("AUDIO 1.2 REGRESSION FAILED: %d problem(s)" % failures.size())
	quit(1)

func _check_challenge_coverage() -> void:
	var profiles: Dictionary = RunAudio.BGM_PROFILES
	var seen: Dictionary = {}
	for id in ModeRegistry.CHALLENGES:
		check(profiles.has(id), "missing BGM profile: " + str(id))
		if not profiles.has(id):
			continue
		var sig := RunAudio.signature(str(id))
		check(not seen.has(sig), "duplicate BGM signature: %s -> %s" % [str(id), sig])
		seen[sig] = str(id)
		var p: Dictionary = profiles[id]
		check(RunAudio.BGM_KEYS.has(str(p.get("track", ""))), "unknown track for %s" % str(id))
		var pitch := float(p.get("pitch", 1.0))
		check(pitch >= 0.80 and pitch <= 1.20, "pitch out of range: " + str(id))
		# batch 13：±2 半音（0.8909 / 1.1225）会把芯片音色推到尖刺区，已收回 ±1
		check(pitch >= 0.9439 - 0.001 and pitch <= 1.0595 + 0.001, "pitch too extreme: " + str(id))
		for key in ["start_ratio", "loop_ratio"]:
			var ratio := float(p.get(key, 0.0))
			check(ratio >= 0.0 and ratio <= 0.85, "%s out of range: %s" % [str(key), str(id)])
	for id in profiles:
		check(ModeRegistry.CHALLENGES.has(id), "profile without challenge: " + str(id))

func _check_bgm_assets() -> void:
	# batch 15：五条 BGM 全部回到 Juhani Junkala《5 Action Chiptunes》（CC0）真曲。
	# 时长窗按原曲卡死，既能挡住占位/静音，也能挡住再被换成 synthetic 短循环：
	#   Title Screen 11.3 s（原包就短，单列窗口），Level 1/2/3 与 Ending 都在 44-82 s。
	var expect := {
		"title": [10.5, 12.5],
		"combat": [70.0, 78.0],
		"extraction": [69.0, 77.0],
		"extraction_hold": [78.0, 86.0],
		"ending": [42.0, 47.0],
	}
	for id in RunAudio.BGM_KEYS:
		var path := "res://assets/audio/bgm/%s.ogg" % str(id)
		check(ResourceLoader.exists(path), "missing bgm file: " + path)
		var stream = load(path)
		check(stream is AudioStreamOggVorbis, "bgm not ogg: " + path)
		check(expect.has(str(id)), "no duration window declared for bgm: " + str(id))
		if stream is AudioStreamOggVorbis and expect.has(str(id)):
			var bgm_len: float = stream.get_length()
			var win: Array = expect[str(id)]
			check(bgm_len >= float(win[0]) and bgm_len <= float(win[1]),
				"bgm not the pack track (%s -> %.2fs, expect %.1f-%.1f)" % [path, bgm_len, float(win[0]), float(win[1])])
	for map_id in ModeRegistry.MAPS:
		var ambient: Dictionary = RunAudio.ambient_profile(str(map_id))
		var path := str(ambient.get("path", ""))
		check(path != "" and ResourceLoader.exists(path), "missing ambient for " + str(map_id))

func _check_sfx_assets() -> void:
	for key in RunAudio.SFX_PATHS_1_2:
		var path := str(RunAudio.SFX_PATHS_1_2[key])
		check(ResourceLoader.exists(path), "missing sfx file for %s: %s" % [str(key), path])
		# batch 16：刃爆/收刃是素材包采样裁出来的短音，不得再挂 5 秒 Boss 登场轰鸣
		if str(key) == "lappland_burst" or str(key) == "lappland_burst_end":
			check(path.find("lappland_") >= 0, "%s should use pack sample: %s" % [str(key), path])
		check(RunAudio.SFX_POLICY.has(key), "missing policy for " + str(key))
	# batch 16：四条素材包采样的时长窗口，占位/整段原曲都会被挡下
	var sfx_len := {
		"world_facility_hum": [8.0, 20.0],
		"lappland_burst": [0.40, 0.70],
		"lappland_burst_end": [0.18, 0.40],
		"swing": [0.10, 0.30],
	}
	for id in sfx_len:
		var p := "res://assets/audio/sfx/%s.ogg" % str(id)
		var st = load(p) if ResourceLoader.exists(p) else null
		check(st != null, "missing pack sfx: " + p)
		if st != null:
			var l: float = st.get_length()
			var w: Array = sfx_len[str(id)]
			check(l >= float(w[0]) and l <= float(w[1]),
				"pack sfx length out of window (%s -> %.2fs, expect %.2f-%.2f)" % [p, l, float(w[0]), float(w[1])])
	for key in RunAudio.SFX_POLICY:
		check(RunAudio.SFX_PATHS_1_2.has(key), "policy without sfx: " + str(key))
		var policy: Dictionary = RunAudio.SFX_POLICY[key]
		check(int(policy.get("priority", 0)) >= 1 and int(policy.get("priority", 0)) <= 10, "priority out of range: " + str(key))
		check(float(policy.get("throttle", -1.0)) >= 0.0, "negative throttle: " + str(key))
		check(int(policy.get("concurrency", 0)) >= 1, "bad concurrency: " + str(key))

func _check_event_mapping() -> void:
	for ev in RunAudio.PESCHTA_EVENT_SFX:
		check(RunAudio.SFX_PATHS_1_2.has(str(RunAudio.PESCHTA_EVENT_SFX[ev])), "peschta event without sfx: " + str(ev))
	for ev in RunAudio.LAPPLAND_EVENT_SFX:
		check(RunAudio.SFX_PATHS_1_2.has(str(RunAudio.LAPPLAND_EVENT_SFX[ev])), "lappland event without sfx: " + str(ev))

func _check_autoload_wiring() -> void:
	var project := FileAccess.get_file_as_string("res://project.godot")
	check(project.find("RunAudioDirector=\"*res://systems/run_audio_director.gd\"") >= 0, "project.godot missing RunAudioDirector autoload")
	var director := FileAccess.get_file_as_string("res://systems/run_audio_director.gd")
	check(director.find("RunAudio.tick(scene, delta)") >= 0, "director missing tick")
	check(director.find("RunAudio.SFX_PATHS_1_2") >= 0, "director missing sfx injection")
	check(director.find("RunAudio.resolve_bgm") >= 0, "director missing per-challenge bgm resolve")
	check(director.find("loop_offset") >= 0, "director missing loop offset")
