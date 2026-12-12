extends Node

## 1.2 音频导演（autoload）。
##
## 为什么不直接在 main.gd 的每个技能分支里写 sfx：
##   - 佩施塔/拉普兰德的数据层已经把状态变化写成 events，音频只需要消费事件；
##   - main.gd 已经有 4000+ 行，音频接线集中在一个常驻节点更容易回退；
##   - 逐挑战 BGM 需要替换 main 已经启动的 combat 曲目，autoload 能在 run 变化时
##     重新装载段落与循环点，而不改 main 的播放状态机。
##
## 约束：只用仓库已有 OGG（CC0 素材包采样 + 原曲），不下载、不新增第三方素材包。
## 五条 BGM 是 Juhani Junkala 原曲（tools/audio_1_2/import_bgm.py 母带）；
## 设施底噪/刃爆/收刃/挥砍是素材包采样（tools/audio_1_2/pack_sfx.py）。

const RunAudio = preload("res://systems/run_audio_1_2.gd")

var _ambient: AudioStreamPlayer = null
var _ambient_path := ""
var _applied_key := ""
var _registered_main := -1
var _main: Node = null
var _last_streak := 0
var _last_marks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ambient = AudioStreamPlayer.new()
	_ambient.name = "AmbientLoop"
	_ambient.volume_db = -24.0
	if AudioServer.get_bus_index("Music") >= 0:
		_ambient.bus = "Music"
	add_child(_ambient)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if not scene.has_method("sfx"):
		return
	var bgm = scene.get("bgm_player")
	if bgm == null:
		return
	_main = scene
	_register_policy(scene)
	_inject_streams(scene)
	_apply_run_bgm(scene, bgm)
	RunAudio.tick(scene, delta)
	_watch_blade_hits(scene)
	_watch_marks(scene)
	_sync_pause(scene)


func _register_policy(scene: Node) -> void:
	var id := scene.get_instance_id()
	if id == _registered_main:
		return
	var mgr = scene.get("audio_mgr")
	if mgr == null:
		return
	for key in RunAudio.SFX_POLICY:
		var policy: Dictionary = RunAudio.SFX_POLICY[key]
		mgr.set_priority(str(key), int(policy.get("priority", 5)))
		mgr.set_throttle(str(key), float(policy.get("throttle", 0.0)))
		mgr.set_concurrency_limit(str(key), int(policy.get("concurrency", 1)))
	_registered_main = id


func _inject_streams(scene: Node) -> void:
	var streams = scene.get("sfx_streams")
	if not (streams is Dictionary):
		return
	for key in RunAudio.SFX_PATHS_1_2:
		if streams.has(key):
			continue
		var path := str(RunAudio.SFX_PATHS_1_2[key])
		if not ResourceLoader.exists(path):
			continue
		var stream = load(path)
		if stream != null:
			streams[key] = stream


func _apply_run_bgm(scene: Node, bgm) -> void:
	var mode := str(scene.get("mode_id"))
	var challenge := str(scene.get("challenge_id"))
	var map_id := str(scene.get("map_id"))
	var current := str(scene.get("bgm_id"))
	if current != "combat" and current != "extraction":
		_applied_key = ""
		_last_streak = 0
		_last_marks = 0
		_stop_ambient()
		return
	var cfg = scene.get("run_config")
	var run_id := ""
	if cfg is Dictionary:
		run_id = str(cfg.get("run_id", ""))
	if mode == "challenge" and RunAudio.BGM_PROFILES.has(challenge):
		var key := "%s|%s|%s" % [challenge, map_id, run_id]
		if key == _applied_key:
			return
		var profile: Dictionary = RunAudio.resolve_bgm("combat", mode, challenge, map_id)
		if _play_profile(bgm, profile):
			_applied_key = key
			_last_streak = 0
			_last_marks = 0
			_start_ambient(profile)
		return
	# 常规生存/无限/普通撤离：只补环境底噪，不改变 1.1 的曲目。
	var ambient: Dictionary = RunAudio.ambient_profile(map_id)
	_start_ambient({"ambient": str(ambient.get("path", "")), "ambient_pitch": float(ambient.get("pitch", 1.0))})


func _play_profile(bgm, profile: Dictionary) -> bool:
	var track := str(profile.get("track", ""))
	if track == "":
		return false
	var path := "res://assets/audio/bgm/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return false
	var stream = load(path)
	if stream == null:
		return false
	if stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		stream.loop = true
		var length: float = stream.get_length()
		var loop_ratio: float = clampf(float(profile.get("loop_ratio", 0.0)), 0.0, 0.85)
		stream.loop_offset = length * loop_ratio
	bgm.stream = stream
	bgm.pitch_scale = clampf(float(profile.get("pitch", 1.0)), 0.75, 1.25)
	bgm.volume_db = float(profile.get("volume_db", -16.0))
	var start_ratio: float = clampf(float(profile.get("start_ratio", 0.0)), 0.0, 0.85)
	bgm.play(stream.get_length() * start_ratio)
	return true


func _start_ambient(profile: Dictionary) -> void:
	var path := str(profile.get("ambient", ""))
	if path == "" or not ResourceLoader.exists(path):
		_stop_ambient()
		return
	if _ambient == null:
		return
	if _ambient.stream == null or _ambient_path != path:
		var stream = load(path)
		if stream is AudioStreamOggVorbis:
			stream = stream.duplicate()
			stream.loop = true
		_ambient.stream = stream
		_ambient_path = path
	_ambient.pitch_scale = clampf(float(profile.get("ambient_pitch", 1.0)), 0.75, 1.25)
	_ambient.stream_paused = false
	if not _ambient.playing:
		_ambient.play()


func _stop_ambient() -> void:
	if _ambient != null and _ambient.playing:
		_ambient.stop()


## 四刃刃痕增长即命中；只在总值上升时触发，节流交给 SFX_POLICY。
func _watch_blade_hits(scene: Node) -> void:
	var blades = scene.get("lappland_state")
	if not (blades is Dictionary):
		return
	if (blades as Dictionary).is_empty():
		_last_streak = 0
		return
	var total := 0
	for blade in blades.get("blades", []):
		total += int(blade.get("hit_streak", 0))
	if total > _last_streak:
		scene.sfx("lappland_blade_hit")
	_last_streak = total


## 猎印数量增长即“引猎”挂上标记。
func _watch_marks(scene: Node) -> void:
	var marks = scene.get("peschta_marked")
	if not (marks is Dictionary):
		return
	var size := (marks as Dictionary).size()
	if size > _last_marks:
		scene.sfx("peschta_mark")
	_last_marks = size


func _sync_pause(scene: Node) -> void:
	if _ambient == null:
		return
	_ambient.stream_paused = bool(scene.get("paused"))
