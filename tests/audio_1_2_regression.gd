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
		for key in ["start_ratio", "loop_ratio"]:
			var ratio := float(p.get(key, 0.0))
			check(ratio >= 0.0 and ratio <= 0.85, "%s out of range: %s" % [str(key), str(id)])
	for id in profiles:
		check(ModeRegistry.CHALLENGES.has(id), "profile without challenge: " + str(id))

func _check_bgm_assets() -> void:
	for id in RunAudio.BGM_KEYS:
		var path := "res://assets/audio/bgm/%s.ogg" % str(id)
		check(ResourceLoader.exists(path), "missing bgm file: " + path)
	for map_id in ModeRegistry.MAPS:
		var ambient: Dictionary = RunAudio.ambient_profile(str(map_id))
		var path := str(ambient.get("path", ""))
		check(path != "" and ResourceLoader.exists(path), "missing ambient for " + str(map_id))

func _check_sfx_assets() -> void:
	for key in RunAudio.SFX_PATHS_1_2:
		var path := str(RunAudio.SFX_PATHS_1_2[key])
		check(ResourceLoader.exists(path), "missing sfx file for %s: %s" % [str(key), path])
		check(RunAudio.SFX_POLICY.has(key), "missing policy for " + str(key))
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
