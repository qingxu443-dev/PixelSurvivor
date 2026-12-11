extends RefCounted
class_name AudioManager

## 1.1 统一音频管理。职责：
##   1) Music / SFX / UI 三条总线的独立音量与静音；
##   2) 同一音效的并发上限与高频事件节流；
##   3) BGM 淡入淡出；
##   4) 音量设置序列化（由宿主写档，这里只产出/解析字典）；
##   5) 暂停/恢复/重开/返回菜单的音频状态管理。
## 说明：本类不直接 new AudioStreamPlayer —— 播放器池由宿主（main.gd）持有，
##       本类负责"策略与状态"，宿主负责"音频节点"。这样逻辑可脱离音频硬件测试。

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_UI := "UI"

# 默认音量适中（约 -6 dB / -8 dB），避免首次启动爆音。
const DEFAULT_MUSIC_VOLUME := 0.7
const DEFAULT_SFX_VOLUME := 0.7
const DEFAULT_UI_VOLUME := 0.8
const MIN_DB := -60.0

var music_volume := DEFAULT_MUSIC_VOLUME
var sfx_volume := DEFAULT_SFX_VOLUME
var ui_volume := DEFAULT_UI_VOLUME
var music_muted := false
var sfx_enabled := true

# 记忆音量：总开关关闭 / 暂停前保存，恢复时回到原值而不是极小值。
var _sfx_volume_before_mute := DEFAULT_SFX_VOLUME
var _ui_volume_before_mute := DEFAULT_UI_VOLUME
var _music_volume_before_pause := DEFAULT_MUSIC_VOLUME

# 高频事件节流：key -> 上次播放时间戳（秒）。UI 音不节流。
var _last_played: Dictionary = {}
var _throttle: Dictionary = {}

# 淡入淡出状态
var _fade_active := false
var _fade_from := 0.0
var _fade_to := 0.0
var _fade_elapsed := 0.0
var _fade_duration := 0.0

# 并发上限：同一 key 在池中的同时播放数（由宿主查询）
const MAX_CONCURRENT_PER_KEY := 3

func _init() -> void:
	pass

# ---------- 音量 <-> dB ----------
static func volume_to_db(volume: float) -> float:
	var v := clampf(volume, 0.0, 1.0)
	if v <= 0.001:
		return MIN_DB
	return 20.0 * log(v) / log(10.0)

static func db_to_volume(db: float) -> float:
	if db <= MIN_DB:
		return 0.0
	return clampf(pow(10.0, db / 20.0), 0.0, 1.0)

func music_db() -> float:
	if music_muted:
		return MIN_DB
	return volume_to_db(music_volume)

func sfx_db() -> float:
	if not sfx_enabled:
		return MIN_DB
	return volume_to_db(sfx_volume)

func ui_db() -> float:
	if not sfx_enabled:
		return MIN_DB
	return volume_to_db(ui_volume)

# ---------- 总线管理（含降级）----------
## 在宿主 setup 阶段调用；创建 Music/SFX/UI 三条总线并挂到 Master。
## 返回成功创建的总线数；任何失败都记录但不抛错（音频不可用不影响主流程）。
func ensure_buses() -> int:
	var created := 0
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_UI]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			created += 1
			continue
		var idx := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, BUS_MASTER)
		created += 1
	_apply_bus_volumes()
	return created

func _apply_bus_volumes() -> void:
	_set_bus_db(BUS_MUSIC, music_db())
	_set_bus_db(BUS_SFX, sfx_db())
	_set_bus_db(BUS_UI, ui_db())

func _set_bus_db(bus_name: String, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, db)

func bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)

# ---------- 设置变更 ----------
func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	if not _fade_active:
		_set_bus_db(BUS_MUSIC, music_db())

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_set_bus_db(BUS_SFX, sfx_db())

func set_ui_volume(v: float) -> void:
	ui_volume = clampf(v, 0.0, 1.0)
	_set_bus_db(BUS_UI, ui_db())

func set_music_muted(m: bool) -> void:
	music_muted = m
	if not _fade_active:
		_set_bus_db(BUS_MUSIC, music_db())

## 一键静音 SFX+UI（音效总开关）。只切状态，不改写用户设定的音量值。
func set_sfx_enabled(enabled: bool) -> void:
	if sfx_enabled == enabled:
		return
	if enabled:
		sfx_volume = _sfx_volume_before_mute
		ui_volume = _ui_volume_before_mute
	else:
		_sfx_volume_before_mute = sfx_volume
		_ui_volume_before_mute = ui_volume
	sfx_enabled = enabled
	_set_bus_db(BUS_SFX, sfx_db())
	_set_bus_db(BUS_UI, ui_db())

# ---------- 节流与并发 ----------
## 为某个音效 key 设置最小重触发间隔（秒）。0 表示不节流。
func set_throttle(key: String, interval: float) -> void:
	_throttle[key] = maxf(interval, 0.0)

## 该 key 现在是否允许播放（用于宿主在 sfx() 前查询）。
func can_play(key: String, now: float) -> bool:
	var gap := float(_throttle.get(key, 0.0))
	if gap <= 0.0:
		return true
	var last := float(_last_played.get(key, -9999.0))
	if now - last < gap:
		return false
	_last_played[key] = now
	return true

func clear_throttles() -> void:
	_last_played.clear()

# ---------- BGM 淡入淡出 ----------
## 启动一次淡入/淡出（线性插值目标音量）。宿主每帧调用 update_fade(delta)。
func fade_music(to_volume: float, duration: float) -> void:
	_fade_to = clampf(to_volume, 0.0, 1.0)
	_fade_from = music_volume
	_fade_duration = maxf(duration, 0.0)
	_fade_elapsed = 0.0
	_fade_active = _fade_duration > 0.0 and not is_equal_approx(_fade_from, _fade_to)
	if not _fade_active:
		music_volume = _fade_to
		_set_bus_db(BUS_MUSIC, music_db())

func update_fade(delta: float) -> void:
	if not _fade_active:
		return
	_fade_elapsed += maxf(delta, 0.0)
	var t := clampf(_fade_elapsed / maxf(_fade_duration, 0.001), 0.0, 1.0)
	music_volume = lerpf(_fade_from, _fade_to, t)
	_set_bus_db(BUS_MUSIC, music_db())
	if t >= 1.0:
		_fade_active = false

func is_fading() -> bool:
	return _fade_active

# ---------- 场景状态 ----------
## 暂停：BGM 淡到低音量（不静音，保留氛围），记住暂停前的音量。
func on_pause() -> void:
	if not is_equal_approx(music_volume, 0.0):
		_music_volume_before_pause = music_volume
	fade_music(maxf(_music_volume_before_pause * 0.25, 0.0), 0.25)

func on_resume() -> void:
	fade_music(_music_volume_before_pause, 0.25)

## 重开 / 返回菜单：清掉节流状态并收敛淡入淡出，避免旧局的音效节奏带进新局。
func on_new_run() -> void:
	clear_throttles()
	_fade_active = false

func on_return_menu() -> void:
	clear_throttles()
	_fade_active = false

# ---------- 设置序列化 ----------
func to_settings() -> Dictionary:
	return {
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"ui_volume": ui_volume,
		"music_muted": music_muted,
		"sfx_enabled": sfx_enabled,
	}

func load_settings(s: Dictionary) -> void:
	music_volume = clampf(float(s.get("music_volume", DEFAULT_MUSIC_VOLUME)), 0.0, 1.0)
	sfx_volume = clampf(float(s.get("sfx_volume", DEFAULT_SFX_VOLUME)), 0.0, 1.0)
	ui_volume = clampf(float(s.get("ui_volume", DEFAULT_UI_VOLUME)), 0.0, 1.0)
	music_muted = bool(s.get("music_muted", false))
	sfx_enabled = bool(s.get("sfx_enabled", true))
	_sfx_volume_before_mute = sfx_volume
	_ui_volume_before_mute = ui_volume
	_music_volume_before_pause = music_volume
	_fade_active = false
	_apply_bus_volumes()
