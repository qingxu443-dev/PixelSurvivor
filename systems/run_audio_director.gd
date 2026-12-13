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
## batch 26：删掉全模式常驻的设施嗡鸣底噪——实机反馈所有模式都有“高频电子音”，
## 那条 -24 dB 的循环嗡鸣是唯一常驻音源；环境声改由 main.gd 的 LoopAmbience
## 按距离触发（只有靠近设施时才响）。移调也一并取消，详见 run_audio_1_2.gd。
## 五条 BGM 是 Juhani Junkala 原曲（tools/audio_1_2/import_bgm.py 母带）；
## 设施底噪/刃爆/收刃/挥砍是素材包采样（tools/audio_1_2/pack_sfx.py）。

const RunAudio = preload("res://systems/run_audio_1_2.gd")

var _applied_key := ""
var _registered_main := -1
var _main: Node = null
var _last_streak := 0
var _last_marks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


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
		return
	# 常规生存/无限/普通撤离：沿用 1.1 曲目，不再叠任何常驻底噪。
	# 环境声只在靠近设施时由 main.gd 的 LoopAmbience 触发。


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
	# batch 26 起禁止移调：+1 半音就会把芯片泛音推到刺耳区，实机听起来就是“高频电子音”。
	bgm.pitch_scale = clampf(float(profile.get("pitch", 1.0)), 0.99, 1.01)
	bgm.volume_db = float(profile.get("volume_db", -16.0))
	var start_ratio: float = clampf(float(profile.get("start_ratio", 0.0)), 0.0, 0.85)
	bgm.play(stream.get_length() * start_ratio)
	return true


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
