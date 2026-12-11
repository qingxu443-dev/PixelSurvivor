extends SceneTree

## 1.1 统一音频管理回归测试。
## 覆盖：音量<->dB、静音、总线创建、节流、淡入淡出、场景状态、设置持久化、降级。

const AudioMgr = preload("res://systems/audio_manager.gd")

var failures: Array[String] = []
var checks := 0

func _expect(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)
		push_error("AUDIO FAILURE: " + label)

func _run() -> void:
	var mgr := AudioMgr.new()

	# --- 音量 <-> dB ---
	_expect(is_equal_approx(AudioMgr.volume_to_db(1.0), 0.0), "full volume is 0 dB")
	_expect(AudioMgr.volume_to_db(0.0) <= -59.0, "zero volume floors at MIN_DB")
	_expect(is_equal_approx(AudioMgr.volume_to_db(0.5), 20.0 * log(0.5) / log(10.0)), "half volume maps to -6 dB")
	_expect(AudioMgr.db_to_volume(AudioMgr.volume_to_db(0.37)) > 0.36, "volume<->db roundtrip")
	_expect(is_equal_approx(AudioMgr.db_to_volume(-60.0), 0.0), "MIN_DB maps to silence")
	_expect(is_equal_approx(AudioMgr.volume_to_db(2.0), 0.0), "over-unity volume is clamped")

	# --- 默认音量适中（首启不爆音）---
	_expect(mgr.music_volume > 0.5 and mgr.music_volume < 0.85, "default music volume is moderate")
	_expect(mgr.sfx_volume > 0.5 and mgr.sfx_volume < 0.85, "default sfx volume is moderate")

	# --- 静音 ---
	mgr.set_music_muted(true)
	_expect(mgr.music_db() <= -59.0, "muted music is silent")
	mgr.set_music_muted(false)
	_expect(mgr.music_db() > -59.0, "unmute restores music")

	# --- 总线（含降级）---
	var created := mgr.ensure_buses()
	_expect(created == 3, "three buses created")
	_expect(AudioServer.get_bus_index(AudioMgr.BUS_MUSIC) >= 0, "Music bus exists")
	_expect(AudioServer.get_bus_index(AudioMgr.BUS_SFX) >= 0, "SFX bus exists")
	_expect(AudioServer.get_bus_index(AudioMgr.BUS_UI) >= 0, "UI bus exists")
	# 幂等：再调一次不会翻倍
	var created2 := mgr.ensure_buses()
	_expect(created2 == 3, "bus creation is idempotent")
	_expect(AudioServer.bus_count == 4, "bus count stays at Master+3")

	# --- 独立音量写总线 ---
	mgr.set_sfx_volume(0.3)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioMgr.BUS_SFX)), AudioMgr.volume_to_db(0.3)), "sfx volume applied to SFX bus")
	mgr.set_ui_volume(0.9)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioMgr.BUS_UI)), AudioMgr.volume_to_db(0.9)), "ui volume applied to UI bus")

	# --- 总开关：关->静音，开->恢复 ---
	mgr.set_sfx_enabled(false)
	_expect(is_equal_approx(mgr.sfx_db(), -60.0), "sfx disabled mutes sfx")
	mgr.set_sfx_enabled(true)
	_expect(mgr.sfx_db() > -59.0, "sfx enabled restores sfx")

	# --- 节流 ---
	mgr.set_throttle("hit", 0.1)
	_expect(mgr.can_play("hit", 1.0), "first hit plays")
	_expect(not mgr.can_play("hit", 1.05), "hit inside throttle window is skipped")
	_expect(mgr.can_play("hit", 1.11), "hit after window plays")
	_expect(mgr.can_play("ui_click", 1.01), "unthrottled key always plays")
	mgr.set_throttle("ui_click", 0.0)
	_expect(mgr.can_play("ui_click", 1.02), "explicit zero disables throttle")
	mgr.clear_throttles()
	mgr.set_throttle("hit", 0.5)
	_expect(mgr.can_play("hit", 2.0), "cleared throttle resets history")

	# --- 淡入淡出 ---
	mgr.music_volume = 1.0
	mgr.fade_music(0.0, 0.5)
	_expect(mgr.is_fading(), "fade is active")
	mgr.update_fade(0.25)
	_expect(mgr.music_volume > 0.4 and mgr.music_volume < 0.6, "fade reaches midpoint at half duration")
	mgr.update_fade(0.3)
	_expect(not mgr.is_fading(), "fade completes")
	_expect(is_equal_approx(mgr.music_volume, 0.0), "fade lands on target")
	# 时长 0 的淡入立即完成
	mgr.fade_music(0.8, 0.0)
	_expect(not mgr.is_fading() and is_equal_approx(mgr.music_volume, 0.8), "zero-duration fade is immediate")

	# --- 场景状态 ---
	mgr.music_volume = 0.8
	mgr.on_pause()
	_expect(mgr.is_fading(), "pause triggers a fade")
	for i in 20: mgr.update_fade(0.05)
	_expect(mgr.music_volume < 0.3, "pause ducks music")
	mgr.on_resume()
	for i in 20: mgr.update_fade(0.05)
	_expect(mgr.music_volume > 0.7, "resume restores music")
	mgr.on_new_run()
	_expect(not mgr.is_fading(), "new run cancels fade")
	_expect(mgr.can_play("hit", 100.0), "new run clears throttles")
	mgr.on_return_menu()
	_expect(not mgr.is_fading(), "return menu cancels fade")

	# --- 设置序列化往返 ---
	mgr.music_volume = 0.42
	mgr.sfx_volume = 0.63
	mgr.ui_volume = 0.81
	mgr.music_muted = true
	var settings := mgr.to_settings()
	var mgr2 := AudioMgr.new()
	mgr2.load_settings(settings)
	_expect(is_equal_approx(mgr2.music_volume, 0.42), "music volume persists")
	_expect(is_equal_approx(mgr2.sfx_volume, 0.63), "sfx volume persists")
	_expect(is_equal_approx(mgr2.ui_volume, 0.81), "ui volume persists")
	_expect(mgr2.music_muted, "mute flag persists")
	# 缺失字段时用默认值，不崩
	var mgr3 := AudioMgr.new()
	mgr3.load_settings({})
	_expect(is_equal_approx(mgr3.music_volume, AudioMgr.DEFAULT_MUSIC_VOLUME), "missing setting falls back to default")

	# --- 按 key 并发限制（新增）---
	var cm := AudioMgr.new()
	_expect(cm.active_count("hit") == 0, "active count starts at zero")
	_expect(cm.can_acquire("hit"), "acquire allowed while under limit")
	cm.note_started("hit")
	cm.note_started("hit")
	cm.note_started("hit")
	_expect(cm.active_count("hit") == 3, "three concurrent hits tracked")
	_expect(not cm.can_acquire("hit"), "fourth hit blocked at default per-key limit")
	cm.set_concurrency_limit("pickup", 2)
	_expect(cm.concurrency_limit("pickup") == 2, "per-key override respected")
	_expect(cm.can_acquire("ui_click"), "UI key never blocked by concurrency")
	cm.note_started("ui_click")
	_expect(cm.active_count("ui_click") == 0, "UI key not counted")
	cm.note_finished("hit")
	_expect(cm.active_count("hit") == 2, "finish decrements count")
	cm.note_finished("hit")
	cm.note_finished("hit")
	cm.note_finished("hit")  # 多调一次不应变负
	_expect(cm.active_count("hit") == 0, "over-finish floors at zero")
	cm.clear_active()
	_expect(cm.active_count("hit") == 0, "clear_active resets all")

	# --- 音效优先级与抢占（新增）---
	_expect(cm.priority_of("hurt") > cm.priority_of("hit"), "hurt outranks hit")
	_expect(cm.priority_of("level") > cm.priority_of("pickup"), "level outranks pickup")
	_expect(cm.priority_of("ui_click") == 1, "UI sound has lowest priority")
	_expect(cm.priority_of("unknown_key") == AudioMgr.PRIORITY_DEFAULT, "unknown key uses default priority")
	var victim := cm.preempt_candidate("hurt", ["hit", "pickup", "shot_smg"])
	_expect(victim == "pickup", "preempt picks the weakest active sound")
	_expect(cm.preempt_candidate("pickup", ["hurt", "boss"]) == "", "low priority cannot preempt")
	_expect(cm.preempt_candidate("hurt", ["hurt"]) == "", "equal priority cannot preempt")
	_expect(cm.preempt_candidate("level", ["hit"]) == "hit", "high priority preempts mid priority")

	# --- 音量异常值处理（新增）---
	_expect(is_equal_approx(AudioMgr.sanitize_volume(NAN, 0.7), 0.7), "NaN falls back to default")
	_expect(is_equal_approx(AudioMgr.sanitize_volume(INF, 0.7), 0.7), "+inf falls back to default")
	_expect(is_equal_approx(AudioMgr.sanitize_volume(-INF, 0.7), 0.7), "-inf falls back to default")
	_expect(is_equal_approx(AudioMgr.sanitize_volume(-2.0, 0.7), 0.0), "negative clamps to zero")
	_expect(is_equal_approx(AudioMgr.sanitize_volume(5.0, 0.7), 1.0), "over-unity clamps to one")
	var mgrBad := AudioMgr.new()
	mgrBad.load_settings({"music_volume": NAN, "sfx_volume": INF, "ui_volume": -3.0})
	_expect(is_equal_approx(mgrBad.music_volume, AudioMgr.DEFAULT_MUSIC_VOLUME), "corrupt music setting uses default")
	_expect(is_equal_approx(mgrBad.sfx_volume, AudioMgr.DEFAULT_SFX_VOLUME), "corrupt sfx setting uses default")
	_expect(is_equal_approx(mgrBad.ui_volume, 0.0), "out-of-range ui setting clamps")
	mgrBad.set_ui_volume(NAN)
	_expect(is_equal_approx(mgrBad.ui_volume, AudioMgr.DEFAULT_UI_VOLUME), "set_ui_volume rejects NaN")

	# --- UI 音量独立持久化（新增）---
	var mgrUI := AudioMgr.new()
	mgrUI.set_ui_volume(0.55)
	var ui_settings := mgrUI.to_settings()
	_expect(ui_settings.has("ui_volume"), "ui volume serialized")
	_expect(ui_settings.has("sfx_enabled"), "sfx enabled flag serialized")
	var mgrUI2 := AudioMgr.new()
	mgrUI2.load_settings(ui_settings)
	_expect(is_equal_approx(mgrUI2.ui_volume, 0.55), "ui volume roundtrips independently")

	# --- 降级：资源/总线缺失不报错 ---
	var mgr4 := AudioMgr.new()
	_expect(mgr4.bus_index("NO_SUCH_BUS") == -1, "missing bus reported as -1, no crash")
	mgr4.set_sfx_volume(0.5) # 总线不存在时只更新状态
	_expect(is_equal_approx(mgr4.sfx_volume, 0.5), "volume state updates even without buses")

	# 清理测试创建的总线，避免影响同进程其他测试
	for bus_name in [AudioMgr.BUS_MUSIC, AudioMgr.BUS_SFX, AudioMgr.BUS_UI]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			AudioServer.remove_bus(idx)

	if failures.is_empty():
		print("AUDIO MANAGER REGRESSION PASS (%d assertions): volume/db, mute, buses, throttle, per-key concurrency, priority, fade, scene state, persistence, anomaly handling, degradation" % checks)
	else:
		print("AUDIO MANAGER REGRESSION FAIL: %d" % failures.size())
		for f in failures: print("  - " + f)
	quit(0 if failures.is_empty() else 1)

func _initialize() -> void:
	call_deferred("_run")
