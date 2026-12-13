extends Node2D

const Data = preload("res://data.gd")
const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const Art = preload("res://art.gd")
const ModeRegistry = preload("res://core/mode_registry.gd")
const RunConfig = preload("res://core/run_config.gd")
const ExtractionFeedback = preload("res://core/extraction_feedback.gd")
const EntityFeedback = preload("res://core/entity_feedback.gd")
const RunContext = preload("res://core/run_context.gd")
const ExtractionRules = preload("res://core/extraction_rules.gd")
const MissionGraph = preload("res://systems/mission_graph.gd")
const ExtractionFlow = preload("res://systems/extraction_flow.gd")
const EncounterDirector = preload("res://systems/encounter_director.gd")
const ThreatBudget = preload("res://systems/threat_budget.gd")
const EliteAffixes = preload("res://systems/elite_affixes.gd")
const BossProfiles = preload("res://systems/boss_profiles_1_2.gd")
const FacilitySites = preload("res://systems/facility_sites_1_2.gd")
const ExtractionEvents = preload("res://systems/extraction_events_1_2.gd")
const LoopAmbience = preload("res://systems/loop_ambience_1_2.gd")
const Jingle12 = preload("res://systems/jingle_1_2.gd")
const BossSheet = preload("res://systems/boss_sheet_1_2.gd")
const CityRoute = preload("res://systems/city_route_1_2.gd")
const BossAnim12 = preload("res://systems/boss_anim_1_2.gd")
const SkillFx12 = preload("res://systems/skill_fx_1_2.gd")
const RewardLedger = preload("res://systems/reward_ledger.gd")
const ChallengeBriefing = preload("res://core/challenge_briefing.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const LapplandBlades = preload("res://systems/lappland_blades.gd")
const SemRules = preload("res://systems/semmelweis_rules.gd")
const TrialRunner = preload("res://challenges/trial_runner.gd")
const ChallengeFramework = preload("res://core/challenge_framework.gd")
const ChallengeSkills = preload("res://data/challenge_skills.gd")
const RecordStore = preload("res://systems/record_store.gd")
const SaveManager = preload("res://systems/save_manager.gd")
const HeroUnlocks = preload("res://core/hero_unlocks.gd")
const SaveMigration = preload("res://core/save_migration_1_2.gd")
const Catalog = preload("res://data/content_catalog.gd")
const FlameRunner = preload("res://challenges/flame_calamity_runner.gd")
const FlameBranches = preload("res://challenges/flame_branch_runtime.gd")
const CrimsonRunner = preload("res://challenges/crimson_circulation_runner.gd")
const DevLog = preload("res://systems/dev_log.gd")
const VfxLibrary = preload("res://systems/vfx_library.gd")
const SkillText = preload("res://data/skill_text.gd")
const AudioMgr = preload("res://systems/audio_manager.gd")
const Relics1_2 = preload("res://systems/relics_1_2.gd")
## 红果幻象：2 秒牵引窗口，半径取诱饵基础半径的 3/4 再叠节点加成。
const RED_FRUIT_SECONDS := 2.0
const RED_FRUIT_RADIUS := 150.0
const Achievements1_2 = preload("res://systems/achievements_1_2.gd")
const WarArchive = preload("res://systems/war_archive.gd")
const MapLayout = preload("res://systems/map_layout_1_2.gd")
const MapNavigation = preload("res://systems/map_navigation.gd")
const HudLayout12 = preload("res://systems/hud_layout_1_2.gd")
const TouchScroll12 = preload("res://systems/touch_scroll_1_2.gd")

## 精灵特效总开关。设为 false 就退回纯程序化绘制，用来隔离渲染问题。
const VFX_SPRITES := true
const VFX_MAX_LIVE := 48        # 同时存在的精灵特效上限，超出丢最早的一个
const VFX_HIT_COOLDOWN := 0.06  # 命中火花的全局节流，避免一次群伤铺满屏幕
const VFX_VIEW_MARGIN := 420.0  # 离玩家超过这个距离的特效根本不生成（视口对角线约 367）

## 每个角色开火瞬间的施法特效。位置沿朝向推出去几像素，因为素材原图 40-160
## 像素，角色本体只有 12-24，压在正中心会把角色完全盖住。
## reach 是沿朝向前推的距离；tint 让共用的 arcane_cast 区分角色。
const VFX_CAST := {
	# fire_cast is a 64x64 ring of fire. At 0.52 it was 33 px across and sat
	# centred on a 22 px hero already ringed by the team-colour arc, so on a
	# screenshot it read as a shield aura. Pushed 14 px along the aim at 0.38
	# it is a 24 px burst that starts at the hand instead of enclosing the body.
	"mage": {"id": "fire_cast", "scale": 0.38, "reach": 14.0, "tint": Color.WHITE},
	"sniper": {"id": "railgun_shot", "scale": 0.60, "reach": 22.0, "tint": Color.WHITE, "rotate": true},
	"engineer": {"id": "muzzle_flash", "scale": 0.80, "reach": 8.0, "tint": Color.WHITE},
	"warden": {"id": "arcane_cast", "scale": 0.50, "reach": 9.0, "tint": Color("c9a6ff")},
	"knight": {"id": "", "scale": 0.0, "reach": 0.0, "tint": Color.WHITE},
	"phase": {"id": "arcane_cast", "scale": 0.45, "reach": 10.0, "tint": Color("8be8ff")},
	"semmelweis": {"id": "arcane_cast", "scale": 0.45, "reach": 9.0, "tint": Color("e4546b")},
}

const MAP := Rect2(0, 0, 1600, 1200)
const HP_CAP := 10
const TEMP_CAP := 5
const TEMP_TIME := 60.0
# ===== 难度参数 =====
const WAVE_INTERVAL := 1.2
const WAVE_BASE := 3
const RING_INTERVAL := 60.0
const STICK_RADIUS := 36.0

var textures = {}
# 地面范围提示用的径向渐变贴图，懒加载一次、全场景共用（见 soft_disc）。
var radial_soft_texture: GradientTexture2D = null
var relic_textures = {}
var sfx_players = []
var sfx_player_keys = []   # 与 sfx_players 同下标：该池位当前播放的 key（空串=空闲）
var sfx_streams = {}
var bgm_player: AudioStreamPlayer = null
var bgm_id := ""
var stars = []

var hero = ""
var mode_id := "survival"
var map_id := "industrial"
var difficulty_id := "normal"
var challenge_id := "breakout"
var run_config: Dictionary = {}
var profile: Dictionary = {}
var profile_write_error := ""
var record_write_error := ""
var settings_sfx := true
var audio_mgr: AudioManager = null
# 1.2 循环底噪（batch 9）：独立于 8 个一次性池位，按距离衰减/淡入淡出。
var ambience_players := {}   # voice -> AudioStreamPlayer
var ambience_gain := {}      # voice -> 当前增益 0..1
# 1.2 batch 10：短乐句走独立播放器（MUSIC 总线 + 压 BGM），不抢 8 个一次性池位。
var jingle_player: AudioStreamPlayer = null
var jingle_streams := {}
var jingle_key := ""
var jingle_elapsed := 0.0
const BGM_BASE_DB := -16.0
var ambience_tick := 0.0
var settings_vibration := true
## §34 可访问性：强光/闪光强度（0 关闭 / 1 减弱 / 2 标准）与屏幕震动开关。
var settings_flash_level := 2
var settings_screen_shake := true
var shake_time := 0.0
var shake_power := 0.0
## 撤离规则说明是否已经主动看过（只用于决定首次是否自动弹出，不阻止再次查看）。
var extraction_rules_seen := false
## §11.2 局内地图：可随时开关，未探索区域只画暗底，不泄露细节。
var map_overlay_open := false
var map_explored: Dictionary = {}
var map_explore_timer := 0.0
var joystick_scale := 1.0
var joystick_offset := Vector2.ZERO
var touch_layout: Dictionary = {}
var layout_draft: Dictionary = {}
var layout_preview: Control
var layout_selected_control := "aim_center"
var layout_dragging := false
var layout_original_scale := 1.0
var codex_seen: Dictionary = {}
var event_timer := 180.0
var active_event := ""
var event_pos := Vector2.ZERO
var event_state := ""
var event_wave_timer := 0.0
var event_waves_spawned := 0
var event_target_uid := -1
var event_seen: Dictionary = {}
var storm_active := false
var energy_fragments := 0
var facility_guard_uid := -1
var facility_guard_pos := Vector2.ZERO
var facility_seal_active := false
var facility_seal_timer := 0.0
var facility_seal_wave_timer := 0.0
var facility_seal_waves := 0
var facility_seal_pos := Vector2.ZERO
var pending_chest_relic_bonus := false
var map_hazard_timer := 24.0
var map_hazards: Array = []
var facility_nodes: Array = []
var nearby_facility := -1
var active_facility := ""
# 1.2 六类撤离设施（P1-02）：实体在 systems/facility_sites_1_2.gd，这里只存本局实例与派生态。
var facility_sites: Array = []
var facility_site_near := -1
var facility_channel_index := -1
var facility_spawn_block := 0.0
var facility_reveal_left := 0.0
var facility_scan_left := 0.0
# 1.2 城区空间结构（P1-03）：分区/风险/竞技场/路线，逻辑在 systems/city_route_1_2.gd。
var city_route: Dictionary = {}
var city_area_id := -1
var city_area_role := ""
var city_area_hint := ""
var city_area_color := Color("cdd6e6")
var city_area_banner_left := 0.0
# 美术层：地面纹理与地表装饰全部程序化生成（同 seed 一致），不引入新素材文件。
## 1.2 手工像素美术（tools/art_1_2 生成，资源缺失时全部回退到程序化画法）。
const Art12 = preload("res://systems/art_1_2.gd")
var map_floor_tex: Texture2D = null
var map_wall_tex: Texture2D = null
var map_floor_tex_b: Texture2D = null
var map_wall_tex_b: Texture2D = null
# P1-04：墙顶盖贴图（64×12），让墙有顶面厚度；缺图时退回原来的 2px 亮线。
var map_wall_cap_tex: Texture2D = null
var map_decals: Array = []
var hero_move_dir := Vector2.ZERO
var hero_anim_phase := 0.0
# ===== 1.2 限时撤离模式 =====
# 撤离模式的世界状态。数值全部来自 core/extraction_rules.gd 的占位配置，
# DEC 冻结前不得当作最终平衡值。
var extraction_ctx := {}
var extraction_flow := {}
var extraction_mission := {}
var extraction_director := {}
var extraction_ledger := {}
var extraction_device_pos := Vector2.ZERO
var extraction_pad_pos := Vector2.ZERO
var extraction_interact := ""
var extraction_resolved := false
var extraction_spawn_timer := 0.0
# ===== 1.2 WP6 撤离随机事件池（预案 §20.4）=====
# 调度器只管「抽哪几个、什么时候开始」；效果由 _update_extraction_events 应用。
var ext_event_state: Dictionary = {}
var ext_event_id := ""
var ext_event_stage := ""            # warning / active
var ext_event_time := 0.0
var ext_event_pos := Vector2.ZERO
var ext_event_uid := -1
var ext_event_progress := 0.0
var ext_event_away := 0.0
var ext_event_wave := 0.0
var ext_event_site := -1
var ext_event_rewarded := false
var ext_event_last_pos := Vector2.ZERO
## 本局事件序列（复盘/日志用，不直接展示给玩家）。
var dev_events: Array = []
## 威胁预算用：滞留判定锚点与累计时间，以及"刚刚清空"的边沿标记。
var threat_idle_anchor := Vector2.ZERO
var threat_idle_time := 0.0
var threat_was_empty := false
const EXTRACTION_CELL := 40.0
# ===== 1.2 地图布局（WP3→WP4）=====
# 只有撤离模式会填这张表；旧模式的 world_map 保持空字典，所有碰撞/寻路调用
# 都退化成空操作，1.1 的手写场地行为不变。
var world_map: Dictionary = {}
var nav_requests := 0
const PLAYER_RADIUS := 9.0
const NAV_INTERVAL := 0.55
const NAV_FRAME_BUDGET := 4
# ===== 1.2 两名新角色的局内状态 =====
var peschta_companion := {}
var peschta_lure_pos := Vector2.ZERO
var peschta_lure_time := 0.0
## 红果幻象（red_fruit_lure）：在诱饵点留一个 2 秒的牵引锚点。
var peschta_red_fruit_pos := Vector2.ZERO
var peschta_red_fruit_time := 0.0
var peschta_marked := {}
## 升级候选动态权重：记录最近每次升级出现过的分支（规格 4.3）。
var draft_history: Array = []
var peschta_thorn_cooldown := {}
# 佩施塔：休眠累计时间与形态切换输入节流。
var peschta_dormant_time := 0.0
var peschta_form_cooldown := 0.0
var peschta_form_timer := 0.0
var lappland_state := {}
var lappland_focus_id := ""
var lappland_focus_manual := false
var trial_state := {}
var nearby_trial_node := -1
# 试炼节点修复：最近的可修复节点下标，以及当前试炼的临时强化汇总（移动/减伤/Boss 增伤）。
var nearby_trial_repair := -1
var trial_buff_mods: Dictionary = {}
var trial_stage_seen := 0
var temporary_damage_bonus := 0.0
var temporary_area_bonus := 0.0
var temporary_bonus_time := 0.0
var facility_button: Button
var focus_button: Button
var decoy_button: Button
# 佩施塔三形态按钮 + 上下文按钮，拉普兰德群刃按钮。
var form_buttons: Array = []
var companion_button: Button
var burst_button: Button
var event_time := 0.0
var boss_spawned := false
var boss_defeated := false
var challenge_wave := 0
var challenge_success := false
var breakout_kill_time := -1.0
var phase_dodge_state: Dictionary = {}
var flame_runner = null
var flame_branches = null
var crimson_runner = null
var crimson_interact_finger := -1
var crimson_unlock_flash := 0.0
var flame_wall_speed_time := 0.0
var delayed_zones: Array = []
var boss_volley_queue: Array = []
var retry_guard_until := 0.0
var flame_burst_chaining := false
var guardian_seq := 0
var run_result: Dictionary = {}
var pending_run_result: Dictionary = {}
var pending_restore := ""
var pos = MAP.size / 2
var hp = 6
var max_hp = 6
var temp_hearts = []
var chest_shields: Array[float] = [] # 宝箱兜底护盾：每层吸收 1 次伤害，持续 10 秒
var invincible = 0.0
var regen_timer = 0.0
var shield_timer = 0.0
var still_time = 0.0
var freeze_time = 0.0
var relics = {}          # id -> 冷却剩余秒数
var relic_upgrades = {}
# 1.2 藏品的单局运行状态：id -> {stacks, value, charges, cooldown, used}
var relic_1_2_state: Dictionary = {}
# 战术标记器：uid -> 标记剩余秒数
var relic_marked_targets: Dictionary = {}
var pending_relic = ""
# 1.2 §82.3 藏品稀有度抽样：最近一次宝箱的权重快照（id -> 权重）与兜底次数，供摘要/测试读取。
var last_relic_weight_snapshot: Dictionary = {}
var fallback_relic_rolls := 0
# 1.2 撤离规则变体挑战 ID（zero_supply / high_risk_recovery / signal_silence），空为普通撤离。
var extraction_variant_id := ""
# 1.2 撤离变体的结算指标：带出的高价值物资数、撤离完成时间。
var extraction_high_value_carried := 0
var extraction_complete_time := -1.0
# 1.2 藏品：诱饵信号器（decoy_beacon）主动部署的实体与剩余时间。
var decoy_beacon_entity: Dictionary = {}
var decoy_beacon_cooldown := 0.0
# 1.2 藏品：精英追踪器（elite_tracker）HUD 方向提示计时与目标。
var elite_tracker_hint := 0.0
var elite_tracker_dir := Vector2.ZERO
var evolution_queue: Array[String] = []
var evolution_delay: Dictionary = {}
var pending_evolution_branch := ""
var moving_charge := 0.0
var anchor_ready := false
var anchor_damage_active := false
var attack_cycle_id := 0
var last_attack_direction := Vector2.ZERO
var orbit_barrage_used_cycles: Array[int] = []
var prism_pierce_used_cycles: Array[int] = []
var slash_trails: Array[Dictionary] = []
var drain_count = 0
var med_count = 0
var phase_charge = 0.0
var phase_guard_timer := 0.0
var phase_guard_used := false
var phase_guard_hit_count := 0
var phase_return_used := false
var phase_mark_uid := -1
var pd_afterimages: Array = []
var pd_mark_uid := -1
var pd_mark_time := 0.0
var pd_guard_time := 0.0
var pd_return_time := 0.0
var pd_echo_cd := 0.0
var pd_harvest_used := false
var pd_execute_used := false
var pd_guard_cd := 0.0
var pd_last_cross_attack := ""
var pd_mark_strength := 0.0
var phase_mark_timer := 0.0
var healing_by_source: Dictionary = {}
var run_healing_total := 0
var damage_by_source: Dictionary = {}
var damage_by_relic: Dictionary = {}
var run_damage_total := 0.0
var run_damage_taken := 0
var run_hp_damage := 0
var run_shield_gained := 0
var run_shield_absorbed := 0
var run_shield_expired := 0
var run_shield_overflow := 0
var control_by_source: Dictionary = {}
var run_control_attempts := 0
var run_control_effective := 0
var boss_phase_times: Dictionary = {}
var boss_weakpoint_break_times: Array = []
var boss_attack_player_hits := 0
var boss_attack_hit_ids: Array = []
var boss_kill_time := -1.0
var boss_started_at := -1.0
var run_combo_triggers: Dictionary = {}
var phase_afterimages = []
var phase_chain = 0
var phase_chain_timer = 0.0
var parry_window = 0.0
var parry_cooldown = 0.0

# 塞梅尔维斯：血液、血红之域与血色小术阵
var sem_blood := 0.0
var hero_cast_time := 0.0
var hero_hit_time := 0.0
## 结算展示：通关后两秒内角色摆胜利姿态（举武器 + 上飘火星），不进判定。
var victory_time := 0.0
## 技能演出计时：每个角色有自己的招牌动作（埋雷、布炮台、斩击突进……），
## 触发时置 0.3 秒，sprite() 据此切到技能帧。和 cast 分开是因为
## "举杖放火球"和"张开双臂开领域"在动作上差得很远。
var hero_skill_time := 0.0
var sem_bolt_cd: Dictionary = {}
var sem_domain_time := 0.0
var sem_domain_total := 0.0
var sem_domain_pulse := 0.0
var sem_domain_kills := 0
var sem_domain_clean := true
var sem_rune_cd: Dictionary = {}
var sem_runes: Array = []
var sem_pools: Array = []
var sem_aftershocks: Array = []
var sem_rune_burst := 0
var sem_rune_window := 0.0
var sem_sacrifice_hp := 0
var sem_domains_opened := 0
var sem_first_domain_done := false
var sem_domain_is_first := true
var sem_extra_recover_used := false

var xp = 0
var xp_need = 3
var xp_bank = 0.0
var level = 1
var skills = {}
var timers = {}
var shot_count = 0
var blade_angle = 0.0

var enemies = []
var shots = []           # 玩家弹体
var enemy_shots = []
var zones = []           # 持续区域
var turrets = []         # 定点召唤物
var trails = []
var gems = []
var chests = []
var hearts = []
var fx = []              # 纯视觉特效
var next_uid = 0
var _vfx_cd = {}         # 特效 id -> 上次播放时间，按 id 独立节流

var time = 0.0
var kills = 0
var spawn_timer = 0.0
var ring_timer = RING_INTERVAL
var choosing = false
var paused = false
var dead = false
var choose_delay = 0.0
var cards = []
var message = ""
var message_time = 0.0

# 输入：左半屏拖动移动，右下摇杆瞄准
var move_finger = -1
var move_start = Vector2.ZERO
var move_stick = Vector2.ZERO
var aim_finger = -1
var aim_stick = Vector2.ZERO

var camera: Camera2D
var hud: Control
var pause_button: Button
var map_button: Button
var overlay: ColorRect
var title: Label
var info: Label
var info_scroll: ScrollContainer
var relic_scroll: ScrollContainer
var relic_list: VBoxContainer
var overlay_column: VBoxContainer
var detail_scroll: ScrollContainer
var detail_list: VBoxContainer
var codex_hero_id := ""
var codex_expanded_branch := ""
var codex_expanded_panel: Control = null
var codex_expanded_row: Control = null
var chest_open_pending := false
var card_scroll: ScrollContainer
var card_row: HBoxContainer
var card_buttons: Array[Button] = []
var pinned_back_button: Button
var pinned_back_action := ""
var pinned_back_requested := false
var restart_confirm_open := false

# ================= 初始化 =================
func _ready() -> void:
	textures = Art.build()
	relic_textures = Art.build_relic_icons()
	setup_ui_textures()
	profile = SaveManager.load_profile()
	# 1.2：加载时就地做加法式迁移，并让 hero_1_2.unlocked 镜像与权威（unlocks.heroes）对齐。
	SaveMigration.ensure(profile)
	if SaveManager.write_protected: profile_write_error = SaveManager.last_error
	# Recover a clear whose RecordStore entry was durable but whose profile
	# unlock write failed during the previous session.
	# 上次会话写档失败但成绩已落库时，在这里补发试炼解锁。
	var recovered_records := RecordStore.load_all()
	for hero_id in HeroUnlocks.TRIAL_CHALLENGES.keys():
		var trial_challenge := HeroUnlocks.trial_for(str(hero_id))
		if HeroUnlocks.is_unlocked(profile, str(hero_id)):
			continue
		if not HeroUnlocks.has_successful_trial_record(recovered_records, trial_challenge):
			continue
		HeroUnlocks.grant_after_trial(profile, str(hero_id), "challenge", trial_challenge, true)
		if not _save_profile_checked():
			HeroUnlocks.revoke(profile, str(hero_id))
	settings_sfx = bool(profile.get("settings", {}).get("sfx", true))
	settings_vibration = bool(profile.get("settings", {}).get("vibration", true))
	settings_flash_level = clampi(int(profile.get("settings", {}).get("flash_level", 2)), 0, 2)
	settings_screen_shake = bool(profile.get("settings", {}).get("screen_shake", true))
	extraction_rules_seen = bool(profile.get("settings", {}).get("extraction_rules_seen", false))
	joystick_scale = clampf(float(profile.get("settings", {}).get("joystick_scale",1.0)),0.75,1.35)
	var saved_offset = profile.get("settings", {}).get("joystick_offset",[0.0,0.0])
	if saved_offset is Array and saved_offset.size() >= 2: joystick_offset = Vector2(float(saved_offset[0]),float(saved_offset[1])).clamp(Vector2(-70,-50),Vector2(70,50))
	var saved_touch_layout = profile.get("settings", {}).get("touch_layout", _default_touch_layout())
	touch_layout = saved_touch_layout.duplicate(true) if saved_touch_layout is Dictionary else _default_touch_layout()
	if int(touch_layout.get("version", 0)) != 1 or _validate_touch_layout(touch_layout) != "":
		profile.settings.touch_layout_invalid_backup = touch_layout.duplicate(true)
		touch_layout = _default_touch_layout()
		profile.settings.touch_layout = touch_layout.duplicate(true)
		_save_profile_checked()
	codex_seen = profile.get("codex", {}).duplicate(true)
	setup_audio()
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 700:
		stars.append([Vector2(rng.randf() * MAP.size.x, rng.randf() * MAP.size.y), rng.randi_range(1, 2), rng.randf_range(0.25, 0.9)])
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP.size.x)
	camera.limit_bottom = int(MAP.size.y)
	add_child(camera)
	camera.position = pos
	camera.make_current()

	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(draw_hud)
	layer.add_child(hud)

	pause_button = Button.new()
	pause_button.text = "暂停"
	pause_button.icon = ui_tex.get("icon_pause")
	pause_button.add_theme_constant_override("icon_max_width", 12)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_font_size_override("font_size", 12)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -82
	pause_button.offset_right = -18
	pause_button.offset_top = 52
	pause_button.offset_bottom = 80
	pause_button.pressed.connect(toggle_pause)
	layer.add_child(pause_button)
	# §11.2 局内地图按钮：只在撤离局显示；关闭后不暂停、不重置摇杆。
	map_button = Button.new()
	map_button.text = "地图"
	map_button.icon = ui_tex.get("icon_map")
	map_button.add_theme_constant_override("icon_max_width", 11)
	map_button.add_theme_font_size_override("font_size", 12)
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_button.offset_left = -82
	map_button.offset_right = -18
	map_button.offset_top = 84
	map_button.offset_bottom = 112
	map_button.visible = false
	map_button.pressed.connect(toggle_map_overlay)
	layer.add_child(map_button)
	facility_button = Button.new()
	facility_button.text = "交互"
	facility_button.icon = ui_tex.get("icon_interact")
	facility_button.add_theme_constant_override("icon_max_width", 11)
	facility_button.add_theme_font_size_override("font_size", 12)
	facility_button.focus_mode = Control.FOCUS_NONE
	facility_button.visible = false
	facility_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	facility_button.offset_left = 82; facility_button.offset_right = 142; facility_button.offset_top = 48; facility_button.offset_bottom = 76
	facility_button.pressed.connect(open_facility)
	focus_button = Button.new()
	focus_button.text = "集火"
	focus_button.icon = ui_tex.get("icon_focus")
	focus_button.add_theme_constant_override("icon_max_width", 11)
	focus_button.add_theme_font_size_override("font_size", 12)
	focus_button.focus_mode = Control.FOCUS_NONE
	focus_button.visible = false
	focus_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	focus_button.offset_left = 82; focus_button.offset_right = 142; focus_button.offset_top = 80; focus_button.offset_bottom = 108
	focus_button.pressed.connect(lappland_cycle_focus)
	decoy_button = Button.new()
	decoy_button.text = "诱饵"
	decoy_button.icon = ui_tex.get("icon_decoy")
	decoy_button.add_theme_constant_override("icon_max_width", 11)
	decoy_button.add_theme_font_size_override("font_size", 12)
	decoy_button.focus_mode = Control.FOCUS_NONE
	decoy_button.visible = false
	decoy_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	decoy_button.offset_left = 82; decoy_button.offset_right = 142; decoy_button.offset_top = 112; decoy_button.offset_bottom = 140
	decoy_button.pressed.connect(_deploy_decoy_beacon)
	# 佩施塔三形态按钮（玩家主动切换）+ 上下文按钮（召回/终曲/百怨）。
	form_buttons = []
	for form_id in [PeschtaCompanion.FORM_GUARD, PeschtaCompanion.FORM_LURE, PeschtaCompanion.FORM_HUNT]:
		var form_button := Button.new()
		form_button.text = _peschta_form_label(str(form_id))
		form_button.focus_mode = Control.FOCUS_NONE
		form_button.visible = false
		form_button.add_theme_font_size_override("font_size", 12)
		form_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		form_button.custom_minimum_size = Vector2(44, 44)
		form_button.pressed.connect(peschta_set_form.bind(str(form_id)))
		form_buttons.append(form_button)
		layer.add_child(form_button)
	companion_button = Button.new()
	companion_button.text = "召回"
	companion_button.icon = ui_tex.get("icon_recall")
	companion_button.add_theme_constant_override("icon_max_width", 11)
	companion_button.focus_mode = Control.FOCUS_NONE
	companion_button.visible = false
	companion_button.add_theme_font_size_override("font_size", 12)
	companion_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	companion_button.pressed.connect(_companion_action_pressed)
	# 拉普兰德「群刃」主动爆发按钮。
	burst_button = Button.new()
	burst_button.text = "群刃"
	burst_button.icon = ui_tex.get("icon_burst")
	burst_button.add_theme_constant_override("icon_max_width", 11)
	burst_button.focus_mode = Control.FOCUS_NONE
	burst_button.visible = false
	burst_button.add_theme_font_size_override("font_size", 12)
	burst_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	burst_button.pressed.connect(lappland_release_burst)
	layer.add_child(facility_button)
	layer.add_child(focus_button)
	layer.add_child(decoy_button)
	layer.add_child(companion_button)
	layer.add_child(burst_button)
	apply_touch_layout()

	overlay = ColorRect.new()
	overlay.color = Color(0.015, 0.025, 0.045, 0.82)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	layer.add_child(overlay)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var frame = PanelContainer.new()
	frame.custom_minimum_size = Vector2(minf(580.0, get_viewport_rect().size.x - 24.0), 0.0)
	var frame_style = StyleBoxFlat.new()
	frame_style.bg_color = Color("101827")
	frame_style.border_color = Color("53677d")
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(5)
	frame_style.content_margin_left = 14.0
	frame_style.content_margin_right = 14.0
	frame_style.content_margin_top = 12.0
	frame_style.content_margin_bottom = 12.0
	frame.add_theme_stylebox_override("panel", frame_style)
	center.add_child(frame)
	overlay_column = VBoxContainer.new()
	var column = overlay_column
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)
	title = make_label("", 18, Color("e7edf4"))
	column.add_child(title)
	# 标题与内容之间一条极淡的分隔线，页头不再和列表糊成一片。
	var title_rule := ColorRect.new()
	title_rule.color = Color(0.55, 0.68, 0.9, 0.18)
	title_rule.custom_minimum_size = Vector2(0, 1)
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title_rule)
	pinned_back_button = Button.new()
	pinned_back_button.text = "返回上一级"
	pinned_back_button.icon = ui_tex.get("icon_back")
	if pinned_back_button.icon == null:
		pinned_back_button.icon = ui_tex.get("arrow_back")
	pinned_back_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pinned_back_button.expand_icon = false
	pinned_back_button.add_theme_constant_override("icon_max_width", 11)
	pinned_back_button.add_theme_font_size_override("font_size", 11)
	pinned_back_button.add_theme_color_override("font_color", Color("b9c6da"))
	pinned_back_button.add_theme_color_override("font_hover_color", Color.WHITE)
	pinned_back_button.add_theme_color_override("font_pressed_color", Color("8fa2bb"))
	pinned_back_button.add_theme_stylebox_override("normal", ui_button_style(Color(0.08, 0.10, 0.17), false, 10.0))
	pinned_back_button.add_theme_stylebox_override("hover", ui_button_style(Color(0.13, 0.16, 0.26), false, 10.0))
	pinned_back_button.add_theme_stylebox_override("pressed", ui_button_style(Color(0.06, 0.08, 0.13), false, 10.0))
	pinned_back_button.custom_minimum_size = Vector2(0, 30)
	pinned_back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pinned_back_button.focus_mode = Control.FOCUS_NONE
	pinned_back_button.visible = false
	pinned_back_button.pressed.connect(_on_pinned_back_pressed)
	column.add_child(pinned_back_button)
	card_scroll = ScrollContainer.new()
	card_scroll.custom_minimum_size = Vector2(minf(540.0, maxf(280.0, get_viewport_rect().size.x - 56.0)), 176)
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 默认主题的滚动条是一根 12 px 的亮灰长条，横在卡片下面非常抢眼。
	# 压到 3 px 并降透明度：它只需要提示"还能往右滑"，不需要被看见。
	var card_hbar := card_scroll.get_h_scroll_bar()
	card_hbar.custom_minimum_size = Vector2(0, 3)
	var bar_track := StyleBoxFlat.new()
	bar_track.bg_color = Color(1, 1, 1, 0.04)
	bar_track.set_corner_radius_all(2)
	var bar_grab := StyleBoxFlat.new()
	bar_grab.bg_color = Color(0.62, 0.68, 0.85, 0.32)
	bar_grab.set_corner_radius_all(2)
	card_hbar.add_theme_stylebox_override("scroll", bar_track)
	card_hbar.add_theme_stylebox_override("grabber", bar_grab)
	card_hbar.add_theme_stylebox_override("grabber_highlight", bar_grab)
	card_hbar.add_theme_stylebox_override("grabber_pressed", bar_grab)
	column.add_child(card_scroll)
	TouchScroll12.attach(card_scroll)
	card_row = HBoxContainer.new()
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 6)
	card_scroll.add_child(card_row)
	var panel_width = minf(540.0, maxf(280.0, get_viewport_rect().size.x - 56.0))
	# batch 28：结算页会一次写十几行统计，原来直接把 Label 塞进居中面板，
	# 在 360 高的手机上整页高度能到 486 px，上下都被裁掉。这里套一层可纵向滚动的
	# 容器，高度在上限内自适应（短文本不多占空白），长文本靠拖动/滚轮读完。
	info_scroll = ScrollContainer.new()
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	info_scroll.custom_minimum_size = Vector2(panel_width, 0)
	info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_scrollbar(info_scroll, true)
	column.add_child(info_scroll)
	TouchScroll12.attach(info_scroll)
	info = make_label("", 10, Color("c8cbe0"))
	info.custom_minimum_size = Vector2(panel_width, 0)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_scroll.add_child(info)
	relic_scroll = ScrollContainer.new()
	relic_scroll.custom_minimum_size = Vector2(panel_width, 92)
	relic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	relic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	style_scrollbar(relic_scroll, true)
	column.add_child(relic_scroll)
	TouchScroll12.attach(relic_scroll)
	relic_list = VBoxContainer.new()
	relic_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_scroll.add_child(relic_list)
	relic_scroll.visible = false
	detail_scroll = ScrollContainer.new()
	detail_scroll.custom_minimum_size = Vector2(panel_width, 224)
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	style_scrollbar(detail_scroll, true)
	detail_scroll.visible = false
	column.add_child(detail_scroll)
	TouchScroll12.attach(detail_scroll)
	detail_list = VBoxContainer.new()
	detail_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(detail_list)
	show_main_menu()

# ================= 音效与音乐 =================
# 24 个音效来自 Open Game SFX Index（CC0 1.0 / Kenney + OGA；其中 8 条为
# 1.2 WP11 新增），另 1 条 pickup 为程序合成；BGM 来自 Juhani Junkala
# 的 Retro Game Music Pack（CC0）。
# UI 通用控件主题署名：Pixel UI Sci-Fi Free by heyheythere -
# https://heyheythere.itch.io/pixel-ui-scifi-free - CC BY 4.0（暖金派生版，
# 见 docs/ASSET_LICENSES.md）。键名是游戏里的用途，不是文件名 —— 换素材只改右边。
const SFX_PATHS := {
	"shot_mage": "res://assets/audio/sfx/shot_mage.ogg",
	"shot_rail": "res://assets/audio/sfx/shot_rail.ogg",
	"shot_smg": "res://assets/audio/sfx/shot_smg.ogg",
	"swing": "res://assets/audio/sfx/swing.ogg",
	"hit": "res://assets/audio/sfx/hit.ogg",
	"explode": "res://assets/audio/sfx/explode.ogg",
	"pickup": "res://assets/audio/sfx/pickup.ogg",
	"level": "res://assets/audio/sfx/level.ogg",
	"heal": "res://assets/audio/sfx/heal.ogg",
	"hurt": "res://assets/audio/sfx/hurt.ogg",
	"phase": "res://assets/audio/sfx/phase.ogg",
	"boss": "res://assets/audio/sfx/boss.ogg",
	"ui_click": "res://assets/audio/sfx/ui_click.ogg",
	"ui_hover": "res://assets/audio/sfx/ui_hover.ogg",
	"ui_confirm": "res://assets/audio/sfx/ui_confirm.ogg",
	"ui_back": "res://assets/audio/sfx/ui_back.ogg",
	"ui_error": "res://assets/audio/sfx/ui_error.ogg",
	# 1.2 WP11 第一批：open-game-sfx-index（Kenney，CC0 1.0，44.1 kHz 单声道 OGG）。
	# 许可、作者、来源页与 SHA-256 见 docs/ASSET_LICENSES.md「1.2 第一批」。
	"extraction_beacon_start": "res://assets/audio/sfx/extraction_beacon_start.ogg",
	"extraction_beacon_interrupt": "res://assets/audio/sfx/extraction_beacon_interrupt.ogg",
	"extraction_countdown_warn": "res://assets/audio/sfx/extraction_countdown_warn.ogg",
	"extraction_countdown_tick": "res://assets/audio/sfx/extraction_countdown_tick.ogg",
	"extraction_success": "res://assets/audio/sfx/extraction_success.ogg",
	"extraction_fail": "res://assets/audio/sfx/extraction_fail.ogg",
	"extraction_signal_ready": "res://assets/audio/sfx/extraction_signal_ready.ogg",
	"extraction_elite": "res://assets/audio/sfx/extraction_elite.ogg",
	# 1.2 WP11 第二批：场景实体反馈 30 条（同 open-game-sfx-index，CC0 1.0）。
	# 键名与 core/entity_feedback.gd 的 ENTITY_FEEDBACK 一一对应；其中 fac_alarm_trigger /
	# foe_summoner_chant 由云主机转码并裁切（源为 OGA WAV），其余 28 条是索引原文件逐字节复制。
	# 实体本身要到 WP3（设施）/ WP4（敌人）才落地，现阶段这些键没有调用点。
	"fac_power_on": "res://assets/audio/sfx/fac_power_on.ogg",
	"fac_power_off": "res://assets/audio/sfx/fac_power_off.ogg",
	"fac_valve_open": "res://assets/audio/sfx/fac_valve_open.ogg",
	"fac_valve_lock": "res://assets/audio/sfx/fac_valve_lock.ogg",
	"fac_alarm_trigger": "res://assets/audio/sfx/fac_alarm_trigger.ogg",
	"fac_alarm_clear": "res://assets/audio/sfx/fac_alarm_clear.ogg",
	"fac_terminal_access": "res://assets/audio/sfx/fac_terminal_access.ogg",
	"fac_terminal_denied": "res://assets/audio/sfx/fac_terminal_denied.ogg",
	"fac_jam_enter": "res://assets/audio/sfx/fac_jam_enter.ogg",
	"fac_jam_exit": "res://assets/audio/sfx/fac_jam_exit.ogg",
	"fac_transfer_online": "res://assets/audio/sfx/fac_transfer_online.ogg",
	"fac_transfer_lost": "res://assets/audio/sfx/fac_transfer_lost.ogg",
	"foe_drone_approach": "res://assets/audio/sfx/foe_drone_approach.ogg",
	"foe_drone_down": "res://assets/audio/sfx/foe_drone_down.ogg",
	"foe_jammer_cast": "res://assets/audio/sfx/foe_jammer_cast.ogg",
	"foe_bomber_arm": "res://assets/audio/sfx/foe_bomber_arm.ogg",
	"foe_bomber_detonate": "res://assets/audio/sfx/foe_bomber_detonate.ogg",
	"foe_guard_step": "res://assets/audio/sfx/foe_guard_step.ogg",
	"foe_guard_plate": "res://assets/audio/sfx/foe_guard_plate.ogg",
	"foe_summoner_chant": "res://assets/audio/sfx/foe_summoner_chant.ogg",
	"foe_looter_grab": "res://assets/audio/sfx/foe_looter_grab.ogg",
	"boss_warden_enter": "res://assets/audio/sfx/boss_warden_enter.ogg",
	"boss_warden_phase": "res://assets/audio/sfx/boss_warden_phase.ogg",
	"boss_warden_weak": "res://assets/audio/sfx/boss_warden_weak.ogg",
	"boss_overseer_enter": "res://assets/audio/sfx/boss_overseer_enter.ogg",
	"boss_overseer_phase": "res://assets/audio/sfx/boss_overseer_phase.ogg",
	"boss_overseer_weak": "res://assets/audio/sfx/boss_overseer_weak.ogg",
	"world_gate_open": "res://assets/audio/sfx/world_gate_open.ogg",
	"world_gate_close": "res://assets/audio/sfx/world_gate_close.ogg",
	"world_facility_hum": "res://assets/audio/sfx/world_facility_hum.ogg",
}

const BGM_PATHS := {
	"title": "res://assets/audio/bgm/title.ogg",
	"combat": "res://assets/audio/bgm/combat.ogg",
	"ending": "res://assets/audio/bgm/ending.ogg",
	# 1.2 WP11 第二批：Juhani Junkala 包里此前未接入的两首（Level 2 / Level 3），
	# 云主机 libvorbis q5 转码，与既有三首同源同调式，切曲不会出现音色断层。
	"extraction": "res://assets/audio/bgm/extraction.ogg",
	"extraction_hold": "res://assets/audio/bgm/extraction_hold.ogg",
}

# 每个角色的普攻音色。骑士是挥砍，用剑声而不是枪声。
const HERO_SHOT_SFX := {
	"mage": "shot_mage", "sniper": "shot_rail", "engineer": "shot_smg",
	"warden": "shot_rail", "knight": "swing", "phase": "phase", "semmelweis": "shot_mage",
}

func setup_audio() -> void:
	# 1.1 统一音频管理：三条总线 + 独立音量 + 节流 + 淡入淡出。
	audio_mgr = AudioMgr.new()
	var saved_settings: Dictionary = profile.get("settings", {})
	audio_mgr.load_settings(saved_settings)
	# settings_sfx 是历史总开关，关闭时把所有 SFX/UI 音量压到 0。
	audio_mgr.set_sfx_enabled(settings_sfx)
	audio_mgr.ensure_buses()
	_register_audio_throttles()
	# 8 个池位：三个特效音同时炸、再叠 UI 与拾取也不会互相截断。
	for i in 8:
		var player = AudioStreamPlayer.new()
		player.volume_db = -9.0
		add_child(player)
		sfx_players.append(player)
		sfx_player_keys.append("")
	for key in SFX_PATHS:
		var path: String = SFX_PATHS[key]
		if not ResourceLoader.exists(path):
			continue
		var stream = load(path)
		if stream != null:
			sfx_streams[key] = stream
	_setup_ambience()
	_setup_jingles()
	# 素材缺失时用一段合成音兜底，保证静默失败不会变成"按了没反应"。
	if not sfx_streams.has("hit"):
		sfx_streams["hit"] = make_tone(180.0, 0.045)
	if not sfx_streams.has("pickup"):
		sfx_streams["pickup"] = make_tone(760.0, 0.09)
	if not sfx_streams.has("level"):
		sfx_streams["level"] = make_tone(920.0, 0.16)
	sfx_streams["crimson_node"] = make_sweep_tone(430.0, 760.0, 0.12)
	sfx_streams["crimson_break"] = make_sweep_tone(220.0, 105.0, 0.20)
	sfx_streams["crimson_warning"] = make_sweep_tone(620.0, 300.0, 0.18)
	sfx_streams["crimson_boss"] = make_sweep_tone(145.0, 62.0, 0.42)
	sfx_streams["crimson_unlock"] = make_sweep_tone(520.0, 1120.0, 0.48)
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -16.0
	if audio_mgr != null and audio_mgr.bus_index(AudioMgr.BUS_MUSIC) >= 0:
		bgm_player.bus = AudioMgr.BUS_MUSIC
	add_child(bgm_player)

## 背景音乐切换。同一个 id 重复调用不会重启动，暂停恢复时不会跳回开头。
func play_bgm(id: String) -> void:
	if bgm_player == null or bgm_id == id:
		return
	bgm_id = id
	if id == "" or not BGM_PATHS.has(id):
		bgm_player.stop()
		return
	var path: String = BGM_PATHS[id]
	if not ResourceLoader.exists(path):
		bgm_player.stop()
		return
	var stream = load(path)
	if stream == null:
		bgm_player.stop()
		return
	if stream is AudioStreamOggVorbis:
		# 导入时没勾循环，这里补上，否则 30 秒后整局静音。
		stream.loop = true
	bgm_player.stream = stream
	bgm_player.play()
	# 场景切换音乐淡入：从低音量渐变到目标，避免突然截断或爆音。
	# 换曲本身立即生效（保证状态正确），淡入只作用于 Music 总线音量。
	if audio_mgr != null:
		var target := audio_mgr.music_volume
		audio_mgr.fade_music(maxf(target * 0.3, 0.0), 0.0)
		audio_mgr.fade_music(target, 0.6)

func make_sweep_tone(start_frequency: float, end_frequency: float, duration: float) -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	var phase := 0.0
	for i in samples:
		var progress := float(i) / float(maxi(1, samples))
		var frequency := lerpf(start_frequency, end_frequency, progress)
		phase += TAU * frequency / float(rate)
		var envelope := pow(1.0 - progress, 1.35)
		var sample := (sin(phase) * 0.18 + sin(phase * 2.0) * 0.045) * envelope
		bytes.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = rate
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = bytes
	return stream

func make_tone(frequency: float, duration: float) -> AudioStreamWAV:
	var rate = 22050
	var samples = int(rate * duration)
	var bytes = PackedByteArray()
	bytes.resize(samples * 2)
	for i in samples:
		var envelope = 1.0 - float(i) / samples
		var sample = sin(TAU * frequency * float(i) / rate) * envelope * 0.22
		bytes.encode_s16(i * 2, int(sample * 32767.0))
	var stream = AudioStreamWAV.new()
	stream.mix_rate = rate
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = bytes
	return stream

## 高频事件的最小重触发间隔：战斗中每帧都可能有大量敌人同时受击，
## 不节流会把 8 个池位瞬间占满，把关键反馈（受击/升级）挤掉。
func _register_audio_throttles() -> void:
	if audio_mgr == null:
		return
	# 高频战斗事件节流：命中、拾取、弹道密集，间隔按重要度递减。
	audio_mgr.set_throttle("hit", 0.045)
	audio_mgr.set_throttle("explode", 0.06)
	audio_mgr.set_throttle("pickup", 0.04)
	audio_mgr.set_throttle("crimson_node", 0.08)
	audio_mgr.set_throttle("shot_smg", 0.05)
	audio_mgr.set_throttle("shot_mage", 0.05)
	audio_mgr.set_throttle("swing", 0.06)
	audio_mgr.set_throttle("heal", 0.20)
	audio_mgr.set_throttle("phase", 0.15)
	# 重要反馈不节流：hurt / boss / level 必须每次都响。
	# 按 key 的并发上限：拾取与弹道最宽松，避免密集时挤掉受击音。
	audio_mgr.set_concurrency_limit("pickup", 2)
	audio_mgr.set_concurrency_limit("shot_smg", 3)
	audio_mgr.set_concurrency_limit("hit", 3)
	audio_mgr.set_concurrency_limit("hurt", 2)
	# 1.2 WP11：所有撤离/角色反馈音按映射表统一登记分类总线、优先级、
	# 冷却与并发上限；新增事件只改 core/extraction_feedback.gd，不在这里堆分支。
	# 关键预警另有文本 + 危险等级（映射表 visual 字段），不依赖单一声音通道。
	# 只登记 1.2 新增的 extraction_* 键；复用旧音效（phase/heal/ui_confirm）
	# 保持 1.1 既有的节流与并发参数，避免悄悄改动旧模式手感。
	var feedback_policies: Dictionary = ExtractionFeedback.audio_registration()
	for sfx_key in feedback_policies:
		var policy: Dictionary = feedback_policies[sfx_key]
		if not bool(policy["is_new"]):
			continue
		audio_mgr.set_priority(sfx_key, int(policy["priority"]))
		audio_mgr.set_throttle(sfx_key, float(policy["throttle"]))
		audio_mgr.set_concurrency_limit(sfx_key, int(policy["concurrency"]))
	# 1.2 WP11 第二批：场景实体（设施 / 敌人 / Boss / 门禁）的优先级、冷却与并发上限。
	# 实体本身由 WP3/WP4 落地，现阶段这些键不会被播放；登记放在这里，是为了实体接线时
	# 不再改动音频策略代码，也避免实体代码自己散写一套节流参数。
	var entity_policies: Dictionary = EntityFeedback.audio_registration()
	for entity_key in entity_policies:
		var entity_policy: Dictionary = entity_policies[entity_key]
		audio_mgr.set_priority(entity_key, int(entity_policy["priority"]))
		audio_mgr.set_throttle(entity_key, float(entity_policy["throttle"]))
		audio_mgr.set_concurrency_limit(entity_key, int(entity_policy["concurrency"]))

## 音量调节：每次 ±10%， clamp 到 0..1，随即持久化到 profile。
func _adjust_volume(action: String) -> void:
	if audio_mgr == null:
		return
	var step := 0.1
	match action:
		"music_vol_down": audio_mgr.set_music_volume(audio_mgr.music_volume - step)
		"music_vol_up": audio_mgr.set_music_volume(audio_mgr.music_volume + step)
		"sfx_vol_down": audio_mgr.set_sfx_volume(audio_mgr.sfx_volume - step)
		"sfx_vol_up": audio_mgr.set_sfx_volume(audio_mgr.sfx_volume + step)
		"ui_vol_down": audio_mgr.set_ui_volume(audio_mgr.ui_volume - step)
		"ui_vol_up": audio_mgr.set_ui_volume(audio_mgr.ui_volume + step)
		_: return
	_persist_audio_settings()
	_save_profile_checked()
	ui_click()

## 把 AudioManager 的音量写回 profile.settings，随存档持久化。
func _persist_audio_settings() -> void:
	if audio_mgr == null:
		return
	var s: Dictionary = profile.get("settings", {})
	for key in audio_mgr.to_settings():
		s[key] = audio_mgr.to_settings()[key]
	profile["settings"] = s

## UI 音走 UI 总线，其余走 SFX 总线；总线缺失时 AudioStreamPlayer 仍在 Master 上，
## 不会静默失败。
func _route_player_bus(player: AudioStreamPlayer, key: String) -> void:
	var bus := AudioMgr.BUS_UI if key.begins_with("ui_") else AudioMgr.BUS_SFX
	if audio_mgr != null and audio_mgr.bus_index(bus) >= 0:
		player.bus = bus

func sfx(key: String) -> void:
	if not settings_sfx or not sfx_streams.has(key):
		return
	# 高频事件节流：被节流的帧直接跳过，避免声音堆叠成噪声。
	if audio_mgr != null and not audio_mgr.can_play(key, time):
		return
	# 回收自然结束的池位，并归还按 key 的并发计数。
	_reap_finished_sfx()
	# 按 key 并发限制 + 优先级抢占：同 key 超上限时，只有更高优先级才挤掉最弱者。
	if audio_mgr != null and not audio_mgr.can_acquire(key):
		var active_keys: Array = []
		for i in sfx_players.size():
			var k := str(sfx_player_keys[i])
			if k != "":
				active_keys.append(k)
		var victim := audio_mgr.preempt_candidate(key, active_keys)
		if victim == "":
			return  # 池内没有比它更弱的音，放弃这次播放
		for i in sfx_players.size():
			if str(sfx_player_keys[i]) == victim:
				sfx_players[i].stop()
				audio_mgr.note_finished(victim)
				sfx_player_keys[i] = ""
				break
	# 找一个空闲池位起播。
	for i in sfx_players.size():
		var player: AudioStreamPlayer = sfx_players[i]
		if not player.playing:
			player.stream = sfx_streams[key]
			_route_player_bus(player, key)
			# 战斗音每次微变调：连续命中和连发不会听成一条直线。
			# UI 音保持不变，否则"点击"会听起来发抖。
			player.pitch_scale = 1.0 if key.begins_with("ui_") else randf_range(0.94, 1.06)
			player.play()
			sfx_player_keys[i] = key
			if audio_mgr != null:
				audio_mgr.note_started(key)
			return

## 扫描所有池位，把已播放完毕的音归还并发计数并标记为空闲。
func _reap_finished_sfx() -> void:
	for i in sfx_players.size():
		var k := str(sfx_player_keys[i])
		if k != "" and not sfx_players[i].playing:
			sfx_player_keys[i] = ""
			if audio_mgr != null:
				audio_mgr.note_finished(k)


## 所有可点元素统一走的点击音，避免每个按钮各写一遍。
func ui_click() -> void:
	sfx("ui_click")

# ================= 循环底噪（1.2 batch 9）=================
## 两条 5 秒循环素材（无人机接近、设施运转）单独一组播放器：
## 一次性池位播完即归还，撑不起「一直响、按距离变轻、离场淡出」。
func _setup_ambience() -> void:
	for voice in LoopAmbience.voices():
		var key := LoopAmbience.sfx_key(str(voice))
		if key == "" or not sfx_streams.has(key):
			continue  # 素材缺失就不建播放器，静默跳过而不是报错
		var player := AudioStreamPlayer.new()
		var stream: AudioStream = sfx_streams[key]
		# 复制一份再置 loop：sfx_streams 里的流是一次性音效池共享的，
		# 直接改原资源会让同键的一次性播放器也变循环（batch 26 修）。
		if stream is AudioStreamOggVorbis:
			stream = stream.duplicate()
		# OggVorbis 用 loop 属性；音频是 ogg，这里加个存在性判断，换成 wav 也不会崩。
		if stream.get("loop") != null:
			stream.set("loop", true)
		player.stream = stream
		player.volume_db = LoopAmbience.gain_to_db(str(voice), 0.0)
		_route_player_bus(player, key)
		add_child(player)
		ambience_players[str(voice)] = player
		ambience_gain[str(voice)] = 0.0


## 当前该有几处底噪声源。只收活着的、和该声道对应的东西。
func _ambience_points(voice: String) -> Array:
	var points: Array = []
	if voice == "drone":
		# 撤离模式才启用无人机底噪（预案把它挂在撤离敌人链上，其他模式保持原样）。
		if mode_id != "extraction":
			return points
		for e in enemies:
			var d: Dictionary = e
			if str(d.get("kind", "")) != "tracking_drone":
				continue
			if float(d.get("hp", 0.0)) <= 0.0:
				continue
			points.append(Vector2(d.get("pos", Vector2.ZERO)))
	elif voice == "hum":
		for raw in facility_sites:
			var site: Dictionary = raw
			if str(site.get("state", "")) in ["idle", "silent", "offline", "lost", "left", ""]:
				continue
			points.append(Vector2(site.get("pos", Vector2.ZERO)))
	return points


## 每帧推进底噪：算目标增益 → 按 FADE_TIME 靠近 → 写音量/起停。
## 选卡、暂停、死亡、关音效时目标一律 0，走淡出而不是硬切。
func _update_ambience(delta: float) -> void:
	if ambience_players.is_empty():
		return
	ambience_tick -= delta
	if ambience_tick > 0.0:
		for voice in ambience_players:
			_apply_ambience_volume(str(voice))
		return
	ambience_tick = LoopAmbience.TICK
	var muted := paused or choosing or dead or hp <= 0.0 or not settings_sfx
	for voice in ambience_players:
		var key := str(voice)
		var target := 0.0
		if not muted:
			target = LoopAmbience.target_gain(key, pos, _ambience_points(key))
		ambience_gain[key] = LoopAmbience.approach(float(ambience_gain.get(key, 0.0)), target, LoopAmbience.TICK)
		_apply_ambience_volume(key)


func _apply_ambience_volume(voice: String) -> void:
	var player: AudioStreamPlayer = ambience_players.get(voice, null)
	if player == null or not is_instance_valid(player):
		return
	var gain := float(ambience_gain.get(voice, 0.0))
	if LoopAmbience.is_audible(gain):
		player.volume_db = LoopAmbience.gain_to_db(voice, gain)
		if not player.playing:
			player.play()
	elif player.playing:
		player.stop()


# ================= 输入 =================
func _default_touch_layout() -> Dictionary:
	return {"version": 1, "aim_center": [0.90, 0.82], "move_center": [0.25, 0.60], "pause_center": [0.92, 0.17], "facility_center": [0.17, 0.17], "move_scale": 1.0, "pause_scale": 1.0, "facility_scale": 1.0}

func _safe_area_rect() -> Rect2:
	var viewport_rect := get_viewport_rect()
	var safe_pixels := DisplayServer.get_display_safe_area()
	var window_size := DisplayServer.window_get_size()
	if safe_pixels.size.x <= 0 or safe_pixels.size.y <= 0 or window_size.x <= 0 or window_size.y <= 0:
		return viewport_rect
	var scale := Vector2(viewport_rect.size.x / float(window_size.x), viewport_rect.size.y / float(window_size.y))
	var safe_position := Vector2(safe_pixels.position) * scale
	var safe_size := Vector2(safe_pixels.size) * scale
	safe_position.x = clampf(safe_position.x, 0.0, maxf(0.0, viewport_rect.size.x - 1.0))
	safe_position.y = clampf(safe_position.y, 0.0, maxf(0.0, viewport_rect.size.y - 1.0))
	safe_size.x = clampf(safe_size.x, 1.0, viewport_rect.size.x - safe_position.x)
	safe_size.y = clampf(safe_size.y, 1.0, viewport_rect.size.y - safe_position.y)
	return Rect2(safe_position, safe_size)

func _layout_point(key: String, fallback: Vector2) -> Vector2:
	var value = touch_layout.get(key, [fallback.x, fallback.y])
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback

func apply_touch_layout() -> void:
	if not is_instance_valid(pause_button) or not is_instance_valid(facility_button):
		return
	var safe := _safe_area_rect()
	var pause_center := safe.position + _layout_point("pause_center", Vector2(0.92, 0.17)) * safe.size
	var facility_center := safe.position + _layout_point("facility_center", Vector2(0.17, 0.17)) * safe.size
	var pause_size := Vector2(64, 44) * clampf(float(touch_layout.get("pause_scale", 1.0)), 0.75, 1.35)
	# 触控物理尺寸下限 44×44：原来 28 px 高的按钮在手机上点不中。
	var facility_size := Vector2(maxf(60.0, 44.0), maxf(28.0, 44.0)) * clampf(float(touch_layout.get("facility_scale", 1.0)), 0.75, 1.35)
	pause_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pause_button.position = pause_center - pause_size / 2.0
	pause_button.size = pause_size
	# batch 28：右上角 HUD 现在是一整列（计数行 + 撤离目标面板），暂停/地图按钮
	# 统一贴到列的左侧，别再压进面板里；用户自定义的纵向位置保留。
	var hud_column: Rect2 = (HudLayout12.top_right(get_viewport_rect().size.x)["column"] as Rect2)
	if HudLayout12.overlaps(Rect2(pause_button.position, pause_size), hud_column):
		pause_button.position.x = hud_column.position.x - pause_size.x - HudLayout12.GAP
	pause_button.position.x = maxf(pause_button.position.x, 4.0)
	pause_button.position.y = maxf(pause_button.position.y, 4.0)
	if is_instance_valid(map_button):
		map_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		map_button.size = Vector2(pause_size.x, maxf(28.0, pause_size.y * 0.82))
		map_button.position = Vector2(pause_button.position.x, pause_button.position.y + pause_button.size.y + HudLayout12.GAP)
		var extraction_rect: Rect2 = (HudLayout12.top_right(get_viewport_rect().size.x)["extraction"] as Rect2)
		if HudLayout12.overlaps(Rect2(map_button.position, map_button.size), extraction_rect):
			map_button.position.x = extraction_rect.position.x - map_button.size.x - HudLayout12.GAP
	facility_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	facility_button.position = facility_center - facility_size / 2.0
	facility_button.size = facility_size
	if is_instance_valid(focus_button):
		# 集火按钮放在右下角瞄准摇杆正上方：右手拇指从摇杆上移一小段即可点到，
		# 避免与左上角的「交互」按钮贴得太近造成误触。
		var aim_center := safe.position + _layout_point("aim_center", Vector2(0.90, 0.82)) * safe.size
		var focus_center := aim_center + Vector2(0.0, -(STICK_RADIUS * 1.6 + 40.0))
		focus_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		focus_button.position = focus_center - facility_size / 2.0
		focus_button.size = facility_size
	if is_instance_valid(decoy_button):
		# 诱饵按钮放在集火按钮下方，同样靠近右手拇指。
		var aim_center2 := safe.position + _layout_point("aim_center", Vector2(0.90, 0.82)) * safe.size
		var decoy_center := aim_center2 + Vector2(0.0, -(STICK_RADIUS * 1.6 + 40.0) + facility_size.y + 6.0)
		decoy_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		decoy_button.position = decoy_center - facility_size / 2.0
		decoy_button.size = facility_size
	# 佩施塔三形态按钮：左下角移动摇杆上方横排，每个 48×44，避免与右手操作区打架。
	if not form_buttons.is_empty():
		var move_center := safe.position + _layout_point("move_center", Vector2(0.14, 0.82)) * safe.size
		var form_size := Vector2(48, 44)
		for i in form_buttons.size():
			var fb: Button = form_buttons[i]
			if not is_instance_valid(fb):
				continue
			# 上移一档：原来这一行正好压在左栏「旅伴/试炼」状态文字上，读不清。
			var slot := Vector2(-(form_size.x + 4.0) + float(i) * (form_size.x + 4.0), -(STICK_RADIUS * 1.2 + 76.0))
			fb.set_anchors_preset(Control.PRESET_TOP_LEFT)
			fb.position = move_center + slot
			fb.size = form_size
		if is_instance_valid(companion_button):
			var action_size := Vector2(64, 44)
			companion_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
			companion_button.position = move_center + Vector2(-(form_size.x + 4.0), -(STICK_RADIUS * 1.2 + 76.0) - action_size.y - 4.0)
			companion_button.size = action_size
	# 群刃按钮：集火按钮正上方一档，月痕满时右手拇指可直接按到。
	if is_instance_valid(burst_button):
		var aim_center3 := safe.position + _layout_point("aim_center", Vector2(0.90, 0.82)) * safe.size
		var burst_center := aim_center3 + Vector2(0.0, -(STICK_RADIUS * 1.6 + 40.0) - facility_size.y - 6.0)
		burst_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		burst_button.position = burst_center - facility_size / 2.0
		burst_button.size = facility_size

## 佩施塔上下文按钮：按当前可用动作分派，避免一个按钮承担互相冲突的语义。
func _companion_action_pressed() -> void:
	match companion_action_kind():
		"recall":
			peschta_recall_now()
		"finale":
			peschta_release_finale()
		"counter":
			peschta_release_counter()
		"hunt_boost":
			peschta_release_hunt_boost()

func stick_center() -> Vector2:
	var safe := _safe_area_rect()
	return safe.position + _layout_point("aim_center", Vector2(0.90, 0.82)) * safe.size + joystick_offset

func release_sticks() -> void:
	move_finger = -1
	aim_finger = -1
	crimson_interact_finger = -1
	if crimson_runner != null and is_instance_valid(self):
		set_meta("cc_interact_pressed", false)
	move_stick = Vector2.ZERO
	aim_stick = Vector2.ZERO

func press(finger: int, at: Vector2) -> void:
	if at.distance_to(stick_center()) < STICK_RADIUS * 1.6:
		aim_finger = finger
		drag(finger, at)
	else:
		var safe := _safe_area_rect()
		var move_center := safe.position + _layout_point("move_center", Vector2(0.25, 0.60)) * safe.size
		var move_scale := clampf(float(touch_layout.get("move_scale", 1.0)), 0.75, 1.35)
		if absf(at.x - move_center.x) <= safe.size.x * 0.25 * move_scale and absf(at.y - move_center.y) <= safe.size.y * 0.32 * move_scale:
			move_finger = finger
			move_start = at
		elif hero == "lappland":
			# 1.2 手动集火：世界区域点一下就是指定集火目标。
			_lappland_focus_at_screen(at)

func drag(finger: int, at: Vector2) -> void:
	if finger == aim_finger:
		aim_stick = ((at - stick_center()) / STICK_RADIUS).limit_length(1.0)
	elif finger == move_finger:
		move_stick = ((at - move_start) / 30.0).limit_length(1.0)

func release(finger: int) -> void:
	if finger == aim_finger:
		aim_finger = -1
		aim_stick = Vector2.ZERO
	if finger == move_finger:
		move_finger = -1
		move_stick = Vector2.ZERO

func _save_profile_checked() -> bool:
	var saved := SaveManager.save_profile(profile)
	if saved:
		profile_write_error = ""
	else:
		profile_write_error = SaveManager.last_error if SaveManager.last_error != "" else "档案写入失败。"
		if is_instance_valid(info): info.text = "存档写入失败：" + profile_write_error
	return saved

func _exit_tree() -> void:
	# 退出时停掉所有播放器，避免 OGG 解码流在进程结束时仍被引用（资源泄漏告警）。
	if is_instance_valid(bgm_player):
		bgm_player.stop()
	for player in sfx_players:
		if is_instance_valid(player):
			player.stop()
	sfx_player_keys.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_sticks()
		if not dead and not choosing and not paused and is_instance_valid(overlay):
			paused = true
			title.text = "// 应用已切出"
			show_pause_cards()
			info.text = "应用进入后台，本局已自动暂停。恢复后请手动继续。"
			overlay.visible = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		release_sticks()
		if paused and is_instance_valid(overlay):
			overlay.visible = true
	elif what == NOTIFICATION_WM_SIZE_CHANGED:
		call_deferred("apply_touch_layout")

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.keycode == KEY_E and mode_id == "challenge" and challenge_id == "crimson_circulation" and not choosing and not paused and not dead:
			set_meta("cc_interact_pressed", event.pressed)
		if event.pressed and not event.echo and event.keycode == KEY_F and hero == "lappland" and not choosing and not paused and not dead:
			lappland_cycle_focus()
		if event.pressed and not event.echo and event.keycode == KEY_G and _relic_1_2_held("decoy_beacon") and not choosing and not paused and not dead:
			_deploy_decoy_beacon()
		if event.pressed and not event.echo and detail_scroll.visible and choosing:
			# 长正文页（关卡简报/挑战档案）：卡片行已收起，方向键与翻页键专门用来滚动正文。
			# 滚轮与触屏拖动由 ScrollContainer 自己处理，这里只补键盘。
			var step := 0
			match event.keycode:
				KEY_UP: step = -28
				KEY_DOWN: step = 28
				KEY_PAGEUP: step = -int(detail_scroll.size.y - 24.0)
				KEY_PAGEDOWN: step = int(detail_scroll.size.y - 24.0)
				KEY_HOME: step = -100000
				KEY_END: step = 100000
			if step != 0:
				detail_scroll.scroll_vertical += step
				return
		if event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
				toggle_pause()
			elif event.keycode == KEY_M:
				toggle_map_overlay()
			elif choosing:
				if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
					if not cards.is_empty():
						choose(cards[0])
				else:
					var index = event.keycode - KEY_1
					if index >= 0 and index < cards.size():
						choose(cards[index])
		return
	if choosing or paused:
		if crimson_interact_finger >= 0:
			set_meta("cc_interact_pressed", false)
			crimson_interact_finger = -1
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _crimson_interact_rect().has_point(event.position) and mode_id == "challenge" and challenge_id == "crimson_circulation":
				crimson_interact_finger = event.index
				set_meta("cc_interact_pressed", true)
				return
			press(event.index, event.position)
		else:
			if event.index == crimson_interact_finger:
				crimson_interact_finger = -1
				set_meta("cc_interact_pressed", false)
			release(event.index)
	elif event is InputEventScreenDrag:
		drag(event.index, event.position)
	elif event.device != -1:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if _crimson_interact_rect().has_point(event.position) and mode_id == "challenge" and challenge_id == "crimson_circulation":
					crimson_interact_finger = 100
					set_meta("cc_interact_pressed", true)
				else:
					press(100, event.position)
			else:
				if crimson_interact_finger == 100:
					crimson_interact_finger = -1
					set_meta("cc_interact_pressed", false)
				release(100)
		elif event is InputEventMouseMotion:
			drag(100, event.position)

func _crimson_interact_rect() -> Rect2:
	if not is_instance_valid(hud):
		return Rect2()
	var button_size := Vector2(148.0, 52.0)
	var center := Vector2(hud.size.x * 0.68, hud.size.y * 0.5) if hud.size.x > hud.size.y * 1.25 else Vector2(hud.size.x * 0.75, hud.size.y * 0.5)
	center.x = clampf(center.x, button_size.x * 0.5 + 4.0, hud.size.x - button_size.x * 0.5 - 4.0)
	center.y = clampf(center.y, button_size.y * 0.5 + 4.0, hud.size.y - button_size.y * 0.5 - 4.0)
	return Rect2(center - button_size * 0.5, button_size)

func show_pause_cards() -> void:
	# 暂停页本身没有说明文字；从简报页返回时把提示清掉，别把"正文可滚动"留在暂停菜单上。
	info.text = ""
	var cards: Array = [
		{"id": "resume", "tag": "RESUME", "name": "继续作战", "desc": "按 P 或 Esc 也可以", "color": Color("ff7a2f"), "icon": "icon_play"},
		{"id": "restart", "tag": "RETREAT", "name": "结束本局", "desc": "放弃本局（需要二次确认）", "color": Color("3d4652"), "icon": "icon_retreat"},
	]
	if mode_id == "challenge" and challenge_id == "crimson_circulation":
		cards.append({"id":"crimson_rules","tag":"TRIAL RULES","name":"猩红循环规则","desc":"重新查看节点、污染和 Boss 机制","color":Color("a84a5c"),"icon":"icon_skull"})
	elif not ChallengeBriefing.briefing_for(mode_id, challenge_id).is_empty():
		# 1.2：所有模式与挑战在暂停界面都能查到「目标 / 机制 / 引导」。
		cards.append({"id":"mission_brief","tag":"BRIEFING","name":"关卡简报","desc":"查看本关目标、机制详解与操作引导","color":Color("69b9a2"),"icon":"icon_book"})
	show_cards(cards)

func toggle_pause() -> void:
	if choosing or dead:
		return
	if paused:
		paused = false
		overlay.visible = false
		if audio_mgr != null: audio_mgr.on_resume()
		return
	paused = true
	if audio_mgr != null: audio_mgr.on_pause()
	release_sticks()
	title.text = "// 作战暂停"
	show_pause_cards()
	sfx("pause")
	# §93.4 复盘：把本局种子放在暂停页，出问题时可原样复现地图与事件序列。
	info.text = "已装配藏品 · %d 件 · 本局种子 %d" % [relics.size(), int(run_config.get("seed", 0))]
	for child in relic_list.get_children():
		relic_list.remove_child(child)
		child.queue_free()
	for id in relics:
		var r = Data.RELICS[id]
		var state = relic_state(id)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon = TextureRect.new()
		icon.texture = relic_textures.get(id)
		icon.custom_minimum_size = Vector2(38, 38)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var detail = VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_child(make_label("%s  ·  %s" % [r.name, state[0]], 12, state[1]))
		var desc = make_label(r.desc, 10, Color("aab0d0"))
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		detail.add_child(desc)
		row.add_child(detail)
		relic_list.add_child(row)
	relic_scroll.visible = not relics.is_empty()
	if relics.is_empty():
		info.text += "\n当前没有装配藏品。"

# ================= 主循环 =================
func _process(delta: float) -> void:
	# 地图按钮只在撤离局的可操作阶段出现；进菜单/暂停时收起，避免遮挡。
	if is_instance_valid(map_button):
		var want_map_button := mode_id == "extraction" and not choosing and not paused and not dead
		if map_button.visible != want_map_button:
			map_button.visible = want_map_button
	if audio_mgr != null:
		audio_mgr.update_fade(delta)
	_update_ambience(delta)
	_update_jingle(delta)
	crimson_unlock_flash = maxf(0.0, crimson_unlock_flash - delta)
	choose_delay = maxf(0.0, choose_delay - delta)
	if choose_delay <= 0.0:
		for card_button in card_buttons:
			if is_instance_valid(card_button):
				card_button.disabled = false
	if not choosing and not paused and not dead:
		phase_guard_timer = maxf(0.0, phase_guard_timer - delta)
		phase_mark_timer = maxf(0.0, phase_mark_timer - delta)
		if phase_mark_timer <= 0.0: phase_mark_uid = -1
		time += delta
		_update_shake(delta)
		_update_map_exploration(delta)
		message_time -= delta
		flame_wall_speed_time = maxf(0.0, flame_wall_speed_time - delta)
		update_mode_rules(delta)
		update_map_hazards(delta)
		update_facilities(delta)
		update_health(delta)
		var previous_pos = pos
		move_player(delta)
		if pos.distance_to(previous_pos) > 0.5:
			moving_charge += delta
			if moving_charge >= 3.0: anchor_ready = true
		else: moving_charge = 0.0
		update_relics(delta)
		spawn(delta)
		attack(delta)
		update_turrets(delta)
		update_shots(delta)
		update_zones(delta)
		update_slash_trails(delta)
		if freeze_time > 0:
			freeze_time -= delta
		else:
			update_enemies(delta)
			_apply_world_nav(delta)
			update_enemy_shots(delta)
			update_delayed_zones(delta)
			update_boss_volleys(delta)
		separate_enemies()
		update_pickups(delta)
		cleanup(delta)
		if hp <= 0:
			finish_run(false, "玩家阵亡")
		if chest_open_pending and not choosing:
			chest_open_pending = false
			open_chest()
		if not choosing:
			if hp <= 0:
				game_over()
			elif xp >= xp_need:
				level_up()
	resolve_pending_run_end()
	camera.position = pos
	pause_button.visible = hero != "" and not choosing and not dead
	if facility_button != null and (choosing or paused or dead): facility_button.visible = false
	hud.queue_redraw()
	queue_redraw()

func active_skill_data() -> Dictionary:
	# Isolation rule: mode + challenge pool + character must all match before a
	# challenge pool is used. Anything else falls back to the global character
	# table so a misconfigured entry can never leak a challenge pool.
	if mode_id == "challenge":
		var pool_id := ModeRegistry.pool_for(challenge_id)
		if pool_id != "" and ChallengeSkills.POOLS.has(pool_id):
			var required_hero := str(ChallengeSkills.POOL_HERO.get(pool_id, ""))
			if required_hero == "" or required_hero == hero:
				return ChallengeSkills.POOLS[pool_id]
	return Data.CHARACTERS.get(hero, {})

func lv(id: String) -> int:
	return int(skills.get(id, 0))

# 返回 true 表示该计时器到点了
func ready_timer(id: String, interval: float, delta: float) -> bool:
	timers[id] = timers.get(id, interval * 0.5) - delta
	if timers[id] <= 0:
		timers[id] = maxf(0.5,interval * (1.0 - 0.06 * mini(lv("rate"),5)))
		return true
	return false

# ================= 玩家 =================
func move_player(delta: float) -> void:
	var dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): dir.x += 1
	if Input.is_physical_key_pressed(KEY_W): dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S): dir.y += 1
	if dir == Vector2.ZERO:
		dir = move_stick
	still_time = still_time + delta if dir == Vector2.ZERO else 0.0
	var wall_walk := 1.15 if flame_wall_speed_time > 0.0 else 1.0
	var trial_move := 1.0 + float(trial_buff_mods.get("move_speed", 0.0)) if not trial_state.is_empty() else 1.0
	var movement = dir.limit_length(1.0) * 110.0 * (1.0 + 0.08 * mini(lv("speed"),5)) * wall_walk * trial_move * delta
	pos += movement
	# 表现层：移动时走步伐起伏，站桩时走呼吸；只影响绘制偏移，不影响判定。
	if movement.length() > 0.05:
		hero_move_dir = dir.limit_length(1.0)
		hero_anim_phase += delta * 9.0
	else:
		hero_move_dir = Vector2.ZERO
	# 墙体分离：夹取只保证不出场，这里再保证不站在墙里（MAP-005）。
	pos = MapLayout.resolve(world_map, pos, PLAYER_RADIUS)
	if hero == "phase" and movement.length() > 0.1:
		phase_charge = minf(phase_charge + movement.length() * (1.0 + 0.12 * lv("resonance")), 280.0)
	phase_chain_timer -= delta
	if phase_chain_timer <= 0:
		phase_chain = 0
	pos = pos.clamp(Vector2(8, 8), MAP.size - Vector2(8, 8))
	if relics.has("comet") and still_time == 0.0 and ready_timer("comet", 0.3 if int(relic_upgrades.get("comet",0)) == 0 else 0.25, delta):
		add_zone(pos, 18.0 if int(relic_upgrades.get("comet",0)) == 0 else 21.0, power() * 0.2, 1.0, 0.0, 0.0, Color("5fd7ff"), "relic_comet")

func update_health(delta: float) -> void:
	invincible -= delta
	for i in chest_shields.size():
		chest_shields[i] -= delta
	var chest_shield_count_before := chest_shields.size()
	chest_shields = chest_shields.filter(func(t): return t > 0.0)
	run_shield_expired += chest_shield_count_before - chest_shields.size()
	for i in temp_hearts.size():
		temp_hearts[i] -= delta
	var shield_count_before := temp_hearts.size()
	temp_hearts = temp_hearts.filter(func(t): return t > 0)
	run_shield_expired += shield_count_before - temp_hearts.size()
	if lv("regen") > 0 and hp < max_hp:
		regen_timer += delta
		var regen_intervals = [25.0,22.0,19.0,16.0]
		if regen_timer >= regen_intervals[mini(lv("regen"),4)-1]:
			regen_timer = 0.0
			heal(1, "passive_regen")
	if lv("shield") > 0:
		shield_timer += delta
		var shield_intervals = [55.0,45.0,35.0]
		if shield_timer >= shield_intervals[mini(lv("shield"),3)-1]:
			shield_timer = 0.0
			add_temp(1)
	if skills.has("evo_aegis") and hp >= max_hp and ready_timer("aegis", 20.0, delta):
		add_temp(1)

func heal(amount: int, source_id: String) -> void:
	var actual := mini(maxi(amount, 0), maxi(max_hp - hp, 0))
	if actual <= 0:
		return
	hp += actual
	run_healing_total += actual
	healing_by_source[source_id] = int(healing_by_source.get(source_id, 0)) + actual
	vfx_throttle("heal_plus", pos + Vector2(0, -16), 0.25, 0.6, 1.6)
	# 维修站与回血强化会连续触发，声音必须跟特效同一节流，否则一直"叮"。
	if time - float(_vfx_cd.get("sfx_heal", -99.0)) > 0.35:
		_vfx_cd["sfx_heal"] = time
		sfx("heal")

func add_temp(count: int) -> void:
	for i in count:
		temp_hearts.append(TEMP_TIME)
		run_shield_gained += 1
	temp_hearts.sort()
	while temp_hearts.size() > TEMP_CAP:
		temp_hearts.pop_front()
		run_shield_overflow += 1

func hurt_player(amount: int, source_id: String = "enemy_contact", attack_id: String = "") -> void:
	amount = int(ceil(float(amount) * float(ModeRegistry.DIFFICULTIES[difficulty_id].get("damage", 1.0))))
	# 试炼临时强化「树皮护符 / 月痕护体」：受击减伤，只在本局试炼内生效。
	if not trial_state.is_empty():
		amount = maxi(1, int(ceil(float(amount) * (1.0 + float(trial_buff_mods.get("damage_taken", 0.0))))))
	if hp <= 0 or invincible > 0:
		return
	# 1.2 设施引导的失败条件：受击即中断；警报塔更狠——直接被拉响，敌人立刻增援。
	if facility_channel_index >= 0 and facility_channel_index < facility_sites.size():
		var channel_site: Dictionary = facility_sites[facility_channel_index]
		FacilitySites.cancel_channel(facility_sites, facility_channel_index, "hurt")
		if str(channel_site.get("state", "")) == "alarm":
			say("警报塔被拉响！敌人正在增援。")
			sfx("fac_alarm_trigger")
			extraction_spawn_timer = 0.0
		else:
			say("引导被中断。")
			sfx("fac_valve_lock")
		facility_channel_index = -1
	# 1.2 过载保险丝：一次性抵消一次环境/区域类伤害（非普通接触），每局一次。
	if _relic_1_2_held("overload_fuse") and not _relic_1_2_used("overload_fuse") and _is_environmental_source(source_id):
		_set_relic_1_2_used("overload_fuse")
		say("过载保险丝：抵消一次环境惩罚")
		sfx("extraction_beacon_start")
		return
	if lv("pd_guard") > 0 and pd_guard_time > 0.0:
		# 相位护层: short, non-stacking mitigation window after a crossing.
		amount = maxi(1, int(floor(float(amount) * (1.0 - float(ChallengeSkills.PHASE_TUNING.guard_reduce)))))
		pd_guard_time = 0.0
	if hero == "phase" and lv("phase_guard") > 0 and phase_guard_timer > 0.0 and not phase_guard_used:
		if skills.has("phase_guard_phase_return") and not phase_return_used:
			phase_return_used = true
			phase_guard_used = true
			phase_charge = minf(280.0, phase_charge + 55.0)
			invincible = maxf(invincible, 0.18)
			say("相位回流：规避成功，充能返还")
			sfx("phase")
			return
		var reduction := 0.20
		if lv("phase_guard") >= 6: reduction += 0.10
		if lv("phase_guard") >= 10 and phase_guard_hit_count >= 2: reduction += 0.10
		amount = maxi(1, int(ceil(float(amount) * (1.0 - minf(reduction, 0.40)))))
		phase_guard_used = true
		phase_guard_timer = 0.0
	if hero == "knight" and parry_window > 0:
		parry_window = 0.0
		if skills.has("evo_guard"):
			invincible = maxf(invincible, 0.8)
		hurt_area(pos, 82.0, power() * (2.0 if skills.has("evo_counter") else 1.0), 0.0, 45.0, "knight_parry")
		say("完美偏斜！")
		sfx("phase")
		return
	sfx("hurt")
	# 受击动作对所有角色生效；0.28 秒刚好盖住 0.8 秒无敌帧的三分之一，
	# 既不糊住整段无敌时间，也足够看清"被打了一下"。
	hero_hit_time = 0.28
	fx.append({"type": "blood", "pos": pos + Vector2(0, -4), "life": 0.30, "color": Color("c2414f")})
	if settings_vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(45)
	invincible = 0.8 + 0.1 * mini(lv("guard"),3)
	if randf() < minf(0.20,0.05 * mini(lv("dodge"),4)):
		say("闪避！")
		return
	if source_id.begins_with("boss_"):
		if attack_id == "" or not boss_attack_hit_ids.has(attack_id):
			boss_attack_player_hits += 1
			if attack_id != "": boss_attack_hit_ids.append(attack_id)
	if mode_id == "challenge" and challenge_id == "phase_dodge" and source_id == "phase_attack":
		phase_dodge_state["attack_hits"] = int(phase_dodge_state.get("attack_hits", 0)) + 1
	run_damage_taken += amount
	# 1.2 佩施塔：守誓形态替玩家承接部分伤害，受损的伤害点从玩家身上扣除。
	if hero == "peschta" and not peschta_companion.is_empty() and amount > 0:
		# R1：承伤走单一原子入口（看形态、看上限、看伙伴实际扣血、差额回流玩家）。
		var hp_ratio := float(hp) / maxf(1.0, float(max_hp))
		var absorbed := PeschtaCompanion.absorb_player_damage(peschta_companion, amount, hp_ratio)
		amount = int(absorbed["to_player"])
		if float(absorbed["to_companion"]) > 0.0:
			sfx("extraction_beacon_interrupt")
			# 白枝反击：伙伴承接伤害后回敬最近敌人 0.35×BP，0.5 秒一次。
			if PeschtaCompanion.vg_counter_ready(peschta_companion):
				var attacker = nearest(pos, 150.0)
				if attacker != null:
					PeschtaCompanion.mark_vg_counter(peschta_companion)
					hit(attacker, power() * 0.35, "peschta_vow_counter", false, false)
			# 替我受苦：每累计承接 25 点触发一次 0.60×BP 反击并转 2 点雪恨。
			if PeschtaCompanion.try_suffer_counter(peschta_companion):
				var suffer_target = nearest(pos, 150.0)
				if suffer_target != null:
					hit(suffer_target, power() * PeschtaCompanion.SUFFER_COUNTER_COEFFICIENT, "peschta_suffer_counter", false, false)
				PeschtaCompanion.add_resource(peschta_companion, 2.0)
			if bool(peschta_companion.get("dormant", false)):
				say("旅伴倒下了，雪恨可用于召回。")
				_peschta_on_companion_dormant()
		# 誓约屏障：伙伴生命 >50% 时玩家剩下的伤害再降 5%。
		var barrier := PeschtaCompanion.barrier_reduction(peschta_companion)
		if barrier > 0.0 and amount > 0:
			amount = maxi(1, int(ceil(float(amount) * (1.0 - barrier))))
	if lv("guard") > 0:
		for e in enemies:
			if e.pos.distance_to(pos) < 50.0 + 20.0 * lv("guard"):
				e.pos += pos.direction_to(e.pos) * (30.0 + 15.0 * lv("guard"))
	if relics.has("stasis") and relics.stasis <= 0:
		relics.stasis = 35.0
		freeze_time = 1.5
		say("时停！")
	for i in amount:
		if not chest_shields.is_empty():
			chest_shields.pop_front()
			run_shield_absorbed += 1
		elif not temp_hearts.is_empty():
			temp_hearts.sort()
			temp_hearts.pop_front()
			run_shield_absorbed += 1
			if relics.has("shell"):
				hurt_area(pos, 90.0 if int(relic_upgrades.get("shell",0)) == 0 else 100.0, power() * (2.5 if int(relic_upgrades.get("shell",0)) == 0 else 3.0), 0.0, 0.0, "relic_shell")
		else:
			hp -= 1
			run_hp_damage += 1
			# 受击震屏：强度跟随本局受伤量级，可在设置里关闭（§34）。
			_add_shake(3.0 + float(amount) * 0.6)
			if hero == "semmelweis" and sem_domain_time > 0.0:
				sem_domain_clean = false
	if hp <= 0 and relics.has("phoenix"):
		relics.erase("phoenix")
		hp = mini(3 if int(relic_upgrades.get("phoenix",0)) == 0 else 4, max_hp)
		invincible = 2.0
		hurt_area(pos, 120.0, power() * 4.0, 0.0, 0.0, "relic_phoenix")
		say("不死鸟羽燃尽，你复活了！")

func say(text: String) -> void:
	message = text
	message_time = 3.0

# ================= 藏品 =================
func available_relic_pool() -> Array:
	return Data.RELICS.keys().filter(func(k):
		# 1.2 藏品按 mode_tags 过滤：撤离专属只进撤离模式。
		if not Relics1_2.allowed_in_mode(k, mode_id, challenge_id):
			return false
		# 1.2 藏品：unique 已持有则排除；达到叠加上限则排除；否则放行（可重复强化）。
		if Relics1_2.DEFINITIONS.has(k):
			var rule := str(Relics1_2.DEFINITIONS[k].get("stack_rule", "none"))
			if rule == "unique" and _relic_1_2_held(k):
				return false
			if rule in ["additive_capped", "duration_extension"] and _relic_1_2_held(k):
				var cap := float(Relics1_2.DEFINITIONS[k].get("stack_cap", 0.0))
				if _relic_1_2_value(k) >= cap - 0.001:
					return false
			if rule == "charge_limited" and _relic_1_2_held(k):
				var charges := int(relic_1_2_state.get(k, {}).get("charges", 0))
				if charges >= int(Relics1_2.DEFINITIONS[k].get("stack_cap", 4)):
					return false
			return true
		return not relics.has(k) or int(relic_upgrades.get(k,0)) < 1)

func award_chest_exhaustion_shield() -> void:
	chest_shields.append(10.0)
	run_shield_gained += 1

func open_chest() -> void:
	play_jingle("jingle_chest")
	var bonus_relic_roll: bool = pending_chest_relic_bonus
	pending_chest_relic_bonus = false
	var pool := available_relic_pool()
	if pool.is_empty():
		award_chest_exhaustion_shield()
		say("所有藏品均已收集：获得 10 秒护盾")
		return
	var weighted_pool: Array = pool.duplicate()
	# 1.2 §82.3：按稀有度权重加权抽样，不再纯 shuffle；额外宝箱让条件类藏品权重翻倍。
	var weight_bonus: Dictionary = {}
	if bonus_relic_roll:
		for relic_id in pool:
			if str(Data.RELICS[relic_id].type) in ["cond", "cool", "once"]:
				weight_bonus[str(relic_id)] = 2.0
	var pick_rng := RandomNumberGenerator.new()
	pick_rng.seed = randi()
	var picked := Relics1_2.weighted_pick(weighted_pool, mode_id, mini(3, pool.size()), pick_rng, [], weight_bonus)
	var selected_relics: Array = picked.get("picks", [])
	last_relic_weight_snapshot = picked.get("snapshot", {})
	if selected_relics.is_empty():
		# 兜底：权重全 0（极端池）时退回原有洗牌，保证宝箱永不开空。
		fallback_relic_rolls += 1
		weighted_pool.shuffle()
		for relic_id in weighted_pool:
			if not selected_relics.has(relic_id): selected_relics.append(relic_id)
			if selected_relics.size() >= mini(3, pool.size()): break
	var offers = []
	for id in selected_relics:
		offers.append({"id":"relic:"+id,"tag":"藏品 · "+str(Data.RELICS[id].type),"name":Data.RELICS[id].name,"desc":Data.RELICS[id].desc,"color":Color("b78bff"),"icon":id})
	if offers.size() < 3: offers.append({"id":"skip_relic","tag":"DECLINE","name":"暂时放弃","desc":"保留当前构筑", "color":Color("697386")})
	choosing = true; title.text = "// 补给箱：三选一"; info.text = "藏品数量没有上限；重复获取可强化已有藏品。"; show_cards(offers)

func grant_relic(id: String) -> void:
	# 1.2 藏品走独立状态与叠加规则（unique / additive_capped / duration_extension / charge_limited）。
	if Relics1_2.DEFINITIONS.has(id):
		_grant_relic_1_2(id)
		return
	if relics.has(id):
		if int(relic_upgrades.get(id,0)) < 1:
			relic_upgrades[id] = 1
			if id == "medbeacon": med_count = 0
			say("藏品「%s」获得一次有限强化。" % Data.RELICS[id].name)
		else: add_temp(1)
		overlay.visible = false; choosing = false; release_sticks(); return
	relics[id] = 0.0; relic_upgrades[id] = 0
	var discovered_relics: Array = profile.get("codex",{}).get("relics",[])
	if not discovered_relics.has(id): discovered_relics.append(id)
	profile.codex.relics = discovered_relics
	_save_profile_checked()
	if id == "pact": add_temp(1)
	say("获得藏品「%s」" % Data.RELICS[id].name)
	overlay.visible = false; choosing = false; release_sticks()

## 1.2 藏品的获取与重复叠加。stacks 是获取次数，value 是当前累计效果值。
func _grant_relic_1_2(id: String) -> void:
	var def: Dictionary = Relics1_2.DEFINITIONS[id]
	var rule := str(def.get("stack_rule", "none"))
	var state: Dictionary = relic_1_2_state.get(id, {"stacks": 0, "value": 0.0, "charges": 0, "used": 0})
	state["stacks"] = int(state.get("stacks", 0)) + 1
	var discovered_relics: Array = profile.get("codex",{}).get("relics",[])
	if not discovered_relics.has(id): discovered_relics.append(id)
	profile.codex.relics = discovered_relics
	_save_profile_checked()
	match rule:
		"unique":
			state["value"] = 1.0
			state["charges"] = int(def.get("per_run_limit", 1))
		"additive_capped":
			var cap := float(def.get("stack_cap", 0.0))
			var first := float(def.get("first", 0.0))
			var extra := float(def.get("extra", 0.0))
			if int(state.get("stacks", 0)) == 1:
				state["value"] = first
			else:
				state["value"] = minf(cap, float(state.get("value", 0.0)) + extra)
		"duration_extension":
			var base := float(def.get("base_duration", def.get("on_elite_kill_speed_duration", def.get("base_seconds", 0.0))))
			var extend := float(def.get("repeat_extends", 1.0))
			var cap2 := float(def.get("stack_cap", base))
			if int(state.get("stacks", 0)) == 1:
				state["value"] = base
			else:
				state["value"] = minf(cap2, float(state.get("value", 0.0)) + extend)
		"charge_limited":
			var cap3 := int(def.get("stack_cap", 4))
			state["charges"] = mini(cap3, int(state.get("charges", 0)) + int(def.get("repeat_charge", 1)))
	relic_1_2_state[id] = state
	if not relics.has(id):
		relics[id] = 0.0
	say("获得藏品「%s」" % Data.RELICS[id].name)
	overlay.visible = false; choosing = false; release_sticks()

## 1.2 藏品是否已在本局获得过。
func _relic_1_2_held(id: String) -> bool:
	return relic_1_2_state.has(id)

## 1.2 藏品当前累计效果值。
func _relic_1_2_value(id: String) -> float:
	return float(relic_1_2_state.get(id, {}).get("value", 0.0))

# [状态文字, 颜色]
func relic_state(id: String) -> Array:
	var kind = Data.RELICS[id].type
	if kind == "passive":
		return ["被动", Color("4da6ff")]
	if kind == "once":
		return ["待触发", Color("ffc62e")]
	if kind == "cool":
		if relics[id] > 0:
			return ["冷却 %d" % ceili(relics[id]), Color("6b6f80")]
		return ["就绪", Color("ffc62e")]
	var active = false
	match id:
		"pact": active = not temp_hearts.is_empty()
		"shell": active = not temp_hearts.is_empty()
		"comet": active = still_time == 0.0
		"anchor": active = anchor_ready
		"redgiant": active = hp <= 2
	if active:
		return ["生效中", Color("4dff88")]
	return ["未生效", Color("6b6f80")]

func update_relics(delta: float) -> void:
	for id in relics:
		relics[id] = maxf(relics[id] - delta, 0.0)
	if relics.has("blackhole") and relics.blackhole <= 0 and not enemies.is_empty():
		relics.blackhole = 25.0
		add_zone(enemies.pick_random().pos, 70.0, power() * 0.35, 2.5, 0.15, 45.0, Color("8040ff"), "relic_blackhole")
	if relics.has("satellite") and relics.satellite <= 0:
		relics.satellite = Data.RELICS.satellite.cd * (1.0 if int(relic_upgrades.get("satellite",0)) == 0 else 0.85)
		for g in gems:
			g.pulled = true
	_tick_relics_1_2(delta)

# ================= 1.2 藏品效果执行 =================
## 击败精英/Boss：超频芯片攻速提升、便携电容技能冷却恢复。
func _trigger_relic_1_2_on_elite_kill() -> void:
	if _relic_1_2_held("overclock_chip"):
		var oc: Dictionary = relic_1_2_state["overclock_chip"]
		if float(oc.get("cooldown", 0.0)) <= 0.0:
			oc["active"] = float(Relics1_2.DEFINITIONS["overclock_chip"].get("on_elite_kill_speed_duration", 5.0))
			oc["cooldown"] = float(Relics1_2.DEFINITIONS["overclock_chip"].get("internal_cooldown", 12.0))
			relic_1_2_state["overclock_chip"] = oc
			say("超频芯片激活：攻速提升")
			sfx("ui_confirm")
	if _relic_1_2_held("portable_capacitor"):
		var pc: Dictionary = relic_1_2_state["portable_capacitor"]
		var used := int(pc.get("used", 0))
		var cap := int(Relics1_2.DEFINITIONS["portable_capacitor"].get("per_run_limit", 3))
		if used < cap:
			pc["used"] = used + 1
			relic_1_2_state["portable_capacitor"] = pc
			_restore_skill_cooldowns(float(Relics1_2.DEFINITIONS["portable_capacitor"].get("cd_restore", 0.08)))
			say("便携电容：技能冷却恢复")
			sfx("ui_confirm")

## 便携电容/应急装甲等需要「缩短所有技能计时器」的效果。
func _restore_skill_cooldowns(ratio: float) -> void:
	for key in timers.keys():
		if str(key) == "main":
			continue
		timers[key] = float(timers[key]) * (1.0 - ratio)

## 1.2 藏品每帧推进：超频芯片计时/冷却、战区扫描器、精英追踪器、
## 急救注射器与应急装甲的低血检测。
func _tick_relics_1_2(delta: float) -> void:
	for id in relic_1_2_state.keys():
		var st: Dictionary = relic_1_2_state[id]
		if st.has("cooldown"):
			st["cooldown"] = maxf(0.0, float(st["cooldown"]) - delta)
		if st.has("active"):
			st["active"] = maxf(0.0, float(st["active"]) - delta)
		relic_1_2_state[id] = st
	# 急救注射器：生命首次低于 30% 时回血（每局一次）。
	if _relic_1_2_held("emergency_stim") and not _relic_1_2_used("emergency_stim"):
		if float(hp) <= float(max_hp) * float(Relics1_2.DEFINITIONS["emergency_stim"].get("hp_threshold", 0.30)):
			_set_relic_1_2_used("emergency_stim")
			var heal_amount := int(ceil(float(max_hp) * float(Relics1_2.DEFINITIONS["emergency_stim"].get("heal_ratio", 0.12))))
			heal(heal_amount, "relic_emergency_stim")
			say("急救注射器：生命回复")
			sfx("extraction_beacon_start")
	# 应急装甲（经典模式低血入口）：生命首次低于 35% 时给护盾（每局一次）。
	if _relic_1_2_held("emergency_armor") and not _relic_1_2_used("emergency_armor"):
		var trigger := false
		if mode_id == "extraction":
			trigger = false  # 撤离入口在 start_beacon 处理
		elif float(hp) <= float(max_hp) * float(Relics1_2.DEFINITIONS["emergency_armor"].get("hp_threshold", 0.35)):
			trigger = true
		if trigger:
			_set_relic_1_2_used("emergency_armor")
			_grant_armor_shield()
	# 战区扫描器：每 18 秒扫描一次附近掉落与精英方向。
	if _relic_1_2_held("warsector_scanner"):
		var ws: Dictionary = relic_1_2_state["warsector_scanner"]
		if not ws.has("scan_timer"):
			ws["scan_timer"] = float(Relics1_2.DEFINITIONS["warsector_scanner"].get("scan_interval", 18.0))
		ws["scan_timer"] = float(ws["scan_timer"]) - delta
		if float(ws["scan_timer"]) <= 0.0:
			ws["scan_timer"] = float(Relics1_2.DEFINITIONS["warsector_scanner"].get("scan_interval", 18.0))
			var radius := _relic_1_2_value("warsector_scanner")
			if radius <= 0.0: radius = float(Relics1_2.DEFINITIONS["warsector_scanner"].get("base_radius", 260.0))
			_scan_warsector(radius)
		relic_1_2_state["warsector_scanner"] = ws
	# 战术标记器：精英/Boss 首次进入视野自动标记，被标记目标受击加成。
	if _relic_1_2_held("tactical_marker"):
		_tick_tactical_marker(delta)
	# 标记到期衰减。
	for uid in relic_marked_targets.keys():
		relic_marked_targets[uid] = maxf(0.0, float(relic_marked_targets[uid]) - delta)
		if float(relic_marked_targets[uid]) == 0.0:
			relic_marked_targets.erase(uid)
	# 诱饵信号器：冷却推进 + 诱饵实体生命周期（到期移除、持续嘲讽附近普通敌人）。
	if _relic_1_2_held("decoy_beacon"):
		decoy_beacon_cooldown = maxf(0.0, decoy_beacon_cooldown - delta)
		if not decoy_beacon_entity.is_empty():
			var dbe: Dictionary = decoy_beacon_entity
			dbe["life"] = maxf(0.0, float(dbe.get("life", 0.0)) - delta)
			if float(dbe["life"]) > 0.0:
				dbe["timer"] = float(dbe.get("timer", 0.0)) - delta
				if float(dbe["timer"]) <= 0.0:
					dbe["timer"] = 0.8
					apply_guardian_taunt(Vector2(dbe["pos"]), float(Relics1_2.DEFINITIONS["decoy_beacon"].get("taunt_radius", 150.0)), 1.2)
			else:
				decoy_beacon_entity = {}
	# 精英追踪器：精英/Boss 进入视野时在 HUD 显示方向（每次 3 秒，冷却 15 秒）。
	if _relic_1_2_held("elite_tracker"):
		_tick_elite_tracker(delta)

## 战术标记器：精英/Boss 首次进入视野自动标记（内置 14 秒冷却）。
func _tick_tactical_marker(delta: float) -> void:
	var tm: Dictionary = relic_1_2_state.get("tactical_marker", {})
	if not tm.has("cooldown"):
		tm["cooldown"] = 0.0
	tm["cooldown"] = maxf(0.0, float(tm["cooldown"]) - delta)
	if float(tm["cooldown"]) > 0.0:
		relic_1_2_state["tactical_marker"] = tm
		return
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if not (bool(e.get("elite", false)) or bool(e.get("boss", false))):
			continue
		if (e.pos as Vector2).distance_to(pos) > 600.0:
			continue
		var uid := int(e.get("uid", -1))
		if relic_marked_targets.has(uid):
			continue
		relic_marked_targets[uid] = float(Relics1_2.DEFINITIONS["tactical_marker"].get("mark_seconds", 4.0))
		tm["cooldown"] = float(Relics1_2.DEFINITIONS["tactical_marker"].get("internal_cooldown", 14.0))
		say("战术标记：锁定目标")
		break
	relic_1_2_state["tactical_marker"] = tm

## 战术标记器对被标记目标的伤害加成。
func _tactical_marker_bonus(uid: int) -> float:
	if not _relic_1_2_held("tactical_marker"):
		return 0.0
	if not relic_marked_targets.has(uid):
		return 0.0
	var base := float(Relics1_2.DEFINITIONS["tactical_marker"].get("base_damage_bonus", 0.08))
	return base

## 战区扫描器：标记附近掉落物与可见精英方向。
func _scan_warsector(radius: float) -> void:
	var marked := 0
	for g in gems:
		if (g.pos as Vector2).distance_to(pos) <= radius:
			marked += 1
	for e in enemies:
		if bool(e.get("elite", false)) and (e.pos as Vector2).distance_to(pos) <= radius:
			marked += 1
	if marked > 0:
		fx.append({"type": "ring", "pos": pos, "radius": radius, "life": 0.4, "color": Color("55d9e8", 0.35)})
		say("战区扫描：发现 %d 处目标" % marked)

## 应急装甲：获得 15% 生命护盾（临时生命形式），持续 5 秒。
func _grant_armor_shield() -> void:
	var shield_ratio := float(Relics1_2.DEFINITIONS["emergency_armor"].get("shield_ratio", 0.15))
	var count := int(ceil(float(max_hp) * shield_ratio))
	for i in count:
		if temp_hearts.size() < TEMP_CAP:
			add_temp(1)
	say("应急装甲：护盾展开")
	sfx("extraction_beacon_start")

## 绝缘涂层：按累计减免比例（百分比）判定是否抵消一次环境伤害。
func _insulation_reduces() -> bool:
	if not _relic_1_2_held("insulation_coat"):
		return false
	var value := _relic_1_2_value("insulation_coat")
	if value <= 0.0:
		value = float(Relics1_2.DEFINITIONS["insulation_coat"].get("first_reduction", 0.25))
	var chance := minf(value, float(Relics1_2.DEFINITIONS["insulation_coat"].get("max_reduction", 0.40)))
	return randf() < chance

## 1.2 藏品是否已消耗（once / 每局限次效果）。
func _relic_1_2_used(id: String) -> bool:
	return bool(relic_1_2_state.get(id, {}).get("consumed", false))

## 震荡弹匣：普攻命中概率减速普通敌人（精英减半，Boss 不受移动减速）。
func _apply_shock_magazine(e: Dictionary) -> void:
	var uid := int(e.get("uid", -1))
	var now := float(Time.get_ticks_msec()) / 1000.0
	var last: float = float(relic_1_2_state.get("shock_magazine", {}).get("last_%d" % uid, -99.0))
	var cd := float(Relics1_2.DEFINITIONS["shock_magazine"].get("same_target_cd", 4.0))
	if now - last < cd:
		return
	var chance := float(Relics1_2.DEFINITIONS["shock_magazine"].get("base_chance", 0.08))
	var strength := float(Relics1_2.DEFINITIONS["shock_magazine"].get("slow_strength", 0.25))
	var seconds := float(Relics1_2.DEFINITIONS["shock_magazine"].get("slow_seconds", 1.5))
	if bool(e.get("boss", false)):
		return  # Boss 不受移动减速
	if bool(e.get("elite", false)):
		strength *= 0.5
	if randf() < chance:
		slow(e, strength, seconds, "relic_shock_magazine")
		var st: Dictionary = relic_1_2_state.get("shock_magazine", {})
		st["last_%d" % uid] = now
		relic_1_2_state["shock_magazine"] = st

func _set_relic_1_2_used(id: String) -> void:
	var st: Dictionary = relic_1_2_state.get(id, {})
	st["consumed"] = true
	relic_1_2_state[id] = st

## 过载保险丝判定：哪些伤害来源算「环境/区域惩罚」（可被抵消一次）。
func _is_environmental_source(source_id: String) -> bool:
	match source_id:
		"boss_zone", "flame_burst", "phase_attack", "elite_disruptor", "map_hazard":
			return true
	return false

## 精英追踪器：精英/Boss 首次进入 600px 视野时记录方向并显示提示（内置 15 秒冷却）。
func _tick_elite_tracker(delta: float) -> void:
	elite_tracker_hint = maxf(0.0, elite_tracker_hint - delta)
	var et: Dictionary = relic_1_2_state.get("elite_tracker", {})
	if not et.has("cooldown"):
		et["cooldown"] = 0.0
	et["cooldown"] = maxf(0.0, float(et["cooldown"]) - delta)
	relic_1_2_state["elite_tracker"] = et
	if float(et["cooldown"]) > 0.0:
		return
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if not (bool(e.get("elite", false)) or bool(e.get("boss", false))):
			continue
		if (e.pos as Vector2).distance_to(pos) > 600.0:
			continue
		et["cooldown"] = float(Relics1_2.DEFINITIONS["elite_tracker"].get("internal_cooldown", 15.0))
		relic_1_2_state["elite_tracker"] = et
		elite_tracker_hint = float(Relics1_2.DEFINITIONS["elite_tracker"].get("base_seconds", 3.0))
		elite_tracker_dir = (e.pos as Vector2).direction_to(pos)
		say("精英追踪：检测到高威胁目标")
		sfx("ui_confirm")
		break

## 诱饵信号器：主动部署一个诱饵实体，持续嘲讽附近普通敌人（每局 2 次、25 秒冷却）。
func _deploy_decoy_beacon() -> void:
	if not _relic_1_2_held("decoy_beacon"):
		return
	if decoy_beacon_cooldown > 0.0 or not decoy_beacon_entity.is_empty():
		return
	var st: Dictionary = relic_1_2_state.get("decoy_beacon", {})
	var used := int(st.get("used", 0))
	var cap := int(Relics1_2.DEFINITIONS["decoy_beacon"].get("per_run_limit", 2))
	if used >= cap:
		return
	st["used"] = used + 1
	relic_1_2_state["decoy_beacon"] = st
	var duration := float(Relics1_2.DEFINITIONS["decoy_beacon"].get("base_duration", 4.0))
	decoy_beacon_entity = {"pos": pos, "life": duration, "timer": 0.0}
	decoy_beacon_cooldown = float(Relics1_2.DEFINITIONS["decoy_beacon"].get("internal_cooldown", 25.0))
	apply_guardian_taunt(pos, float(Relics1_2.DEFINITIONS["decoy_beacon"].get("taunt_radius", 150.0)), duration)
	fx.append({"type": "ring", "pos": pos, "radius": 150.0, "life": 0.3, "color": Color("f4d16b", 0.7)})
	say("诱饵信号已部署，吸引附近普通敌人。")
	sfx("extraction_beacon_start")

# ================= 伤害 =================
func power() -> float:
	var value = 12.0 * (1.0 + 0.10 * mini(lv("damage"),5))
	if relics.has("pact") and not temp_hearts.is_empty(): value *= 1.2 if int(relic_upgrades.get("pact",0)) == 0 else 1.25
	if relics.has("anchor") and anchor_damage_active: value *= 1.2 if int(relic_upgrades.get("anchor",0)) == 0 else 1.25
	if temporary_bonus_time > 0.0: value *= 1.12 if temporary_damage_bonus > 0.0 else 1.0
	if relics.has("redgiant") and hp <= 2: value *= 1.35 if int(relic_upgrades.get("redgiant",0)) == 0 else 1.4
	if hero == "knight" and hp >= max_hp * 0.8: value *= 1.12 + 0.04 * lv("valor")
	if skills.has("evo_fortify"):
		for t in turrets:
			if t.kind == "repair" and t.pos.distance_to(pos) < t.radius:
				value *= 1.4
				break
	return value

func bp(id: String) -> float:
	var n = lv(id)
	return power() * (1.0 + 0.12 * maxi(n - 1, 0) + 0.2 * int(n / 5.0))

func area() -> float:
	var lens_bonus = 1.0
	if relics.has("lens"):
		lens_bonus = 1.15 if int(relic_upgrades.get("lens",0)) == 0 else 1.2
	return (1.0 + 0.10 * mini(lv("area"),5)) * lens_bonus * (1.15 if temporary_area_bonus > 0.0 else 1.0)

func _boss_weak_node_positions(boss: Dictionary) -> Array:
	var result: Array = []
	var node_hps: Array = boss.get("weak_node_hps", [])
	for node_index in node_hps.size():
		if float(node_hps[node_index]) > 0.0:
			var node_pos: Vector2 = boss.pos + Vector2.from_angle(time * 0.8 + TAU * float(node_index) / 2.0) * 58.0
			result.append({"index": node_index, "pos": node_pos, "radius": 8.0})
	return result

## 集火优先斩断弱点：返回 boss 距发射点最近的存活弱点节点位置（无弱点则返回 boss 中心）。
func _weak_node_aim(boss: Dictionary, from: Vector2) -> Vector2:
	var nodes := _boss_weak_node_positions(boss)
	if nodes.is_empty():
		return boss.pos
	var best: Vector2 = boss.pos
	var best_d := 1.0e9
	for node in nodes:
		var d: float = (node.pos as Vector2).distance_to(from)
		if d < best_d:
			best_d = d
			best = node.pos
	return best

func hit_weak_node(boss: Dictionary, node_index: int, amount: float, source_id: String, anchor_bonus: bool = false) -> float:
	var node_hps: Array = boss.get("weak_node_hps", [])
	if node_index < 0 or node_index >= node_hps.size() or float(node_hps[node_index]) <= 0.0:
		return 0.0
	var damage := amount
	if mode_id == "challenge" and challenge_id == "machine" and hero == "engineer": damage *= 1.35
	var base_crit := 0.06 * mini(lv("crit"), 5)
	var relic_crit := (0.12 if int(relic_upgrades.get("prism", 0)) == 0 else 0.15) if relics.has("prism") else 0.0
	var crit_roll := randf()
	var prism_crit_triggered := false
	if crit_roll < minf(0.50, base_crit + relic_crit):
		damage *= 2.0
		prism_crit_triggered = relic_crit > 0.0 and crit_roll >= base_crit
	var dealt := minf(float(node_hps[node_index]), maxf(damage, 0.0))
	node_hps[node_index] = maxf(0.0, float(node_hps[node_index]) - dealt)
	boss.weak_node_hps = node_hps
	boss.weak_nodes = node_hps.filter(func(value): return float(value) > 0.0).size()
	_record_damage(source_id + "_weakpoint", dealt)
	if source_id.begins_with("relic_"):
		_record_relic_damage(source_id.trim_prefix("relic_"), dealt)
	_record_relic_bonus_damage(dealt, prism_crit_triggered, anchor_bonus or anchor_damage_active)
	if node_hps[node_index] <= 0.0:
		boss_weakpoint_break_times.append(maxf(0.0, time - boss_started_at) if boss_started_at >= 0.0 else time)
		say("Boss 弱点节点破坏！剩余 %d" % boss.weak_nodes)
		if boss.weak_nodes == 0: say("Boss 装甲解除！现在可以直接攻击本体。")
	return dealt

const FIRE_SOURCES := ["explode", "magma_burst", "mage_bullet", "mage_explosion", "mage_ember_ring", "mage_corona", "mage_burn", "mage_blade", "mage_cluster"]

func is_fire_source(source_id: String) -> bool:
	return FIRE_SOURCES.has(source_id)

func hit(e: Dictionary, amount: float, source_id: String, anchor_bonus: bool = false, allow_combo_triggers: bool = true) -> float:
	if float(e.get("hp", 0.0)) <= 0.0: return 0.0
	var hp_before := maxf(float(e.get("hp", 0.0)), 0.0)
	# 1.2 战术标记器：对被标记目标造成伤害提高。
	var mark_bonus := _tactical_marker_bonus(int(e.get("uid", -1)))
	if mark_bonus > 0.0:
		amount *= 1.0 + mark_bonus
	# 精英词缀「装甲外壳」：按词缀表降低承伤，词缀组合已由兼容表限制，不会叠成无敌。
	var affix_guard := float(e.get("affix_damage_taken", 1.0))
	if affix_guard < 1.0:
		amount *= affix_guard
	# 1.2 主题 Boss 的窗口：重启期减伤，暴露期增伤——输出靠抓窗口，不靠堆血量。
	if bool(e.get("boss", false)):
		if float(e.get("boss_reboot_time", 0.0)) > 0.0:
			amount *= BossProfiles.REBOOT_ARMOR
		elif float(e.get("boss_expose_time", 0.0)) > 0.0:
			amount *= BossProfiles.EXPOSE_MULTIPLIER
	# 1.2 震荡弹匣：普攻命中概率减速普通敌人（精英减半，Boss 仅反馈）。
	if _relic_1_2_held("shock_magazine") and source_id != "" and not source_id.begins_with("relic_"):
		_apply_shock_magazine(e)
	# 1.2 新角色命中钩子：荆棘飞刃命中给雪恨（同一目标每秒最多一次）。
	if source_id == "peschta_thorn" and not peschta_companion.is_empty():
		var uid := int(e.get("uid", -1))
		var now := float(Time.get_ticks_msec()) / 1000.0
		var last: float = float(peschta_thorn_cooldown.get(uid, -99.0))
		if now - last >= 1.0:
			peschta_thorn_cooldown[uid] = now
			PeschtaCompanion.add_resource(peschta_companion, 1.0)
	if mode_id == "challenge" and challenge_id == "machine" and hero == "engineer": amount *= 1.35
	if e.get("seed", false):
		# Fire seeds only open after their scheduled time; non-fire damage is
		# reduced but still able to progress the objective.
		if bool(e.get("invulnerable", false)):
			return 0.0
		if not is_fire_source(source_id):
			amount *= float(ChallengeSkills.FLAME_TUNING.seed_other_ratio)
	if float(e.get("overload_time", 0.0)) > 0.0 and is_fire_source(source_id):
		amount *= 1.0 + float(ChallengeSkills.FLAME_TUNING.overload_bonus)
	if flame_branches != null and is_fire_source(source_id):
		amount *= flame_branches.damage_multiplier(e, true)
	if crimson_runner != null:
		amount *= crimson_runner.damage_multiplier(e, source_id)
		if hero == "semmelweis":
			crimson_runner.interrupt_boss_cast(e)
	if mode_id == "challenge" and challenge_id == "flame_calamity" and bool(e.get("boss", false)) and flame_runner != null:
		# Design 3.1: the Ember Heart takes 60% from non-fire while any seed
		# still powers it, and 80% once all three are down. Applied before the
		# per-seed guard reduction so both rules compose.
		if not is_fire_source(source_id):
			var open_ratio := float(ChallengeSkills.FLAME_TUNING.boss_other_ratio_open)
			var locked_ratio := float(ChallengeSkills.FLAME_TUNING.boss_other_ratio_locked)
			amount *= open_ratio if flame_runner.all_seeds_destroyed() else locked_ratio
		amount *= flame_runner.boss_damage_multiplier()
	if mode_id == "challenge" and challenge_id == "phase_dodge":
		if float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0 and int(e.get("uid", -1)) == int(phase_dodge_state.get("exposed_uid", -2)):
			amount *= 1.0 + float(ChallengeSkills.PHASE_TUNING.exposure_bonus)
			if lv("pd_harvest") > 0 and not pd_harvest_used:
				pd_harvest_used = true
				amount += bp("pd_harvest") * float(ChallengeSkills.PHASE_TUNING.harvest_bonus)
		if lv("pd_mark") > 0 and pd_mark_time > 0.0 and int(e.get("uid", -1)) == pd_mark_uid:
			amount *= 1.0 + (pd_mark_strength if pd_mark_strength > 0.0 else float(ChallengeSkills.PHASE_TUNING.mark_bonus))
		# 定点折返: the reinforced attack builds meter whenever it lands on an
		# elite or boss, marked or not.
		if skills.has("pd_counter_focus") and pd_return_time > 0.0 and (bool(e.get("elite", false)) or bool(e.get("boss", false))):
			phase_dodge_state["meter"] = minf(100.0, float(phase_dodge_state.get("meter", 0.0)) + 8.0)
		if lv("pd_harvest") > 0 and skills.has("pd_harvest_execute") and not pd_execute_used and float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0 and int(e.get("uid", -1)) == int(phase_dodge_state.get("exposed_uid", -2)):
			pd_execute_used = true
			amount += bp("pd_harvest") * 0.5
	var base_crit := 0.06 * mini(lv("crit"), 5)
	var relic_crit := 0.0
	if relics.has("prism"): relic_crit = 0.12 if int(relic_upgrades.get("prism",0)) == 0 else 0.15
	var crit_roll := randf()
	var prism_crit_triggered := false
	var crit_landed := false
	if crit_roll < minf(0.50, base_crit + relic_crit):
		amount *= 2.0
		crit_landed = true
		prism_crit_triggered = relic_crit > 0.0 and crit_roll >= base_crit
	if e.get("boss",false) and int(e.get("weak_nodes",0)) > 0: amount *= 0.65
	if float(e.get("shield_time", 0.0)) > 0.0 and float(e.get("shield_hp", 0.0)) > 0.0:
		var absorbed := minf(amount, float(e.shield_hp))
		e.shield_hp = maxf(0.0, float(e.shield_hp) - absorbed)
		amount = maxf(0.0, amount - absorbed)
		if absorbed > 0.5:
			vfx_impact("block_guard", e.pos, absorbed, 1)
		if e.shield_hp <= 0.0: e.shield_time = 0.0
	if amount <= 0.0: return 0.0
	if hero == "semmelweis" and source_id.begins_with("sem_bolt"):
		# Coagulation milestones only apply to heavy targets and never stack
		# with themselves; both are plain multipliers on the final amount.
		if bool(e.get("elite", false)) or bool(e.get("boss", false)):
			if lv("coagulation") >= 7: amount *= 1.08
			if skills.has("evo_deep_clot"): amount *= 1.20
	# 引力使的核心特化：把"控场"兑现成伤害。对处于减速的敌人加伤从 +8%/级
	# 提到 +14%/级（满级 +140%），让玩家堆减速分支时能明显感到"越控越痛"。
	if hero == "warden" and e.slow_time > 0.0: amount *= 1.0 + 0.14 * lv("chill")
	if hero == "mage" and lv("explode") > 0: e.burn_time = maxf(float(e.get("burn_time", 0.0)), 1.8)
	if allow_combo_triggers and skills.has("magma_burst") and hero == "mage" and float(e.get("burn_time", 0.0)) > 0.0 and float(e.get("combo_cd", 0.0)) <= 0.0:
		e.combo_cd = 1.2
		_record_combo_trigger("magma_burst")
		fx.append({"type":"flash", "pos":e.pos, "radius":42.0, "life":0.24, "color":Color("ff8b43")})
		var chain_targets = enemies.filter(func(other): return other != e and other.hp > 0.0 and other.pos.distance_to(e.pos) < 52.0)
		chain_targets.sort_custom(func(a, b): return a.pos.distance_to(e.pos) < b.pos.distance_to(e.pos))
		for chain_index in mini(3, chain_targets.size()):
			var chain_target = chain_targets[chain_index]
			hit(chain_target, amount * 0.45 * pow(0.70, chain_index), "magma_burst_chain", anchor_bonus, false)
	if allow_combo_triggers and skills.has("electro_fire_net") and hero == "engineer" and source_id == "engineer_tesla" and float(e.get("burn_time", 0.0)) > 0.0 and float(e.get("electro_cd", 0.0)) <= 0.0:
		var arc_targets = enemies.filter(func(other): return other != e and other.hp > 0.0 and other.pos.distance_to(e.pos) < 92.0)
		arc_targets.sort_custom(func(a, b): return a.pos.distance_to(e.pos) < b.pos.distance_to(e.pos))
		var arc_origin: Vector2 = e.pos
		for jump_index in mini(3, arc_targets.size()):
			var arc_target = arc_targets[jump_index]
			fx.append({"type":"beam", "pos":arc_origin, "to":arc_target.pos, "width":4.0, "life":0.18})
			hit(arc_target, amount * 0.55 * pow(0.70, jump_index), "electro_fire_net_arc", anchor_bonus, false)
			arc_origin = arc_target.pos
		e.electro_cd = 3.5
		_record_combo_trigger("electro_fire_net")
	if hero == "lappland" and source_id == "lappland_blade" and not lappland_state.is_empty():
		# 猎印：浮游刃对猎印目标 +10%，此前这条规则没有消费者。
		if LapplandBlades.is_marked(lappland_state, str(int(e.get("uid", -1)))):
			amount *= 1.10
	if hero == "warden" and skills.has("evo_crush") and e.hp >= e.max_life * 0.95: amount *= 1.6
	if hero == "phase" and int(e.get("uid", -2)) == phase_mark_uid and phase_mark_timer > 0.0 and float(e.get("hunt_echo_cd", 0.0)) <= 0.0 and skills.has("dimension_hunt_rift_mark"):
		amount += bp("dimension_hunt") * 0.65
		e.hunt_echo_cd = 1.25
		fx.append({"type": "ring", "pos": e.pos, "radius": 24.0, "life": 0.16, "color": Color("f0d27a")})
	if flame_runner != null and not bool(e.get("seed", false)) and is_fire_source(source_id):
		flame_runner.ignite_at(Vector2(e.pos))
	if allow_combo_triggers and flame_branches != null and is_fire_source(source_id):
		flame_branches.on_fire_hit(e, source_id, amount)
	# 试炼临时强化「猎手刻印 / 猎迹直觉」：只对试炼首领加伤。
	if mode_id == "challenge" and not trial_state.is_empty() and bool(e.get("boss", false)):
		amount *= 1.0 + float(trial_buff_mods.get("boss_damage", 0.0))
	e.hp -= amount
	if mode_id == "challenge" and challenge_id == "flame_calamity" and bool(e.get("boss", false)) and flame_runner != null and flame_runner.boss_locked():
		# The Ember Heart cannot die while a seed still powers it.
		if e.hp < 1.0:
			e.hp = 1.0
	if e.get("boss", false) and e.hp <= 0.0:
		e.boss_warning = false
		e.boss_attack_spec = []
		if boss_kill_time < 0.0:
			boss_kill_time = time - boss_started_at if boss_started_at >= 0.0 else time
			var phase_key := str(int(e.get("boss_phase", 1)))
			boss_phase_times[phase_key] = float(boss_phase_times.get(phase_key, 0.0)) + maxf(0.0, time - float(e.get("boss_phase_started_at", time)))
	var actual_damage := minf(hp_before, maxf(amount, 0.0))
	_record_damage(source_id, actual_damage)
	if source_id.begins_with("relic_"): _record_relic_damage(source_id.trim_prefix("relic_"), actual_damage)
	_record_relic_bonus_damage(actual_damage, prism_crit_triggered, anchor_bonus or anchor_damage_active)
	if actual_damage > 0.5:
		# 死掉的敌人不再补命中火花，免得尸体上还闪一下。
		var gone := hp_before > 0.0 and float(e.get("hp", 0.0)) <= 0.0
		if crit_landed and not gone:
			vfx_impact("crit_hit", Vector2(e.pos), actual_damage * 1.4)
			fx.append({"type": "sparks", "pos": Vector2(e.pos), "radius": 30.0, "life": 0.18,
				"color": Color(1.0, 0.76, 0.36, 0.95), "angle": randf() * TAU})
		elif not gone:
			vfx_impact("hit_spark", Vector2(e.pos), actual_damage)
			fx.append({"type": "sparks", "pos": Vector2(e.pos), "radius": 18.0 + minf(actual_damage, 20.0) * 0.4,
				"life": 0.14, "color": Color(1.0, 0.87, 0.62, 0.85), "angle": randf() * TAU})
		if gone and not bool(e.get("boss", false)):
			vfx_play("death_poof", Vector2(e.pos), clampf(float(e.get("size", 10.0)) / 12.0, 0.7, 1.2), 1.6)
	if amount > 0.0 and randf() < 0.08: sfx("hit")
	return actual_damage

func _record_damage(source_id: String, amount: float) -> void:
	if amount <= 0.0:
		return
	run_damage_total += amount
	damage_by_source[source_id] = float(damage_by_source.get(source_id, 0.0)) + amount

func _record_relic_damage(relic_id: String, amount: float) -> void:
	if amount <= 0.0:
		return
	damage_by_relic[relic_id] = float(damage_by_relic.get(relic_id, 0.0)) + amount

func _record_relic_bonus_damage(actual_damage: float, prism_crit_triggered: bool, anchor_bonus: bool) -> void:
	var factors: Dictionary = {}
	if relics.has("pact") and not temp_hearts.is_empty():
		factors["pact"] = 1.25 if int(relic_upgrades.get("pact", 0)) > 0 else 1.20
	if relics.has("anchor") and anchor_damage_active:
		factors["anchor"] = 1.25 if int(relic_upgrades.get("anchor", 0)) > 0 else 1.20
	if relics.has("redgiant") and hp <= 2:
		factors["redgiant"] = 1.40 if int(relic_upgrades.get("redgiant", 0)) > 0 else 1.35
	var multiplier := 1.0
	var total_weight := 0.0
	for relic_id in factors:
		multiplier *= float(factors[relic_id])
		total_weight += float(factors[relic_id]) - 1.0
	if total_weight > 0.0:
		var combined_bonus := actual_damage * (1.0 - 1.0 / multiplier)
		for relic_id in factors:
			var weight := float(factors[relic_id]) - 1.0
			_record_relic_damage(str(relic_id), combined_bonus * weight / total_weight)
	if prism_crit_triggered:
		_record_relic_damage("prism", actual_damage * 0.5)

func _record_combo_trigger(combo_id: String) -> void:
	run_combo_triggers[combo_id] = int(run_combo_triggers.get(combo_id, 0)) + 1

func slow(e: Dictionary, strength: float, seconds: float, source_id: String) -> void:
	if hero == "warden":
		strength = minf(strength + 0.04 * lv("chill"), 0.75)
		seconds += minf(0.2 * lv("chill"), 2.0)
	run_control_attempts += 1
	if seconds <= 0.0 or strength <= 0.0: return
	if strength >= e.slow or e.slow_time <= 0:
		e.slow = strength
		e.slow_source = source_id
	e.slow_time = maxf(e.slow_time, seconds)
	run_control_effective += 1

func hurt_area(center: Vector2, radius: float, amount: float, slowing: float, push: float, source_id: String, anchor_bonus: bool = false, allow_combo_triggers: bool = true) -> void:
	var lens_factor := 1.0
	if relics.has("lens"): lens_factor = 1.15 if int(relic_upgrades.get("lens", 0)) == 0 else 1.20
	var base_radius := radius * (1.0 + 0.10 * mini(lv("area"), 5)) * (1.15 if temporary_area_bonus > 0.0 else 1.0)
	radius *= area()
	fx.append({"type": "ring", "pos": center, "radius": radius, "life": 0.18, "color": Color(CHAR_COLOR(), 0.3)})
	for e in enemies:
		var hit_node := false
		if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
			for node in _boss_weak_node_positions(e):
				if node.pos.distance_to(center) < radius + float(node.radius):
					hit_weak_node(e, int(node.index), amount, source_id, anchor_bonus)
					hit_node = true
		if not hit_node and e.pos.distance_to(center) < radius + e.size / 2:
			var dealt := hit(e, amount, source_id, anchor_bonus, allow_combo_triggers)
			if lens_factor > 1.0 and e.pos.distance_to(center) > base_radius + e.size / 2:
				_record_relic_damage("lens", dealt)
			if slowing > 0: slow(e, slowing, 1.5, source_id)
			if push > 0: e.pos += center.direction_to(e.pos) * push

func CHAR_COLOR() -> Color:
	return Color.WHITE if hero == "" else Color(Data.CHARACTERS[hero].color)

# 持续区域：每 0.4 秒结算一次
func add_zone(at: Vector2, radius: float, amount: float, life: float, slowing: float, pull: float, color: Color, source_id: String) -> void:
	if zones.size() < 80:
		zones.append({"pos": at, "radius": radius * area(), "amount": amount, "life": life, "tick": 0.0, "slow": slowing, "pull": pull, "color": color, "source_id": source_id})

func update_slash_trails(delta: float) -> void:
	for trail in slash_trails:
		trail.life -= delta
		if not trail.applied:
			trail.delay -= delta
			if trail.delay <= 0.0:
				for e in enemies:
					if e.hp <= 0.0: continue
					var node_hit := false
					if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
						for node in _boss_weak_node_positions(e):
							var node_closest = Geometry2D.get_closest_point_to_segment(node.pos, trail.from, trail.to)
							if node_closest.distance_to(node.pos) < float(trail.width) / 2.0 + float(node.radius):
								hit_weak_node(e, int(node.index), float(trail.amount), "rift_slash_afterimage", anchor_damage_active); node_hit = true
					if not node_hit:
						var closest = Geometry2D.get_closest_point_to_segment(e.pos, trail.from, trail.to)
						if closest.distance_to(e.pos) < float(trail.width) / 2.0 + e.size / 2.0:
							hit(e, float(trail.amount), "rift_slash_afterimage", anchor_damage_active, false)
				trail.applied = true
	slash_trails = slash_trails.filter(func(trail): return float(trail.life) > 0.0)

func update_zones(delta: float) -> void:
	for z in zones:
		z.life -= delta
		z.tick -= delta
		var strike = z.tick <= 0
		if strike:
			z.tick = 0.4
		for e in enemies:
			if e.pos.distance_to(z.pos) < z.radius + e.size / 2:
				var zone_source := str(z.get("source_id", "continuous_zone"))
				if z.pull > 0: e.pos = e.pos.move_toward(z.pos, z.pull * delta)
				if zone_source in ["mage_burn", "relic_comet"]: e.burn_time = maxf(float(e.get("burn_time", 0.0)), 0.8)
				if skills.has("stasis_singularity") and zone_source == "warden_well" and e.slow_time > 0.0 and float(e.get("stasis_cd", 0.0)) <= 0.0:
					e.pos = e.pos.move_toward(z.pos, 22.0); e.stasis_cd = 1.0; _record_combo_trigger("stasis_singularity")
				if strike:
					if z.amount > 0: hit(e, z.amount, str(z.get("source_id", "continuous_zone")))
					if z.slow > 0: slow(e, z.slow, 0.6, str(z.get("source_id", "continuous_zone")))
	zones = zones.filter(func(z): return z.life > 0)

# ================= 弹体 =================
func add_shot(from: Vector2, dir: Vector2, amount: float, extra: Dictionary, source_id: String) -> void:
	var s = {"pos": from, "vel": dir * 280.0, "life": 1.1, "amount": amount, "pierce": 1, "blast": 0.0,
		"slow": 0.0, "size": 5.0, "color": CHAR_COLOR(), "fire": false, "done": {}, "anchor_bonus": anchor_damage_active, "source_id": source_id, "attack_cycle_id": attack_cycle_id, "allow_combo_triggers": bool(extra.get("allow_combo_triggers", true))}
	s.merge(extra, true)
	shots.append(s)


func update_shots(delta: float) -> void:
	for s in shots.duplicate():
		var from: Vector2 = s.pos
		var to: Vector2 = s.pos + s.vel * delta
		s.life -= delta
		# 一帧走 5~14 px，比多数敌人的半径还大；只判终点会让火球"穿过"小目标，
		# 扇形两侧几发在对群时全部打空。按 4 px 子步推进，每步判一次。
		var steps := maxi(1, int(ceil(from.distance_to(to) / 4.0)))
		for step in range(steps):
			if s.life <= 0.0:
				break
			s.pos = from.lerp(to, float(step + 1) / float(steps))
			_shot_collide(s)
		if s.life > 0.0:
			s.pos = to
	shots = shots.filter(func(s): return s.life > 0.0)


## 单步命中判定。拆出来是为了让 update_shots 能在一帧内多次调用。
func _shot_collide(s: Dictionary) -> void:
	# 实心墙体挡子弹：否则带墙的地图会出现隔着房间对射。
	if not world_map.is_empty() and MapLayout.blocks_point(world_map, s.pos):
		s.life = 0.0
		return
	for e in enemies:
		if e.hp <= 0.0 or s.done.has(e.uid): continue
		var source_id := str(s.get("source_id", "projectile"))
		var anchor_bonus := bool(s.get("anchor_bonus", false))
		var allow_combo := bool(s.get("allow_combo_triggers", true))
		var weak_node_hit := false
		if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
			for node in _boss_weak_node_positions(e):
				if s.pos.distance_to(node.pos) < float(node.radius) + s.size / 2.0:
					s.done[e.uid] = true
					hit_weak_node(e, int(node.index), s.amount, source_id, anchor_bonus)
					if hero == "semmelweis" and bool(s.get("sem_bolt", false)):
						_sem_bolt_landed(e, s.amount)
					weak_node_hit = true
					break
		if weak_node_hit:
			if s.slow > 0.0: slow(e, s.slow, 1.2, source_id)
			s.pierce -= 1
			if s.pierce <= 0: s.life = 0.0; break
			continue
		if s.pos.distance_to(e.pos) < e.size / 2.0 + s.size / 2.0:
			s.done[e.uid] = true
			if s.fire:
				# 法师的火焰弹砸下去是一团爆燃，和普通命中的小火花分开；
				# 多发火球同帧命中是常态，所以节流压到 80ms。
				vfx_throttle("fireball_impact", s.pos, 0.08, 0.55, 1.7)
				explode(s.pos, source_id + "_blast")
			elif s.blast > 0.0:
				# 引力球是现场唯一会"落地炸开"的弹体，用等离子爆点区分它和
				# 普通命中的小火花；节流因为三连发可能同帧落在同一处。
				if source_id.begins_with("warden_orbital"):
					vfx_throttle("plasma_impact", s.pos, 0.12, clampf(s.blast * 2.0 / 88.0, 0.5, 1.3), 1.6)
				hurt_area(s.pos, s.blast, s.amount, s.slow, 0.0, source_id + "_blast", anchor_bonus, allow_combo)
			else:
				hit(e, s.amount, source_id, anchor_bonus, allow_combo)
				# 1.2 浮游刃：命中结算刃痕、猎印与月痕。
				if source_id == "lappland_blade" and not lappland_state.is_empty():
					var blade_hit := lappland_on_hit(int(s.get("blade_id", 0)), int(e.get("uid", -1)), bool(e.get("boss", false)))
					if bool(blade_hit.get("marked", false)) and not bool(e.get("boss", false)):
						slow(e, 0.05 if bool(e.get("elite", false)) else 0.10, 2.0, "lappland_mark")
					if bool(blade_hit.get("marked", false)):
						_lappland_mark_side_effects(e, true)
					if float(lappland_state.get("burst_time", 0.0)) > 0.0:
						lappland_state["burst_hits"] = int(lappland_state.get("burst_hits", 0)) + 1
					if float(e.get("hp", 0.0)) <= 0.0:
						var was_marked := LapplandBlades.is_marked(lappland_state, str(int(e.get("uid", -1))))
						lappland_on_kill(int(s.get("blade_id", 0)), was_marked, bool(e.get("elite", false)))
						_lappland_kill_side_effects(e, was_marked)
				if hero == "semmelweis" and bool(s.get("sem_bolt", false)):
					_sem_bolt_landed(e, s.amount)
				if hero == "phase" and skills.has("evo_voidpierce"):
					add_zone(s.pos, 22.0, bp("riftblade") * 0.18, 1.0, 0.0, 0.0, Color("55d9e8"), "phase_afterimage_zone")
				if s.slow > 0.0: slow(e, s.slow, 1.2, source_id)
			if skills.has("evo_freeze") and randf() < 0.12:
				e.stun = 1.0; e.stun_source = source_id + "_freeze"; run_control_attempts += 1; run_control_effective += 1
			s.pierce -= 1
			if s.pierce <= 0: s.life = 0.0; break

func _trigger_orbit_barrage(target: Dictionary, direction: Vector2, amount: float, anchor_bonus: bool, cycle: int) -> void:
	if not skills.has("orbit_barrage") or orbit_barrage_used_cycles.has(cycle): return
	var targets = enemies.filter(func(other): return other != target and other.hp > 0.0 and other.pos.distance_to(target.pos) < 210.0)
	targets.sort_custom(func(a, b): return a.pos.distance_to(target.pos) < b.pos.distance_to(target.pos))
	if targets.is_empty(): return
	orbit_barrage_used_cycles.append(cycle)
	for i in mini(3, targets.size()):
		var secondary_target = targets[i]
		add_shot(target.pos, target.pos.direction_to(secondary_target.pos), amount * 0.55, {"life":0.9, "size":5.0, "allow_combo_triggers":false, "anchor_bonus":anchor_bonus}, "orbit_barrage_secondary")
	_record_combo_trigger("orbit_barrage")
	fx.append({"type":"ring", "pos":target.pos, "radius":26.0, "life":0.18, "color":Color("e9c66b")})
	if orbit_barrage_used_cycles.size() > 128: orbit_barrage_used_cycles.pop_front()

func _trigger_prism_pierce(target: Dictionary, direction: Vector2, amount: float, anchor_bonus: bool, cycle: int) -> void:
	if not skills.has("prism_pierce") or prism_pierce_used_cycles.has(cycle): return
	prism_pierce_used_cycles.append(cycle)
	beam(target.pos, direction.rotated(0.25), 6.0, amount * 0.55, "prism_pierce_secondary", anchor_bonus, 3, 0.65, false)
	beam(target.pos, direction.rotated(-0.25), 6.0, amount * 0.55, "prism_pierce_secondary", anchor_bonus, 3, 0.65, false)
	_record_combo_trigger("prism_pierce")
	if prism_pierce_used_cycles.size() > 128: prism_pierce_used_cycles.pop_front()

func explode(center: Vector2, source_id: String) -> void:
	var amount = bp("explode") * (1.6 if skills.has("evo_inferno") else 1.0)
	var n = float(lv("explode"))
	var radius = 22.0 + 55.0 * n / (n + 5.0)
	# 火焰弹命中点已经调过一次，这里覆盖连锁爆炸和其它走 explode() 的来源；
	# 80 ms 节流让同帧的两条路径只放一张图，不会叠成一片橘色。
	vfx_throttle("fireball_impact", center, 0.08, clampf(radius * 2.0 / 96.0, 0.55, 1.5), 1.7)
	hurt_area(center, radius, amount, 0.0, 0.0, source_id)
	if skills.has("evo_cluster"):
		for i in 4:
			hurt_area(center + Vector2.from_angle(TAU * i / 4) * radius, radius * 0.6, amount * 0.4, 0.0, 0.0, "mage_cluster")

# 直线贯穿光束
func beam(from: Vector2, dir: Vector2, width: float, amount: float, source_id: String, anchor_bonus: bool = false, max_targets: int = 999, decay: float = 1.0, allow_combo_triggers: bool = true) -> void:
	var to = from + dir.normalized() * 2000.0
	fx.append({"type": "beam", "pos": from, "to": to, "width": width, "life": 0.18})
	var intersections: Array = []
	for e in enemies:
		if e.hp <= 0.0: continue
		var target_record := {"enemy":e, "distance":INF, "node_index":-1}
		if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
			for node in _boss_weak_node_positions(e):
				var node_closest = Geometry2D.get_closest_point_to_segment(node.pos, from, to)
				var node_distance := node_closest.distance_to(node.pos)
				if node_distance < width / 2.0 + float(node.radius) and from.distance_to(node_closest) < float(target_record.distance):
					target_record.distance = from.distance_to(node_closest); target_record.node_index = int(node.index)
		if int(target_record.node_index) < 0:
			var closest = Geometry2D.get_closest_point_to_segment(e.pos, from, to)
			if closest.distance_to(e.pos) < width / 2.0 + e.size / 2.0:
				target_record.distance = from.distance_to(closest)
		if float(target_record.distance) < INF: intersections.append(target_record)
	intersections.sort_custom(func(a, b): return float(a.distance) < float(b.distance))
	var hit_count := 0
	for target_record in intersections:
		if hit_count >= max_targets: break
		var e: Dictionary = target_record.enemy
		var final_amount := amount * pow(decay, hit_count)
		if int(target_record.node_index) >= 0:
			hit_weak_node(e, int(target_record.node_index), final_amount, source_id, anchor_bonus or anchor_damage_active)
			if source_id == "sniper_main":
				_trigger_orbit_barrage(e, dir, amount, anchor_bonus or anchor_damage_active, attack_cycle_id)
				_trigger_prism_pierce(e, dir, amount, anchor_bonus or anchor_damage_active, attack_cycle_id)
		else:
			if skills.has("evo_execute") and (e.elite or e.hp < e.max_life * 0.5): final_amount *= 1.8
			hit(e, final_amount, source_id, anchor_bonus or anchor_damage_active, allow_combo_triggers)
			if skills.has("evo_knock"): e.pos += dir.normalized() * 18.0
			if source_id == "sniper_main":
				_trigger_orbit_barrage(e, dir, amount, anchor_bonus or anchor_damage_active, attack_cycle_id)
				_trigger_prism_pierce(e, dir, amount, anchor_bonus or anchor_damage_active, attack_cycle_id)
		hit_count += 1

# ================= 角色攻击 =================
func nearest(from: Vector2, reach: float):
	var best = null
	var best_d = reach
	for e in enemies:
		var d = from.distance_to(e.pos)
		if d < best_d and e.hp > 0:
			best = e
			best_d = d
	return best

func in_range(reach: float) -> Array:
	return enemies.filter(func(e): return pos.distance_to(e.pos) < reach and e.hp > 0)

# 摇杆优先；没推摇杆时自动瞄准。返回零向量表示不开火
func aim_dir(reach: float) -> Vector2:
	if aim_stick.length() > 0.25:
		return aim_stick.normalized()
	var target = nearest(pos, reach)
	if target == null:
		return Vector2.ZERO
	return pos.direction_to(target.pos)

func attack(delta: float) -> void:
	hero_cast_time = maxf(0.0, hero_cast_time - delta)
	hero_hit_time = maxf(0.0, hero_hit_time - delta)
	if victory_time > 0.0:
		victory_time = maxf(0.0, victory_time - delta)
	hero_skill_time = maxf(0.0, hero_skill_time - delta)
	var intervals = {"mage": 0.65, "sniper": 1.5, "engineer": 0.28, "warden": 0.9, "knight": 0.82, "phase": 0.85, "semmelweis": 0.9}
	# R8：两名 1.2 角色的节奏统一读 HeroSpec，避免 main 与规格两份副本。
	intervals["peschta"] = float(HeroSpec.BALANCE["peschta"]["attack_interval"])
	intervals["lappland"] = float(HeroSpec.BALANCE["lappland"]["attack_interval"])
	var overclock_factor = 0.9 if int(relic_upgrades.get("overclock",0)) == 0 else 0.85
	# 1.2 超频芯片：击败精英/Boss 后短暂攻速提升。
	var overclock_chip_factor := 1.0
	if _relic_1_2_held("overclock_chip"):
		var oc_state: Dictionary = relic_1_2_state.get("overclock_chip", {})
		if float(oc_state.get("active", 0.0)) > 0.0:
			overclock_chip_factor = 1.0 - float(Relics1_2.DEFINITIONS["overclock_chip"].get("on_elite_kill_speed_amount", 0.12))
	var interval = intervals[hero] * (1.0 - 0.06 * mini(lv("rate"),5)) * (overclock_factor if relics.has("overclock") else 1.0) * overclock_chip_factor
	if skills.has("evo_zeal") and hp >= max_hp * 0.8: interval *= 0.8
	interval = maxf(0.18,interval)
	timers["main"] = timers.get("main", 0.0) - delta
	var dir = aim_dir(Data.CHARACTERS[hero].range)
	var main_attack_allowed := not (mode_id == "challenge" and challenge_id == "machine" and hero == "engineer")
	if timers.main <= 0 and dir != Vector2.ZERO and main_attack_allowed:
		timers["main"] = interval
		shot_count += 1
		vfx_cast(hero, dir)
		main_attack(dir)
		# 工程师满攻速时 0.18 秒一发，动作时长必须低于间隔的一半，
		# 否则手臂会一直停在"攻击帧"上，反倒看不出他在开火。
		hero_cast_time = clampf(interval * 0.45, 0.08, 0.22)
		sfx(str(HERO_SHOT_SFX.get(hero, "shot_mage")))
	match hero:
		"mage": mage_skills(delta)
		"sniper": sniper_skills(delta)
		"engineer": engineer_skills(delta)
		"warden": warden_skills(delta)
		"knight": knight_skills(delta)
		"phase": phase_skills(delta)
		"semmelweis": semmelweis_skills(delta)
		"peschta": peschta_skills(delta)
		"lappland": lappland_skills(delta)
	for a in phase_afterimages:
		a.wait -= delta
		if a.wait <= 0:
			# 残影数量在 Lv2 封顶，因此高等级改为提升每一道残影飞刃的伤害，
			# 避免出现"升到 8 级但残影和 3 级一模一样"的空级。
			for d in spread(a.dir, 1 + mini(lv("afterimage"), 2), 0.28):
				add_shot(a.pos, d, bp("riftblade") * 0.65 * (1.0 + 0.08 * float(lv("afterimage"))), {"pierce": 2, "color": Color("8befff")}, "phase_afterimage")
	phase_afterimages = phase_afterimages.filter(func(a): return a.wait > 0)
	for t in trails:
		t.wait -= delta
		if t.wait <= 0:
			beam(t.from, t.dir, t.width, t.amount, "sniper_trail", bool(t.get("anchor_bonus", false)))
	trails = trails.filter(func(t): return t.wait > 0)

func spread(dir: Vector2, count: int, gap: float) -> Array:
	var result = []
	for i in count:
		result.append(dir.rotated((i - (count - 1) / 2.0) * gap))
	return result

# ================= 1.2 佩施塔与拉普兰德 =================
## 分支等级集中在这里读取：战斗逻辑只接收数值，便于系统层保持纯数据。
func peschta_levels() -> Dictionary:
	return {
		"vow_guard": lv("vow_guard"),
		"lure_path": lv("lure_path"),
		"thorn_hunt": lv("thorn_hunt"),
		"blood_echo": lv("blood_echo"),
		"nameless_vessel": lv("nameless_vessel"),
		"winter_finale": lv("winter_finale"),
	}

func peschta_evolutions() -> Dictionary:
	return {
		"unbroken_vow": skills.has("unbroken_vow"),
		"last_companion": skills.has("last_companion"),
		"red_fruit_lure": skills.has("red_fruit_lure"),
		"mistwood": skills.has("mistwood"),
		"splintering_bough": skills.has("splintering_bough"),
		"pack_hunt": skills.has("pack_hunt"),
		"resentment_blade": skills.has("resentment_blade"),
		"hundred_grudges": skills.has("hundred_grudges"),
		"enduring_shadow": skills.has("enduring_shadow"),
		"suffer_for_me": skills.has("suffer_for_me"),
		"threefold_rotation": skills.has("threefold_rotation"),
		"winter_hunt": skills.has("winter_hunt"),
	}

## 佩施塔 18 个普通节点：以 skills 里的节点 ID 作为本局持有标记。
func peschta_nodes() -> Dictionary:
	var out := {}
	for node_id in HeroSpec.PESCHTA_NODE_TABLE.keys():
		out[str(node_id)] = skills.has(str(node_id))
	return out


## 伙伴击杀后的节点/进化结算：群猎本能、红果诱引、红果诱饵。
func _peschta_on_companion_kill(target: Dictionary) -> void:
	var at := Vector2(target.pos)
	if PeschtaCompanion.has_node(peschta_companion, "thorn_hunt_03"):
		# 群猎本能：击杀后 0.25 秒内就能重新出手，不等完整攻击周期。
		peschta_companion["attack_timer"] = minf(float(peschta_companion.get("attack_timer", 0.0)), 0.25)
	if PeschtaCompanion.has_node(peschta_companion, "lure_path_03"):
		# 红果诱引：同一次死亡只把猎印转给最近一名敌人（排除死者本身）。
		var next := {}
		var best_distance := 160.0
		for e in enemies:
			if float(e.get("hp", 0.0)) <= 0.0 or int(e.get("uid", -1)) == int(target.get("uid", -1)):
				continue
			var distance := (e.pos as Vector2).distance_to(at)
			if distance < best_distance:
				best_distance = distance
				next = e
		if not next.is_empty():
			peschta_marked[int(next.get("uid", -1))] = PeschtaCompanion.mark_seconds(peschta_companion)
			next["mark_fx_time"] = 0.4
	if skills.has("red_fruit_lure"):
		# 红果诱饵（伤害版）：猎印目标死亡时 0.80×BP 小范围伤害，不触发自身连锁。
		hurt_area(at, 80.0, power() * 0.80, 0.0, 0.0, "peschta_red_fruit_burst")
		fx.append({"type": "ring", "pos": at, "radius": 80.0, "life": 0.28, "color": Color("e0503c", 0.6)})


func lappland_levels() -> Dictionary:
	return {
		"blades": lv("blades"),
		"fracture": lv("fracture"),
		"hunt_mark": lv("hunt_mark"),
		"dispersion": lv("dispersion"),
		"moon_trace": lv("moon_trace"),
		"night_judgment": lv("night_judgment"),
	}

func lappland_evolutions() -> Dictionary:
	return {
		"moonlit_combo": skills.has("moonlit_combo"),
		"star_chase": skills.has("star_chase"),
		"deep_fracture": skills.has("deep_fracture"),
		"breaking_point": skills.has("breaking_point"),
		"blood_echo_field": skills.has("blood_echo_field"),
		"silent_domain": skills.has("silent_domain"),
		"star_swarm": skills.has("star_swarm"),
		"endless_chase": skills.has("endless_chase"),
		"eclipse_backlash": skills.has("eclipse_backlash"),
		"lingering_moon": skills.has("lingering_moon"),
		"blade_finale": skills.has("blade_finale"),
		"eternal_hunt": skills.has("eternal_hunt"),
	}

## 开局时建立两名新角色的局内状态。
func _init_hero_1_2_state() -> void:
	peschta_companion = PeschtaCompanion.create(float(max_hp), peschta_levels(), peschta_evolutions())
	peschta_lure_time = 0.0
	peschta_red_fruit_time = 0.0
	peschta_marked = {}
	peschta_form_timer = 0.0
	lappland_state = LapplandBlades.create(lappland_levels(), lappland_evolutions())
	lappland_focus_id = ""

## 1.2 专属试炼初始化：放置节点并准备首领参数。
func _init_trial_run() -> void:
	trial_state = {}
	nearby_trial_node = -1
	nearby_trial_repair = -1
	trial_buff_mods = {}
	trial_stage_seen = 0
	if mode_id != "challenge":
		return
	var params: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {}).get("trial", {})
	if params.is_empty():
		return
	# 兜底时间以挑战注册表为准：月下狩场 3:00 催首领，冬林归途 3:30。
	if not params.has("boss_at"):
		params = params.duplicate(true)
		params["boss_at"] = float(ModeRegistry.CHALLENGES.get(challenge_id, {}).get("boss_at", 210.0))
	trial_state = TrialRunner.create(challenge_id, hero, params)
	TrialRunner.place_nodes(trial_state, pos)
	TrialRunner.place_corruption(trial_state, pos)

## 试炼节点交互：靠近后按交互键点亮；已亮但失稳的节点先修复。
func _trial_interact() -> void:
	if trial_state.is_empty():
		return
	var nodes: Array = trial_state.get("nodes", [])
	if nearby_trial_repair >= 0 and nearby_trial_repair < nodes.size():
		var repaired := TrialRunner.repair_node(trial_state, str(nodes[nearby_trial_repair].get("id", "")))
		if bool(repaired.get("repaired", false)):
			say("%s 稳定度修复至 %d%%。" % [str(nodes[nearby_trial_repair].get("label", "节点")), int(round(float(repaired.get("stability", 0.0)) * 100.0))])
			if bool(repaired.get("reactivated", false)):
				say("失守的节点重新亮起。")
			sfx("extraction_signal_ready")
		nearby_trial_repair = -1
		return
	if nearby_trial_node < 0 or nearby_trial_node >= nodes.size():
		return
	var node: Dictionary = nodes[nearby_trial_node]
	var result := TrialRunner.activate_node(trial_state, str(node.get("id", "")))
	if bool(result.get("guard", false)):
		# 守卫精英登场：先杀它，节点才真正计入通关条件。
		var guard_at: Vector2 = Vector2(node.get("pos", pos))
		var before := enemies.size()
		spawn_enemy("tank", guard_at, true, "guard")
		if enemies.size() > before:
			enemies[-1].speed *= 0.86
			TrialRunner.assign_guard(trial_state, str(node.get("id", "")), int(enemies[-1].uid))
			say("%s 在你靠近时现身，先击破它。" % str(result.get("guard_kind", "守卫")))
			sfx("boss")
	elif bool(result.get("activated", false)):
		say("%s 已点亮（%d / %d）。" % [str(node.get("label", "节点")), int(result["count"]), nodes.size()])
		sfx("extraction_signal_ready")
	elif bool(result.get("all_active", false)):
		say("全部节点已亮，首领即将现身。")
	nearby_trial_node = -1

## 试炼推进：节点点亮/兜底时间召唤首领；节点失稳、守卫清除、阶段临时强化都在这里结算。
func _update_trial(delta: float) -> void:
	if trial_state.is_empty():
		return
	var in_corruption := TrialRunner.in_corruption(trial_state, pos)
	for event in TrialRunner.tick(trial_state, delta, time):
		if event == "boss_ready":
			spawn_boss(); boss_spawned = true
			say("%s 现身！" % str((trial_state.get("config", {}) as Dictionary).get("boss_name", "首领")))
			sfx("boss")
		elif event == "boss_phase":
			var phase := int(trial_state.get("boss_phase", 1))
			if phase >= 2:
				say("首领进入阶段 %d —— %s" % [phase, TrialRunner.boss_phase_text(challenge_id, phase)])
				sfx("boss")
	for event in TrialRunner.stability_tick(trial_state, delta, pos, in_corruption):
		if event == "node_unstable":
			say("有节点开始失稳，靠近看护或交互修复。")
		elif event == "node_lost":
			say("一处节点失守，必须重新修复才能召唤首领。")
			sfx("hurt")
	# 守卫精英倒下 → 节点正式点亮。
	for node in trial_state.get("nodes", []):
		if not bool(node.get("guard_alive", false)):
			continue
		var uid := int(node.get("guard_uid", -1))
		var alive := false
		for e in enemies:
			if int(e.get("uid", -2)) == uid and float(e.get("hp", 0.0)) > 0.0:
				alive = true
				break
		if not alive:
			var resolved := TrialRunner.resolve_guard_defeated(trial_state, str(node.get("id", "")))
			if bool(resolved.get("activated", false)):
				say("守卫倒下，%s 正式点亮（%d / %d）。" % [str(node.get("label", "节点")), int(resolved["count"]), (trial_state.get("nodes", []) as Array).size()])
			if bool(resolved.get("all_active", false)):
				say("全部节点已亮，首领即将现身。")
	# 阶段推进：按各自时间轴发一条临时强化。
	var stage := ChallengeFramework.stage_at(time, TrialRunner.timeline_id(challenge_id))
	if stage > trial_stage_seen:
		trial_stage_seen = stage
		var buff := TrialRunner.grant_buff(trial_state, stage)
		if not buff.is_empty():
			say("临时强化 · %s：%s" % [str(buff.get("name", "")), str(buff.get("desc", ""))])
			sfx("upgrade")
			trial_buff_mods = TrialRunner.buff_modifiers(trial_state)
	if bool(boss_defeated) and not bool(trial_state.get("resolved", false)):
		TrialRunner.resolve_boss_defeated(trial_state, time)
		finish_run(true, "试炼通关")

## 佩施塔：伙伴跟随、出手、引猎诱饵与猎印、形态循环与召回。
func peschta_skills(delta: float) -> void:
	peschta_form_cooldown = maxf(0.0, peschta_form_cooldown - delta)
	if peschta_companion.is_empty(): return
	var companion := peschta_companion
	# 18 节点 / 12 进化都是本局可变的：每帧同步，升级立即生效。
	PeschtaCompanion.sync(companion, peschta_levels(), peschta_evolutions(), peschta_nodes())
	if bool(companion.get("dormant", false)):
		PeschtaCompanion.dormant_regen(companion, delta)
		# 休眠只提供长时间兜底召回；主路径是玩家点「召回」。兜底前给出明确倒计时提示。
		peschta_dormant_time += delta
		if peschta_dormant_time >= 15.0 and PeschtaCompanion.recall(companion):
			say("旅伴自行回应呼唤，重新加入战斗。")
			sfx("companion_recalled")
			peschta_dormant_time = 0.0
		return
	peschta_dormant_time = 0.0
	PeschtaCompanion.tick_boosts(companion, delta)
	companion["pack_pending_time"] = maxf(0.0, float(companion.get("pack_pending_time", 0.0)) - delta)
	# 跟随：守誓与引猎保持距离，猎杀略微前压。
	companion["follow_angle"] = float(companion.get("follow_angle", 0.0)) + delta * 0.7
	var reach := 70.0 if str(companion.get("form", "")) != PeschtaCompanion.FORM_HUNT else 105.0
	companion["pos"] = (pos + Vector2.from_angle(float(companion["follow_angle"])) * reach).clamp(Vector2(16, 16), MAP.size - Vector2(16, 16))
	# 伙伴出手。
	companion["attack_timer"] = float(companion.get("attack_timer", 0.0)) - delta
	if float(companion["attack_timer"]) <= 0.0:
		companion["attack_timer"] = PeschtaCompanion.attack_interval(companion)
		var companion_pos: Vector2 = companion["pos"]
		var target := _peschta_companion_target(companion_pos)
		if not target.is_empty():
			var target_uid := int(target.get("uid", -1))
			var marked_target := peschta_marked.has(target_uid)
			var companion_damage := PeschtaCompanion.attack_damage(companion, power())
			# 引路追击：伙伴打猎印目标 +10%。
			if marked_target and PeschtaCompanion.has_node(companion, "lure_path_02"):
				companion_damage *= 1.10
			# 终曲猎杀：共鸣后伙伴下一击 +25%，只吃一次。
			if PeschtaCompanion.consume_finale_hunt(companion):
				companion_damage *= 1.25
			hit(target, companion_damage, "peschta_companion", false, false)
			PeschtaCompanion.register_hunt_hit(companion)
			# 雪恨来源：伙伴每 100 点有效伤害 +2（血色积怨再 +1）。
			PeschtaCompanion.add_resource(companion, PeschtaCompanion.resource_from_companion_damage(companion_damage, companion))

			if float(target.get("hp", 0.0)) <= 0.0:
				# 雪恨：伙伴击杀 +2，击杀猎印目标再 +3。
				PeschtaCompanion.on_kill(companion)
				var kill_gain := 2.0
				if marked_target:
					kill_gain += 3.0
				PeschtaCompanion.add_resource(companion, kill_gain)
				_peschta_on_companion_kill(target)
			# 群狼围猎：伙伴命中猎印目标后，本体下一击追加 0.50×BP（2 秒窗口）。
			if marked_target and skills.has("pack_hunt"):
				companion["pack_pending_uid"] = target_uid
				companion["pack_pending_time"] = 2.0
			# 碎枝飞散：1 秒冷却的 35% 溅射，不产资源、不触发击杀连锁。
			if PeschtaCompanion.splinter_ready(companion):
				PeschtaCompanion.mark_splinter(companion)
				hurt_area(Vector2(target.pos), 60.0, companion_damage * 0.35, 0.12, 0.0, "peschta_splinter")
			# 冬林猎杀：4 秒内依次追击额外的合法目标（55% 伤害，不产资源）。
			if PeschtaCompanion.winter_hunt_active(companion):
				var chained := 0
				for e in enemies:
					if chained >= 2:
						break
					if int(e.get("uid", -1)) == target_uid or float(e.get("hp", 0.0)) <= 0.0:
						continue
					if (e.pos as Vector2).distance_to(target.pos) > 140.0:
						continue
					hit(e, companion_damage * 0.55, "peschta_winter_hunt", false, false)
					chained += 1
	# 守誓：守护冲击，3.5 秒一次，命中者挂「守誓仇敌」标记。
	var guard_shock_ready := str(companion.get("form", "")) == PeschtaCompanion.FORM_GUARD and ready_timer("peschta_guard_shock", PeschtaCompanion.GUARD_SHOCK_COOLDOWN, delta)
	if guard_shock_ready:
		_peschta_guard_shock()
	# 引猎形态：释放诱饵并给普通敌人挂猎印。
	if str(companion.get("form", "")) == PeschtaCompanion.FORM_LURE and ready_timer("peschta_lure", 6.0, delta):
		_peschta_apply_lure()
	# R2：形态轮转。玩家手动切换优先；连续 6 秒没有指令时按 守誓→引猎→猎杀
	# 自动推进，完整一圈触发「七友人共鸣」。手动操作会把计时归零。
	peschta_form_timer += delta
	if peschta_form_timer >= PeschtaCompanion.cycle_seconds(companion):
		peschta_form_timer = 0.0
		var cycles_before := int(companion.get("completed_cycles", 0))
		PeschtaCompanion.auto_cycle(companion)
		if int(companion.get("completed_cycles", 0)) > cycles_before:
			_peschta_resonance()
	# 冬日狩猎：雪恨足够时由「终曲」按钮主动释放，不再自动触发。
	peschta_lure_time = maxf(0.0, peschta_lure_time - delta)
	if peschta_lure_time <= 0.0:
		peschta_marked = {}
	_peschta_update_red_fruit(delta)
	# 百怨归林：雪恨到 100 点自动消耗 30 点爆发一次（规格文案即「自动」）。
	if int(companion.get("entity_count", 0)) == 1 and PeschtaCompanion.grudge_ready(companion):
		peschta_release_grudge()

## 佩施塔：玩家点形态按钮。休眠/同形态/过快连点都会被明确拒绝，不静默吞输入。
func peschta_set_form(form: String) -> void:
	if peschta_companion.is_empty():
		return
	if bool(peschta_companion.get("dormant", false)):
		say("旅伴正在休眠，先召回再切换形态。")
		return
	if str(peschta_companion.get("form", "")) == form:
		return
	if peschta_form_cooldown > 0.0:
		return
	if PeschtaCompanion.set_form(peschta_companion, form):
		peschta_form_cooldown = 0.35
		peschta_form_timer = 0.0
		skill_fx("thorn", Vector2(peschta_companion.get("pos", pos)), 50.0, 0.30)
		say("旅伴切换形态：" + _peschta_form_label(form))
		sfx("form_changed")
		# 冬林归途的「猎手刻印」不是纯数值：切形态时旧形态的余势真的会横扫一圈。
		if float(trial_buff_mods.get("form_echo", 0.0)) > 0.0:
			_trial_form_echo()


## 守誓回响：以伙伴为圆心的一次性冲击。只在持有猎手刻印时触发，不改切形态的冷却。
func _trial_form_echo() -> void:
	var at: Vector2 = pos
	if not peschta_companion.is_empty():
		at = Vector2(peschta_companion.get("pos", pos))
	var radius := 130.0
	hurt_area(at, radius, power() * 0.9, 0.15, 0.0, "trial_form_echo")
	# 伤害由 hurt_area 结算，这里只补一圈会淡出的视觉环（amount 为 0，不二次结算）。
	add_zone(at, radius, 0.0, 0.6, 0.0, 0.0, Color("bfe4ff"), "trial_form_echo")
	say("守誓回响：旧形态的余势横扫一圈。")

## 伙伴索敌：引猎/猎杀优先猎印与精英/首领，其余按距离。
func _peschta_companion_target(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1.0e9
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		var distance := (e.pos as Vector2).distance_to(at)
		if distance > 260.0:
			continue
		var score := -distance
		if bool(e.get("boss", false)):
			score += 260.0
		elif bool(e.get("elite", false)):
			score += 160.0
		if peschta_marked.has(int(e.get("uid", -1))):
			score += 120.0
		if float(e.get("mist_time", 0.0)) > 0.0:
			# 迷雾林：被迷雾笼罩的敌人是伙伴的优先索敌对象。
			score += 60.0
		if score > best_score:
			best_score = score
			best = e
	return best


## 伙伴倒下：无名替身给护盾；最后的伙伴每 Run 一次守护爆发（减伤 + 击退普通敌人）。
func _peschta_on_companion_dormant() -> void:
	if PeschtaCompanion.has_node(peschta_companion, "nameless_vessel_03") and not bool(peschta_companion.get("dormant_shield_used", false)):
		peschta_companion["dormant_shield_used"] = true
		chest_shields.append(3.0)
		say("无名替身挡下一击。")
	if skills.has("last_companion") and not bool(peschta_companion.get("last_companion_used", false)):
		peschta_companion["last_companion_used"] = true
		invincible = maxf(invincible, 1.6)
		chest_shields.append(4.0)
		for e in enemies:
			if bool(e.get("boss", false)):
				continue
			if (e.pos as Vector2).distance_to(pos) <= 160.0:
				e.pos += pos.direction_to(e.pos) * 70.0
				if not bool(e.get("elite", false)):
					e["stun_time"] = maxf(float(e.get("stun_time", 0.0)), 0.8)
		skill_fx("thorn", pos, 160.0, 0.45)
		say("最后的伙伴：守护爆发！")
		sfx("companion_recalled")


## 七友人共鸣：完整一圈后回血 8% 并打出一次范围伤害。
func _peschta_resonance() -> void:
	if peschta_companion.is_empty() or bool(peschta_companion.get("dormant", false)):
		return
	var at := Vector2(peschta_companion.get("pos", pos))
	var heal_ratio := 0.08
	if PeschtaCompanion.has_node(peschta_companion, "winter_finale_02"):
		heal_ratio += 0.05
	PeschtaCompanion.heal_companion(peschta_companion, float(peschta_companion["max_hp"]) * heal_ratio)
	if PeschtaCompanion.has_node(peschta_companion, "winter_finale_03"):
		peschta_companion["finale_hunt_pending"] = true
	hurt_area(at, 110.0, power() * 0.60, 0.0, 0.0, "peschta_resonance")
	add_zone(at, 110.0, 0.0, 0.5, 0.0, 0.0, Color("bfe4ff"), "peschta_resonance")
	say("七友人共鸣！")
	sfx("companion_recalled")


func _peschta_form_label(form: String) -> String:
	match form:
		PeschtaCompanion.FORM_GUARD:
			return "守誓"
		PeschtaCompanion.FORM_LURE:
			return "引猎"
		_:
			return "猎杀"

## 佩施塔：手动召回。雪恨不足时给出还差多少，而不是按钮无反应。
func peschta_recall_now() -> void:
	if peschta_companion.is_empty():
		return
	var companion := peschta_companion
	if not bool(companion.get("dormant", false)):
		return
	if PeschtaCompanion.recall(companion):
		peschta_dormant_time = 0.0
		say("旅伴回应呼唤，重新加入战斗。")
		sfx("companion_recalled")
	else:
		var need := PeschtaCompanion.recall_cost(companion)
		say("雪恨不足：召回需要 %d，当前 %d。" % [need, int(float(companion.get("resource", 0.0)))])

## 佩施塔：终曲主动释放（雪恨 ≥ 60，冬日狩猎进化）。
func peschta_release_finale() -> void:
	if peschta_companion.is_empty():
		return
	var companion := peschta_companion
	if not PeschtaCompanion.try_finale(companion):
		return
	match str(companion.get("form", "")):
		PeschtaCompanion.FORM_GUARD:
			invincible = maxf(invincible, 1.0)
			chest_shields.append(10.0)
			say("终曲 · 守誓：强化承伤窗口。")
		PeschtaCompanion.FORM_LURE:
			_peschta_apply_lure()
			say("终曲 · 引猎：范围诱饵。")
		_:
			hurt_area(pos, 120.0, power() * 2.5, 0.0, 0.0, "peschta_finale")
			say("终曲 · 猎杀：范围荆棘。")

## 佩施塔：百怨归林主动释放（雪恨 ≥ 100，百怨归林进化）。
func peschta_release_grudge() -> void:
	if peschta_companion.is_empty():
		return
	if PeschtaCompanion.try_grudge_burst(peschta_companion):
		# 百重怨恨：250% 总额拆成三段环形，共享同一事件，不重复发资源。
		for segment in 3:
			var radius := 90.0 + 20.0 * float(segment)
			hurt_area(pos, radius, power() * 2.5 / 3.0, 0.0, 0.0, "peschta_grudge_burst")
			fx.append({"type": "ring", "pos": pos, "radius": radius, "life": 0.30 + 0.06 * float(segment), "color": Color("d24a5a", 0.5)})
		say("百怨归林！")

## 佩施塔：血色反击（雪恨 ≥ 30，消耗 30，2.0×BP 范围）。
func peschta_release_counter() -> void:
	if peschta_companion.is_empty():
		return
	if PeschtaCompanion.try_blood_counter(peschta_companion):
		var coefficient := PeschtaCompanion.COUNTER_COEFFICIENT * PeschtaCompanion.counter_damage_multiplier(peschta_companion)
		if skills.has("resentment_blade"):
			# 怨念之刃：改为对集火目标的 3.0×BP 单体强击，目标无效时回退最近敌人。
			var victim: Dictionary = {}
			if lappland_focus_id != "":
				for e in enemies:
					if str(int(e.get("uid", -1))) == lappland_focus_id and float(e.get("hp", 0.0)) > 0.0:
						victim = e
						break
			if victim.is_empty():
				var fallback = nearest(pos, 320.0)
				if fallback != null:
					victim = fallback
			if not victim.is_empty():
				hit(victim, power() * PeschtaCompanion.RESENTMENT_COEFFICIENT * PeschtaCompanion.counter_damage_multiplier(peschta_companion), "peschta_resentment_blade")
				fx.append({"type": "beam", "pos": pos, "to": Vector2(victim.pos), "width": 3.0, "life": 0.16, "total": 0.16})
			say("怨念之刃！")
		else:
			hurt_area(pos, 130.0, power() * coefficient, 0.0, 0.0, "peschta_blood_counter")
			fx.append({"type": "ring", "pos": pos, "radius": 130.0, "life": 0.28, "color": Color("d24a5a", 0.6)})
			say("血色反击！")


## 佩施塔：猎杀强化（雪恨 ≥ 25，消耗 25，伙伴 4 秒 +35% 攻速 / +20% 伤害）。
func peschta_release_hunt_boost() -> void:
	if peschta_companion.is_empty():
		return
	if PeschtaCompanion.try_hunt_boost(peschta_companion):
		sfx("form_changed")
		say("猎杀强化：伙伴 4 秒内加速增伤。")
		fx.append({"type": "ring", "pos": Vector2(peschta_companion.get("pos", pos)), "radius": 44.0, "life": 0.3, "color": Color("e88a3c", 0.55)})


## 守誓守护冲击：3.5 秒一次的小范围冲击，命中者获得守誓仇敌标记。
func _peschta_guard_shock() -> void:
	var at := Vector2(peschta_companion.get("pos", pos))
	var radius := PeschtaCompanion.GUARD_SHOCK_RADIUS
	hurt_area(at, radius, power() * PeschtaCompanion.GUARD_SHOCK_COEFFICIENT, 0.0, 0.0, "peschta_guard_shock")
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if (e.pos as Vector2).distance_to(at) > radius:
			continue
		e["vow_enemy_time"] = PeschtaCompanion.VOW_ENEMY_SECONDS
	fx.append({"type": "ring", "pos": at, "radius": radius, "life": 0.3, "color": Color("8fd8c8", 0.5)})


## 伙伴上下文按钮：召回 > 终曲 > 血色反击 > 猎杀强化，按可用性只显示最该按的那个。
func companion_action_kind() -> String:
	if peschta_companion.is_empty():
		return ""
	if bool(peschta_companion.get("dormant", false)):
		return "recall"
	if PeschtaCompanion.finale_ready(peschta_companion):
		return "finale"
	if PeschtaCompanion.counter_ready(peschta_companion):
		return "counter"
	if PeschtaCompanion.hunt_boost_ready(peschta_companion):
		return "hunt_boost"
	return ""


## 引猎：把附近普通敌人标记为猎印并减速。Boss 不吃诱饵，也不改写它的阶段。
func _peschta_apply_lure() -> void:
	var radius := PeschtaCompanion.lure_radius(peschta_companion)
	var duration := PeschtaCompanion.mark_seconds(peschta_companion)
	var anchor = nearest(pos, 320.0)
	peschta_lure_pos = anchor.pos if anchor != null else pos
	peschta_lure_time = duration
	peschta_marked = {}
	for e in enemies:
		if (e.pos as Vector2).distance_to(peschta_lure_pos) > radius:
			continue
		# 首领接受猎印增伤，但既不吃诱饵减速，也不被迷雾拖慢。
		peschta_marked[int(e.get("uid", -1))] = duration
		if bool(e.get("boss", false)):
			continue
		e["slow_time"] = maxf(float(e.get("slow_time", 0.0)), 0.8)
		e["slow"] = minf(float(e.get("slow", 0.0)) if float(e.get("slow", 0.0)) > 0.0 else 0.5, 0.5)
		if skills.has("mistwood"):
			# 迷雾林：普通 15% / 精英 5%，Boss 不减速；被笼罩的敌人伙伴优先索敌。
			e["mist_time"] = PeschtaCompanion.MIST_SECONDS
			e["slow_time"] = maxf(float(e.get("slow_time", 0.0)), PeschtaCompanion.MIST_SECONDS)
			e["slow"] = PeschtaCompanion.MIST_SLOW_ELITE if bool(e.get("elite", false)) else PeschtaCompanion.MIST_SLOW_NORMAL
	if skills.has("red_fruit_lure"):
		# 红果幻象：在诱饵点生成 2 秒幻象，持续把普通敌人牵过去。
		peschta_red_fruit_pos = peschta_lure_pos
		peschta_red_fruit_time = RED_FRUIT_SECONDS
		fx.append({"type": "ring", "pos": peschta_red_fruit_pos, "radius": RED_FRUIT_RADIUS,
			"life": RED_FRUIT_SECONDS, "color": Color("e0503c", 0.55)})


## 红果幻象的逐帧牵引：只拉普通敌人，首领和精英不吃幻象。
func _peschta_update_red_fruit(delta: float) -> void:
	if peschta_red_fruit_time <= 0.0:
		return
	peschta_red_fruit_time = maxf(0.0, peschta_red_fruit_time - delta)
	if peschta_red_fruit_time <= 0.0:
		return
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0 or bool(e.get("boss", false)) or bool(e.get("elite", false)):
			continue
		if (e.pos as Vector2).distance_to(peschta_red_fruit_pos) > RED_FRUIT_RADIUS:
			continue
		e["taunt_pos"] = peschta_red_fruit_pos
		e["taunt_time"] = maxf(float(e.get("taunt_time", 0.0)), 0.3)

## 1.2 拉普兰德手动集火：候选目标排序（首领 > 精英 > 距离近）。
func _lappland_focus_candidates() -> Array:
	var candidates: Array = []
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if (e.pos as Vector2).distance_to(pos) > LapplandBlades.FOCUS_RANGE:
			continue
		candidates.append({
			"uid": int(e.get("uid", -1)),
			"boss": bool(e.get("boss", false)),
			"elite": bool(e.get("elite", false)),
			"pos": e.pos,
		})
	candidates.sort_custom(func(a, b):
		var sa := 2 if bool(a["boss"]) else (1 if bool(a["elite"]) else 0)
		var sb := 2 if bool(b["boss"]) else (1 if bool(b["elite"]) else 0)
		if sa != sb:
			return sa > sb
		return (a["pos"] as Vector2).distance_to(pos) < (b["pos"] as Vector2).distance_to(pos))
	return candidates


## 手动集火是否仍然有效：目标还活着、还在射程内。
func _lappland_focus_valid() -> bool:
	if lappland_focus_id == "":
		return false
	for e in enemies:
		if int(e.get("uid", -1)) != int(lappland_focus_id):
			continue
		if float(e.get("hp", 0.0)) <= 0.0:
			return false
		return (e.pos as Vector2).distance_to(pos) <= LapplandBlades.FOCUS_RANGE
	return false


## 循环切换集火目标：按候选顺序轮转，轮完一圈回到自动集火。
func lappland_cycle_focus() -> void:
	var candidates := _lappland_focus_candidates()
	if candidates.is_empty():
		lappland_focus_id = ""
		lappland_focus_manual = false
		return
	var current := -1
	for index in candidates.size():
		if str(int((candidates[index] as Dictionary)["uid"])) == lappland_focus_id:
			current = index
			break
	var next := (current + 1) % candidates.size()
	if current < 0 or next == 0 and current != 0:
		# 从自动切到第一个候选，或从最后一个候选回到自动。
		if current < 0:
			next = 0
		else:
			next = -1
	if next < 0:
		lappland_focus_id = ""
		lappland_focus_manual = false
		say("集火：自动（优先精英与首领）")
	else:
		lappland_focus_id = str(int((candidates[next] as Dictionary)["uid"]))
		lappland_focus_manual = true
		say("集火目标已切换")
	sfx("ui_confirm")


## 直接点选目标：屏幕坐标换算成世界坐标后命中最近的敌人。
func _lappland_focus_at_screen(at: Vector2) -> bool:
	var world := get_viewport().get_canvas_transform().affine_inverse() * at
	var best_uid := -1
	var best_distance := 1.0e9
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		var distance := (e.pos as Vector2).distance_to(world)
		var reach := 30.0 + float(e.get("size", 12.0)) * 0.5
		if distance > reach:
			continue
		if distance < best_distance:
			best_distance = distance
			best_uid = int(e.get("uid", -1))
	if best_uid < 0:
		return false
	lappland_focus_id = str(best_uid)
	lappland_focus_manual = true
	say("集火目标已指定")
	sfx("ui_confirm")
	return true


## 拉普兰德：四刃追击、集火优先、刃痕与月痕、群刃解放。
func lappland_skills(delta: float) -> void:
	if lappland_state.is_empty(): return
	# batch 25：升级卡选中的分支与进化必须当帧进入战斗状态。
	LapplandBlades.sync(lappland_state, lappland_levels(), lappland_evolutions())
	LapplandBlades.tick(lappland_state, delta)
	# 手动集火优先；手动目标失效（死亡或离开射程）后才回到自动。
	if lappland_focus_manual:
		if not _lappland_focus_valid():
			lappland_focus_manual = false
			lappland_focus_id = ""
	if not lappland_focus_manual:
		var candidates := _lappland_focus_candidates()
		lappland_focus_id = "" if candidates.is_empty() else str(int((candidates[0] as Dictionary)["uid"]))
	if not lappland_state.is_empty():
		lappland_state["burst_hint_cd"] = maxf(0.0, float(lappland_state.get("burst_hint_cd", 0.0)) - delta)
	if not bool(lappland_state.get("burst_active", false)) and float(lappland_state.get("burst_time", 0.0)) > 0.0:
		lappland_state["burst_active"] = true
	if bool(lappland_state.get("burst_active", false)) and float(lappland_state.get("burst_time", 0.0)) <= 0.0:
		lappland_state["burst_active"] = false
		_lappland_burst_end()
	# 群刃解放改为玩家主动释放（HUD「群刃」按钮）；月痕满只做提示，不抢操作。
	if not bool(lappland_state.get("burst_active", false)) and float(lappland_state.get("burst_time", 0.0)) <= 0.0 and float(lappland_state.get("moon_trace", 0.0)) >= LapplandBlades.moon_trace_cap(lappland_state) and float(lappland_state.get("burst_hint_cd", 0.0)) <= 0.0:
		say("月痕已满：可释放群刃解放。")
		lappland_state["burst_hint_cd"] = 8.0
	# 星群扩散：生成一枚短暂幻刃。
	if LapplandBlades.spawn_phantom(lappland_state):
		say("幻刃现身。")
	_lappland_blade_clock(delta)


## R3：每枚刃按自己的计时器出手，玩家停手也继续追猎。
func _lappland_blade_clock(delta: float) -> void:
	var blades: Array = lappland_state.get("blades", [])
	if blades.is_empty():
		return
	var burst := float(lappland_state.get("burst_time", 0.0)) > 0.0
	var interval := LapplandBlades.attack_interval(lappland_state)
	for blade in blades:
		var blade_id := int(blade.get("blade_id", 0))
		if bool(blade.get("phantom", false)) and float(lappland_state.get("phantom_time", 0.0)) <= 0.0:
			continue
		blade["timer"] = float(blade.get("timer", 0.0)) - delta
		if float(blade["timer"]) > 0.0:
			continue
		var target := _lappland_blade_target(blade_id, blade, burst)
		if target.is_empty():
			blade["timer"] = 0.2
			continue
		blade["timer"] = interval
		_lappland_fire_blade(blade, target, burst)


## 单刃索敌：集火 > 保留当前目标 > 猎印 > 首领/精英 > 覆盖最少。
func _lappland_blade_target(blade_id: int, blade: Dictionary, burst: bool) -> Dictionary:
	if lappland_focus_manual and _lappland_focus_valid():
		var focused := _enemy_by_uid(int(lappland_focus_id))
		if not focused.is_empty():
			return focused
	var current := _enemy_by_uid(int(blade.get("target_id", "-1")))
	if not current.is_empty() and not burst:
		return current
	var candidates := _lappland_focus_candidates()
	if candidates.is_empty():
		return {}
	for candidate in candidates:
		if LapplandBlades.is_marked(lappland_state, str(candidate["uid"])):
			var marked_target := _enemy_by_uid(int(candidate["uid"]))
			if not marked_target.is_empty():
				return marked_target
	var best: Dictionary = {}
	var best_cover := 1 << 30
	for candidate in candidates:
		var cover := 0
		for other in lappland_state.get("blades", []):
			if int(other.get("blade_id", -1)) == blade_id:
				continue
			if str(other.get("target_id", "")) == str(candidate["uid"]):
				cover += 1
		if burst and cover > 0:
			continue
		if cover < best_cover:
			best_cover = cover
			best = candidate
	if best.is_empty():
		best = candidates[blade_id % candidates.size()]
	var enemy := _enemy_by_uid(int(best["uid"]))
	if enemy.is_empty():
		enemy = _enemy_by_uid(int(candidates[0]["uid"]))
	return enemy


func _enemy_by_uid(uid: int) -> Dictionary:
	if uid < 0:
		return {}
	for e in enemies:
		if int(e.get("uid", -2)) == uid and float(e.get("hp", 0.0)) > 0.0:
			return e
	return {}


func _lappland_fire_blade(blade: Dictionary, target: Dictionary, burst: bool) -> void:
	var uid := int(target.get("uid", -1))
	var aim: Vector2 = target.pos
	if bool(target.get("boss", false)) and int(target.get("weak_nodes", 0)) > 0:
		aim = _weak_node_aim(target, pos)
	var dir := pos.direction_to(aim)
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	blade["target_id"] = str(uid)
	var damage := LapplandBlades.blade_damage(lappland_state, bp("blades"), int(blade.get("blade_id", 0)))
	if bool(blade.get("phantom", false)):
		damage *= LapplandBlades.PHANTOM_COEFFICIENT
	if LapplandBlades.consume_endless(lappland_state):
		damage *= 1.5
	add_shot(pos, dir, damage, {"pierce": 1, "vel": dir * 320.0, "color": Color("bfe4ff"), "blade_id": int(blade.get("blade_id", 0)), "target_uid": uid}, "lappland_blade")
	if burst:
		# 群刃解放：落点 70 px 内持续伤害与减速，同一敌人不叠四层。
		hurt_area(aim, 70.0, bp("blades") * 0.35, 0.15, 0.0, "lappland_burst_zone")
		add_zone(aim, 70.0, 0.0, 0.35, 0.15, 0.0, Color("9fd0ff"), "lappland_burst_zone")

## 拉普兰德：玩家点「群刃」按钮释放。未满或正在爆发时拒绝，状态提示由 HUD 给出。
func lappland_release_burst() -> void:
	if lappland_state.is_empty():
		return
	if float(lappland_state.get("burst_time", 0.0)) > 0.0:
		return
	if float(lappland_state.get("moon_trace", 0.0)) < LapplandBlades.moon_trace_cap(lappland_state):
		say("月痕未满：%d / %d。" % [int(float(lappland_state.get("moon_trace", 0.0))), int(LapplandBlades.moon_trace_cap(lappland_state))])
		return
	if LapplandBlades.start_burst(lappland_state):
		skill_fx("blade", pos, 78.0, 0.38)
		say("群刃解放！")
		sfx("extraction_elite")


## 群刃解放结束：月蚀反噬（按命中次数）+ 群刃终幕（四刃各补一刀）。
func _lappland_burst_end() -> void:
	var backlash := LapplandBlades.backlash_damage(lappland_state, power())
	if backlash > 0.0:
		hurt_area(pos, 130.0, backlash, 0.0, 0.0, "lappland_eclipse_backlash")
		fx.append({"type": "ring", "pos": pos, "radius": 130.0, "life": 0.35, "color": Color("8f7bff", 0.5)})
	if skills.has("blade_finale"):
		var target := _enemy_by_uid(int(lappland_focus_id))
		if target.is_empty():
			var fallback = nearest(pos, LapplandBlades.FOCUS_RANGE)
			if fallback != null:
				target = fallback
		if not target.is_empty():
			for blade in lappland_state.get("blades", []):
				if bool(blade.get("phantom", false)):
					continue
				var damage := LapplandBlades.blade_damage(lappland_state, bp("blades"), int(blade.get("blade_id", 0))) * 0.75
				hit(target, damage, "lappland_blade_finale", false, false)
			fx.append({"type": "ring", "pos": Vector2(target.pos), "radius": 46.0, "life": 0.25, "color": Color("bfe4ff", 0.6)})


## 拉普兰德进化在命中/击杀事件上的额外结算。
func _lappland_mark_side_effects(target: Dictionary, marked_now: bool) -> void:
	if not marked_now:
		return
	# 静默领域：猎印目标周围普通敌人 15% / 精英 5% 减速，Boss 不吃控制。
	if skills.has("silent_domain"):
		var at := Vector2(target.pos)
		for e in enemies:
			if float(e.get("hp", 0.0)) <= 0.0 or bool(e.get("boss", false)):
				continue
			if int(e.get("uid", -1)) == int(target.get("uid", -1)):
				continue
			if (e.pos as Vector2).distance_to(at) > 90.0:
				continue
			slow(e, 0.05 if bool(e.get("elite", false)) else 0.15, LapplandBlades.mark_seconds(lappland_state), "lappland_silent_domain")


func _lappland_kill_side_effects(target: Dictionary, marked: bool) -> void:
	# 血色回响：猎印目标死亡时 100 px 内 0.80×BP，一次死亡只结算一次。
	if marked and skills.has("blood_echo_field"):
		var at := Vector2(target.pos)
		hurt_area(at, 100.0, power() * 0.80, 0.0, 0.0, "lappland_blood_echo_field")
		fx.append({"type": "ring", "pos": at, "radius": 100.0, "life": 0.28, "color": Color("d24a5a", 0.55)})


## 浮游刃命中结算：叠刃痕、判猎印、累积月痕（返回结果供调用方处理减速/击杀）。
func lappland_on_hit(blade_id: int, target_id: int, is_boss: bool) -> Dictionary:
	var result := LapplandBlades.on_hit(lappland_state, blade_id, str(target_id), is_boss)
	if bool(result.get("moonlit_combo", false)):
		# 月下连斩：对当前目标追加 0.35×BP（小范围，不产资源）。
		hurt_area(target_pos_for(target_id), 60.0, power() * 0.35, 0.0, 0.0, "lappland_moonlit_combo")
	if bool(result.get("breaking_point", false)):
		# 破碎临界：满层破裂追加 0.75×BP，1.5 秒冷却由数据层控制。
		hurt_area(target_pos_for(target_id), 70.0, power() * 0.75, 0.0, 0.0, "lappland_breaking_point")
	# 月下狩场的「猎迹直觉」：刃痕命中后向最近另一名敌人弹射一次，属于机制而非加成。
	if float(trial_buff_mods.get("blade_ricochet", 0.0)) > 0.0 and not is_boss:
		_trial_blade_ricochet(target_id)
	return result


## 刃痕弹射：从命中点找 190 px 内最近的其他敌人，打 40% 伤害并连一条短光线。
## 只在试炼增益生效时走这条路径，普通模式的群刃伤害口径完全不变。
func _trial_blade_ricochet(target_id: int) -> void:
	var origin := target_pos_for(target_id)
	var best: Dictionary = {}
	var best_distance := 190.0
	for enemy in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0 or int(enemy.get("uid", -1)) == target_id:
			continue
		var distance := Vector2(enemy.pos).distance_to(origin)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if best.is_empty():
		return
	fx.append({"type": "beam", "pos": origin, "to": Vector2(best.pos), "width": 2.0, "life": 0.14, "total": 0.14})
	hit(best, power() * 0.4, "trial_blade_ricochet")

func target_pos_for(target_id: int) -> Vector2:
	for e in enemies:
		if int(e.get("uid", -1)) == target_id:
			return e.pos
	return pos

## 拉普兰德击杀：该刃继承 50% 层数，月痕按猎印/精英来源结算。
func lappland_on_kill(blade_id: int = -1, marked: bool = false, elite: bool = false) -> void:
	LapplandBlades.on_kill(lappland_state, blade_id, marked, elite)

func main_attack(dir: Vector2) -> void:
	if mode_id == "challenge" and challenge_id == "machine": return
	attack_cycle_id += 1
	if dir.length() > 0.1: last_attack_direction = dir.normalized()
	anchor_damage_active = relics.has("anchor") and anchor_ready
	if anchor_damage_active: anchor_ready = false; moving_charge = 0.0
	match hero:
		"mage":
			# 0.18 rad 的扇形在偶数发时没有任何一发对准目标：4 发时最内两发
			# 各偏 5°，在 120 px 处就是 10.5 px，超过 8.5 px 的命中判定，
			# 于是"升到 4 发反而打不中"。0.10 rad 让内两发只偏 2.9°，同时
			# 7 发在 120 px 处仍能连成一片，对群覆盖没有变差。
			for d in spread(dir, 1 + mini(lv("bullet"), 6), 0.10):
				add_shot(pos, d, bp("bullet"), {"fire": true, "pierce": 3 if skills.has("evo_pierce") else 1, "color": Color("ffb03a")}, "mage_bullet")
		"sniper":
			var caliber = float(lv("caliber"))
			var width = (8.0 + 24.0 * caliber / (caliber + 6.0)) * area()
			var amount = bp("charge") * 4.0 * (1.0 + 0.08 * caliber)
			if skills.has("evo_overload") and shot_count % 3 == 0:
				width *= 2.0
				amount *= 2.0
			beam(pos, dir, width, amount, "sniper_main")
			if skills.has("evo_trail"):
				trails.append({"wait": 0.5, "from": pos, "dir": dir, "width": width, "amount": amount * 0.5, "anchor_bonus": anchor_damage_active})
			if skills.has("evo_back"):
				beam(pos, -dir, width, amount, "sniper_back")
			var others = in_range(390.0)
			others.shuffle()
			for i in mini(lv("multi"), 4):
				var side = (1 if i % 2 == 0 else -1) * (int(i / 2.0) + 1)
				var d = dir.rotated(side * 0.3)
				if skills.has("evo_seek") and i < others.size():
					d = pos.direction_to(others[i].pos)
				beam(pos, d, width * 0.6, amount * 0.5 * (1.0 + 0.1 * maxi(lv("multi") - 4, 0)), "sniper_side_beam")
		"engineer":
			for d in spread(dir.rotated(randf_range(-0.08, 0.08)), 1 + mini(lv("smg"), 3), 0.14):
				add_shot(pos, d, bp("smg") * 0.55, {"life": 0.6, "size": 4.0, "pierce": 2 if skills.has("evo_ricochet") else 1, "slow": 0.25 if skills.has("evo_shock") else 0.0}, "engineer_smg")
		"warden":
			var amount = bp("orb") * 0.68 * (2.0 if skills.has("evo_heavy") else 1.0)
			for d in spread(dir, 3 if skills.has("evo_split") else 1, 0.25):
				add_shot(pos, d, amount, {"vel": d * 230.0, "life": 1.8, "size": 9.0, "blast": 34.0 + minf(lv("orb") * 4.0, 36.0), "slow": 0.42}, "warden_orbital")
		"knight":
			knight_slash(dir)
		"phase":
			var return_bonus := 1.0
			if lv("pd_counter") > 0 and pd_return_time > 0.0:
				return_bonus = 1.0 + float(ChallengeSkills.PHASE_TUNING.return_bonus)
				pd_return_time = 0.0
			if phase_charge >= 280.0:
				phase_dash(dir)
			else:
				for d in spread(dir, 1 + mini(lv("riftblade"), 2), 0.12):
					var blade_pierce := 999 if skills.has("evo_voidpierce") else 1
					if skills.has("pd_counter_pierce") and return_bonus > 1.0:
						blade_pierce = 999 if blade_pierce >= 999 else blade_pierce + 2
					add_shot(pos, d, bp("riftblade") * 0.92 * return_bonus, {"pierce": blade_pierce, "color": Color("75e9ff")}, "phase_riftblade")
				if skills.has("evo_dualphase"):
					add_shot(pos, -dir, bp("riftblade") * 0.55, {"color": Color("b18cff")}, "phase_riftblade_back")
		"semmelweis":
			var speed_mult := 1.0
			if lv("coagulation") >= 2: speed_mult += 0.10
			if lv("coagulation") >= 6: speed_mult += 0.10
			var bolt_damage := 1.0 * bp("coagulation")
			# 缺失生命共鸣只作用一次：飞弹在发射时结算，穿透命中的每个目标共享同一数值。
			bolt_damage *= SemRules.resonance_multiplier("bolt", lv("spreading"), float(hp), float(max_hp))
			# 基础穿透 2 + 3 级再加 1：真空期至少要能穿开一小串杂兵。
			var bolt_pierce := 2
			if lv("coagulation") >= 3: bolt_pierce += 1
			if skills.has("evo_deep_clot"):
				bolt_pierce += 2
			var bolt_color := Color("e4546b")
			add_shot(pos, dir, bolt_damage, {"sem_bolt": true, "trail": true, "pierce": bolt_pierce, "vel": dir * 280.0 * speed_mult, "color": bolt_color}, "sem_bolt")
			if skills.has("evo_twin_clot"):
				var twin_dir := dir.rotated(0.16)
				add_shot(pos, twin_dir, bolt_damage * 0.70, {"sem_bolt": true, "trail": true, "pierce": bolt_pierce, "vel": twin_dir * 280.0 * speed_mult, "color": bolt_color}, "sem_bolt")
			# Lv5 and Lv10 replace each other: only the higher milestone fires.
			var side_count := 0
			if lv("coagulation") >= 10 and shot_count % 4 == 0:
				side_count = 2
			elif lv("coagulation") >= 5 and shot_count % 5 == 0:
				side_count = 1
			for i in side_count:
				var side_dir := dir.rotated(0.35 if i == 0 else -0.35)
				add_shot(pos, side_dir, bolt_damage * 0.65, {"sem_bolt": true, "trail": true, "pierce": bolt_pierce, "vel": side_dir * 280.0 * speed_mult, "color": bolt_color}, "sem_bolt")
		"peschta":
			# 荆棘飞刃：自动投向最近的有效敌人；猎印目标额外伤害；
			# 雪恨足够时（积怨成刃）获得一次额外穿透。
			var target = nearest(pos, 350.0)
			if target == null: return
			var blade_dir := pos.direction_to(target.pos)
			var thorn_amount := power()
			var target_uid := int(target.get("uid", -1))
			if peschta_marked.has(target_uid):
				thorn_amount *= 1.0 + 0.15
			# 百重回响：雪恨 ≥80 时本体下一击 +50%，只吃一次。
			var echo_bonus := PeschtaCompanion.echo_attack_bonus(peschta_companion)
			if echo_bonus > 0.0:
				thorn_amount *= 1.0 + echo_bonus
				fx.append({"type": "ring", "pos": pos, "radius": 40.0, "life": 0.25, "color": Color("e0503c", 0.6)})
				sfx("form_changed")
			# 群狼围猎：伙伴刚打过猎印目标，本体这一击追加 0.50×BP 协同伤害。
			var pack_uid := int(peschta_companion.get("pack_pending_uid", -1))
			var pack_time := float(peschta_companion.get("pack_pending_time", 0.0))
			add_shot(pos, blade_dir, thorn_amount,
				{"pierce": 1, "vel": blade_dir * 500.0, "color": Color("c25a5a")},
				"peschta_thorn")
			if pack_uid == target_uid and pack_time > 0.0 and skills.has("pack_hunt"):
				peschta_companion["pack_pending_uid"] = -1
				peschta_companion["pack_pending_time"] = 0.0
				hit(target, power() * 0.50, "peschta_pack_hunt", false, false)
				fx.append({"type": "beam", "pos": pos, "to": Vector2(target.pos), "width": 2.0, "life": 0.12, "total": 0.12})
		"lappland":
			# R3：四刃各自计时，出手已在 lappland_skills 的独立时钟里结算。
			# 这里只保留角色本体的攻击动作，不再一次性齐射四发。
			pass
	if hero == "phase" and skills.has("rift_slash") and phase_charge >= 280.0:
		hurt_area(pos,62.0,bp("riftblade")*0.8,0.0,18.0,"phase_charge_burst")
	anchor_damage_active = false

func knight_slash(dir: Vector2) -> void:
	var n = float(lv("slash"))
	var reach = (58.0 + 40.0 * n / (n + 5.0)) * area()
	var half = PI if skills.has("evo_spin") else 1.15
	var amount = bp("slash") * 2.2 * (1.5 if skills.has("evo_cleave") else 1.0)
	fx.append({"type": "arc", "pos": pos, "radius": reach, "angle": dir.angle(), "half": half, "life": 0.15})
	# 挥砍贴图跟着朝向转，尺寸按实际攻击距离缩放；arc 环继续画在下面，
	# 因为贴图边缘带羽化，光靠它看不出精确的判定边界。
	vfx_play("greatsword_sweep", pos, clampf(reach / 58.0, 1.0, 1.7), 1.25, 1.0, Color("fff2d4"), dir.angle())
	for e in enemies:
		var node_hit := false
		if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
			for node in _boss_weak_node_positions(e):
				if pos.distance_to(node.pos) < reach + float(node.radius) and absf(dir.angle_to(node.pos - pos)) <= half:
					hit_weak_node(e, int(node.index), amount, "knight_slash", anchor_damage_active)
					node_hit = true
		if not node_hit and pos.distance_to(e.pos) < reach + e.size / 2 and absf(dir.angle_to(e.pos - pos)) <= half:
			hit(e, amount, "knight_slash")
		e.pos += pos.direction_to(e.pos) * 10.0
	if lv("wave") > 0:
		# 近战清群是骑士最短的一块板：剑气伤害 1.2→1.5，让"远程补刀"真正撑起群战。
		for d in spread(dir, 3 if skills.has("evo_triple") else 1, 0.3):
			add_shot(pos, d, bp("wave") * 1.5, {"life": 0.9, "size": 14.0, "pierce": 999 if skills.has("evo_long") else 2 + mini(lv("wave"), 6)}, "warden_wave")

func mage_skills(delta: float) -> void:
	if skills.has("evo_nova") and ready_timer("nova", 2.5, delta):
		for i in 12:
			add_shot(pos, Vector2.from_angle(TAU * i / 12), bp("bullet"), {"fire": true, "color": Color("ffb03a")}, "mage_ember_ring")
	blade_angle += delta * (5.0 if skills.has("evo_storm") else 3.0)
	for p in blade_positions():
		for e in enemies:
			if e.blade_cd <= 0 and p.distance_to(e.pos) < blade_size() + e.size / 2:
				hit(e, bp("blade") * (1.8 if skills.has("evo_giant") else 0.9), "mage_blade")
				e.blade_cd = 0.45
	var near = in_range(300.0)
	near.shuffle()
	if lv("thunder") > 0 and not near.is_empty() and ready_timer("thunder", 2.4 - 1.5 * lv("thunder") / (lv("thunder") + 6.0), delta):
		for e in near.slice(0, 4 if skills.has("evo_chain") else 1):
			fx.append({"type": "bolt", "pos": e.pos, "life": 0.2})
			if skills.has("evo_blast"):
				hurt_area(e.pos, 60.0, bp("thunder") * 2.0, 0.0, 0.0, "mage_thunder_blast")
			else:
				hit(e, bp("thunder") * 3.0, "mage_thunder")
	if lv("burn") > 0 and not near.is_empty() and ready_timer("burn", 3.0, delta):
		for e in near.slice(0, 3 if skills.has("evo_wildfire") else 1):
			add_zone(e.pos, 32.0 + minf(lv("burn") * 3.0, 30.0), bp("burn") * 0.7, 3.0, 0.4 if skills.has("evo_lava") else 0.0, 0.0, Color("ff5a1f"), "mage_burn")
	if lv("corona") > 0 and ready_timer("corona", 2.0 if skills.has("evo_pulse") else 4.0, delta):
		hero_skill_time = 0.32
		skill_fx("rune", pos, 56.0 + minf(lv("corona") * 5.0, 40.0))
		hurt_area(pos, 65.0 + minf(lv("corona") * 6.0, 50.0), bp("corona") * 1.6, 0.0, 35.0 if skills.has("evo_flare") else 0.0, "mage_corona")

func blade_size() -> float:
	return 13.0 if skills.has("evo_giant") else 7.0

func blade_positions() -> Array:
	var result = []
	var count = mini(lv("blade"), 8)
	var radius = (70.0 if skills.has("evo_storm") else 42.0) * area()
	for i in count:
		result.append(pos + Vector2.from_angle(blade_angle + TAU * i / count) * radius)
	return result

func sniper_skills(delta: float) -> void:
	var target = nearest(pos, 390.0)
	if lv("drone") > 0 and target != null:
		var n = float(lv("drone"))
		if ready_timer("drone", (1.8 - 0.9 * n / (n + 6.0)) * (0.5 if skills.has("evo_rapid") else 1.0), delta):
			for offset in ([-24.0, 24.0] if skills.has("evo_twin") else [24.0]):
				var from = pos + Vector2(offset, -18)
				beam(from, from.direction_to(target.pos), 6.0, bp("drone") * 1.5, "sniper_drone")
	if lv("mine") > 0 and ready_timer("mine", 2.5, delta):
		hero_skill_time = 0.30
		skill_fx("sight", pos, 42.0)
		turrets.append({"kind": "mine", "pos": pos, "life": 15.0, "timer": 0.5, "radius": 18.0})
	if lv("orbital") > 0 and ready_timer("orbital", 4.0, delta):
		var near = in_range(390.0)
		near.sort_custom(func(a, b): return a.hp > b.hp)
		for e in near.slice(0, 3 if skills.has("evo_barrage") else 1):
			fx.append({"type": "bolt", "pos": e.pos, "life": 0.3})
			hurt_area(e.pos, 36.0, bp("orbital") * 5.0, 0.0, 0.0, "warden_orbital")
			if skills.has("evo_scorch"):
				add_zone(e.pos, 36.0, bp("orbital"), 2.5, 0.0, 0.0, Color("35d0ff"), "sniper_orbital_zone")

# 同类召唤物超过上限时移除最旧的
func deploy(kind: String, limit: int, life: float, radius: float) -> void:
	var same = turrets.filter(func(t): return t.kind == kind)
	if same.size() >= limit:
		turrets.erase(same[0])
	var unit := {"kind":kind, "pos":pos, "life":life, "max_life":life, "timer":0.3, "radius":radius, "hp":40.0, "max_hp":40.0, "shield_hp":0.0, "shield_time":0.0}
	if kind == "guardian":
		guardian_seq += 1
		unit["uid"] = "%s-guardian-%d" % [str(run_config.get("run_id", "run")), guardian_seq]
		unit["hp"] = 80.0 + 12.0 * lv("guardian")
		unit["max_hp"] = unit["hp"] * (1.5 if skills.has("mc_guardian_fortress") else 1.0)
		unit["hp"] = unit["max_hp"]
	turrets.append(unit)

func apply_guardian_taunt(center: Vector2, radius: float, duration: float, guardian_id: String = "") -> void:
	for enemy in enemies:
		if bool(enemy.get("boss", false)) or bool(enemy.get("elite", false)) or float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if enemy.pos.distance_to(center) <= radius:
			enemy["taunt_pos"] = center
			enemy["taunt_uid"] = guardian_id
			enemy["taunt_time"] = duration
			enemy["taunt_attack_cd"] = 0.0

func engineer_skills(delta: float) -> void:
	# 机械军团挑战将召唤物部署效率提高 20%，主攻击由 attack() 禁用。
	var deployment_factor := 0.8 if mode_id == "challenge" and challenge_id == "machine" else 1.0
	# 开局自带哨戒炮
	if ready_timer("turret", 5.0 * deployment_factor, delta):
		deploy("gun", 1 + mini(int((lv("turret") + 1) / 2.0), 5), 18.0, 170.0)
	if lv("guardian") > 0 and ready_timer("guardian", 8.0 * deployment_factor, delta):
		hero_skill_time = 0.34
		skill_fx("gear", pos, 46.0)
		deploy("guardian", 1, 12.0, (150.0 + 8.0 * lv("guardian")) * area())
		var guardian = turrets.back()
		if skills.has("mc_guardian_fortress"):
			guardian["radius"] *= 1.3
		say("守卫机偶已部署，正在吸引普通敌人。")
	if lv("tesla") > 0 and ready_timer("tesla", 7.0 * deployment_factor, delta):
		deploy("tesla", 1 + mini(int(lv("tesla") / 3.0), 3), 16.0, (55.0 + minf(lv("tesla") * 4.0, 35.0)) * area())
	if lv("repair") > 0 and ready_timer("repair", 14.0 * deployment_factor, delta):
		deploy("repair", 1, 12.0, 45.0 * area())
	if lv("drone") > 0 and ready_timer("drone", maxf(0.60, 1.0 - (0.04 * lv("drone") if mode_id == "challenge" and challenge_id == "machine" else 0.0)) * deployment_factor, delta):
		var drone_target = nearest(pos, 230.0)
		if skills.has("cooperative_mark"):
			var marked_targets = enemies.filter(func(e): return e.hp > 0.0 and float(e.get("cooperative_mark_time", 0.0)) > 0.0)
			marked_targets.sort_custom(func(a, b): return a.pos.distance_to(pos) < b.pos.distance_to(pos))
			if not marked_targets.is_empty(): drone_target = marked_targets[0]
		if drone_target != null:
			var count = 2 if skills.has("evo_swarm") else 1
			for i in count:
				var origin = pos + Vector2.from_angle(time * 2.0 + TAU * i / count) * 30.0
				beam(origin, origin.direction_to(drone_target.pos), 5.0, bp("drone") * 0.8, "engineer_drone")
				if skills.has("evo_pulse"):
					hurt_area(drone_target.pos, 28.0, bp("drone") * 0.35, 0.0, 0.0, "engineer_drone_pulse")
	if lv("overload") > 0 and ready_timer("overload", maxf(2.4, 4.0 - (0.16 * lv("overload") if mode_id == "challenge" and challenge_id == "machine" else 0.0)) * deployment_factor, delta):
		var overload_target = nearest(pos, 260.0)
		if overload_target != null:
			var damage = bp("overload") * 1.8
			if skills.has("evo_network"):
				damage *= 1.5
			hit(overload_target, damage, "engineer_overload")
			fx.append({"type": "bolt", "pos": overload_target.pos, "life": 0.2})

func update_turrets(delta: float) -> void:
	for t in turrets:
		t.life -= delta
		t.shield_time = maxf(0.0, float(t.get("shield_time", 0.0)) - delta)
		if t.shield_time <= 0.0: t.shield_hp = 0.0
		if t.kind == "guardian" and (t.life <= 0.0 or float(t.get("hp", 0.0)) <= 0.0):
			if skills.has("mc_guardian_emergency") and not bool(t.get("emergency_triggered", false)):
				t["emergency_triggered"] = true
				apply_guardian_taunt(t.pos, float(t.radius) * 1.4, 2.5)
				fx.append({"type":"ring", "pos":t.pos, "radius":float(t.radius)*1.4, "life":0.25, "color":Color("f4d16b")})
			t.life = 0.0
			continue
		t.timer -= delta
		if t.timer > 0:
			continue
		match t.kind:
			"guardian":
				t.timer = 3.8
				apply_guardian_taunt(t.pos, float(t.radius), 2.5, str(t.get("uid", "")))
				fx.append({"type":"ring", "pos":t.pos, "radius":float(t.radius), "life":0.18, "color":Color("f4d16b")})
			"gun":
				var target = nearest(t.pos, t.radius)
				if target != null:
					var turret_overcap := maxi(0, lv("turret") - 9) if mode_id == "challenge" and challenge_id == "machine" else 0
					t.timer = (0.32 if skills.has("evo_gatling") else 0.48) * (1.0 - 0.10 * turret_overcap)
					if skills.has("cooperative_mark"):
						target.cooperative_mark_time = 2.0
						_record_combo_trigger("cooperative_mark")
					add_shot(t.pos, t.pos.direction_to(target.pos), bp("turret") * 0.9 * (1.0 + 0.15 * turret_overcap), {"blast": 28.0 if skills.has("evo_rocket") else 0.0}, "engineer_turret")
					if skills.has("evo_feedback"):
						timers["overload"] = minf(timers.get("overload", 0.0), 0.5)
			"tesla":
				t.timer = 0.6
				var tesla_overcap := maxi(0, lv("tesla") - 9) if mode_id == "challenge" and challenge_id == "machine" else 0
				var amount = bp("tesla") * (1.5 if skills.has("evo_highv") else 0.95) * (1.0 + 0.12 * tesla_overcap)
				for e in enemies:
					if e.pos.distance_to(t.pos) < t.radius * (1.0 + 0.10 * tesla_overcap):
						if skills.has("cooperative_mark"):
							e.cooperative_mark_time = 2.0
							_record_combo_trigger("cooperative_mark")
						hit(e, amount, "engineer_tesla")
						if skills.has("evo_field"): slow(e, 0.45, 0.8, "engineer_tesla")
				fx.append({"type": "ring", "pos": t.pos, "radius": t.radius, "life": 0.12, "color": Color(0.4, 0.8, 1.0, 0.25)})
			"repair":
				t.timer = maxf(5.0 - lv("repair") * 0.3, 2.0)
				if mode_id == "challenge" and challenge_id == "machine":
					var repair_targets = turrets.filter(func(other): return other != t and other.kind in ["gun", "tesla", "guardian"] and other.life > 0.0 and (other.life < float(other.get("max_life", other.life)) or float(other.get("hp", 0.0)) < float(other.get("max_hp", 0.0))))
					repair_targets.sort_custom(func(a, b): return a.pos.distance_to(t.pos) < b.pos.distance_to(t.pos))
					var did_maintenance := false
					if not repair_targets.is_empty():
						var repaired = repair_targets[0]
						repaired.life = minf(float(repaired.get("max_life", repaired.life)), float(repaired.life) + (3.0 if skills.has("evo_overheal") else 2.0))
						repaired.hp = minf(float(repaired.get("max_hp", repaired.hp)), float(repaired.hp) + (18.0 if skills.has("evo_overheal") else 12.0))
						if skills.has("evo_fortify"):
							repaired["shield_hp"] = maxf(float(repaired.get("shield_hp", 0.0)), 8.0)
							repaired["shield_time"] = 3.0
						did_maintenance = true
					if t.pos.distance_to(pos) < t.radius:
						if hp < max_hp: heal(1, "machine_repair_station")
						elif temp_hearts.size() < TEMP_CAP: add_temp(1)
						did_maintenance = true
					if did_maintenance: _record_combo_trigger("frontline_maintenance")
				elif skills.has("frontline_maintenance"):
					var repair_targets = turrets.filter(func(other): return other != t and other.kind in ["gun", "tesla"] and other.life > 0.0 and other.life < 18.0)
					repair_targets.sort_custom(func(a, b): return a.pos.distance_to(t.pos) < b.pos.distance_to(t.pos))
					var did_maintenance := false
					if not repair_targets.is_empty():
						repair_targets[0].life = minf(18.0, float(repair_targets[0].life) + 2.0)
						did_maintenance = true
					if t.pos.distance_to(pos) < t.radius and temp_hearts.size() < TEMP_CAP:
						add_temp(1)
						did_maintenance = true
					if did_maintenance: _record_combo_trigger("frontline_maintenance")
				elif t.pos.distance_to(pos) < t.radius:
					if hp < max_hp: heal(1, "turret_repair")
					elif skills.has("evo_overheal"): add_temp(1)
			"mine":
				if nearest(t.pos, t.radius) != null:
					var radius = 100.0 if skills.has("evo_bigmine") else 50.0
					hurt_area(t.pos, radius, bp("mine") * 4.0, 0.7 if skills.has("evo_emp") else 0.0, 0.0, "sniper_mine")
					t.life = 0
	turrets = turrets.filter(func(t): return t.life > 0)
	var mines = turrets.filter(func(t): return t.kind == "mine")
	if mines.size() > 12:
		turrets.erase(mines[0])

func warden_skills(delta: float) -> void:
	if ready_timer("well", 6.0, delta):
		var near = in_range(350.0)
		if not near.is_empty():
			var wide = skills.has("evo_wide")
			var radius = 55.0 + minf(lv("well") * 7.0, 50.0) + (30.0 if wide else 0.0)
			var amount = bp("well") * 0.30 * (1.0 + lv("well") * 0.2) * (3.0 if skills.has("evo_hole") else 1.0)
			var well_at: Vector2 = near.pick_random().pos
			# 牵引力 35→58：把散怪真正拧成一团，"引力"控场肉眼可见。
			add_zone(well_at, radius, amount, 5.0 if wide else 3.0, 0.45, 58.0, Color("9a6bff"), "warden_well")
			vfx_play("gravity_well", well_at, clampf(radius * 2.0 / 100.0, 0.6, 1.5), 1.0, 0.85, Color("b79bff"))
			skill_fx("well", well_at, radius)
	if lv("ripple") > 0 and ready_timer("ripple", 2.5 if skills.has("evo_echo") else 4.2, delta):
		hero_skill_time = 0.32
		hurt_area(pos, 90.0 + minf(lv("ripple") * 8.0, 70.0), bp("ripple"), 0.5, 55.0 if skills.has("evo_repulse") else 15.0, "warden_ripple")
		# 控制闭环：被震波重新压住的敌人立刻吃一次"引力坍缩"追加伤害，
		# 让控场分支拿到可见的爆发反馈，而不是只堆一个看不见的减速数值。
		if lv("chill") > 0:
			var compressed := 0
			for e in enemies:
				if e.pos.distance_to(pos) < 100.0 + minf(lv("ripple") * 8.0, 70.0) and float(e.get("slow_time", 0.0)) > 0.0:
					hit(e, bp("ripple") * 0.35 * (1.0 + 0.10 * lv("chill")), "warden_compression")
					compressed += 1
					if compressed >= 8: break
	if lv("lance") > 0 and ready_timer("lance", 3.8, delta):
		var lance_target = nearest(pos, 400.0)
		if lance_target != null:
			var direction = pos.direction_to(lance_target.pos)
			beam(pos, direction, 12.0 + lv("lance") * 2.0, bp("lance") * 2.0, "knight_lance")
			if skills.has("evo_tidal"):
				beam(pos, direction.rotated(0.28), 7.0, bp("lance"), "knight_lance_side")
				beam(pos, direction.rotated(-0.28), 7.0, bp("lance"), "knight_lance_side")
	if lv("singularity") > 0 and ready_timer("singularity", 7.0, delta):
		var targets = in_range(350.0)
		targets.sort_custom(func(a, b): return a.hp > b.hp)
		for singularity_target in targets.slice(0, 2 if skills.has("evo_orbit") else 1):
			add_zone(singularity_target.pos, 48.0, bp("singularity") * 0.6, 3.0, 0.35, 65.0, Color("a57aff"), "knight_singularity")
			if skills.has("evo_collapse"):
				add_zone(singularity_target.pos, 48.0, bp("singularity") * 1.0, 3.0, 0.35, 65.0, Color("a57aff"), "knight_singularity_combo")

func knight_skills(delta: float) -> void:
	parry_cooldown = maxf(parry_cooldown - delta, 0.0)
	parry_window = maxf(parry_window - delta, 0.0)
	if lv("parry") > 0 and parry_cooldown <= 0.0:
		parry_cooldown = maxf(8.0 - 0.5 * float(lv("parry")), 3.0)
		parry_window = 0.35 if not skills.has("evo_guard") else 0.65
	if lv("dash") > 0 and ready_timer("dash", 4.5, delta):
		var target = nearest(pos, 260.0)
		if target != null:
			var direction = pos.direction_to(target.pos)
			var start = pos
			var destination = pos + direction * 125.0
			if skills.has("evo_execution"):
				var weak = enemies.filter(func(e): return e.hp > 0 and e.pos.distance_to(pos) < 260.0)
				weak.sort_custom(func(a, b): return a.hp < b.hp)
				if not weak.is_empty():
					direction = pos.direction_to(weak[0].pos)
					destination = pos + direction * 125.0
			pos = destination.clamp(Vector2(8, 8), MAP.size - Vector2(8, 8))
			hero_skill_time = 0.26
			skill_fx("slash", pos, 54.0)
			invincible = maxf(invincible, 0.22)
			for e in enemies:
				var closest = Geometry2D.get_closest_point_to_segment(e.pos, start, pos)
				if closest.distance_to(e.pos) < 28.0 + e.size / 2:
					hit(e, bp("dash") * (1.4 if skills.has("evo_execution") else 1.0), "knight_dash")
			if skills.has("evo_afterimage"):
				add_shot(pos, -direction, bp("dash") * 1.0, {"pierce": 5, "color": Color("9effc7")}, "knight_dash_projectile")
			fx.append({"type": "ring", "pos": pos, "radius": 48.0, "life": 0.18, "color": Color("7dffb0", 0.3)})

func phase_dash(dir: Vector2) -> void:
	var start = pos
	var distance = 180.0 + 15.0 * lv("resonance")
	var finish = (pos + dir * distance).clamp(Vector2(8, 8), MAP.size - Vector2(8, 8))
	register_phase_dash_candidate(start, finish)
	var hits = 0
	var hunt_candidate: Dictionary = {}
	for e in enemies:
		var amount = bp("riftblade") * (1.4 + 0.25 * lv("resonance"))
		var node_hit := false
		var dash_hit := false
		if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0:
			for node in _boss_weak_node_positions(e):
				var node_closest = Geometry2D.get_closest_point_to_segment(node.pos, start, finish)
				if node_closest.distance_to(node.pos) < 30.0 + float(node.radius):
					hit_weak_node(e, int(node.index), amount, "phase_dash", anchor_damage_active)
					node_hit = true
		if node_hit:
			hits += 1; dash_hit = true
		else:
			var closest = Geometry2D.get_closest_point_to_segment(e.pos, start, finish)
			if closest.distance_to(e.pos) < 30.0 + e.size / 2:
				hit(e, amount, "phase_dash")
				hits += 1; dash_hit = true
		if dash_hit and e.hp > 0.0 and lv("dimension_hunt") > 0 and (e.get("boss", false) or e.get("elite", false)):
			if hunt_candidate.is_empty() or e.get("boss", false) or (e.get("elite", false) and not hunt_candidate.get("boss", false)):
				hunt_candidate = e
		if dash_hit and e.hp > 0.0 and skills.has("dimension_hunt_fold_execute") and int(e.get("uid", -2)) == phase_mark_uid and phase_mark_timer > 0.0:
			var execute_damage := bp("dimension_hunt") * 2.0
			if e.get("boss", false) and int(e.get("weak_nodes", 0)) > 0: execute_damage *= 0.65
			var actual_execute := minf(maxf(e.hp, 0.0), execute_damage)
			e.hp -= execute_damage
			_record_damage("dimension_hunt_fold_execute", actual_execute)
			phase_mark_uid = -1
			phase_mark_timer = 0.0
			fx.append({"type": "ring", "pos": e.pos, "radius": 58.0, "life": 0.24, "color": Color("f0d27a")})
	if not hunt_candidate.is_empty():
		phase_mark_uid = int(hunt_candidate.get("uid", -1))
		phase_mark_timer = 4.5
		fx.append({"type": "ring", "pos": hunt_candidate.pos, "radius": 32.0, "life": 0.22, "color": Color("f0d27a")})
	pos = finish
	# 冲刺轨迹贴图铺在起点到终点的中点，长度跟着实际位移缩放。
	var dash_mid: Vector2 = (start + finish) * 0.5
	var dash_len := maxf(start.distance_to(finish), 1.0)
	vfx_play("blink_dash", dash_mid, clampf(dash_len / 104.0, 0.9, 2.2), 1.5, 1.0, Color("9fe9ff"), dir.angle())
	phase_charge = 0.0
	if lv("phase_guard") > 0:
		phase_guard_timer = 0.45 + 0.04 * float(lv("phase_guard"))
		phase_guard_used = false
		phase_guard_hit_count = hits
		phase_return_used = false
	invincible = maxf(invincible, 0.28)
	phase_afterimages.append({"pos": start, "dir": dir, "wait": 0.55})
	if skills.has("rift_slash"):
		slash_trails.append({"from":start, "to":finish, "life":0.7, "delay":0.18, "width":14.0, "amount":bp("riftblade") * 0.55, "applied":false})
		_record_combo_trigger("rift_slash")
	if lv("afterimage") > 0:
		phase_afterimages.append({"pos": start + dir.rotated(0.3) * 18.0, "dir": dir.rotated(-0.35), "wait": 0.7})
	if skills.has("evo_mirrorarmy"):
		phase_afterimages.append({"pos": start + dir.rotated(-0.3) * 18.0, "dir": dir.rotated(0.35), "wait": 0.8})
	if skills.has("evo_echoattack"):
		phase_afterimages.append({"pos": start, "dir": dir, "wait": 1.0})
	if lv("rift") > 0:
		add_zone(finish, 54.0 + lv("rift") * 4.0, bp("rift") * 0.45, 2.2, 0.2, 48.0, Color("8b63ff"), "phase_rift")
		if skills.has("evo_network"):
			add_zone(start.lerp(finish, 0.5), 42.0, bp("rift") * 0.3, 1.8, 0.2, 38.0, Color("8b63ff"), "phase_rift_network")
	if hits > 0:
		phase_chain += hits
		phase_chain_timer = 5.0
		if skills.has("evo_infinitefold"):
			phase_charge = minf(phase_charge + 55.0, 280.0)
	if phase_chain >= 5:
		phase_chain -= 5
		hurt_area(finish, 105.0, bp("resonance") * (3.0 if skills.has("evo_finalresonance") else 2.0), 0.0, 0.0, "phase_resonance")
		say("相位连锁爆发！")
	if skills.has("evo_collapse"):
		hurt_area(finish, 125.0, bp("rift") * 2.2, 0.0, 0.0, "phase_rift_collapse")
	if skills.has("evo_finalresonance"):
		hurt_area(finish, 90.0, bp("resonance") * 2.0, 0.0, 0.0, "phase_final_resonance")
	sfx("phase")

func phase_skills(delta: float) -> void:
	if lv("rift") > 0 and ready_timer("rift", 6.0, delta):
		var target = nearest(pos, 260.0)
		if target != null:
			hero_skill_time = 0.34
			skill_fx("rift", target.pos, 58.0 + lv("rift") * 5.0)
			add_zone(target.pos, 58.0 + lv("rift") * 5.0, bp("rift") * 0.45, 2.5, 0.2, 65.0, Color("8b63ff"), "phase_rift")
			if skills.has("evo_network"):
				add_zone(pos + pos.direction_to(target.pos) * 70.0, 42.0, bp("rift") * 0.3, 2.0, 0.2, 45.0, Color("8b63ff"), "phase_rift_network")

# ================= 塞梅尔维斯 =================
const SEM_BLOOD_MAX := 100.0

func semmelweis_skills(delta: float) -> void:
	# Per-target blood gain and rune cooldowns decay independently.
	for uid in sem_bolt_cd.keys():
		sem_bolt_cd[uid] = float(sem_bolt_cd[uid]) - delta
		if float(sem_bolt_cd[uid]) <= 0.0:
			sem_bolt_cd.erase(uid)
	for uid in sem_rune_cd.keys():
		sem_rune_cd[uid] = float(sem_rune_cd[uid]) - delta
		if float(sem_rune_cd[uid]) <= 0.0:
			sem_rune_cd.erase(uid)
	sem_rune_window = maxf(0.0, sem_rune_window - delta)
	if sem_rune_window <= 0.0:
		sem_rune_window = 1.0
		sem_rune_burst = 0
	if sem_domain_time > 0.0:
		sem_domain_time = maxf(0.0, sem_domain_time - delta)
		sem_domain_pulse -= delta
		while sem_domain_pulse <= 0.0 and sem_domain_time > 0.0:
			sem_domain_pulse += _sem_pulse_interval()
			_sem_domain_pulse_hit()
		if sem_domain_time <= 0.0:
			_sem_close_domain()
	elif sem_blood >= SEM_BLOOD_MAX:
		_sem_try_open_domain()
	_sem_update_runes(delta)
	_sem_update_pools(delta)
	_sem_update_aftershocks(delta)

func _sem_try_open_domain() -> void:
	# HP=1 keeps the full blood pool: no death by sacrifice, ever.
	if hp < 2:
		return
	sem_blood = 0.0
	hp -= 1
	sem_sacrifice_hp += 1
	sem_domains_opened += 1
	sem_domain_total = _sem_domain_duration()
	sem_domain_time = sem_domain_total
	hero_skill_time = 0.6
	skill_fx("blood", pos, 96.0, 0.50)
	sem_domain_pulse = 0.0
	sem_domain_kills = 0
	sem_domain_clean = true
	sem_rune_burst = 0
	sem_domain_is_first = not sem_first_domain_done
	sem_first_domain_done = true
	say("血红之域展开")
	sfx("phase")
	# 献血支付：先给一圈收紧的小环 + 一次血色爆闪，和随后展开的领域大环分层。
	# 玩家能看清"这 1 点生命是开域时付出去的"，而不是无故掉血。
	fx.append({"type": "ring", "pos": pos, "radius": 26.0, "life": 0.28, "color": Color("ff4d6d", 0.95)})
	fx.append({"type": "flash", "pos": pos + Vector2(0, -6), "radius": 15.0, "life": 0.22, "color": Color("d92b45", 0.6)})
	vfx_play("hit_spark", pos + Vector2(0, -10), 0.52, 2.0, 0.85, Color("ff6b81"))
	fx.append({"type": "ring", "pos": pos, "radius": _sem_domain_radius(), "life": 0.35, "color": Color("c94b63")})
	vfx_play("blood_nova", pos, clampf(_sem_domain_radius() * 2.0 / 96.0, 0.8, 2.4), 1.1, 0.9, Color("ff8fa3"))

func _sem_domain_duration() -> float:
	var external := 0.0
	if crimson_runner != null:
		external = crimson_runner.domain_duration_bonus()
	return SemRules.domain_duration(lv("red_domain"), external)

func _sem_pulse_interval() -> float:
	return SemRules.pulse_interval(lv("red_domain"))

func _sem_domain_radius() -> float:
	return SemRules.domain_radius(lv("red_domain"), skills.has("evo_broad_rite"), skills.has("evo_high_pulse"), area())

func _sem_pulse_damage() -> float:
	return SemRules.pulse_damage(lv("red_domain"), bp("red_domain"), skills.has("evo_broad_rite"),
		skills.has("evo_high_pulse"), lv("sacrifice"), float(hp), float(max_hp), skills.has("evo_danger_bloom"))

func _sem_low_hp_bonus() -> float:
	# 低生命判定改为缺失生命比例：HP/maxHP ≤ 50%，不再用固定点数。
	return SemRules.low_hp_multiplier(lv("sacrifice"), float(hp), float(max_hp), skills.has("evo_danger_bloom"))

func _sem_domain_pulse_hit() -> void:
	var radius := _sem_domain_radius()
	if crimson_runner != null:
		radius *= crimson_runner.consume_pulse_expansion()
	var amount := _sem_pulse_damage()
	var pulse_hits := 0
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if Vector2(e.pos).distance_to(pos) <= radius + float(e.get("size", 12.0)) / 2.0:
			hit(e, amount, "sem_domain_pulse")
			pulse_hits += 1
	if crimson_runner != null:
		crimson_runner.on_domain_pulse_hit(pulse_hits)
	fx.append({"type": "ring", "pos": pos, "radius": radius, "life": 0.22, "color": Color("d8435c")})

func _sem_close_domain() -> void:
	sem_domain_time = 0.0
	# A victory or death frame must not add a second blast on top of the result.
	if dead:
		return
	var radius := SemRules.finale_radius(lv("finale"), area())
	var amount := SemRules.finale_damage(lv("finale"), bp("finale"), sem_domain_kills, lv("sacrifice"),
		float(hp), float(max_hp), skills.has("evo_danger_bloom"))
	var hits := _sem_blast(pos, radius, amount)
	# 终结爆发分层：内层白热爆闪 → 中层亮环 → 外层暗红扩散环，
	# 与脉冲的细环区分开，玩家一眼能认出"领域收尾"。
	fx.append({"type": "flash", "pos": pos, "radius": radius * 0.62, "life": 0.26, "color": Color("ff5f7a", 0.55)})
	fx.append({"type": "ring", "pos": pos, "radius": radius * 0.55, "life": 0.30, "color": Color("ffd0d8", 0.95)})
	fx.append({"type": "ring", "pos": pos, "radius": radius * 1.12, "life": 0.46, "color": Color("c94b63", 0.55)})
	if skills.has("evo_aftershock_finale"):
		sem_aftershocks.append({"pos": pos, "delay": 0.8, "radius": SemRules.aftershock_radius(radius), "amount": SemRules.aftershock_damage(amount)})
	_sem_domain_recovery(hits)
	# 领域关闭后血液不清零：残余血液凝成 20 点起、按击杀数最多留到 32 点，
	# 下一次领域不用从零开始叠。挑战《猩红循环》的节点经济依赖"每次领域清空"，
	# 所以挑战里维持原规则。
	if crimson_runner == null:
		sem_blood = maxf(sem_blood, SemRules.residual_blood(sem_domain_kills))

func _sem_finale_area_mult() -> float:
	var mult := 1.0
	if lv("finale") >= 2: mult += 0.05
	if lv("finale") >= 4: mult += 0.05
	if lv("finale") >= 8: mult += 0.05
	return mult

func _sem_blast(center: Vector2, radius: float, amount: float) -> int:
	var hits := 0
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if Vector2(e.pos).distance_to(center) > radius + float(e.get("size", 12.0)) / 2.0:
			continue
		var dealt := amount
		if skills.has("evo_execution_feast") or lv("finale") >= 5:
			dealt *= SemRules.finale_target_multiplier(lv("finale"), bool(e.get("elite", false)), bool(e.get("boss", false)),
				float(e.get("hp", 0.0)), float(e.get("max_life", 1.0)), skills.has("evo_execution_feast"))
		hit(e, dealt, "sem_finale")
		hits += 1
	fx.append({"type": "ring", "pos": center, "radius": radius, "life": 0.4, "color": Color("ff5f7a")})
	return hits

func _sem_domain_recovery(blast_hits: int) -> void:
	var plan := SemRules.recovery_plan(lv("sacrifice"), sem_domain_kills, blast_hits, sem_domain_clean,
		sem_domain_is_first, sem_extra_recover_used, skills.has("evo_blood_pact"), skills.has("evo_danger_bloom"))
	if bool(plan.get("extra_used", false)):
		sem_extra_recover_used = true
	var recover := int(plan["heal"])
	if recover > 0:
		# 领域恢复与治疗共用同一份白名单，绝不产血、绝不由血返血。
		heal(recover, "sem_domain_recovery")
	elif int(plan.get("blood_refund", 0)) > 0:
		_sem_add_blood(1.0)

func _sem_update_aftershocks(delta: float) -> void:
	for a in sem_aftershocks:
		a.delay = float(a.delay) - delta
		if float(a.delay) <= 0.0:
			_sem_blast(Vector2(a.pos), float(a.radius), float(a.amount))
			# 余震用更暗的环 + 内收细环，和主爆发区分；两者不叠伤害，只做视觉分层。
			fx.append({"type": "ring", "pos": Vector2(a.pos), "radius": float(a.radius) * 0.72, "life": 0.34, "color": Color("a83246", 0.85)})
			fx.append({"type": "ring", "pos": Vector2(a.pos), "radius": float(a.radius) * 0.30, "life": 0.22, "color": Color("5e1a26", 0.75)})
	sem_aftershocks = sem_aftershocks.filter(func(a): return float(a.delay) > 0.0)

func _sem_rune_cap() -> int:
	return SemRules.rune_cap(lv("spreading"), sem_domain_time > 0.0)

func _sem_rune_interval() -> float:
	return SemRules.rune_interval(lv("spreading"), sem_domain_time > 0.0)

func _sem_rune_radius() -> float:
	var radius := SemRules.rune_radius(lv("spreading"), sem_domain_time > 0.0, area())
	if crimson_runner != null:
		radius *= crimson_runner.rune_radius_multiplier()
	return radius

func _sem_spawn_rune(enemy: Dictionary) -> void:
	if lv("spreading") <= 0:
		return
	if sem_runes.size() >= _sem_rune_cap() or sem_rune_burst >= SemRules.RUNE_BURST_CAP:
		return
	var uid := int(enemy.get("uid", -1))
	if sem_rune_cd.has(uid) and float(sem_rune_cd[uid]) > 0.0:
		return
	sem_rune_cd[uid] = _sem_rune_interval()
	sem_rune_burst += 1
	var amount := SemRules.rune_damage(lv("spreading"), bp("spreading"), sem_domain_time > 0.0)
	amount *= SemRules.resonance_multiplier("rune", lv("spreading"), float(hp), float(max_hp))
	# 落地前先显示术阵符文（六边形 + 三条内刻线），0.45 秒后与伤害环交替。
	fx.append({"type": "rune", "pos": Vector2(enemy.pos), "radius": _sem_rune_radius() * 0.9,
		"life": SemRules.RUNE_DELAY, "color": Color("b8364e"), "spin": randf() * TAU})
	sem_runes.append({"pos": Vector2(enemy.pos), "delay": SemRules.RUNE_DELAY, "radius": _sem_rune_radius(), "amount": amount, "done": false})

func _sem_update_runes(delta: float) -> void:
	for r in sem_runes:
		if bool(r.get("done", false)):
			continue
		r.delay = float(r.delay) - delta
		if float(r.delay) > 0.0:
			continue
		r.done = true
		var radius := float(r.radius)
		var amount := float(r.amount)
		var center := Vector2(r.pos)
		var struck: Array = []
		for e in enemies:
			if float(e.get("hp", 0.0)) <= 0.0:
				continue
			if Vector2(e.pos).distance_to(center) <= radius + float(e.get("size", 12.0)) / 2.0:
				hit(e, amount, "sem_rune")
				struck.append(int(e.get("uid", -1)))
		if lv("spreading") >= 5:
			var extra := _sem_nearest_unstruck(center, radius, struck)
			if not extra.is_empty():
				hit(extra, amount * 0.35, "sem_rune_echo")
		if skills.has("evo_chain_rune"):
			var chain = nearest(center, 220.0)
			if chain != null and not struck.has(int(chain.get("uid", -1))):
				hit(chain, amount * 0.55, "sem_rune_chain")
		if skills.has("evo_blood_pool"):
			sem_pools.append({"pos": center, "time": 1.5, "tick": 0.0, "radius": radius * 0.8, "amount": amount * 0.25, "hits": {}})
		fx.append({"type": "ring", "pos": center, "radius": radius, "life": 0.22, "color": Color("b8364e")})
	sem_runes = sem_runes.filter(func(r): return not bool(r.get("done", false)))

func _sem_nearest_unstruck(center: Vector2, radius: float, struck: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := INF
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if struck.has(int(e.get("uid", -1))):
			continue
		var dist := Vector2(e.pos).distance_to(center)
		if dist <= radius * 1.6 and dist < best_dist:
			best_dist = dist
			best = e
	return best

func _sem_update_pools(delta: float) -> void:
	for p in sem_pools:
		p.time = float(p.time) - delta
		p.tick = float(p.tick) - delta
		if float(p.tick) > 0.0:
			continue
		p.tick = 0.5
		var center := Vector2(p.pos)
		var radius := float(p.radius)
		var hits: Dictionary = p.hits
		for e in enemies:
			if float(e.get("hp", 0.0)) <= 0.0:
				continue
			if Vector2(e.pos).distance_to(center) > radius + float(e.get("size", 12.0)) / 2.0:
				continue
			var uid := int(e.get("uid", -1))
			if int(hits.get(uid, 0)) >= 3:
				continue
			hits[uid] = int(hits.get(uid, 0)) + 1
			hit(e, float(p.amount), "sem_blood_pool")
	sem_pools = sem_pools.filter(func(p): return float(p.time) > 0.0)

func _sem_bolt_landed(enemy: Dictionary, amount: float = 0.0) -> void:
	if hero != "semmelweis":
		return
	if crimson_runner != null:
		crimson_runner.on_bolt_landed(enemy)
	# 领域内飞弹专职铺术阵；领域外靠血溅清群，两套手段不同时叠加。
	if sem_domain_time > 0.0:
		_sem_spawn_rune(enemy)
		return
	_sem_bolt_splash(enemy, amount)
	_sem_spawn_rune(enemy)
	var uid := int(enemy.get("uid", -1))
	if sem_bolt_cd.has(uid) and float(sem_bolt_cd[uid]) > 0.0:
		return
	sem_bolt_cd[uid] = _sem_hit_cd()
	_sem_add_blood(_sem_hit_blood())

## 血溅：命中点 30 px 内的其他敌人承受 35% 飞弹伤害，最多 4 个。
## 这是领域真空期的清群手段，所以不触发连击、不回血，避免雪球。
func _sem_bolt_splash(enemy: Dictionary, amount: float) -> void:
	if amount <= 0.0:
		return
	var center := Vector2(enemy.get("pos", Vector2.ZERO))
	var splash := SemRules.splash_damage(amount)
	var splash_radius := SemRules.splash_radius(lv("spreading"), float(hp), float(max_hp))
	var struck := 0
	for other in enemies:
		if other == enemy or float(other.get("hp", 0.0)) <= 0.0:
			continue
		if Vector2(other.pos).distance_to(center) > splash_radius + float(other.get("size", 12.0)) / 2.0:
			continue
		hit(other, splash, "sem_bolt_splash", false, false)
		struck += 1
		if struck >= 4:
			break
	if struck > 0:
		fx.append({"type": "ring", "pos": center, "radius": splash_radius, "life": 0.16, "color": Color("d8435c")})

func _sem_hit_blood() -> float:
	return SemRules.hit_blood(lv("circulation"), skills.has("evo_fast_cycle"))

func _sem_hit_cd() -> float:
	return SemRules.hit_cooldown(lv("circulation"), skills.has("evo_fast_cycle"))

func _sem_add_blood(value: float) -> void:
	# Blood never accrues while the domain is open, and never from healing.
	if sem_domain_time > 0.0:
		return
	var adjusted := value * SemRules.blood_multiplier(lv("circulation"))
	if crimson_runner != null:
		adjusted = crimson_runner.adjust_blood_gain(adjusted)
	sem_blood = clampf(sem_blood + adjusted, 0.0, SemRules.BLOOD_MAX)

func _sem_on_kill(e: Dictionary) -> void:
	if hero != "semmelweis":
		return
	if sem_domain_time > 0.0:
		sem_domain_kills += 1
		return
	var value := 0.0
	if bool(e.get("boss", false)):
		value = SemRules.kill_blood("boss", lv("circulation"), skills.has("evo_precise_bleed"))
	elif bool(e.get("elite", false)):
		value = SemRules.kill_blood("elite", lv("circulation"), skills.has("evo_precise_bleed"))
	else:
		value = SemRules.kill_blood("normal", lv("circulation"), skills.has("evo_precise_bleed"))
	_sem_add_blood(value)

# ================= 怪物 =================
func spawn(delta: float) -> void:
	if mode_id == "extraction":
		# 撤离模式用 1.2 的战术调度器：阶段压力递增、守点区不刷怪。
		_spawn_extraction_wave(delta)
		return
	spawn_timer -= delta
	var difficulty = ModeRegistry.DIFFICULTIES[difficulty_id]
	var stage = int(time / 300.0) + 1 if mode_id == "infinite" else 1
	var pressure := float(difficulty.pressure)
	if mode_id == "infinite": pressure *= 1.0 + minf(float(stage - 1) * 0.06, 0.6)
	if spawn_timer <= 0.0:
		spawn_timer = maxf(0.35,WAVE_INTERVAL / pressure)
		var count = mini(int((WAVE_BASE + int(time / 20.0) * pressure)),24)
		if mode_id == "challenge" and challenge_id == "trial": count = 1 + challenge_wave
		if mode_id == "challenge" and challenge_id == "phase_dodge" and boss_spawned:
			# Final hunt: ordinary enemies drop to support pressure so they never
			# cover the boss warning lanes.
			count = maxi(1, int(count / 2.0))
		var before_spawn := enemies.size()
		for i in count:
			if mode_id == "challenge" and challenge_id == "crimson_circulation" and boss_spawned:
				var living_adds := 0
				for existing in enemies:
					if not bool(existing.get("boss", false)) and float(existing.get("hp", 0.0)) > 0.0:
						living_adds += 1
				if living_adds >= 6:
					break
			if enemies.size() < 180: spawn_enemy(pick_kind(),pos + Vector2.from_angle(randf()*TAU)*randf_range(340,440))
		if mode_id == "challenge" and challenge_id == "phase_dodge" and not boss_spawned and enemies.size() > before_spawn:
			# Stage roster: hounds first, lancers from 1:00, blockers from 3:00.
			var role := _phase_role_for_time()
			if role != "":
				enemies[-1]["phase_role"] = role
		if flame_runner != null and randf() < 0.35:
			_spawn_flame_special()
		if mode_id == "challenge" and challenge_id == "phase_dodge" and not boss_spawned and randf() < (0.10 if time >= 180.0 else 0.05):
			# Pursuit elites give the player a real target to prioritise.
			var before_elite := enemies.size()
			spawn_elite()
			if enemies.size() > before_elite and time >= 180.0:
				enemies[-1]["phase_role"] = "blocker"
				enemies[-1]["hp"] *= 1.35
				enemies[-1]["max_life"] = enemies[-1]["hp"]
	ring_timer -= delta
	if ring_timer <= 0.0 and mode_id != "challenge":
		ring_timer = RING_INTERVAL / pressure
		var count = mini(16 + int(time / 20.0),40)
		for i in count:
			if enemies.size() < 180: spawn_enemy("grunt",pos + Vector2.from_angle(TAU*i/count)*230.0)
		say("包围潮来袭！")

func _spawn_flame_special() -> void:
	# Flame Calamity roster. Roles are flags on ordinary enemies so the whole
	# spawn/hit/kill pipeline keeps working unchanged. Health uses the same
	# growth curve as spawn_enemy so the numbers stay on the existing scale.
	var at: Vector2 = pos + Vector2.from_angle(randf() * TAU) * randf_range(340.0, 440.0)
	var growth := 1.0 + minf(time / 180.0, 3.0)
	var base_hp := 12.0 * growth * float(ModeRegistry.DIFFICULTIES[difficulty_id].hp)
	var before := enemies.size()
	var roll := randf()
	if time < 180.0 or roll < 0.40:
		# Design 3.4 holds the ash swarm at eight live units; once the group is
		# full the same slot spawns a plain runner so pressure continues without
		# silently breaking the cap.
		if flame_runner != null and flame_runner.swarm_alive() >= int(ChallengeSkills.FLAME_TUNING.swarm_cap):
			spawn_enemy("runner", at)
			return
		spawn_enemy("runner", at)
		if enemies.size() <= before: return
		var swarm = enemies[-1]
		swarm["flame_role"] = "swarm"
		swarm.hp = base_hp * 0.6; swarm.max_life = swarm.hp
		swarm.speed *= 1.25
		return
	if roll < 0.68:
		spawn_enemy("tank", at)
		if enemies.size() <= before: return
		var devourer = enemies[-1]
		devourer["flame_role"] = "devourer"
		devourer["elite"] = true
		devourer.hp = base_hp * 3.0; devourer.max_life = devourer.hp
		devourer["devour_count"] = 0
		devourer["devour_timer"] = 5.0
		devourer["overload_time"] = 0.0
		return
	if roll < 0.88:
		spawn_enemy("tank", at)
		if enemies.size() <= before: return
		var extinguisher = enemies[-1]
		extinguisher["flame_role"] = "extinguisher"
		extinguisher["elite"] = true
		extinguisher.hp = base_hp * 2.4; extinguisher.max_life = extinguisher.hp
		extinguisher["extinguish_target"] = -1
		extinguisher["extinguish_progress"] = 0.0
		return
	spawn_enemy("runner", at)
	if enemies.size() <= before: return
	var burster = enemies[-1]
	burster["flame_role"] = "burster"
	burster.hp = base_hp * 1.8; burster.max_life = burster.hp

func pick_kind() -> String:
	var weights: Dictionary = {}
	var total := 0
	var stage := int(time / 300.0) + 1 if mode_id == "infinite" else 1
	for kind_id in Data.KINDS:
		# 1.2 具名敌人带 modes 门槛：只在声明过的模式里参与刷怪，
		# 否则「追踪无人机」会漏进常规/无尽关卡。撤离模式不用这个池子，
		# 它的波次由 EncounterDirector 按 ROSTER 点名生成。
		var allowed_modes: Array = Data.KINDS[kind_id].get("modes", [])
		if mode_id == "extraction" and allowed_modes.is_empty(): continue
		if not allowed_modes.is_empty() and not allowed_modes.has(mode_id): continue
		if time < Data.KINDS[kind_id].from: continue
		var weight := int(Data.KINDS[kind_id].weight)
		if mode_id == "infinite" and stage > 1:
			if kind_id in ["shooter", "tank", "dasher"]:
				weight = maxi(1, int(ceil(float(weight) * (1.0 + 0.12 * float(stage - 1)))))
			elif kind_id == "grunt":
				weight = maxi(2, int(floor(float(weight) / (1.0 + 0.08 * float(stage - 1)))) )
		weights[kind_id] = weight
		total += weight
	if total <= 0: return "grunt"
	var roll := randi() % total
	for kind_id in weights:
		roll -= int(weights[kind_id])
		if roll < 0: return str(kind_id)
	return "grunt"

func spawn_enemy(kind: String, at: Vector2, force_elite: bool = false, forced_elite_type: String = "") -> void:
	var p = at.clamp(Vector2.ZERO, MAP.size)
	# 布局层存在时要先把落点从墙里吸出来，否则新单位会卡在墙内（MAP-011）。
	p = MapLayout.snap_to_open(world_map, p, 12.0)
	if p.distance_to(pos) < 180:
		p = MapLayout.snap_to_open(world_map, (pos * 2.0 - at).clamp(Vector2.ZERO, MAP.size), 12.0)
	if p.distance_to(pos) < 180:
		return
	var data = Data.KINDS[kind]
	var infinite_stage := int(time / 300.0) + 1 if mode_id == "infinite" else 1
	var elite_chance := 0.025 if mode_id == "survival" else 0.035
	if mode_id == "infinite": elite_chance = 0.025 + minf(float(infinite_stage - 1) * 0.012, 0.12)
	var elite = force_elite or (time > 45 and randf() < elite_chance)
	var difficulty = ModeRegistry.DIFFICULTIES[difficulty_id]
	var growth = 1.0 + minf(time / 180.0, 3.0) + (minf(pow(maxf(time-600.0,0.0)/900.0,1.2),3.0) if mode_id == "infinite" else 0.0)
	var elite_multiplier := 2.0 if force_elite else (3.0 if elite else 1.0)
	var life = 12.0 * data.hp * growth * float(difficulty.hp) * elite_multiplier
	next_uid += 1
	var elite_type: String = forced_elite_type if force_elite and forced_elite_type != "" else (str(Catalog.ELITES.keys().pick_random()) if elite else "")
	enemies.append({"uid": next_uid, "kind": kind, "pos": p, "hp": life, "max_life": life, "elite": elite,
		"speed": data.speed + minf(time * 0.06, 28.0), "size": data.size * (1.5 if elite else 1.0),
		"blade_cd": 0.0, "seen": false, "aim": Vector2.ZERO, "timer": 0.0, "state": 0,
		"slow": 0.0, "slow_time": 0.0, "slow_source": "", "stun": 0.0, "stun_source": "", "elite_type": elite_type, "boss": false,
		"boss_phase": 1, "boss_timer": 2.0, "shield_time": 0.0, "shield_hp": 0.0, "devoured_xp": 0, "burn_time":0.0, "combo_cd":0.0, "orbit_cd":0.0, "prism_cd":0.0, "rift_cd":0.0, "electro_cd":0.0, "stasis_cd":0.0, "maintenance_stamp":-99.0, "hunt_echo_cd":0.0, "cooperative_mark_time":0.0, "cooperative_mark_cd":0.0, "taunt_pos":Vector2.ZERO, "taunt_uid":"", "taunt_time":0.0, "taunt_attack_cd":0.0})
	var encountered: Array = profile.get("codex", {}).get("enemies_encountered", [])
	if not encountered.has(kind):
		encountered.append(kind)
		profile.codex.enemies_encountered = encountered
		_save_profile_checked()
	if elite:
		var elite_encountered: Array = profile.get("codex", {}).get("elites_encountered", [])
		if not elite_encountered.has(elite_type):
			elite_encountered.append(elite_type)
			profile.codex.elites_encountered = elite_encountered
			_save_profile_checked()

func spawn_fixed_entity(kind: String, at: Vector2, size: float = 26.0) -> Dictionary:
	# Stationary objective entity: no distance guard, no elite roll, no codex
	# entry. Used by challenge runners for seeds and anchors.
	if not Data.KINDS.has(kind):
		return {}
	var p: Vector2 = at.clamp(Vector2.ZERO, MAP.size)
	p = MapLayout.snap_to_open(world_map, p, 12.0)
	var data = Data.KINDS[kind]
	next_uid += 1
	var entity := {"uid": next_uid, "kind": kind, "pos": p, "hp": 12.0, "max_life": 12.0, "elite": false,
		"speed": 0.0, "size": size, "blade_cd": 0.0, "seen": false, "aim": Vector2.ZERO, "timer": 0.0, "state": 0,
		"slow": 0.0, "slow_time": 0.0, "slow_source": "", "stun": 0.0, "stun_source": "", "elite_type": "", "boss": false,
		"boss_phase": 1, "boss_timer": 2.0, "shield_time": 0.0, "shield_hp": 0.0, "devoured_xp": 0, "burn_time":0.0,
		"combo_cd":0.0, "orbit_cd":0.0, "prism_cd":0.0, "rift_cd":0.0, "electro_cd":0.0, "stasis_cd":0.0,
		"maintenance_stamp":-99.0, "hunt_echo_cd":0.0, "cooperative_mark_time":0.0, "cooperative_mark_cd":0.0,
		"taunt_pos":Vector2.ZERO, "taunt_uid":"", "taunt_time":0.0, "taunt_attack_cd":0.0, "fixed": true}
	enemies.append(entity)
	return entity

## Boss 的增援与投影复制：都走同一个入口，假身额外降到 35% 生命并带 `decoy` 标记，
## 绘制时用空心弧区分，保证"真身有核心光点、假身没有"这条线索成立。
func _spawn_boss_adds(boss: Dictionary, count: int, kind: String, decoy: bool) -> void:
	for index in range(maxi(count, 0)):
		if enemies.size() >= 26:
			break
		var angle := TAU * float(index) / float(maxi(count, 1))
		var at: Vector2 = Vector2(boss["pos"]) + Vector2.from_angle(angle) * 96.0
		var before := enemies.size()
		spawn_enemy(kind, at)
		if enemies.size() <= before:
			continue
		var unit: Dictionary = enemies[-1]
		if decoy:
			unit["decoy"] = true
			unit["hp"] = maxf(float(unit["hp"]) * 0.35, 1.0)
			unit["max_life"] = float(unit["hp"])
			unit["size"] = float(unit["size"]) * 1.2
			unit["speed"] = float(unit["speed"]) * 0.8
		else:
			unit["boss_add"] = true


func _build_boss_attack_spec(boss_map: String, phase: int, toward: Vector2, weak_nodes: int) -> Array:
	var spec: Array = []
	if boss_map == "industrial":
		var lanes := maxi(2, (3 if phase < 3 else 5) - (2 - weak_nodes))
		for i in lanes:
			var angle := toward.angle() + (float(i) - float(lanes - 1) / 2.0) * 0.32
			spec.append({"direction": Vector2.from_angle(angle), "speed": 170.0, "life": 2.8, "damage": 1})
	elif boss_map == "wastes":
		var lanes := maxi(3, 7 - (2 - weak_nodes) * 2)
		for i in lanes:
			var angle := toward.angle() + (float(i) - float(lanes - 1) / 2.0) * 0.20
			spec.append({"direction": Vector2.from_angle(angle), "speed": 115.0 + phase * 18.0, "life": 3.0, "damage": 1})
	else:
		var axes := 2 if weak_nodes >= 2 else 1
		for i in axes:
			var axis := toward.angle() + (PI / 2.0 if i == 0 else -PI / 2.0)
			for j in 4:
				var angle := axis + (float(j) - 1.5) * 0.12
				spec.append({"direction": Vector2.from_angle(angle), "speed": 150.0, "life": 3.0, "damage": 1})
	return spec


func update_delayed_zones(delta: float) -> void:
	var alive: Array = []
	for zone in delayed_zones:
		zone["warn"] = float(zone.get("warn", 0.0)) - delta
		if float(zone.warn) <= 0.0 and not bool(zone.get("detonated", false)):
			zone["detonated"] = true
			var center := Vector2(zone.pos)
			var radius := float(zone.get("radius", 50.0))
			if pos.distance_to(center) <= radius + 8.0:
				hurt_player(int(zone.get("damage", 1)), "boss_zone")
			fx.append({"type":"ring", "pos": center, "radius": radius, "life": 0.30, "color": Color(str(zone.get("color", "b07cff")))})
			zone["life"] = 0.35
		if bool(zone.get("detonated", false)):
			zone["life"] = float(zone.get("life", 0.35)) - delta
			if float(zone.life) <= 0.0:
				continue
		alive.append(zone)
	delayed_zones = alive

func update_boss_volleys(delta: float) -> void:
	if boss_volley_queue.is_empty():
		return
	var alive: Array = []
	for entry in boss_volley_queue:
		entry["delay"] = float(entry.get("delay", 0.0)) - delta
		if float(entry.delay) > 0.0:
			alive.append(entry)
			continue
		var spec: Dictionary = entry.get("spec", {})
		var origin: Vector2 = Vector2(entry.get("origin", pos))
		enemy_shots.append({
			"pos": origin,
			"vel": Vector2(spec.get("direction", Vector2.DOWN)) * float(spec.get("speed", 200.0)),
			"life": float(spec.get("life", 1.5)),
			"damage": int(spec.get("damage", 1)),
			"attack_id": str(entry.get("attack_id", "")),
			"source_id": "boss_attack"
		})
	boss_volley_queue = alive

func _hunter_spec(phase: int, toward: Vector2) -> Array:
	var spec: Array = []
	var aim := toward.normalized()
	if aim.length() < 0.1:
		aim = Vector2.DOWN
	var angle := aim.angle()
	if phase == 1:
		# 追猎: a single charge alternates with a readable fan slash.
		if int(phase_dodge_state.get("attack_seq", 0)) % 2 == 0:
			spec.append({"direction": aim, "speed": 300.0, "life": 1.2, "damage": 1})
		else:
			for i in 3:
				spec.append({"direction": Vector2.from_angle(angle + (float(i) - 1.0) * 0.20), "speed": 200.0, "life": 1.5, "damage": 1})
	elif phase == 2:
		# 封锁: charge plus two delayed rifts that leave a gap to walk through.
		spec.append({"direction": aim, "speed": 300.0, "life": 1.2, "damage": 1})
		for i in 2:
			var offset := Vector2.from_angle(angle + (0.55 if i == 0 else -0.55)) * 150.0
			spec.append({"kind":"zone", "pos": pos + offset, "radius": 56.0, "warn": 0.85, "damage": 1, "color":"b07cff"})
		for i in 2:
			spec.append({"direction": Vector2.from_angle(angle + (float(i) - 0.5) * 0.30), "speed": 210.0, "life": 1.4, "damage": 1})
	else:
		# 终结: charge plus a second volley with its own separate warning.
		spec.append({"direction": aim, "speed": 320.0, "life": 1.1, "damage": 1})
		spec.append({"kind":"zone", "pos": pos + Vector2.from_angle(angle + 0.7) * 140.0, "radius": 52.0, "warn": 0.80, "damage": 1, "color":"b07cff"})
		for i in 3:
			spec.append({"kind":"volley", "delay": 0.50, "direction": Vector2.from_angle(angle + (float(i) - 1.0) * 0.24), "speed": 230.0, "life": 1.3, "damage": 1})
	return spec

func _ember_heart_spec(phase: int, toward: Vector2) -> Array:
	var spec: Array = []
	var aim := toward.normalized()
	if aim.length() < 0.1:
		aim = Vector2.DOWN
	var angle := aim.angle()
	# 余烬苏醒: one telegraphed column plus a fan of flame.
	spec.append({"kind":"zone", "pos": pos + aim * 90.0, "radius": 54.0, "warn": 1.00, "damage": 1, "color":"ff9c45"})
	var lanes := 5 if phase == 1 else (6 if phase == 2 else 7)
	for i in lanes:
		spec.append({"direction": Vector2.from_angle(angle + (float(i) - float(lanes - 1) * 0.5) * 0.18), "speed": 110.0 + 15.0 * float(phase), "life": 3.0, "damage": 1})
	if phase >= 2:
		# 熔流扩张: linked patches that travel along the boss facing, never on
		# the player's feet.
		for i in 3:
			spec.append({"kind":"zone", "pos": pos + aim * (110.0 + 70.0 * float(i)), "radius": 46.0, "warn": 1.20 + 0.15 * float(i), "damage": 1, "color":"c9642e"})
	if phase >= 3:
		# 核心过载: a slow, large delayed burst with its own countdown ring.
		spec.append({"kind":"zone", "pos": pos, "radius": 70.0, "warn": 1.35, "damage": 1, "color":"ffb03a"})
	return spec

func _phase_role_for_time() -> String:
	if time < 60.0:
		return "hound"
	if time < 180.0:
		return "hound" if randf() < 0.62 else "lancer"
	if time < 390.0:
		var roll := randf()
		return "hound" if roll < 0.48 else ("lancer" if roll < 0.84 else "hound")
	return "hound" if randf() < 0.55 else "lancer"

func _update_phase_enemy(e: Dictionary, delta: float, step: float, toward: Vector2, distance: float, storm_speed: float) -> void:
	var role := str(e.get("phase_role", ""))
	e.timer -= delta
	match role:
		"hound":
			# 锁定猎犬: lock a lane, then commit to a straight dash.
			if int(e.state) == 0:
				e.pos += toward * e.speed * step * storm_speed
				if distance < 240.0 and float(e.timer) <= 0.0:
					e.state = 1
					e.timer = 0.9
					e.aim = toward
					fx.append({"type":"beam", "pos": e.pos, "to": e.pos + e.aim * 280.0, "width": 5.0, "life": 0.9, "color": Color("b07cff")})
			elif int(e.state) == 1:
				if float(e.timer) <= 0.0:
					e.state = 2
					e.timer = 0.34
			elif int(e.state) == 2:
				e.pos += e.aim * 300.0 * step * storm_speed
				if distance < e.size + 16.0:
					hurt_player(1, "hound_dash")
				if float(e.timer) <= 0.0:
					e.state = 3
					e.timer = 1.4
			else:
				if float(e.timer) <= 0.0:
					e.state = 0
					e.timer = 0.0
		"lancer":
			# 裂隙射手: hold a ray, then fire a straight line.
			if int(e.state) == 0:
				e.pos += toward * e.speed * step * storm_speed
				if distance < 300.0 and float(e.timer) <= 0.0:
					e.state = 1
					e.timer = 1.0
					e.aim = toward
					fx.append({"type":"beam", "pos": e.pos, "to": e.pos + e.aim * 340.0, "width": 4.0, "life": 1.0, "color": Color("8fe3ff")})
			else:
				if float(e.timer) <= 0.0:
					enemy_shots.append({"pos": e.pos, "vel": e.aim * 170.0, "life": 2.4, "damage": 1})
					e.state = 0
					e.timer = 2.4
		"blocker":
			# 封锁者: telegraph two pockets, then expose itself.
			if int(e.state) == 0:
				e.pos += toward * e.speed * step * storm_speed * 0.6
				if distance < 320.0 and float(e.timer) <= 0.0:
					e.state = 1
					e.timer = 1.0
					for i in 2:
						delayed_zones.append({"pos": pos + Vector2.from_angle(randf() * TAU) * 80.0, "radius": 46.0, "warn": 0.85, "warn_total": 0.85, "damage": 1, "life": 0.4, "color": "b07cff", "detonated": false})
			else:
				if float(e.timer) <= 0.0:
					e.state = 0
					e.timer = 4.5

func update_enemies(delta: float) -> void:
	for e in enemies:
		# 记录本帧起点：墙体寻路要按"这一帧实际走了多远"重定向，见 _apply_world_nav。
		e["nav_from"] = e.pos
		if float(e.get("hp", 0.0)) <= 0.0:
			continue
		if bool(e.get("fixed", false)):
			continue
		e.blade_cd -= delta
		if e.slow_time > 0.0:
			var slow_elapsed := minf(delta, float(e.slow_time))
			var slow_source := str(e.get("slow_source", "unclassified"))
			control_by_source[slow_source] = float(control_by_source.get(slow_source, 0.0)) + slow_elapsed
		e.slow_time = maxf(0.0, float(e.slow_time) - delta)
		for cd_key in ["combo_cd","orbit_cd","prism_cd","rift_cd","electro_cd","stasis_cd","hunt_echo_cd","cooperative_mark_cd"]:
			e[cd_key] = maxf(0.0,float(e.get(cd_key,0.0))-delta)
		e.burn_time = maxf(0.0,float(e.get("burn_time",0.0))-delta)
		e.cooperative_mark_time = maxf(0.0, float(e.get("cooperative_mark_time", 0.0)) - delta)
		if float(e.get("mist_time", 0.0)) > 0.0:
			e["mist_time"] = maxf(0.0, float(e.get("mist_time", 0.0)) - delta)
		e.shield_time = maxf(0.0,float(e.get("shield_time",0.0))-delta)
		if e.shield_time <= 0.0: e.shield_hp = 0.0
		if e.stun > 0.0:
			var stun_elapsed := minf(delta, float(e.stun))
			var stun_source := str(e.get("stun_source", "unclassified"))
			control_by_source[stun_source] = float(control_by_source.get(stun_source, 0.0)) + stun_elapsed
			e.stun = maxf(0.0, float(e.stun) - delta)
			continue
		var factor = 1.0 - e.slow if e.slow_time > 0 else 1.0
		var step = delta * factor
		var storm_speed := 1.15 if storm_active and e.pos.distance_to(event_pos) < 180.0 else 1.0
		var taunted := not bool(e.get("boss", false)) and not bool(e.get("elite", false)) and float(e.get("taunt_time", 0.0)) > 0.0
		if taunted:
			e["taunt_time"] = maxf(0.0, float(e.taunt_time) - delta)
			if float(e.taunt_time) <= 0.0:
				taunted = false
		var target_pos: Vector2 = e.get("taunt_pos", pos) if taunted else pos
		if mode_id == "challenge" and challenge_id == "crimson_circulation" and crimson_runner != null and not taunted and not bool(e.get("elite", false)) and not bool(e.get("boss", false)):
			var node_target: Vector2 = crimson_runner.target_position_for_enemy(e)
			if node_target.x >= 0.0 and node_target.y >= 0.0:
				target_pos = node_target
		var distance = e.pos.distance_to(target_pos)
		var toward = e.pos.direction_to(target_pos)
		if e.get("boss",false):
			# 1.2 主题 Boss 的窗口计时：暴露期是输出窗口，重启期是减伤期。
			if float(e.get("boss_expose_time", 0.0)) > 0.0:
				e.boss_expose_time = maxf(float(e.boss_expose_time) - delta, 0.0)
			if float(e.get("boss_reboot_time", 0.0)) > 0.0:
				e.boss_reboot_time = maxf(float(e.boss_reboot_time) - delta, 0.0)
			var high_cut := 0.70 if (mode_id == "challenge" and challenge_id in ["phase_dodge","flame_calamity"]) else 0.68
			var low_cut := 0.35 if (mode_id == "challenge" and challenge_id in ["phase_dodge","flame_calamity"]) else 0.32
			var phase = 1 if e.hp > e.max_life*high_cut else (2 if e.hp > e.max_life*low_cut else 3)
			if phase != e.boss_phase:
				if int(e.boss_phase) > 0:
					var phase_key := str(int(e.boss_phase))
					boss_phase_times[phase_key] = float(boss_phase_times.get(phase_key, 0.0)) + maxf(0.0, time - float(e.get("boss_phase_started_at", time)))
				e.boss_phase = phase; e.boss_phase_started_at = time; say("Boss 阶段 %d：%s" % [phase,e.boss_name]); e.boss_timer = 1.8
				e.boss_warning = false
				e.boss_attack_spec = []
			var phase_exposed := mode_id == "challenge" and challenge_id == "phase_dodge" and int(phase_dodge_state.get("exposed_uid", -1)) == int(e.get("uid", -2)) and float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0
			if phase_exposed and not bool(e.get("boss_warning", false)):
				e.boss_timer = maxf(float(e.boss_timer), 1.2)
			else:
				e.boss_timer -= delta
			e.pos += toward * e.speed * step * storm_speed * 0.28
			if mode_id == "challenge" and challenge_id == "crimson_circulation":
				e.boss_warning = false
				e.boss_attack_spec = []
				e.boss_timer = 2.0
			elif e.boss_timer <= 1.15 and not e.get("boss_warning",false):
				e.boss_warning = true
				e.boss_attack_origin = e.pos
				e.boss_attack_weak_nodes = int(e.get("weak_nodes", 0))
				e.boss_attack_seq = int(e.get("boss_attack_seq", 0)) + 1
				e.boss_attack_id = "%s-%d" % [str(e.uid), int(e.boss_attack_seq)]
				e.boss_attack_started_at = time
				if mode_id == "challenge" and challenge_id == "phase_dodge":
					e.boss_attack_spec = _hunter_spec(phase, toward)
				elif mode_id == "challenge" and challenge_id == "flame_calamity":
					e.boss_attack_spec = _ember_heart_spec(phase, toward)
				elif str(e.get("boss_id", "")) != "":
					# 1.2 主题 Boss：三机制按攻击序号轮转，预警窗口由 zone 的 warn 承载。
					e.boss_attack_spec = BossProfiles.build_spec(str(e.boss_id), phase, toward,
						int(e.boss_attack_weak_nodes), Vector2(e.boss_attack_origin), pos, int(e.get("boss_attack_seq", 0)))
				else:
					e.boss_attack_spec = _build_boss_attack_spec(map_id, phase, toward, e.boss_attack_weak_nodes)
			if e.boss_timer <= 0.0:
				e.boss_warning = false
				# 给绘制层一个「刚打出去」的时刻：A 帧前扑、冲击环都从这一刻开始计。
				e.boss_release_at = time
				for shot_spec in e.get("boss_attack_spec", []):
					var spec_kind := str(shot_spec.get("kind", "shot"))
					if spec_kind == "zone":
						delayed_zones.append({
							"pos": Vector2(shot_spec.get("pos", e.boss_attack_origin)),
							"radius": float(shot_spec.get("radius", 50.0)),
							"warn": float(shot_spec.get("warn", 1.0)),
							"warn_total": float(shot_spec.get("warn", 1.0)),
							"damage": int(shot_spec.get("damage", 1)),
							"life": 0.40,
							"color": str(shot_spec.get("color", "b07cff")),
							"detonated": false
						})
					elif spec_kind == "volley":
						boss_volley_queue.append({
							"delay": float(shot_spec.get("delay", 0.5)),
							"spec": shot_spec,
							"attack_id": str(e.boss_attack_id) + "-b",
							"origin": Vector2(e.boss_attack_origin)
						})
					elif spec_kind == "adds":
						_spawn_boss_adds(e, int(shot_spec.get("count", 1)), str(shot_spec.get("kind_id", "looter")), false)
					elif spec_kind == "decoy":
						_spawn_boss_adds(e, int(shot_spec.get("count", 1)), str(shot_spec.get("kind_id", "looter")), true)
					else:
						enemy_shots.append({"pos":e.boss_attack_origin,"vel":shot_spec.direction * shot_spec.speed,"life":shot_spec.life,"damage":shot_spec.damage,"attack_id":e.boss_attack_id,"source_id":"boss_attack"})
				e.boss_attack_spec = []
				var boss_id_now := str(e.get("boss_id", ""))
				if boss_id_now != "":
					# 攻击结束才是输出窗口/重启期的起点：先判定，再排下一次攻击。
					var effect := BossProfiles.on_attack_end(boss_id_now, phase, int(e.get("boss_attack_seq", 0)), int(e.get("weak_nodes", 0)))
					if float(effect["expose"]) > 0.0:
						e.boss_expose_time = float(effect["expose"])
					if float(effect["reboot"]) > 0.0:
						e.boss_reboot_time = float(effect["reboot"])
					if str(effect["label"]) != "":
						say(str(effect["label"]))
					e.boss_timer = BossProfiles.attack_interval(boss_id_now, phase)
				else:
					e.boss_timer = (4.8 if phase == 1 else 3.9 if phase == 2 else 3.0) if map_id != "wastes" else (5.0 if phase == 1 else 3.8 if phase == 2 else 2.9)
			if distance < e.size/2+10: hurt_player(2, "boss_contact")
			continue
		if e.elite:
			match str(e.get("elite_type","")):
				"guardian":
					e.timer -= delta
					if e.timer <= 0.0:
						e.timer = 6.0
						for other in enemies:
							if other != e and other.pos.distance_to(e.pos) < 130.0:
								other.shield_hp = maxf(float(other.get("shield_hp", 0.0)), float(other.max_life) * 0.20)
								other.shield_time = 3.0
				"hunter":
					e.timer -= delta
					if e.state == 0 and e.timer <= 0.0 and distance < 260.0:
						e.state = 1; e.timer = 1.0; e.aim = toward; say("猎杀精英锁定了你！")
						fx.append({"type":"beam", "pos":e.pos, "to":e.pos + e.aim * 300.0, "width":5.0, "life":1.0})
					elif e.state == 1 and e.timer <= 0.0:
						e.state = 2; e.timer = 0.8
					elif e.state == 2:
						e.pos += e.aim * 260.0 * step * storm_speed
						if e.timer <= 0.0: e.state = 3; e.timer = 1.2
					elif e.state == 3 and e.timer <= 0.0:
						e.state = 0; e.timer = 5.0
				"devourer":
					e.timer -= delta
					if e.timer <= 0.0:
						e.timer = 5.0
						var eaten := 0
						for gem in gems:
							if eaten >= 3: break
							if gem.value > 0 and gem.pos.distance_to(e.pos) < 90.0:
								e.devoured_xp += gem.value; gem.value = 0; eaten += 1
				"mirror":
					e.timer -= delta
					if e.state == 0 and e.timer <= 0.0:
						e.state = 1; e.timer = 1.0; e.aim = last_attack_direction if last_attack_direction.length() > 0.1 else toward
						fx.append({"type":"beam", "pos":e.pos, "to":e.pos + e.aim * 300.0, "width":5.0, "life":1.0})
					elif e.state == 1 and e.timer <= 0.0:
						enemy_shots.append({"pos":e.pos,"vel":e.aim*145.0,"life":2.5,"damage":1}); e.state = 0; e.timer = 6.0
				"disruptor":
					e.timer -= delta
					if e.state == 0 and e.timer <= 0.0:
						e.state = 1; e.timer = 1.2; e.aim = pos
						fx.append({"type":"ring", "pos":e.aim, "radius":75.0, "life":1.2, "color":Color("ff875d")})
					elif e.state == 1 and e.timer <= 0.0:
						enemy_shots.append({"type":"disruptor_zone", "pos":e.aim, "vel":Vector2.ZERO, "life":2.0, "radius":75.0, "tick":0.1, "damage":1}); e.state = 2; e.timer = 2.0
					elif e.state == 2 and e.timer <= 0.0:
						e.state = 0; e.timer = 2.8
		if taunted:
			e.pos += toward * e.speed * step * storm_speed
		elif str(e.get("phase_role", "")) != "":
			_update_phase_enemy(e, delta, step, toward, distance, storm_speed)
		else:
			match e.kind:
				"shooter":
					# 1.2 反侦察模块：降低普通巡逻敌人（shooter）的发现距离。
					var detect_range := 230.0
					if _relic_1_2_held("anti_recon") and not bool(e.get("elite", false)) and not bool(e.get("boss", false)):
						var ar_value := _relic_1_2_value("anti_recon")
						if ar_value <= 0.0: ar_value = float(Relics1_2.DEFINITIONS["anti_recon"].get("first", 0.15))
						detect_range *= 1.0 - minf(ar_value, float(Relics1_2.DEFINITIONS["anti_recon"].get("max_reduce", 0.25)))
					if not e.seen and distance < detect_range:
						e.seen = true; e.aim = toward; e.timer = 1.5
						# 锁定圈比实际瞄准线早 1.5 秒出现，给玩家反应时间。
						vfx_throttle("lock_on_reticle", Vector2(e.pos), 0.35, 0.85, 1.0)
					if e.seen:
						e.timer -= step
						if e.timer <= 0:
							e.timer = maxf(4.5-time/400.0,3.0); enemy_shots.append({"pos":e.pos,"vel":e.aim*130.0,"life":3.5,"damage":1})
					else: e.pos += toward*e.speed*step*storm_speed
				"dasher":
					e.timer -= step
					if e.state == 0:
						e.pos += toward*e.speed*step*storm_speed
						if distance < 150 and e.timer <= 0: e.state=1; e.timer=0.7; e.aim=toward
					elif e.state == 1:
						if e.timer <= 0: e.state=2; e.timer=0.55
					else:
						e.pos += e.aim*330.0*step*storm_speed
						if e.timer <= 0: e.state=0; e.timer=2.0
				# --- 1.2 六个具名敌人（WP4）：只靠「压上来」区分不开，各给一条最小机制 ---
				"tracking_drone":
					# 无人机不正面扑：远距离沿切线绕，贴近才压。盘旋感来自切线分量，
					# 不需要额外状态机，也不会因为引入状态影响它被猎印后的仇恨。
					if distance > 130.0:
						var tangent: Vector2 = (toward as Vector2).orthogonal()
						e.pos += (toward * 0.58 + tangent * 0.42) * e.speed * step * storm_speed
					else:
						e.pos += toward * e.speed * step * storm_speed
				"armored_guard":
					# 装甲守卫：最慢、最硬的直线推进。重踏只作方位提示，
					# 优先级 3 + throttle 0.12，绝不会挤掉受击音。
					e.pos += toward * e.speed * step * storm_speed
					if not bool(e.get("elite", false)):
						sfx("foe_guard_step")
				"bomber":
					# 自爆机械体：冲到 52 px 内起爆，1.2 秒引信（红圈=可躲窗口）。
					e.timer -= step
					if e.state == 0:
						e.pos += toward * e.speed * step * storm_speed
						if distance < 52.0 and e.timer <= 0.0:
							e.state = 1; e.timer = 1.2
							sfx("foe_bomber_arm")
							fx.append({"type":"ring", "pos":e.pos, "radius":52.0, "life":1.2, "color":Color("ff7a4d")})
					elif e.state == 1:
						e.pos += toward * e.speed * 0.30 * step * storm_speed
						if e.timer <= 0.0:
							e.state = 2
							sfx("foe_bomber_detonate")
							fx.append({"type":"flash", "pos":e.pos, "radius":58.0, "life":0.30, "color":Color("ff8a3d")})
							if pos.distance_to(e.pos) <= 58.0:
								hurt_player(2, "bomber_detonate")
							e.hp = 0.0
					else:
						e.hp = 0.0
				"jammer":
					# 干扰者：站到 300 px 外投放一块干扰区，复用 1.1 精英「disruptor」
					# 的 disruptor_zone 弹体（已有绘制与 tick 伤害），不另造一套。
					e.timer -= step
					if e.state == 0:
						e.pos += toward * e.speed * step * storm_speed
						if e.timer <= 0.0 and distance < 320.0:
							e.state = 1; e.timer = 1.0; e.aim = pos
							sfx("foe_jammer_cast")
							fx.append({"type":"ring", "pos":e.aim, "radius":80.0, "life":1.0, "color":Color("b07cff")})
					elif e.state == 1:
						if e.timer <= 0.0:
							enemy_shots.append({"type":"disruptor_zone", "pos":e.aim, "vel":Vector2.ZERO, "life":2.0, "radius":80.0, "tick":0.1, "damage":1})
							e.state = 0; e.timer = 5.0
				"signal_summoner":
					# 信号召唤者：站桩不动，每 4 秒拉一架无人机进场。
					# 召唤上限由 enemies.size() < 160 兜底，避免后期刷成一片。
					e.timer -= step
					if e.timer <= 0.0:
						e.timer = 4.0
						sfx("foe_summoner_chant")
						fx.append({"type":"ring", "pos":e.pos, "radius":40.0, "life":0.5, "color":Color("4dd0a8")})
						if enemies.size() < 160:
							spawn_enemy("tracking_drone", e.pos + Vector2.from_angle(randf() * TAU) * 46.0)
				"looter":
					# 物资掠夺者：抢最近的掉落经验就往外跑，抢到会掉一颗自己的。
					e.timer -= step
					if e.timer <= 0.0:
						e.timer = 2.0
						for gem in gems:
							if int(gem.get("value", 0)) > 0 and gem.pos.distance_to(e.pos) < 90.0:
								gem.value = 0
								sfx("foe_looter_grab")
								say("物资掠夺者抢走了一颗经验！")
								break
					var flee: Vector2 = e.pos.direction_to(pos) * -1.0 if distance < 90.0 else (toward as Vector2)
					e.pos += flee * e.speed * step * storm_speed
				_:
					e.pos += toward*e.speed*step*storm_speed
		e.pos = e.pos.clamp(Vector2.ZERO,MAP.size)
		if taunted:
			e["taunt_attack_cd"] = maxf(0.0, float(e.get("taunt_attack_cd", 0.0)) - delta)
			var guardian_targets = turrets.filter(func(unit): return unit.kind == "guardian" and str(unit.get("uid", "")) == str(e.get("taunt_uid", "")) and unit.life > 0.0)
			if not guardian_targets.is_empty() and e.pos.distance_to(target_pos) < 26.0 and float(e.taunt_attack_cd) <= 0.0:
				var guardian = guardian_targets[0]
				var incoming := float(Data.KINDS[e.kind].hit)
				if float(guardian.get("shield_hp", 0.0)) > 0.0 and float(guardian.get("shield_time", 0.0)) > 0.0:
					var absorbed := minf(incoming, float(guardian.shield_hp))
					guardian.shield_hp = maxf(0.0, float(guardian.shield_hp) - absorbed)
					incoming -= absorbed
				guardian.hp = maxf(0.0, float(guardian.hp) - incoming)
				e["taunt_attack_cd"] = 1.0
		elif e.pos.distance_to(pos) < e.size/2+6:
			hurt_player(Data.KINDS[e.kind].hit + mini(int(time/360.0),2))

func separate_enemies() -> void:
	var grid = {}
	for e in enemies:
		if bool(e.get("fixed", false)):
			continue
		var cell = Vector2i(e.pos / 32.0)
		for x in range(-1, 2):
			for y in range(-1, 2):
				for other in grid.get(cell + Vector2i(x, y), []):
					var gap = e.pos - other.pos
					var need = (e.size + other.size) / 2.0
					var d = gap.length()
					if d < need and d > 0.01:
						var push = gap / d * (need - d) * 0.5
						if not e.seen: e.pos += push
						if not other.seen: other.pos -= push
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(e)

func update_enemy_shots(delta: float) -> void:
	for s in enemy_shots:
		s.life -= delta
		if str(s.get("type", "")) == "disruptor_zone":
			s.tick -= delta
			if s.tick <= 0.0:
				s.tick = 0.65
				if s.pos.distance_to(pos) < float(s.radius): hurt_player(int(s.get("damage", 1)), str(s.get("source_id", "elite_disruptor")))
			continue
		s.pos += s.vel * delta
		# 敌方子弹同样被墙吃掉，避免隔墙命中。
		if not world_map.is_empty() and MapLayout.blocks_point(world_map, s.pos):
			s.life = 0.0
			continue
		if s.pos.distance_to(pos) < 9:
			hurt_player(int(s.get("damage",1)), str(s.get("source_id", "enemy_projectile")))
			s.life = 0
	enemy_shots = enemy_shots.filter(func(s): return s.life > 0)

# ================= 掉落与清理 =================
func update_pickups(delta: float) -> void:
	var magnet = 55.0 * (1.0 + 0.35 * mini(lv("magnet"),4))
	for g in gems:
		var d = pos.distance_to(g.pos)
		if d < magnet or g.pulled:
			g.pos = g.pos.move_toward(pos, (600.0 if g.pulled else 300.0) * delta)
		if d < 10:
			sfx("pickup")
			vfx_throttle("xp_orb_absorb", Vector2(g.pos), 0.1, 0.5, 2.0)
			xp_bank += g.value * (1.0 + 0.15 * mini(lv("growth"),4))
			xp += int(xp_bank)
			xp_bank -= int(xp_bank)
			g.value = 0
	for h in hearts:
		if hp < max_hp and pos.distance_to(h.pos) < 14:
			h.taken = true
			heal(1, "heart_pickup")
			sfx("pickup")
	# 只标记拾取；在 cleanup 完成、掉落数组不再迭代后再打开宝箱界面。
	# 避免在物理更新/掉落遍历中同步切换 UI，造成同帧升级与宝箱界面互相覆盖。
	if not chest_open_pending and not choosing:
		for c in chests:
			if not c.get("taken", false) and pos.distance_to(c.pos) < 14.0:
				c.taken = true
				pending_chest_relic_bonus = pending_chest_relic_bonus or bool(c.get("relic_bonus", false))
				chest_open_pending = true
				sfx("level")
				break


func _apply_phase_on_kill(e: Dictionary) -> void:
	var uid := int(e.get("uid", -1))
	if skills.has("pd_mark_spread") and uid == pd_mark_uid and not bool(e.get("elite", false)) and not bool(e.get("boss", false)):
		# 扩散印记: pass a weaker mark to the nearest ordinary enemy.
		var next_uid := -1
		var best := 90.0
		for other in enemies:
			if other == e or float(other.get("hp", 0.0)) <= 0.0:
				continue
			if bool(other.get("elite", false)) or bool(other.get("boss", false)):
				continue
			var dist: float = Vector2(other.pos).distance_to(Vector2(e.pos))
			if dist < best:
				best = dist
				next_uid = int(other.get("uid", -1))
		if next_uid >= 0:
			pd_mark_uid = next_uid
			pd_mark_time = maxf(pd_mark_time, 1.4)
			fx.append({"type":"ring", "pos": e.pos, "radius": 30.0, "life": 0.25, "color": Color("b07cff")})
	if skills.has("pd_harvest_chain") and float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0 and not bool(e.get("elite", false)) and not bool(e.get("boss", false)):
		# 连锁收割: an execution inside the window splashes nearby ordinary enemies.
		for other in enemies:
			if other == e or float(other.get("hp", 0.0)) <= 0.0 or bool(other.get("boss", false)):
				continue
			if Vector2(other.pos).distance_to(Vector2(e.pos)) <= 90.0:
				hit(other, bp("pd_harvest") * 0.4, "pd_harvest_chain", false, false)

## 1.2 WP4 具名敌人的死亡反馈。目前只有追踪无人机有「被击落」这条一次性音效；
## 其余五种的声音挂在各自机制上（施放/起爆/重踏/吟唱/抢夺），已在对应机制里触发，
## 不再重复登记。foe_drone_approach 是循环底噪，要等循环播放器接进撤离模式才启用。
func _foe_death_feedback(e: Dictionary) -> void:
	if str(e.get("kind", "")) == "tracking_drone":
		sfx("foe_drone_down")


func on_kill(e: Dictionary) -> void:
	if flame_branches != null and not bool(e.get("seed", false)):
		flame_branches.on_kill(e)
	if crimson_runner != null:
		crimson_runner.on_kill(e)
	if bool(e.get("seed", false)):
		if flame_runner != null:
			flame_runner.on_seed_killed(e)
		return
	if mode_id == "challenge" and challenge_id == "phase_dodge":
		_apply_phase_on_kill(e)
	if str(e.get("flame_role", "")) == "burster" and not flame_burst_chaining:
		# One-shot burst. The guard flag stops burster-to-burster chains.
		flame_burst_chaining = true
		var burst_center: Vector2 = e.pos
		var burst_radius := float(ChallengeSkills.FLAME_TUNING.burst_radius)
		fx.append({"type": "flash", "pos": burst_center, "radius": burst_radius, "life": 0.35, "color": Color("ff8a3d")})
		if pos.distance_to(burst_center) <= burst_radius:
			hurt_player(1, "flame_burst")
		for other in enemies:
			if other == e or float(other.get("hp", 0.0)) <= 0.0:
				continue
			if Vector2(other.pos).distance_to(burst_center) <= burst_radius:
				hit(other, float(other.get("max_life", 1.0)) * 0.15, "flame_burst", false, false)
		flame_burst_chaining = false
	kills += 1
	if hero == "semmelweis":
		_sem_on_kill(e)
	if mode_id == "challenge" and challenge_id == "breakout" and kills >= 120 and breakout_kill_time < 0.0:
		breakout_kill_time = time
	if e.get("elite", false): energy_fragments += 1
	elif kills % 20 == 0: energy_fragments += 1
	if int(e.get("uid", -1)) == event_target_uid:
		if active_event == "bounty":
			event_pos = e.pos
			chests.append({"pos":event_pos, "taken":false}); say("悬赏目标已击破，奖励箱已解锁。")
		elif active_event == "drop":
			chests.append({"pos":event_pos, "taken":false, "relic_bonus":true}); say("空投守卫已击破，高阶藏品箱已解锁。")
		elif active_event == "fracture":
			event_pos = e.pos
			chests.append({"pos":event_pos, "taken":false, "relic_bonus":true}); say("裂隙伏击已击破，机制藏品权重提高。")
			_clear_event("")
		if active_event == "bounty": _clear_event("")
		event_target_uid = -1
	if int(e.get("uid", -1)) == facility_guard_uid:
		chests.append({"pos":facility_guard_pos, "taken":false}); facility_guard_uid = -1; say("仓库守卫已击败，风险宝箱解锁。")
	if str(e.get("elite_type", "")) == "devourer" and int(e.get("devoured_xp", 0)) > 0:
		var returned_xp := int(floor(float(e.devoured_xp) * 0.70))
		if returned_xp > 0: gems.append({"pos":e.pos, "value":returned_xp, "pulled":false})
	var discovered_enemies: Array = profile.get("codex",{}).get("enemies",[])
	if not discovered_enemies.has(e.kind): discovered_enemies.append(e.kind)
	profile.codex.enemies = discovered_enemies
	_foe_death_feedback(e)
	if e.get("elite",false): profile.stats.elite_kills = int(profile.stats.get("elite_kills",0)) + 1
	# 1.2 藏品：击败精英/Boss 触发超频芯片（攻速提升）与便携电容（技能冷却恢复）。
	if e.get("elite", false) or e.get("boss", false):
		_trigger_relic_1_2_on_elite_kill()
	# 1.2 高危回收变体：击败精英带出高价值回收物。
	if e.get("elite", false) and extraction_variant_id == "high_risk_recovery":
		extraction_high_value_carried += 1
	var xp_value: int = int(Data.KINDS[e.kind].xp) * (4 if bool(e.elite) else 1)
	if storm_active and e.pos.distance_to(event_pos) < 180.0: xp_value = int(ceil(float(xp_value) * 1.20))
	gems.append({"pos": e.pos, "value": xp_value, "pulled": false})
	if randf() < 0.008 + 0.003 * lv("luck"):
		hearts.append({"pos": e.pos, "taken": false})
	if e.elite and randf() < minf(0.95,0.65 + 0.05 * lv("luck")):
		chests.append({"pos": e.pos + Vector2(14, 0), "taken": false})
	if relics.has("medbeacon"):
		med_count += 1
		if med_count >= (60 if int(relic_upgrades.get("medbeacon",0)) == 0 else 45):
			med_count = 0
			heal(1, "medical_beacon")
	if hero == "knight":
		drain_count += 1
		if drain_count >= maxi(42 - 2 * lv("drain"), 22):
			drain_count = 0
			if hp < max_hp: heal(1, "knight_drain")
			elif skills.has("evo_overflow"): add_temp(1)
		if e.elite and skills.has("evo_feast"):
			heal(2, "knight_feast")

func cleanup(delta: float) -> void:
	var shattered = []
	for e in enemies:
		if e.hp <= 0:
			if e.get("boss",false):
				boss_defeated = true
				kills += 1
				var discovered_bosses: Array = profile.get("codex",{}).get("bosses",[])
				if not discovered_bosses.has(map_id): discovered_bosses.append(map_id)
				profile.codex.bosses = discovered_bosses
				profile.stats.boss_kills = int(profile.stats.get("boss_kills",0))+1
				# 1.2 两名主题 Boss 需要按 boss_id 记账，成就「监管者终结」「零号终结」直接读这张表。
				var boss_key := str(e.get("boss_id", ""))
				if boss_key == "":
					boss_key = "legacy"
				var defeated_bosses: Dictionary = profile.stats.get("bosses_defeated", {})
				defeated_bosses[boss_key] = int(defeated_bosses.get(boss_key, 0)) + 1
				profile.stats.bosses_defeated = defeated_bosses
				gems.append({"pos":e.pos,"value":30,"pulled":false})
				if mode_id == "survival" or (mode_id == "challenge" and challenge_id in ["breakout","machine","phase_dodge","crimson_circulation"]): finish_run(true,"终局目标已击败")
				elif mode_id == "challenge" and challenge_id == "trial" and challenge_wave >= 5: finish_run(true,"五波精英试炼完成")
			else: on_kill(e)
			if skills.has("evo_shatter") and e.slow_time > 0 and shattered.size() < 6:
				shattered.append(e.pos)
	enemies = enemies.filter(func(e): return e.hp > 0 and e.pos.distance_to(pos) < 700)
	for at in shattered:
		hurt_area(at, 40.0, bp("chill") * 1.5, 0.0, 0.0, "warden_well")
	gems = gems.filter(func(g): return g.value > 0)
	if gems.size() > 400:
		var old = gems.pop_front()
		gems[-1].value += old.value
	chests = chests.filter(func(c): return not c.taken)
	if chests.size() > 32:
		# Elite and event chests are only removed when picked up. A 30-minute
		# infinite run reached 1500+ live chests, every one of them drawn each
		# frame and none of them reachable any more. Keep the newest batch,
		# which is the part of the map the player can still walk back to.
		chests = chests.slice(chests.size() - 32)
	hearts = hearts.filter(func(h): return not h.taken)
	if hearts.size() > 20:
		hearts.pop_front()
	for f in fx:
		# ring / flash 靠 life 与 total 的比例做淡出。早期只有 vfx_play() 写
		# total，三十多处直接 append 的冲击波没有；第一次见到时补上，后面
		# 就能按真实寿命归一化，不用去改每一个调用点。
		if not f.has("total"):
			f["total"] = maxf(float(f.life), 0.001)
		f.life -= delta
	fx = fx.filter(func(f): return f.life > 0)
	trim_fx_budget()

## 特效总量超预算时按"优先级低 → 剩余寿命短"淘汰。
##
## vfx_play() 只在插入时裁剪，三十多处直接 append 的冲击波、Boss 预警从来不裁，
## 后期能摸到 54 条同屏；而且早先用的是"丢最早"，被砍的往往正是正在读的技能本体。
## 统一收敛到这里，且先砍火花/血点这类 prio=1 的噪声。
func trim_fx_budget() -> void:
	if fx.size() <= VFX_MAX_LIVE:
		return
	var over: int = fx.size() - VFX_MAX_LIVE
	var order: Array = []
	for i in fx.size():
		order.append(i)
	order.sort_custom(func(a, b):
		var fa: Dictionary = fx[int(a)]
		var fb: Dictionary = fx[int(b)]
		var pa := int(fa.get("prio", 1))
		var pb := int(fb.get("prio", 1))
		if pa != pb:
			return pa < pb
		return float(fa.get("life", 0.0)) < float(fb.get("life", 0.0)))
	var dropped := {}
	for n in over:
		dropped[int(order[n])] = true
	var kept: Array = []
	for i in fx.size():
		if not dropped.has(i):
			kept.append(fx[i])
	fx = kept

# ================= 弹窗 =================
func show_main_menu() -> void:
	play_bgm("title")
	if audio_mgr != null: audio_mgr.on_return_menu()
	choosing = true
	paused = false
	dead = false
	restart_confirm_open = false
	release_sticks()
	title.text = "// PIXEL SURVIVOR"
	info.text = "星际生存作战 · 构筑、探索与战场挑战"
	if profile_write_error != "" or SaveManager.write_protected: info.text += "\n存档只读/写入异常：" + (profile_write_error if profile_write_error != "" else SaveManager.last_error)
	relic_scroll.visible = false
	show_cards([
		{"id":"start_run", "tag":"DEPLOY", "name":"开始远征", "desc":"模式 · 角色 · 战场", "color":Color("c9a45b")},
		{"id":"base", "tag":"COMMAND", "name":"指挥中心", "desc":"角色档案 · 成就 · 纪录", "color":Color("63b6c7")},
		{"id":"settings", "tag":"SYSTEM", "name":"系统设置", "desc":"音效 · 本地存档 · 备份", "color":Color("8795a7")}
	])

func show_mode_select() -> void:
	choosing = true
	title.text = "// 选择作战模式"
	info.text = "四种模式独立配置、独立结算与独立纪录。"
	var offers = []
	for id in ModeRegistry.MODES:
		var item = ModeRegistry.MODES[id]
		var accent := Color("e8a800")
		if id == "infinite": accent = Color("55d9e8")
		elif id == "challenge": accent = Color("b78bff")
		elif id == "extraction": accent = Color("69b9a2")
		offers.append({"id":"mode:"+id,"tag":id.to_upper(),"name":item.name,"desc":item.desc,"color":accent})
	offers.append({"id":"extraction_rules","tag":"GUIDE","name":"撤离规则说明","desc":"任务、物资、撤离点与失败损失（可随时再看）","color":Color("69b9a2")})
	offers.append({"id":"back_menu","tag":"BACK","name":"返回主菜单","desc":"","color":Color("697386")})
	show_cards(offers)


## §34 新手理解：撤离规则的短说明。首次进入自动弹出，可从模式入口再次查看。
func show_extraction_rules(first_time: bool) -> void:
	choosing = true
	title.text = "// 撤离规则"
	info.text = "目标：先到信标终端完成主任务，再去撤离台启动信标；守点 30 秒后进入 90 秒撤离倒计时。
物资：带出的回收物在结算时入账；阵亡或超时，本局收益作废。
撤离点：信标只能启动一次；守点期间离开撤离区会中断进度（不会清空，但要重新站回来）。
事件：每局会随机出现 2～3 个撤离事件，奖励与风险并存，可打可绕。
提示：倒计时结束前必须留在撤离区内，否则判定撤离失败。"
	var offers := [
		{"id":"rules_continue","tag":"START","name":"开始选购角色","desc":"已了解，继续","color":Color("69b9a2")},
		{"id":"rules_skip","tag":"SKIP","name":"跳过说明","desc":"下次进入不再自动弹出","color":Color("697386")},
	]
	if not first_time:
		offers = [{"id":"rules_back","tag":"BACK","name":"返回模式选择","desc":"","color":Color("697386")}]
	show_cards(offers)


func show_challenge_select() -> void:
	choosing = true
	title.text = "// 选择挑战任务"
	info.text = "先查看目标、失败条件与限制，再进入角色、地图和难度确认。"
	var offers = []
	var best_map: Dictionary = RecordStore.load_all().get("challenge_best", {})
	var reward_map: Dictionary = RecordStore.load_all().get("challenge_rewards", {})
	for id in ModeRegistry.CHALLENGES:
		var item = ModeRegistry.CHALLENGES[id]
		if not bool(item.get("available", true)):
			continue
		var hero_key := str(item.get("hero_id", ""))
		var role_text := "自由角色" if hero_key == "" else ("限定 " + str(Data.CHARACTERS.get(hero_key, {}).get("name", hero_key)))
		var minutes := int(float(item.get("time", -1.0)) / 60.0)
		var time_text := ("限时 %d 分" % minutes) if minutes > 0 else "无时限"
		var best_key := "%s:%s:v%d" % [str(id), difficulty_id, int(run_config.get("rules_version", 2))]
		var rating_text := _challenge_rating_label(best_map.get(best_key, {}))
		var pending := false
		for tier in ["clear", "bronze", "silver", "gold"]:
			if not reward_map.has("%s:%s:%s" % [str(id), difficulty_id, tier]):
				pending = true
				break
		var desc := "%s · %s · 最佳 %s%s\n%s" % [role_text, time_text, rating_text, (" · 有未领奖励" if pending else ""), str(item.desc)]
		# 三名试炼角色统一从 rewards.hero_unlock 读解锁对象，不再写死塞梅尔维斯。
		var archive_rewards: Variant = item.get("rewards", {})
		var unlock_hero := str((archive_rewards as Dictionary).get("hero_unlock", "")) if archive_rewards is Dictionary else ""
		if unlock_hero != "":
			desc += "\n%s：" % _hero_display_name(unlock_hero) + ("已永久解锁" if HeroUnlocks.is_unlocked(profile, unlock_hero) else "未解锁 · 首次通关即可永久解锁")
		offers.append({"id":"challenge:"+id,"tag":"CHALLENGE","name":item.name,"desc":desc,"color":Color("b78bff")})
	offers.append({"id":"back_modes","tag":"BACK","name":"返回模式选择","desc":"","color":Color("697386")})
	show_cards(offers)

func show_challenge_detail() -> void:
	choosing = true
	var item: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
	if item.is_empty():
		show_challenge_select()
		return
	title.text = "// 挑战简报 · " + str(item.get("name", challenge_id))
	var role_text := "自由选择角色" if str(item.get("hero_id", "")) == "" else "指定角色：" + str(Data.CHARACTERS.get(str(item.hero_id), {}).get("name", item.hero_id))
	var map_text := "固定地图：" + str(ModeRegistry.MAPS.get(str(item.map_id), {}).get("name", item.map_id)) if bool(item.get("map_fixed", false)) else "地图可自行选择"
	var minutes := int(float(item.get("time", -1.0)) / 60.0)
	var time_text := ("固定 5 分钟" if challenge_id == "crimson_circulation" else ("预计 %d 分钟（估计值）" % minutes)) if minutes > 0 else "无独立时间限制"
	var best_key := "%s:%s:v%d" % [str(challenge_id), difficulty_id, int(run_config.get("rules_version", 2))]
	var best_record: Dictionary = RecordStore.load_all().get("challenge_best", {}).get(best_key, {})
	var best_text := _challenge_rating_label(best_record)
	if not best_record.is_empty() and bool(best_record.get("success", false)):
		best_text += " · " + format_time(float(best_record.get("time", 0.0)))
	info.text = "主目标：" + str(item.get("objective", item.desc)) + "\n核心规则：" + str(item.get("desc", "")) + "\n失败条件：" + str(item.get("failure", "玩家死亡")) + "\n" + role_text + " · " + map_text + "\n" + time_text + " · 当前难度：" + str(ModeRegistry.DIFFICULTIES[difficulty_id].name) + "\n评级：" + _rating_conditions_text(str(challenge_id)) + "\n本难度纪录：" + best_text + "（切换难度后同步更新）"
	show_cards([
		{"id":"challenge_begin","tag":"BRIEFING","name":"确认并开始准备","desc":"继续角色、地图与难度设置","color":Color("b78bff")},
		{"id":"back_challenges","tag":"BACK","name":"返回挑战列表","desc":"","color":Color("697386")}
	])


func _challenge_rating_label(record: Dictionary) -> String:
	if record.is_empty() or not bool(record.get("success", false)):
		return "未通关"
	var names := {"clear":"通关", "bronze":"铜章", "silver":"银章", "gold":"金章"}
	return str(names.get(str(record.get("rating_tier", "clear")), "通关"))

const RATING_METRIC_LABEL := {
	"effective_crossings":"有效穿越", "exposure_count":"破绽", "attack_hits":"中招",
	"breakout_kill_time":"清场用时", "time":"总用时", "boss_kill_time":"Boss 击杀用时",
	"boss_attack_player_hits":"Boss 命中", "hp_damage":"生命损失",
	"fast_seeds":"90 秒内火种", "mid_seeds":"75 秒内火种", "gold_seeds":"60 秒内火种",
	"extinguish_success":"扑火成功", "env_hp":"环境伤害",
	"crimson_nodes_activated":"已激活节点", "crimson_contamination_damage":"污染伤害", "crimson_boss_interrupts":"Boss 打断"
}
const RATING_TIME_METRICS := ["breakout_kill_time", "time", "boss_kill_time"]

## Builds the rule-page sentence straight from the tier table, so the copy can
## never drift away from what calculate_challenge_rating actually checks.
func _rating_conditions_text(id: String) -> String:
	var tiers: Dictionary = ModeRegistry.rating_tiers(id)
	if tiers.is_empty():
		return "完成主目标"
	var parts: Array = []
	for tier in ["bronze", "silver", "gold"]:
		var label: String = {"bronze":"铜章", "silver":"银章", "gold":"金章"}[tier]
		var conds: Array = []
		for condition in tiers.get(tier, []):
			var key := str(condition.get("m", ""))
			var op := str(condition.get("op", ">="))
			var value := float(condition.get("v", 0.0))
			if op == ">=" and is_zero_approx(value):
				# Sentinel used to mean "this metric must exist", not a readable goal.
				continue
			var shown := ""
			if key in RATING_TIME_METRICS:
				shown = "%d:%02d" % [int(value) / 60, int(value) % 60]
			elif is_equal_approx(value, float(int(value))):
				shown = str(int(value))
			else:
				shown = str(value)
			var symbol: String = {">=":"≥", "<=":"≤", ">":">", "<":"<", "==":"="}.get(op, op)
			conds.append("%s%s%s" % [str(RATING_METRIC_LABEL.get(key, key)), symbol, shown])
		parts.append(label + (" 完成" if conds.is_empty() else " " + " 且 ".join(conds)))
	return " · ".join(parts)

func show_challenge_archive() -> void:
	choosing = true
	title.text = "// 挑战档案"
	var data: Dictionary = RecordStore.load_all()
	var best: Dictionary = data.get("challenge_best", {})
	var unlocks: Dictionary = data.get("challenge_unlocks", {})
	var totals: Dictionary = data.get("challenge_totals", {})
	var recent: Dictionary = data.get("challenge_recent", {})
	var lines: Array = []
	for id in ModeRegistry.CHALLENGES:
		var item: Dictionary = ModeRegistry.CHALLENGES[id]
		var parts: Array = []
		for diff in ["normal", "hard", "extreme"]:
			var key := "%s:%s:v%d" % [str(id), str(diff), 2]
			var record: Dictionary = best.get(key, {})
			var label := _challenge_rating_label(record)
			if not record.is_empty() and bool(record.get("success", false)):
				label += " " + format_time(float(record.get("time", 0.0)))
			parts.append("%s %s" % [str(ModeRegistry.DIFFICULTIES[diff].name), label])
		var total: Dictionary = totals.get("%s:%s" % [str(id), difficulty_id], {})
		var recent_key := "%s:%s:v%d" % [str(id), difficulty_id, 2]
		var history: Array = recent.get(recent_key, [])
		var recent_text := "最近 无记录"
		if not history.is_empty():
			var last: Dictionary = history[-1]
			recent_text = "最近 %s %s %s" % [
				"通关" if bool(last.get("success", false)) else "失败",
				_challenge_rating_label(last),
				format_time(float(last.get("time", 0.0)))
			]
		var badge := "无"
		for tier in ["gold", "silver", "bronze"]:
			if unlocks.has("%s_%s" % [str(ModeRegistry.reward_ids(id).get("badge", "badge_" + str(id))), tier]):
				badge = {"gold":"金章徽记", "silver":"银章徽记", "bronze":"铜章徽记"}[tier]
				break
		var title_unlock := str(ModeRegistry.reward_ids(id).get("title", "title_" + str(id)))
		var title_text := "称号：" + ("已解锁" if unlocks.has(title_unlock) else "未解锁")
		lines.append("%s\n  %s\n  %s\n  徽记 %s · %s · 挑战 %d 次" % [str(item.get("name", id)), " · ".join(parts), recent_text, badge, title_text, int(total.get("starts", 0))])
	# 1.2：两名新角色的专属挑战尚未开放，先把机制与目标写进档案，
	# 让玩家看得懂「解锁后要打什么、怎么打」，而不是面对空白关卡。
	for brief in ChallengeBriefing.upcoming_challenge_briefings():
		lines.append("%s（待开放）\n  %s\n  %s" % [str(brief["title"]), str(brief["objective"]), str(brief["failure"])])
	info.text = "当前难度：" + str(ModeRegistry.DIFFICULTIES[difficulty_id].name) + " · 徽记与称号只做展示，不提供属性。\n\n" + "\n".join(lines)
	var cards: Array = [{"id":"back_base","tag":"BACK","name":"返回指挥中心","desc":"","color":Color("697386")}]
	for brief in ChallengeBriefing.upcoming_challenge_briefings():
		cards.insert(cards.size() - 1, {"id":"brief:" + str(brief["challenge_id"]), "tag":"BRIEFING",
			"name": str(brief["title"]).split(" · ")[0], "desc":"查看机制详解与操作引导", "color":Color("69b9a2")})
	show_cards(cards)

func _hero_display_name(hero_id: String) -> String:
	if Data.CHARACTERS.has(hero_id):
		return str(Data.CHARACTERS[hero_id].name)
	return hero_id

func _trial_display_name(challenge_key: String) -> String:
	return str(ModeRegistry.CHALLENGES.get(challenge_key, {}).get("name", ""))

## 统一的「未解锁」提示：角色名与专属试炼名都从数据层取，
## 不再对某一个角色写死提示文案。
func _locked_hero_notice(hero_id: String) -> String:
	var trial_id := HeroUnlocks.trial_for(hero_id)
	if trial_id == "":
		return "%s尚未解锁。" % _hero_display_name(hero_id)
	var trial_name := _trial_display_name(trial_id)
	if trial_name == "":
		return "%s尚未解锁。完成专属试炼后即可使用。" % _hero_display_name(hero_id)
	return "%s尚未解锁。完成专属试炼《%s》后即可使用。" % [_hero_display_name(hero_id), trial_name]

func show_heroes() -> void:
	choosing = true
	restart_confirm_open = false
	if mode_id == "challenge":
		var challenge: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		var forced_hero := str(challenge.get("hero_id", ""))
		if forced_hero != "":
			hero = forced_hero
			show_map_select()
			return
	title.text = "// 星际远征：选择出战角色"
	info.text = "选择角色后继续选择战场。"
	var offers = []
	for id in Data.CHARACTERS:
		var c = Data.CHARACTERS[id]
		var locked: bool = HeroUnlocks.trial_for(str(id)) != "" and not HeroUnlocks.is_unlocked(profile, str(id))
		var offer_id: String = "hero_locked:" + str(id) if locked else "hero:" + str(id)
		var locked_desc := "完成专属试炼后永久解锁。点击查看试炼。"
		if locked:
			# 三名试炼解锁角色共用一张映射表，文案不再按角色 ID 硬编码。
			var locked_trial_name := _trial_display_name(HeroUnlocks.trial_for(str(id)))
			if locked_trial_name != "":
				locked_desc = "完成专属试炼《%s》后永久解锁。点击查看试炼。" % locked_trial_name
		var offer_desc: String = locked_desc if locked else str(c.desc)
		offers.append({"id":offer_id,"tag":"LOCKED" if locked else c.code,"name":c.name,"desc":offer_desc,"color":Color("7d5963") if locked else Color(c.color),"icon":"semmelweis_portrait" if id == "semmelweis" else id})
	offers.append({"id":"back_challenges" if mode_id == "challenge" else "back_modes","tag":"BACK","name":"返回上一步","desc":"","color":Color("697386")})
	show_cards(offers)

func show_map_select() -> void:
	if mode_id == "challenge":
		var challenge: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		if bool(challenge.get("map_fixed", false)):
			map_id = str(challenge.get("map_id", map_id))
			show_difficulty_select()
			return
	title.text = "// 选择战场区域"
	info.text = "地图规则会改变危险分布与事件权重。"
	var offers = []
	# 地图按模式过滤：撤离只开放废弃工业区与失控城区，挑战图不进常规选择列表。
	for id in ModeRegistry.maps_for(mode_id):
		var item = ModeRegistry.MAPS[id]
		offers.append({"id":"map:"+id,"tag":"SECTOR","name":item.name,"desc":item.desc+"\n"+item.rule,"color":Color(item.color)})
	var back_id := "back_challenge_detail" if mode_id == "challenge" and str(ModeRegistry.CHALLENGES.get(challenge_id, {}).get("hero_id", "")) != "" else "back_heroes"
	offers.append({"id":back_id,"tag":"BACK","name":"返回上一步","desc":"","color":Color("697386")})
	show_cards(offers)

func show_difficulty_select() -> void:
	choosing = true
	title.text = "// 选择作战难度"
	info.text = "所有挑战从一开始开放普通、困难、极限；沿用常规生存难度倍率。"
	var offers = []
	for id in ModeRegistry.DIFFICULTIES:
		var item = ModeRegistry.DIFFICULTIES[id]
		offers.append({"id":"difficulty:"+id,"tag":"THREAT","name":item.name,"desc":"生命 %.2fx · 接触伤害 %.2fx · 生成压力 %.2fx" % [item.hp,item.damage,item.pressure],"color":Color("65d6a6") if id == "normal" else (Color("e8a800") if id == "hard" else Color("e8434f"))})
	var back_id := "back_maps"
	if mode_id == "challenge":
		var challenge: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		if bool(challenge.get("map_fixed", false)):
			back_id = "back_challenge_detail" if str(challenge.get("hero_id", "")) != "" else "back_heroes"
		elif str(challenge.get("hero_id", "")) != "":
			back_id = "back_maps"
	offers.append({"id":back_id,"tag":"BACK","name":"返回上一步","desc":"","color":Color("697386")})
	show_cards(offers)

func start_new_run() -> void:
	extraction_variant_id = ""
	if not HeroUnlocks.can_use(profile, hero, mode_id, challenge_id):
		var blocked_trial := HeroUnlocks.trial_for(hero)
		say(_locked_hero_notice(hero))
		if blocked_trial == "":
			show_heroes()
			return
		mode_id = "challenge"
		challenge_id = blocked_trial
		show_challenge_detail()
		return
	if mode_id == "challenge":
		var challenge: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		if not bool(challenge.get("available", true)):
			say("该挑战仍在开发中，完成后会开放。")
			show_challenge_select()
			return
		var required_hero := str(challenge.get("hero_id", ""))
		if required_hero != "" and hero != required_hero:
			say("本挑战限定角色：" + str(Data.CHARACTERS.get(required_hero, {}).get("name", required_hero)))
			show_challenge_detail()
			return
		if bool(challenge.get("map_fixed", false)) and map_id != str(challenge.get("map_id", "")):
			map_id = str(challenge.get("map_id", map_id))
			show_difficulty_select()
			return
		# 1.2 撤离规则变体：复用限时撤离流程，挑战身份保留在 challenge_id。
		if bool(challenge.get("extraction_variant", false)):
			mode_id = "extraction"
			extraction_variant_id = challenge_id
	run_config = RunConfig.create(mode_id,map_id,difficulty_id,challenge_id,hero,int(Time.get_unix_time_from_system()) + randi())
	if mode_id == "challenge":
		RecordStore.register_challenge_start(run_config)
		if RecordStore.last_error != "": record_write_error = RecordStore.last_error
	var rng = RandomNumberGenerator.new(); rng.seed = int(run_config.seed)
	seed(rng.seed)
	_build_world_map()
	# 显式标注 Vector2：world_map.get() 是 Variant，直接赋给 pos 会让
	# 后续 `var x := pos.xxx()` 的类型推断失败（GDScript 的分析器会退回 Variant）。
	var spawn_point: Vector2 = world_map.get("spawn", MAP.size / 2)
	pos = spawn_point
	hp = 6; max_hp = 6; temp_hearts.clear(); chest_shields.clear(); invincible = 0.0; regen_timer = 0.0; shield_timer = 0.0; still_time = 0.0; freeze_time = 0.0
	relics.clear(); relic_upgrades.clear(); pending_relic = ""; draft_history.clear(); evolution_queue.clear(); evolution_delay.clear(); pending_evolution_branch = ""; moving_charge = 0.0; anchor_ready = false; anchor_damage_active = false; attack_cycle_id = 0; last_attack_direction = Vector2.ZERO; orbit_barrage_used_cycles.clear(); prism_pierce_used_cycles.clear(); slash_trails.clear(); drain_count = 0; med_count = 0; phase_charge = 0.0; phase_guard_timer = 0.0; phase_guard_used = false; phase_guard_hit_count = 0; phase_return_used = false; phase_mark_uid = -1; phase_mark_timer = 0.0; healing_by_source.clear(); run_healing_total = 0; damage_by_source.clear(); damage_by_relic.clear()
	for relic_id in Data.RELICS.keys(): damage_by_relic[relic_id] = 0.0
	run_damage_total = 0.0; run_damage_taken = 0; run_hp_damage = 0; run_shield_gained = 0; run_shield_absorbed = 0; run_shield_expired = 0; run_shield_overflow = 0; control_by_source.clear(); run_control_attempts = 0; run_control_effective = 0; boss_phase_times.clear(); boss_weakpoint_break_times.clear(); boss_attack_player_hits = 0; boss_attack_hit_ids.clear(); boss_kill_time = -1.0; boss_started_at = -1.0; breakout_kill_time = -1.0; pending_run_result.clear(); guardian_seq = 0; phase_dodge_state = {"attack_timer":2.0,"attack_seq":0,"attacks":[],"meter":0.0,"pending_time":0.0,"exposed_time":0.0,"exposed_uid":-1,"effective_crossings":0,"exposure_count":0,"attack_hits":0,"crossed_attack_ids":[]} ; run_combo_triggers.clear(); phase_afterimages.clear(); pd_afterimages.clear(); pd_mark_uid = -1; pd_mark_time = 0.0; pd_guard_time = 0.0; pd_return_time = 0.0; pd_echo_cd = 0.0; pd_harvest_used = false; pd_execute_used = false; pd_guard_cd = 0.0; pd_last_cross_attack = ""; phase_chain = 0; phase_chain_timer = 0.0
	sem_blood = 0.0; hero_cast_time = 0.0; hero_hit_time = 0.0; hero_skill_time = 0.0; sem_bolt_cd.clear(); sem_domain_time = 0.0; sem_domain_total = 0.0; sem_domain_pulse = 0.0; sem_domain_kills = 0; sem_domain_clean = true; sem_rune_cd.clear(); sem_runes.clear(); sem_pools.clear(); sem_aftershocks.clear(); sem_rune_burst = 0; sem_rune_window = 0.0; sem_sacrifice_hp = 0; sem_domains_opened = 0; sem_first_domain_done = false; sem_domain_is_first = true; sem_extra_recover_used = false
	xp = 0; xp_need = 3; xp_bank = 0.0; level = 1; skills.clear(); timers.clear(); shot_count = 0; blade_angle = 0.0
	# 1.2 撤离模式有自己的探索层 BGM（Level 2）；挑战与常规对局仍用 combat。
	play_bgm("extraction" if mode_id == "extraction" else "combat")
	enemies.clear(); shots.clear(); enemy_shots.clear(); zones.clear(); turrets.clear(); trails.clear(); gems.clear(); chests.clear(); hearts.clear(); fx.clear(); delayed_zones.clear(); boss_volley_queue.clear(); next_uid = 0; _vfx_cd.clear()
	time = 0.0; kills = 0; spawn_timer = 0.0; ring_timer = RING_INTERVAL; chest_open_pending = false; choosing = false; paused = false; dead = false; choose_delay = 0.0; message = ""; message_time = 0.0
	if audio_mgr != null: audio_mgr.on_new_run()
	event_timer = 180.0; active_event = ""; event_time = 0.0; event_pos = Vector2.ZERO; event_state = ""; event_wave_timer = 0.0; event_waves_spawned = 0; event_target_uid = -1; event_seen.clear(); storm_active = false; energy_fragments = 0; facility_guard_uid = -1; ext_event_state = {}; ext_event_id = ""; ext_event_stage = ""; ext_event_time = 0.0; ext_event_pos = Vector2.ZERO; ext_event_uid = -1; ext_event_progress = 0.0; ext_event_away = 0.0; ext_event_wave = 0.0; ext_event_site = -1; ext_event_rewarded = false; ext_event_last_pos = Vector2.ZERO; dev_events.clear(); map_explored.clear(); map_explore_timer = 0.0; map_overlay_open = false; facility_guard_pos = Vector2.ZERO; facility_seal_active = false; facility_seal_timer = 0.0; facility_seal_wave_timer = 0.0; facility_seal_waves = 0; facility_seal_pos = Vector2.ZERO; pending_chest_relic_bonus = false; map_hazard_timer = 24.0; map_hazards.clear(); facility_nodes.clear(); nearby_facility = -1; active_facility = ""; facility_sites.clear(); facility_site_near = -1; facility_channel_index = -1; facility_spawn_block = 0.0; facility_reveal_left = 0.0; facility_scan_left = 0.0; city_route.clear(); city_area_id = -1; city_area_role = ""; city_area_hint = ""; city_area_banner_left = 0.0; map_floor_tex = null; map_wall_cap_tex = null; map_decals.clear(); hero_move_dir = Vector2.ZERO; hero_anim_phase = 0.0; temporary_damage_bonus = 0.0; temporary_area_bonus = 0.0; temporary_bonus_time = 0.0
	for facility_id in Catalog.FACILITIES:
		if facility_nodes.size() >= 3: break
		var facility_pos = (pos + Vector2.from_angle(randf()*TAU)*randf_range(260.0,480.0)).clamp(Vector2(60,60),MAP.size-Vector2(60,60))
		facility_pos = MapLayout.snap_to_open(world_map, facility_pos, 18.0)
		facility_nodes.append({"id":facility_id,"pos":facility_pos,"used":false})
	boss_spawned = false; boss_defeated = false; challenge_wave = 0; challenge_success = false
	if flame_runner != null:
		flame_runner.clear()
		flame_runner = null
	if flame_branches != null:
		flame_branches.reset()
		flame_branches = null
	if crimson_runner != null:
		crimson_runner.clear()
		crimson_runner = null
	flame_wall_speed_time = 0.0
	if mode_id == "challenge" and challenge_id == "flame_calamity" and hero == "mage":
		flame_runner = FlameRunner.new()
		flame_runner.setup(self)
		flame_branches = FlameBranches.new(self)
	if mode_id == "challenge" and challenge_id == "crimson_circulation" and hero == "semmelweis":
		crimson_runner = CrimsonRunner.new()
		crimson_runner.setup(self)
	if mode_id == "extraction":
		_start_extraction_run()
	_init_hero_1_2_state()
	_init_trial_run()
	info.text = ""
	overlay.visible = false
	release_sticks()
	profile.stats.runs = int(profile.stats.get("runs",0)) + 1
	var used: Array = profile.stats.get("heroes_used",[])
	if not used.has(hero): used.append(hero)
	profile.stats.heroes_used = used
	_save_profile_checked()

# ===== 1.2 限时撤离模式 =====
## 1.2 WP3→WP4：为撤离模式生成一张带墙体的布局。
## 非撤离模式一律清空 world_map —— 1.1 的场地是手写的，不能因为新系统凭空长墙。
func _build_world_map() -> void:
	world_map = {}
	nav_requests = 0
	if mode_id != "extraction":
		return
	world_map = MapLayout.build(map_id, int(run_config.seed))
	world_map["blocked_40"] = MapLayout.blocked_cells_for_grid(world_map, EXTRACTION_CELL)
	if not (world_map.get("problems", []) as Array).is_empty():
		say("布局校验未通过，本局改用备用开放布局。")
	if OS.is_debug_build():
		print("[map] " + MapLayout.summary(world_map))


## 墙体寻路：敌人仍按各自的原逻辑直线移动，这一遍只修正"被墙挡住"的那部分位移。
## 直线可达就完全不干预；被墙挡住时沿 BFS 的下一格方向走同样距离，
## 各兵种的速度、冲刺、退避逻辑都不用改（预案 MAP-006 / 54.4 的节流寻路）。
func _apply_world_nav(_delta: float) -> void:
	if world_map.is_empty():
		return
	nav_requests = 0
	for e in enemies:
		if float(e.get("hp", 0.0)) <= 0.0 or bool(e.get("fixed", false)):
			continue
		var from: Vector2 = e.get("nav_from", e.pos)
		var moved := from.distance_to(e.pos)
		var radius := maxf(float(e.get("size", 20.0)) * 0.45, 6.0)
		if moved > 0.5 and not MapLayout.line_clear(world_map, from, pos):
			var point := _nav_waypoint(e, from)
			if point != pos:
				e.pos = from + from.direction_to(point) * moved
		e.pos = MapLayout.resolve(world_map, e.pos, radius)


func _nav_waypoint(e: Dictionary, from: Vector2) -> Vector2:
	var path: Array = e.get("nav_path", [])
	if time >= float(e.get("nav_next", 0.0)) or path.is_empty():
		# 单帧预算：满图敌人同时转身时，寻路请求必须排队，不能把一帧拖爆。
		e["nav_next"] = time + NAV_INTERVAL + float(int(e.get("uid", 0)) % 5) * 0.03
		path = []
		if nav_requests < NAV_FRAME_BUDGET:
			nav_requests += 1
			var raw := MapNavigation.find_path(world_map["layout"], MapLayout.cell_of(from), MapLayout.cell_of(pos))
			if raw.size() >= 2:
				path = raw
		e["nav_path"] = path
	if path.size() < 2:
		return pos
	for i in range(1, path.size()):
		var cell: Vector2i = path[i]
		var point := MapLayout.cell_center(cell)
		if point.distance_to(from) > MapLayout.CELL * 0.55:
			return point
	return pos


## 初始化一局撤离：运行上下文、任务图、撤离状态机、敌人调度与奖励账本。
## 所有数值来自 core/extraction_rules.gd 的占位配置（PLACEHOLDER=true）。
func _start_extraction_run() -> void:
	var rules := ExtractionRules.with_overrides({})
	# 1.2 撤离规则变体：零物资 / 高危回收 / 信号静默。
	match extraction_variant_id:
		"zero_supply":
			# 零物资：不提供额外开局临时补给（无初始限时生命/临时护盾）。
			rules["no_starting_supplies"] = true
		"high_risk_recovery":
			# 高危回收：精英频率提高、高价值物资集中高风险路线（调度器压力提升）。
			rules["high_risk"] = true
		"signal_silence":
			# 信号静默：关闭部分自动扫描与远距离标记（HUD 省略地图危险预警文本）。
			rules["signal_silence"] = true
	extraction_ctx = RunContext.create(run_config)
	RunContext.transition(extraction_ctx, RunContext.PHASE_EXPLORE)
	extraction_mission = MissionGraph.create([
		{"id": "main", "label": "启动信标终端", "kind": MissionGraph.KIND_MAIN,
			"requires": [], "interaction_id": "extraction_device", "reward_id": "mission:main"},
		{"id": "backup", "label": "备用终端", "kind": MissionGraph.KIND_FALLBACK,
			"requires": [], "interaction_id": "extraction_device", "reward_id": "mission:backup"},
	])
	extraction_flow = ExtractionFlow.create(extraction_ctx, rules, extraction_mission)
	extraction_ledger = RewardLedger.create(str(run_config.run_id))
	extraction_director = EncounterDirector.create(str(run_config.run_id), int(run_config.seed), _director_overrides())
	# 撤离随机事件池：按 run seed 抽 2～3 个，时间轴与冷却由调度器推进（§20.4）。
	ext_event_state = ExtractionEvents.create(int(run_config.seed), map_id, difficulty_id)
	# 威胁预算：撤离模式的敌人压力统一从这本账支出（§29.2 / §91.3）。
	EncounterDirector.attach_budget(extraction_director, ThreatBudget.create("extraction:" + map_id, difficulty_id))
	threat_idle_anchor = pos
	threat_idle_time = 0.0
	threat_was_empty = true
	extraction_resolved = false
	extraction_interact = ""
	extraction_spawn_timer = 0.0
	_place_extraction_facilities()
	# 六类撤离设施：布局层给点，模块建实体；六个 ID 一局各一个，不再随机撒。
	facility_sites = FacilitySites.build(world_map, map_id)
	facility_site_near = -1
	facility_channel_index = -1
	facility_spawn_block = 0.0
	facility_reveal_left = 0.0
	facility_scan_left = 0.0
	# 城区空间结构：分区名/风险/竞技场/三跳路线，全部由布局层推导，不改几何。
	city_route = CityRoute.build(world_map)
	city_area_id = -1
	city_area_role = ""
	city_area_hint = ""
	city_area_banner_left = 0.0
	_build_map_art()
	# 终端与撤离台来自 1.2 的布局层：终端在离出生点最远的交互房间，
	# 撤离台在右下模块，两者之间由生成器保证真实可走的路线（MAP-012/013）。
	if not world_map.is_empty():
		extraction_device_pos = world_map["device"]
		extraction_pad_pos = world_map["pad"]
	else:
		# 布局层缺失（老存档/异常路径）时才退回旧的极坐标落位。
		var angle := randf() * TAU
		extraction_device_pos = (pos + Vector2.from_angle(angle) * 260.0).clamp(Vector2(90, 90), MAP.size - Vector2(90, 90))
		extraction_pad_pos = (pos + Vector2.from_angle(angle + PI) * 520.0).clamp(Vector2(120, 120), MAP.size - Vector2(120, 120))
	# 1.2 零物资撤离：不提供开局设施补给，只能靠地图掉落。
	if extraction_variant_id == "zero_supply":
		facility_nodes.clear()
	if extraction_variant_id == "signal_silence":
		say("信号静默：自动扫描与远距离标记已关闭，仅保留主任务与危险预警。")
	else:
		say("限时撤离：抵达信标终端完成任务，然后在撤离台启动信标。")

## 城区分区播报：进入新分区时更新 HUD 行，高风险区额外给一次警告文案。
## 只在 id 变化时触发，走廊之间来回穿不会刷屏。
func _update_city_area() -> void:
	if city_route.is_empty():
		return
	var zone := CityRoute.area_at(city_route, pos)
	if zone.is_empty():
		return
	var zone_id := int(zone["id"])
	if zone_id == city_area_id:
		return
	city_area_id = zone_id
	city_area_role = str(zone.get("role", ""))
	city_area_hint = str(zone.get("hint", ""))
	city_area_color = Color(str(zone.get("color", "cdd6e6")))
	city_area_banner_left = 3.2
	if int(zone.get("risk", 1)) >= CityRoute.RISK_HIGH and time > 2.0:
		say("警告：进入「%s」· %s" % [city_area_role, city_area_hint])



## 撤离模式的调度覆盖：城区是密集街区，波次与并发上限比工业区高一档（预案 89.6）。
## 其余地图沿用 EncounterDirector.DEFAULT_CONFIG 的占位值，不做每图特调。
func _director_overrides() -> Dictionary:
	if map_id == "city":
		return {"base_wave_count": 4, "max_concurrent": 26, "elite_chance": 0.42}
	return {}


## 设施落位：不再是「玩家脚下随机撒 260~480 px」，而是按布局房间走，
## 三个设施一定落在不同房间、一定可达、一定不在墙里。
func _place_extraction_facilities() -> void:
	var spots: Array = world_map.get("facility_spots", [])
	if spots.is_empty():
		return
	for i in range(mini(spots.size(), facility_nodes.size())):
		facility_nodes[i]["pos"] = spots[i]


## 撤离模式敌人类型映射：调度器用战术语义名，主流程用既有敌种。
## 撤离调度条目 → 场上贴图键。
## 调度器现在直接给出 variant（六个具名敌人之一），这里是唯一的解析口：
## 有 variant 就用 variant；只有 kind 的老条目/旧测试仍按 role 落到该 role 的成员上。
## 原先这里把三个战术精英塌缩成 shooter/tank/runner，等于把 1.2 的敌人身份抹平，
## 也让六个具名敌人永远没有上场机会。
func _extraction_kind_for(kind: String, variant: String = "") -> String:
	if variant != "" and Data.KINDS.has(variant):
		return variant
	if Data.KINDS.has(kind):
		return kind
	var role := EncounterDirector.role_of(kind)
	if role != "":
		var members: Array = EncounterDirector.role_members(role)
		if not members.is_empty():
			return str(members[0])
	return "grunt"


## 三类战术精英借 1.1 的精英状态机落地。1.1 实际存在的是
## guardian / hunter / devourer / mirror / disruptor 五种（content_catalog.ELITES），
## 所以这里只能在这五个里挑语义最近的：
##   干扰信号 → disruptor（区域爆发）、压迫守点 → guardian（给敌群上盾，逼你离开守点区）、
##   追踪路径 → hunter（锁定冲刺）。
## 用 forced_elite_type 指定，避免 spawn_enemy 里随机抽导致「干扰型精英」跑出守护行为。
func _extraction_elite_type_for(archetype: String) -> String:
	match archetype:
		"signal_jammer": return "disruptor"
		"hold_breaker": return "guardian"
		"path_hunter": return "hunter"
		_: return ""

## 撤离台占用的格子：调度器绝不在这里刷怪，玩家守点时不会被凭空刷脸。
func _extraction_hold_cells() -> Array:
	var out: Array = []
	var radius := float((extraction_flow.get("rules", {}) as Dictionary).get("hold_radius", 96.0))
	var span := int(ceil(radius / EXTRACTION_CELL))
	var center := Vector2i(int(extraction_pad_pos.x / EXTRACTION_CELL), int(extraction_pad_pos.y / EXTRACTION_CELL))
	for gy in range(center.y - span, center.y + span + 1):
		for gx in range(center.x - span, center.x + span + 1):
			var cell_pos := Vector2(float(gx) * EXTRACTION_CELL + EXTRACTION_CELL * 0.5, float(gy) * EXTRACTION_CELL + EXTRACTION_CELL * 0.5)
			if cell_pos.distance_to(extraction_pad_pos) <= radius:
				out.append([gx, gy])
	return out

## 撤离模式专用波次：按阶段压力递增，且守点区永远空着。
func _spawn_extraction_wave(delta: float) -> void:
	# 警报塔静默窗口内不再新增敌人；窗口结束立刻恢复压力，不留"白送时间"。
	if facility_spawn_block > 0.0:
		extraction_spawn_timer = 0.0
		return
	extraction_spawn_timer -= delta
	if extraction_spawn_timer > 0.0 or extraction_director.is_empty():
		return
	extraction_spawn_timer = 2.4
	var phase := str((extraction_ctx as Dictionary).get("phase", RunContext.PHASE_EXPLORE))
	var occupied: Array = []
	for enemy in enemies:
		occupied.append([int(enemy.pos.x / EXTRACTION_CELL), int(enemy.pos.y / EXTRACTION_CELL)])
	# 墙体占用：调度器按 40 px 网格判断落点，墙里的格子等同于"已被占用"。
	occupied.append_array(world_map.get("blocked_40", []))
	# 实际存活数量回写调度器，击杀后并发上限立刻恢复。
	extraction_director["active_count"] = enemies.size()
	var wave := EncounterDirector.spawn_wave(
		extraction_director, phase, occupied, _extraction_hold_cells(),
		int(MAP.size.x / EXTRACTION_CELL), int(MAP.size.y / EXTRACTION_CELL))
	for entry in wave:
		var at := Vector2(float(entry["cell"][0]) * EXTRACTION_CELL + EXTRACTION_CELL * 0.5,
			float(entry["cell"][1]) * EXTRACTION_CELL + EXTRACTION_CELL * 0.5)
		var role_id := str(entry["kind"])
		var kind := _extraction_kind_for(role_id, str(entry.get("variant", "")))
		var is_elite := bool(entry.get("elite", false))
		var before_count := enemies.size()
		spawn_enemy(kind, at, is_elite, _extraction_elite_type_for(role_id) if is_elite else "")
		if is_elite and enemies.size() > before_count:
			# 精英词缀：同种子回放抽到同一组，兼容表在 systems/elite_affixes.gd。
			var affix_state: Dictionary = EncounterDirector.drain_affix_state(extraction_director)
			var affixes := EliteAffixes.roll(affix_state)
			extraction_director["affix_state"] = affix_state
			_apply_elite_affixes(enemies[-1], affixes)
			var elite_def: Dictionary = Catalog.ELITES.get(_extraction_elite_type_for(role_id), {})
			say("战术精英介入：" + str(elite_def.get("name", kind)) + "（" + EliteAffixes.label(affixes) + "）")


## 词缀的运行时效果：只改能读懂的那几项（速度/生命/减伤/透明度/增援数量/设施干扰）。
func _apply_elite_affixes(e: Dictionary, affixes: Array) -> void:
	if affixes.is_empty():
		return
	var mods := EliteAffixes.modifiers(affixes)
	e["affixes"] = affixes
	e["affix_tier"] = int(mods["tier"])
	e["affix_damage_taken"] = float(mods["damage_taken"])
	e["affix_alpha"] = float(mods["alpha"])
	e["affix_pad_pressure"] = float(mods["pad_pressure"])
	e["affix_pad_radius"] = float(mods["pad_radius"])
	e["speed"] = float(e["speed"]) * float(mods["speed"])
	e["hp"] = float(e["hp"]) * float(mods["hp"])
	e["max_life"] = float(e["max_life"]) * float(mods["hp"])
	# 增援：只带一次护卫，且受同屏上限约束，不做无限增援。
	for index in range(mini(int(mods["adds"]), 2)):
		if enemies.size() >= 26:
			break
		var offset := Vector2.from_angle(TAU * float(index) / 2.0) * 52.0
		spawn_enemy("looter", Vector2(e["pos"]) + offset)


## 设施干扰：精英活着且贴在撤离台附近时，守点与倒计时的节奏被拖慢/催快。
func _sabotage_pressure() -> float:
	if extraction_flow.is_empty():
		return 0.0
	var pressure := 0.0
	for enemy in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0 or float(enemy.get("affix_pad_pressure", 0.0)) <= 0.0:
			continue
		var radius := float(enemy.get("affix_pad_radius", 260.0))
		if Vector2(enemy["pos"]).distance_to(extraction_pad_pos) <= radius:
			pressure = maxf(pressure, float(enemy["affix_pad_pressure"]))
	return pressure

## 威胁预算推进：存活统计回写、来源加成、清空后的喘息（§29.2）。
## 注意预算只影响"还能不能再放人"，不改任何既有数值。
func _update_threat_budget(delta: float) -> void:
	if extraction_director.is_empty():
		return
	var budget: Dictionary = extraction_director.get("budget", {})
	if budget.is_empty():
		return
	var alive_roles: Dictionary = {}
	var alive_total := 0
	for enemy in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		alive_total += 1
		var kind := str(enemy.get("kind", ""))
		var role := EncounterDirector.role_of(kind)
		if role == "":
			role = "chase"
		alive_roles[role] = int(alive_roles.get(role, 0)) + 1
		if bool(enemy.get("elite", false)):
			alive_roles["elite"] = int(alive_roles.get("elite", 0)) + 1
	ThreatBudget.tick(budget, delta, alive_total, alive_roles)
	# 高风险区域：离出生点足够远时缓慢加压，鼓励走深而不是贴边磨。
	if world_map.has("spawn") and pos.distance_to(world_map["spawn"]) > 760.0:
		ThreatBudget.add_pressure(budget, "high_risk", delta * 0.25)
	# 滞留：20 秒内几乎没位移视为原地蹲守，缓慢加压（不能靠挂机把威胁清零）。
	if pos.distance_to(threat_idle_anchor) > 60.0:
		threat_idle_anchor = pos
		threat_idle_time = 0.0
	else:
		threat_idle_time += delta
		if threat_idle_time > 20.0:
			ThreatBudget.add_pressure(budget, "dwell", delta * 0.12)
	# 快速清理：只在"刚刚清空"这一下给喘息，长时间空场不继续补贴。
	if alive_total == 0 and not threat_was_empty:
		ThreatBudget.grant_respite(budget)
	threat_was_empty = alive_total == 0


## 每帧推进撤离状态机，并把事件翻译成既有 UI / 音频反馈。
func _update_extraction(delta: float) -> void:
	if extraction_flow.is_empty() or extraction_resolved:
		return
	_update_threat_budget(delta)
	# §20.4 撤离随机事件池：一局 2～3 个，同一时刻最多一个。
	_update_extraction_events(delta)
	# 1.2 六类设施的派生态：增援封锁窗口、情报揭示窗口、敌方扫描窗口。
	facility_spawn_block = maxf(facility_spawn_block - delta, 0.0)
	facility_reveal_left = maxf(facility_reveal_left - delta, 0.0)
	facility_scan_left = maxf(facility_scan_left - delta, 0.0)
	if facility_channel_index >= 0 and facility_channel_index < facility_sites.size():
		if not bool((facility_sites[facility_channel_index] as Dictionary).get("channeling", false)):
			facility_channel_index = -1
	# 电子干扰区没有按键：站在区域内就持续压制附近敌人的机动。
	if FacilitySites.zone_covers(facility_sites, "jam_zone", pos):
		for enemy in enemies:
			var enemy_at: Vector2 = enemy.pos
			if pos.distance_to(enemy_at) <= 150.0:
				slow(enemy, 0.2, 0.5, "facility_jam")
	var hold_radius := float((extraction_flow.get("rules", {}) as Dictionary).get("hold_radius", 96.0))
	ExtractionFlow.set_player_in_hold(extraction_flow, pos.distance_to(extraction_pad_pos) <= hold_radius)
	# 设施干扰词缀：撤离台附近的干扰精英会把守点/倒计时推进速度改掉（+25%）。
	var flow_delta := delta * (1.0 + _sabotage_pressure())
	for event in ExtractionFlow.update(extraction_flow, flow_delta):
		match event:
			"beacon_complete":
				say("信标已启动，守住撤离区。")
				sfx("extraction_signal_ready")
				# 信标亮起＝进入高风险收尾：本图主题 Boss 登场（预案 §4.1 / §6）。
				if not boss_spawned and BossProfiles.for_map(map_id, mode_id) != "":
					spawn_boss()
					boss_spawned = true
					say("%s 介入撤离区！" % BossProfiles.name_of(BossProfiles.for_map(map_id, mode_id)))
				# 进入守点阶段换紧张层（Level 3）：守点与随后 90 秒倒计时共用同一层。
				play_bgm("extraction_hold")
			"hold_interrupted":
				say("已离开撤离区，守点中断。")
				sfx("extraction_beacon_interrupt")
			"countdown_started":
				say("全局撤离倒计时开始！留在撤离区等待撤离。")
				sfx("extraction_countdown_warn")
			"countdown_expired":
				if ExtractionFlow.hud_state(extraction_flow).get("player_in_hold", false):
					_resolve_extraction(true, "撤离成功")
				else:
					_resolve_extraction(false, "撤离超时")
			_:
				pass

## ===== 1.2 WP6 撤离随机事件池（预案 §20.4）=====
##
## 五类事件：失联补给箱 / 临时电力故障 / 精英巡逻队 / 求救信号 / 撤离点异常。
## 调度器负责抽取与节奏（一局 2～3 个、每个一次、事件间冷却），本段负责把
## 「开始提示 → 进行状态 → 成功 / 失败 / 超时」落到真实世界状态上。

func _update_extraction_events(delta: float) -> void:
	if ext_event_state.is_empty():
		return
	if ext_event_id == "":
		var started := ExtractionEvents.update(ext_event_state, delta)
		if started.has("start"):
			_begin_ext_event(str(started["start"]))
		return
	if ext_event_stage == "warning":
		ext_event_time -= delta
		if ext_event_time <= 0.0:
			_activate_ext_event()
		return
	_tick_ext_event(delta)


func _begin_ext_event(id: String) -> void:
	var data: Dictionary = Catalog.EXTRACTION_EVENTS.get(id, {})
	if data.is_empty():
		_finish_ext_event("failure")
		return
	# 撤离点异常只在「终端已完成、信标具备启动条件」时才有意义；
	# 否则信号本来就是断的，事件既无风险也无收益，直接顺延而不是假装发生。
	if id == "extraction_delay" and not MissionGraph.main_done(extraction_mission):
		ext_event_state["active"] = false
		ext_event_state["index"] = int(ext_event_state.get("index", 0)) - 1
		ext_event_state["next_at"] = float(ext_event_state.get("elapsed", 0.0)) + 45.0
		return
	ext_event_id = id
	ext_event_stage = "warning"
	ext_event_time = float(data.get("warning", 4.0))
	ext_event_uid = -1
	ext_event_progress = 0.0
	ext_event_away = 0.0
	ext_event_wave = 0.0
	ext_event_site = -1
	ext_event_rewarded = false
	if id == "power_fault":
		ext_event_site = _pick_fault_site()
		if ext_event_site >= 0:
			ext_event_pos = Vector2((facility_sites[ext_event_site] as Dictionary)["pos"])
	elif id == "extraction_delay":
		ext_event_pos = extraction_pad_pos
	else:
		ext_event_pos = _pick_ext_event_point()
	say("撤离事件：%s · %s" % [str(data.get("name", id)), str(data.get("effect", ""))])


func _activate_ext_event() -> void:
	ext_event_stage = "active"
	var data: Dictionary = Catalog.EXTRACTION_EVENTS.get(ext_event_id, {})
	ext_event_time = float(data.get("duration", 30.0))
	match ext_event_id:
		"supply_cache":
			ext_event_uid = spawn_elite(ext_event_pos)
			for i in 2:
				spawn_enemy(pick_kind(), ext_event_pos + Vector2.from_angle(randf() * TAU) * randf_range(46.0, 84.0))
			say("失联补给箱已落地：清掉守卫再开箱。")
		"power_fault":
			if ext_event_site < 0 or not FacilitySites.apply_fault(facility_sites, ext_event_site, ext_event_time):
				_finish_ext_event("failure")
				return
			var site: Dictionary = facility_sites[ext_event_site]
			say("%s 断电：靠近后按交互抢修，可拿额外奖励。" % str(site.get("name", "设施")))
		"elite_patrol":
			ext_event_uid = spawn_elite(ext_event_pos)
			for i in 3:
				spawn_enemy(pick_kind(), ext_event_pos + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 90.0))
			say("精英巡逻队进入路线交汇处：击败精英拿高价值奖励。")
		"distress_signal":
			for i in 2:
				spawn_enemy(pick_kind(), ext_event_pos + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 90.0))
			say("收到求救信号：在信号点停留 6 秒完成救援，期间会持续引怪。")
		"extraction_delay":
			ExtractionFlow.set_signal_available(extraction_flow, false)
			sfx("extraction_beacon_interrupt")
			for i in 2:
				spawn_enemy(pick_kind(), extraction_pad_pos + Vector2.from_angle(randf() * TAU) * randf_range(90.0, 140.0))
			say("撤离点异常：信号中断，信标暂时无法启动。")


func _tick_ext_event(delta: float) -> void:
	match ext_event_id:
		"supply_cache":
			if ext_event_uid >= 0 and _enemy_by_uid(ext_event_uid).is_empty():
				chests.append({"pos": ext_event_pos, "taken": false, "relic_bonus": true})
				say("补给箱守卫已清除，高价值补给箱已解锁。")
				_finish_ext_event("success")
				return
			if ext_event_uid < 0:
				chests.append({"pos": ext_event_pos, "taken": false, "relic_bonus": true})
				_finish_ext_event("success")
				return
			ext_event_time -= delta
			if ext_event_time <= 0.0:
				say("补给箱自毁，守卫撤离。")
				_finish_ext_event("timeout")
		"power_fault":
			# 抢修/超时的判定在 _apply_facility_site_events 里，用设施模块的真实事件驱动，
			# 避免这里提前把"已恢复"当成"抢修成功"。
			ext_event_time -= delta
			if ext_event_time <= 0.0:
				_finish_ext_event("timeout")
		"elite_patrol":
			if ext_event_uid >= 0 and _enemy_by_uid(ext_event_uid).is_empty():
				chests.append({"pos": ext_event_pos, "taken": false, "relic_bonus": true})
				energy_fragments += 2
				say("巡逻队精英已击破：高价值箱与能量碎片 2 已入账。")
				_finish_ext_event("success")
				return
			ext_event_time -= delta
			if ext_event_time <= 0.0:
				say("巡逻队撤离了这片区域。")
				_finish_ext_event("timeout")
		"distress_signal":
			ext_event_time -= delta
			if pos.distance_to(ext_event_pos) <= 46.0:
				ext_event_progress += delta
				ext_event_away = 0.0
			else:
				ext_event_away += delta
				if ext_event_away >= 6.0:
					say("离开太久，求救信号消失。")
					_finish_ext_event("failure")
					return
			ext_event_wave -= delta
			if ext_event_wave <= 0.0 and ext_event_progress < 6.0:
				ext_event_wave = 5.0
				for i in 2:
					spawn_enemy(pick_kind(), ext_event_pos + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 96.0))
			if ext_event_progress >= 6.0:
				xp += 30
				add_temp(1)
				energy_fragments += 1
				say("救援完成：幸存者留下经验与补给。")
				_finish_ext_event("success")
				return
			if ext_event_time <= 0.0:
				say("求救信号中断。")
				_finish_ext_event("timeout")
		"extraction_delay":
			ext_event_time -= delta
			if ext_event_time <= 0.0:
				ExtractionFlow.set_signal_available(extraction_flow, MissionGraph.main_done(extraction_mission))
				xp += 15
				say("撤离点恢复：信号已稳定。")
				_finish_ext_event("success")


func _finish_ext_event(outcome: String) -> void:
	if ext_event_id == "extraction_delay":
		ExtractionFlow.set_signal_available(extraction_flow, MissionGraph.main_done(extraction_mission))
	if ext_event_uid >= 0:
		enemies = enemies.filter(func(enemy): return int(enemy.get("uid", -1)) != ext_event_uid)
	var entry := ExtractionEvents.finish(ext_event_state, outcome)
	if not entry.is_empty():
		dev_log_event(str(entry.get("id", "")), outcome)
	ext_event_id = ""
	ext_event_stage = ""
	ext_event_time = 0.0
	ext_event_uid = -1
	ext_event_progress = 0.0
	ext_event_away = 0.0
	ext_event_wave = 0.0
	ext_event_site = -1
	ext_event_rewarded = false


## 断电目标：优先电力节点（与"供电"语义一致），没有可用节点时退到监控/警报塔。
func _pick_fault_site() -> int:
	var preferred: Array = ["power_node", "surveillance_terminal", "alarm_tower"]
	for kind in preferred:
		var index := FacilitySites.find(facility_sites, str(kind))
		if index < 0:
			continue
		var site: Dictionary = facility_sites[index]
		if bool(site.get("used", false)) or float(site.get("fault_left", 0.0)) > 0.0:
			continue
		return index
	return -1


## 事件落点：离玩家 260～420 px，且尽量离上一次事件 400 px 以上（同区不连叠）。
func _pick_ext_event_point() -> Vector2:
	var best := Vector2.ZERO
	var best_score := -INF
	for i in 8:
		var raw: Vector2 = pos + Vector2.from_angle(randf() * TAU) * randf_range(260.0, 420.0)
		raw = raw.clamp(Vector2(60.0, 60.0), MAP.size - Vector2(60.0, 60.0))
		var candidate: Vector2 = MapLayout.snap_to_open(world_map, raw, 16.0)
		if candidate == Vector2.ZERO:
			candidate = raw
		var spacing := 400.0 if ext_event_last_pos == Vector2.ZERO else minf(candidate.distance_to(ext_event_last_pos), 400.0)
		var score := spacing - absf(candidate.distance_to(pos) - 330.0) * 0.2
		if score > best_score:
			best_score = score
			best = candidate
	ext_event_last_pos = best
	return best


## 复盘用：事件序列写入开发者日志（不弹给玩家）。
func dev_log_event(id: String, outcome: String) -> void:
	if id == "":
		return
	dev_events.append({"id": id, "outcome": outcome, "at": time})


## 撤离结算：写结算快照并按复合去重键入账，重复结算不重复发奖。
func _resolve_extraction(success: bool, reason: String) -> void:
	if extraction_resolved:
		return
	extraction_resolved = true
	# 1.2 撤离变体指标：记录撤离完成时间与带出高价值物资（成功撤离至少带出一项基础回收物）。
	if success:
		extraction_complete_time = time
		extraction_high_value_carried = maxi(1, extraction_high_value_carried)
	var outcome := ExtractionFlow.REASON_SUCCESS if success else ExtractionFlow.REASON_TIMEOUT
	var resolution := ExtractionFlow.resolve(extraction_flow, outcome)
	var claimed := false
	if success:
		claimed = RewardLedger.claim_reward(extraction_ledger, "extraction:" + str(outcome))
		extraction_ctx["reward_claimed"] = claimed
	sfx("extraction_success" if success else "extraction_fail")
	say(reason)
	finish_run(success, reason)

## 交互入口：终端完成任务，撤离台启动信标。
func _extraction_interact() -> void:
	match extraction_interact:
		"device":
			if MissionGraph.interact(extraction_mission, "main", extraction_ctx):
				RunContext.transition(extraction_ctx, RunContext.PHASE_OBJECTIVE)
				ExtractionFlow.set_signal_available(extraction_flow, true)
				# 撤离点异常期间即使终端完成，信号也要保持中断，等事件结束再恢复。
				if ext_event_id == "extraction_delay" and ext_event_stage == "active":
					ExtractionFlow.set_signal_available(extraction_flow, false)
					say("终端已启动，但撤离点信号仍不稳定。")
				# 主任务完成即加压一档：拿到目标后压力上台阶，而不是原样继续。
				if not extraction_director.is_empty():
					ThreatBudget.add_pressure(extraction_director.get("budget", {}), "mission")
				say("信标终端已启动，前往撤离台。")
				sfx("extraction_signal_ready")
				# 1.2 便携电容：完成设施交互恢复技能冷却（撤离入口）。
				if _relic_1_2_held("portable_capacitor"):
					var pc: Dictionary = relic_1_2_state["portable_capacitor"]
					var used := int(pc.get("used", 0))
					var cap := int(Relics1_2.DEFINITIONS["portable_capacitor"].get("per_run_limit", 3))
					if used < cap:
						pc["used"] = used + 1
						relic_1_2_state["portable_capacitor"] = pc
						_restore_skill_cooldowns(float(Relics1_2.DEFINITIONS["portable_capacitor"].get("cd_restore", 0.08)))
						say("便携电容：技能冷却恢复")
		"pad":
			# 1.2 备用电池：缩短撤离信标启动总时长（启动前生效，不追溯）。
			if _relic_1_2_held("backup_battery"):
				var bb_rules: Dictionary = extraction_flow.get("rules", {})
				var bb_reduce := float(Relics1_2.DEFINITIONS["backup_battery"].get("reduce_percent", 0.12))
				var bb_cap := float(Relics1_2.DEFINITIONS["backup_battery"].get("max_total_percent", 0.20))
				var bb_value := _relic_1_2_value("backup_battery")
				if bb_value <= 0.0: bb_value = bb_reduce
				var shorten := minf(bb_value, bb_cap)
				if bb_rules.has("beacon_seconds") and not bool(bb_rules.get("beacon_shortened", false)):
					bb_rules["beacon_seconds"] = float(bb_rules["beacon_seconds"]) * (1.0 - shorten)
					bb_rules["beacon_shortened"] = true
					extraction_flow["rules"] = bb_rules
			# 1.2 破拆工具：进一步缩短撤离信标启动时长（与备用电池叠加，各自封顶）。
			if _relic_1_2_held("breach_tool"):
				var bt_rules: Dictionary = extraction_flow.get("rules", {})
				var bt_value := _relic_1_2_value("breach_tool")
				if bt_value <= 0.0: bt_value = float(Relics1_2.DEFINITIONS["breach_tool"].get("first", 0.25))
				var bt_cap := float(Relics1_2.DEFINITIONS["breach_tool"].get("max_shorten", 0.35))
				if bt_rules.has("beacon_seconds") and not bool(bt_rules.get("beacon_breach_tool", false)):
					bt_rules["beacon_seconds"] = float(bt_rules["beacon_seconds"]) * (1.0 - minf(bt_value, bt_cap))
					bt_rules["beacon_breach_tool"] = true
					extraction_flow["rules"] = bt_rules
			# 1.2 信号破解器：缩短守点等待时长（映射「警报增援缩短」，上限 30%）。
			if _relic_1_2_held("signal_cracker"):
				var sc_rules: Dictionary = extraction_flow.get("rules", {})
				var sc_value := _relic_1_2_value("signal_cracker")
				if sc_value <= 0.0: sc_value = float(Relics1_2.DEFINITIONS["signal_cracker"].get("first", 0.20))
				var sc_cap := float(Relics1_2.DEFINITIONS["signal_cracker"].get("max_shorten", 0.30))
				if sc_rules.has("hold_seconds") and not bool(sc_rules.get("hold_signal_cracked", false)):
					sc_rules["hold_seconds"] = float(sc_rules["hold_seconds"]) * (1.0 - minf(sc_value, sc_cap))
					sc_rules["hold_signal_cracked"] = true
					extraction_flow["rules"] = sc_rules
			if ExtractionFlow.start_beacon(extraction_flow):
				say("信标启动中，保持在撤离区。")
				sfx("extraction_beacon_start")
				# 1.2 应急装甲：首次启动信标获得护盾（每局一次）。
				if _relic_1_2_held("emergency_armor") and not _relic_1_2_used("emergency_armor"):
					_set_relic_1_2_used("emergency_armor")
					_grant_armor_shield()
			elif not MissionGraph.main_done(extraction_mission):
				# 1.2 备用信标：主任务未完成（撤离点失效）时，可消耗一次替代信标强制启动。
				if _relic_1_2_held("backup_beacon") and not _relic_1_2_used("backup_beacon"):
					_set_relic_1_2_used("backup_beacon")
					if ExtractionFlow.start_beacon(extraction_flow):
						say("备用信标已启动（主任务未完成，紧急撤离）。")
						sfx("extraction_beacon_start")
					else:
						say("备用信标启动失败。")
						sfx("ui_error")
				else:
					say("主任务未完成，撤离点尚未开放。")
					sfx("ui_error")
			else:
				say("当前无法启动信标。")
				sfx("ui_error")

## 1.2 撤离模式的世界标记：信标终端与撤离台。
## 撤离台用"内环 + 十字"而不是只靠颜色，色弱与低亮度下也能读出范围。
func draw_extraction_markers() -> void:
	var pulse := 0.5 + 0.5 * sin(time * 3.0)
	# §20.4 事件落点：预警阶段橙色细环，进行阶段黄色粗环；
	# 颜色之外再加内外双环与十字，避免只靠色相区分（§34 双通道表达）。
	if ext_event_id != "":
		var ev_color := Color("ffc62e") if ext_event_stage == "active" else Color("ff9c45")
		var ev_radius := 26.0 if ext_event_stage == "active" else 20.0
		draw_arc(ext_event_pos, ev_radius + pulse * 6.0, 0.0, TAU, 24, ev_color, 2.0)
		draw_arc(ext_event_pos, ev_radius * 0.4, 0.0, TAU, 16, ev_color, 2.0)
		draw_line(ext_event_pos + Vector2(-12, 0), ext_event_pos + Vector2(12, 0), ev_color, 2.0)
		draw_line(ext_event_pos + Vector2(0, -12), ext_event_pos + Vector2(0, 12), ev_color, 2.0)
	soft_disc(extraction_device_pos, 26.0, Color(0.41, 0.73, 0.64), 0.16, 3)
	draw_arc(extraction_device_pos, 20.0 + pulse * 5.0, 0.0, TAU, 24, Color(0.41, 0.73, 0.64, 0.85), 2.0)
	draw_rect(Rect2(extraction_device_pos - Vector2(6, 6), Vector2(12, 12)), Color("bff0dd"))
	var rules: Dictionary = extraction_flow.get("rules", {})
	var pad_radius := float(rules.get("hold_radius", 96.0))
	var pad_color := Color(0.41, 0.73, 0.64, 0.85)
	var phase := str((extraction_ctx as Dictionary).get("phase", RunContext.PHASE_EXPLORE))
	if phase == RunContext.PHASE_COUNTDOWN:
		pad_color = Color(1.0, 0.33, 0.41, 0.9)
	elif phase == RunContext.PHASE_HOLD or phase == RunContext.PHASE_BEACON:
		pad_color = Color(1.0, 0.78, 0.2, 0.9)
	var pad_tex: Texture2D = Art12.tex("evac_pad")
	if pad_tex != null:
		# 静态地标叠在运行时高亮环下面：暗图里先靠它定位，再靠环读状态。
		var pad_span := pad_radius * 2.2
		var pad_rect := Rect2(extraction_pad_pos - Vector2(pad_span, pad_span) * 0.5, Vector2(pad_span, pad_span))
		draw_texture_rect(pad_tex, pad_rect, false, Color(1, 1, 1, 0.72))
	draw_arc(extraction_pad_pos, pad_radius, 0.0, TAU, 48, pad_color, 2.0)
	draw_arc(extraction_pad_pos, pad_radius * 0.34, 0.0, TAU, 24, pad_color, 2.0)
	draw_line(extraction_pad_pos + Vector2(-9, 0), extraction_pad_pos + Vector2(9, 0), pad_color, 2.0)
	draw_line(extraction_pad_pos + Vector2(0, -9), extraction_pad_pos + Vector2(0, 9), pad_color, 2.0)

func show_base() -> void:
	title.text = "// 远征基地"
	var stats = profile.get("stats", {})
	info.text = "出击次数 %d · 胜利 %d · 累计击杀 %d\n基地目前提供内容查看与存档状态；不提供永久战斗属性加成。" % [int(stats.get("runs",0)),int(stats.get("wins",0)),int(stats.get("kills",0))]
	show_cards([{"id":"codex","tag":"ARCHIVE","name":"内容档案","desc":"查看已发现内容", "color":Color("55d9e8")},{"id":"achievements","tag":"RECORD","name":"成就与纪录","desc":"查看远征成果", "color":Color("ffd23f")},{"id":"war_archive","tag":"ARCHIVE","name":"战区档案","desc":"撤离次数、回收纪录与最近远征", "color":Color("69b9a2")},{"id":"challenge_archive","tag":"CHALLENGES","name":"挑战档案","desc":"各挑战各难度的评级与徽记", "color":Color("b78bff")},{"id":"back_menu","tag":"BACK","name":"返回主菜单","desc":"","color":Color("697386")}])


## §10 局外战区档案：撤离成败、累计/最高单局回收、角色分布与最近远征。
func show_war_archive() -> void:
	var archive := WarArchive.ensure(profile)
	title.text = "// 战区档案"
	var success := int(archive.get("extraction_success", 0))
	var fail := int(archive.get("extraction_fail", 0))
	var total := success + fail
	var rate := 0.0 if total <= 0 else float(success) * 100.0 / float(total)
	var best_run: Dictionary = archive.get("resources_best_run", {})
	var best_text := "暂无记录"
	if not best_run.is_empty():
		var best_map := str(ModeRegistry.MAPS.get(str(best_run.get("map", "")), {}).get("name", best_run.get("map", "")))
		var best_hero := str(Data.CHARACTERS.get(str(best_run.get("hero", "")), {}).get("name", best_run.get("hero", "")))
		best_text = "%d 件 · %s · %s · %s" % [int(best_run.get("resources", 0)), best_map, best_hero, format_time(float(best_run.get("time", 0.0)))]
	var history: Array = archive.get("history", [])
	var lines: Array[String] = []
	lines.append("撤离 %d 次：成功 %d · 失败 %d · 成功率 %.0f%%" % [total, success, fail, rate])
	lines.append("累计回收 %d 件 · 最高单局回收 %s" % [int(archive.get("resources_total", 0)), best_text])
	lines.append("主任务 %d · 支线 %d · 精英 %d · Boss %d" % [int(archive.get("missions_main", 0)), int(archive.get("missions_side", 0)), int(archive.get("elite_kills", 0)), int(archive.get("boss_kills", 0))])
	if not history.is_empty():
		lines.append("—— 最近远征 ——")
		for i in range(maxi(0, history.size() - 5), history.size()):
			var entry: Dictionary = history[i]
			var map_name := str(ModeRegistry.MAPS.get(str(entry.get("map", "")), {}).get("name", entry.get("map", "")))
			var hero_name := str(Data.CHARACTERS.get(str(entry.get("hero", "")), {}).get("name", entry.get("hero", "")))
			lines.append("%s · %s · %s · 击杀 %d · %s" % [map_name, hero_name, format_time(float(entry.get("time", 0.0))), int(entry.get("kills", 0)), "撤离成功" if bool(entry.get("success", false)) else "未撤离"])
	else:
		lines.append("还没有远征记录。完成一局撤离后会写在这里。")
	info.text = "\n".join(lines)
	show_cards([{"id":"war_archive_back","tag":"BACK","name":"返回基地","desc":"","color":Color("697386")}])

func show_codex() -> void:
	title.text = "// 战术档案"
	info.text = "角色档案内按角色展开技能分支；其他资料按类别查看。"
	show_cards([
		{"id":"codex_category:heroes","tag":"PERSONNEL","name":"角色总览","desc":"角色资料与专属技能分支", "color":Color("55d9e8")},
		{"id":"codex_category:relics","tag":"RELICS","name":"藏品档案","desc":"31 件藏品与触发规则", "color":Color("d5b56b")},
		{"id":"codex_category:enemies","tag":"HOSTILES","name":"敌人档案","desc":"基础敌人与机制精英", "color":Color("c76d72")},
		{"id":"codex_category:bosses","tag":"BOSS","name":"Boss 档案","desc":"地图终局 Boss", "color":Color("d58b68")},
		{"id":"codex_category:world","tag":"THEATER","name":"战场档案","desc":"地图、动态事件与设施", "color":Color("69b9a2")},
		{"id":"back_menu","tag":"BACK","name":"返回主菜单","desc":"", "color":Color("788394")}
	])

func set_pinned_back(action: String, label: String = "‹ 返回上一级") -> void:
	pinned_back_action = action
	pinned_back_requested = true
	if is_instance_valid(pinned_back_button):
		# 图标已经是一个左箭头，文字里再带一个"‹"就重复了。
		var text := label.trim_prefix("‹ ").trim_prefix("‹")
		pinned_back_button.text = text
		pinned_back_button.visible = true

func _on_pinned_back_pressed() -> void:
	sfx("ui_back")
	if pinned_back_action != "":
		choose({"id": pinned_back_action})

func show_codex_category(category: String) -> void:
	if category == "heroes" or category == "skills":
		show_hero_roster()
		return
	var offers = []
	match category:
		"relics":
			title.text = "// 藏品档案"
			for id in Data.RELICS:
				var relic = Data.RELICS[id]
				var found: Array = profile.get("codex",{}).get("relics",[])
				var known = found.has(id)
				offers.append({"id":"codex_entry","tag":str(relic.type)+(" · 已发现" if known else " · 未发现"),"name":relic.name if known else "未知藏品", "desc":relic.desc if known else "在远征中获得该藏品后解锁完整档案。","color":Color("b78bff") if known else Color("596273")})
		"enemies":
			title.text = "// 敌人档案"
			var encountered_enemies: Array = profile.get("codex", {}).get("enemies_encountered", profile.get("codex", {}).get("enemies", []))
			for id in Data.KINDS:
				var known_enemy := encountered_enemies.has(id)
				var enemy_data = Data.KINDS[id]
				# 撤离专属的六个具名敌人不能标成「基础敌人」，否则档案里和
				# grunt/runner 混在一栏，玩家会找不到它们该在哪张图出现。
				var codex_tag := "撤离目标" if (enemy_data.get("modes", []) as Array).has("extraction") else "基础敌人"
				offers.append({"id":"codex_entry","tag":codex_tag+" · "+("已遭遇" if known_enemy else "未遭遇"),"name":id if known_enemy else "未知目标","desc":("生命倍率 %.1f · 移速 %.0f · 接触伤害 %d" % [enemy_data.hp,enemy_data.speed,enemy_data.hit]) if known_enemy else "遭遇该敌人后解锁资料。","color":Color("8b96aa") if known_enemy else Color("596273")})
			var encountered_elites: Array = profile.get("codex", {}).get("elites_encountered", [])
			for id in Catalog.ELITES:
				var elite = Catalog.ELITES[id]
				var known_elite := encountered_elites.has(id)
				offers.append({"id":"codex_entry","tag":"机制精英 · "+("已遭遇" if known_elite else "未遭遇"),"name":elite.name if known_elite else "未知精英","desc":("反制："+elite.counter+"\n"+elite.behavior) if known_elite else "遭遇该精英后解锁行为与反制资料。","color":Color("c76d72") if known_elite else Color("596273")})
		"bosses":
			title.text = "// Boss 档案"
			for id in Catalog.BOSSES:
				var boss = Catalog.BOSSES[id]
				var defeated_bosses: Array = profile.get("codex",{}).get("bosses",[])
				var encountered_bosses: Array = profile.get("codex",{}).get("bosses_encountered", [])
				var encountered_boss := encountered_bosses.has(id) or defeated_bosses.has(id)
				var defeated_boss := defeated_bosses.has(id)
				var boss_desc: String = ("阶段："+str(boss.phases)+"\n弱点："+boss.weakness+"\n战斗提示：击破两个弱点节点可解除大部分装甲减伤。") if defeated_boss else ("已遭遇；击败该目标后解锁完整阶段与反制资料。" if encountered_boss else "首次遭遇对应地图终局目标后解锁资料。")
				offers.append({"id":"codex_entry","tag":ModeRegistry.MAPS[id].name+(" · 已击破" if defeated_boss else (" · 已遭遇" if encountered_boss else " · 未遭遇")),"name":boss.name if encountered_boss else "未识别目标","desc":boss_desc,"color":Color("d58b68") if encountered_boss else Color("596273")})
		"world":
			title.text = "// 战场档案"
			for id in ModeRegistry.MAPS:
				var map_data = ModeRegistry.MAPS[id]
				offers.append({"id":"codex_entry","tag":"地图区域","name":map_data.name,"desc":map_data.desc+"\n"+map_data.rule,"color":Color(map_data.color)})
			for id in Catalog.EVENTS:
				var event_data = Catalog.EVENTS[id]
				offers.append({"id":"codex_entry","tag":"动态事件","name":event_data.name,"desc":event_data.effect+"\n奖励："+event_data.reward,"color":Color("d5b56b")})
			for id in Catalog.FACILITIES:
				var facility = Catalog.FACILITIES[id]
				offers.append({"id":"codex_entry","tag":"地图设施","name":facility.name,"desc":facility.effect,"color":Color("69b9a2")})
	info.text = "档案条目 %d 项。横向滑动浏览；返回入口固定在列表上方。" % offers.size()
	set_pinned_back("back_codex", "‹ 返回档案分类")
	show_cards(offers)

func show_hero_roster() -> void:
	codex_hero_id = ""
	codex_expanded_branch = ""
	title.text = "// 角色总览"
	info.text = "选择角色查看定位、基础资料与专属技能树。技能分支默认收起。"
	var offers = []
	for id in Data.CHARACTERS:
		var c = Data.CHARACTERS[id]
		offers.append({"id":"codex_hero:"+id,"tag":c.code,"name":c.name,"desc":c.desc,"color":Color(c.color),"icon":"semmelweis_portrait" if id == "semmelweis" else id})
	set_pinned_back("back_codex", "‹ 返回档案分类")
	show_cards(offers)

func show_hero_overview(hero_id: String) -> void:
	codex_hero_id = hero_id
	var c = Data.CHARACTERS[hero_id]
	var accent := Color(c.color)
	title.text = "// %s · 角色总览" % c.code
	info.text = "点开分支查看 10 级实际成长与两个进化方向。"
	for child in detail_list.get_children():
		detail_list.remove_child(child)
		child.queue_free()
	set_pinned_back("back_hero_roster", "‹ 返回角色列表")
	# 换角色/换分支都要从头看，沿用上一页的滚动位置会让页头直接消失。
	detail_scroll.scroll_vertical = 0
	detail_list.add_theme_constant_override("separation", 6)
	detail_list.add_child(codex_hero_header(hero_id, accent))
	var branch_ids: Array = c.exclusive.keys()
	for index in branch_ids.size():
		var branch := str(branch_ids[index])
		var expanded: bool = codex_expanded_branch == branch
		var row := codex_branch_row(hero_id, branch, index, accent, expanded)
		detail_list.add_child(row)
		if expanded:
			codex_expanded_row = row
			codex_expanded_panel = codex_branch_detail(hero_id, branch, accent)
			detail_list.add_child(codex_expanded_panel)
			_scroll_codex_to_expanded(row)
	var note := make_label("高亮的 3 / 5 / 10 级会改变机制，其余等级只提升数值。", 9, Color("7d8798"))
	detail_list.add_child(note)
	detail_scroll.visible = true
	card_scroll.visible = false
	relic_scroll.visible = false
	overlay.visible = true
	# 这一页不走 show_cards，所以要把"待消费"标记清掉：否则下一个卡片页会
	# 沿用这里设的返回文案与动作，在设置页上点"返回"会跳去角色列表。
	pinned_back_requested = false


## 展开分支后把它滚进视野，否则展开的永远在折叠线以下，看着像没反应。
## 容器要两帧才把子节点的 position 回填完，一帧就滚会滚到上一次布局的旧位置。
## 锚点取分支行本身：只滚到详情面板的话，刚点开的标题会被顶出视野。
func _scroll_codex_to_expanded(anchor: Control) -> void:
	for _i in 2:
		await get_tree().process_frame
	if anchor == null or not is_instance_valid(anchor) or not detail_scroll.visible:
		return
	if codex_expanded_row != anchor:
		return
	detail_scroll.scroll_vertical = int(maxf(anchor.position.y - 4.0, 0.0))


## 图鉴页头：左边一帧像素立绘，右边是代号、定位、规模数据。
## 原来只有一行居中文字，整页读起来像一份没排过版的清单。
func codex_hero_header(hero_id: String, accent: Color) -> PanelContainer:
	var c = Data.CHARACTERS[hero_id]
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("121a2b")
	style.border_color = Color(accent, 0.55)
	style.border_width_left = 3
	style.set_corner_radius_all(4)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(accent.r * 0.18, accent.g * 0.18, accent.b * 0.18, 0.95)
	frame_style.border_color = Color(accent, 0.45)
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(4)
	frame_style.content_margin_left = 5.0
	frame_style.content_margin_right = 5.0
	frame_style.content_margin_top = 5.0
	frame_style.content_margin_bottom = 5.0
	frame.add_theme_stylebox_override("panel", frame_style)
	var portrait := TextureRect.new()
	var portrait_tex: Texture2D = null
	if hero_id == "semmelweis" and textures.has("semmelweis_portrait"):
		portrait_tex = textures["semmelweis_portrait"]
	elif textures.has(hero_id):
		portrait_tex = textures[hero_id]
	portrait.texture = portrait_tex
	portrait.custom_minimum_size = Vector2(46, 46)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)
	row.add_child(frame)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var code_label := make_label(str(c.code), 9, accent.lightened(0.3))
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(code_label)
	var name_label := make_label(str(c.name), 18, Color.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(name_label)
	var desc_label := make_label(str(c.desc), 11, Color("c6cfda"))
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(desc_label)
	var evo_total := 0
	for branch_id in c.evolutions:
		evo_total += c.evolutions[branch_id].size()
	var meta := make_label("专属分支 %d 条 · 进化 %d 种 · 基础射程 %d" % [c.exclusive.size(), evo_total, int(c.range)], 9, Color("8592a6"))
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(meta)
	return panel


## 一条技能分支的折叠行：序号、名称、10 级刻度、展开箭头。
func codex_branch_row(hero_id: String, branch: String, index: int, accent: Color, expanded: bool) -> Button:
	var c = Data.CHARACTERS[hero_id]
	var row := Button.new()
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, 40)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 展开态用角色色压暗的底，收起态用中性冷灰：视线先落在"打开的那一条"。
	var base_tint := Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.24, 0.95) if expanded else Color(0.075, 0.095, 0.155)
	row.add_theme_stylebox_override("normal", ui_button_style(base_tint))
	row.add_theme_stylebox_override("hover", ui_button_style(base_tint.lightened(0.12)))
	row.add_theme_stylebox_override("pressed", ui_button_style(base_tint.darkened(0.15)))
	row.pressed.connect(ui_click)
	row.pressed.connect(toggle_codex_branch.bind(hero_id, branch))
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_right = -10
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	var number_label := make_label("%02d" % (index + 1), 9, accent.lightened(0.05))
	number_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	number_label.custom_minimum_size = Vector2(16, 0)
	number_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(number_label)
	var branch_name := make_label(str(c.exclusive[branch][0]), 15, Color.WHITE)
	branch_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	branch_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	branch_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(branch_name)
	var pips := LevelPips.new()
	pips.accent = accent
	pips.custom_minimum_size = Vector2(86, 14)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pips)
	var chevron := make_label("▾" if expanded else "›", 14, accent.lightened(0.2))
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(chevron)
	return row


## 展开后的分支详情：机制说明 → 两个进化方向 → 每级实际变化。
## 数值全部来自 SkillText，和 main.gd 里真正生效的公式同源，不会出现
## "图鉴写 +2、实战只 +1" 这类对不上的情况。
func codex_branch_detail(hero_id: String, branch: String, accent: Color) -> PanelContainer:
	var c = Data.CHARACTERS[hero_id]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ui_inset_style(accent, 0.13))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	var summary := make_label(str(c.exclusive[branch][1]), 11, Color("d3dbe7"))
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(summary)
	col.add_child(ui_section_label("EVOLUTION · 进化方向（占用专属槽位）", accent))
	var evo_row := HBoxContainer.new()
	evo_row.add_theme_constant_override("separation", 6)
	col.add_child(evo_row)
	if c.evolutions.has(branch):
		for evo_id in c.evolutions[branch]:
			var evo = c.evolutions[branch][evo_id]
			var chip := PanelContainer.new()
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var chip_style := StyleBoxFlat.new()
			chip_style.bg_color = Color(0.10, 0.12, 0.19, 0.92)
			chip_style.border_color = Color("d5b56b", 0.35)
			chip_style.set_border_width_all(1)
			chip_style.set_corner_radius_all(3)
			chip_style.content_margin_left = 8.0
			chip_style.content_margin_right = 8.0
			chip_style.content_margin_top = 6.0
			chip_style.content_margin_bottom = 6.0
			chip.add_theme_stylebox_override("panel", chip_style)
			var chip_col := VBoxContainer.new()
			chip_col.add_theme_constant_override("separation", 2)
			chip.add_child(chip_col)
			var evo_name := make_label("◈ " + str(evo[0]), 12, Color("ffd98a"))
			evo_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			chip_col.add_child(evo_name)
			var evo_desc := make_label(str(evo[1]), 10, Color("a9b5c6"))
			evo_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			chip_col.add_child(evo_desc)
			# 塞梅尔维斯的两个进化再补一行数值要点，图鉴与卡片口径一致。
			if hero_id == "semmelweis" and SemRules.BRANCHES.has(branch):
				var point_label := make_label("· " + "；".join(SemRules.evolution_points(branch, str(evo_id))), 9, Color("d8b96a"))
				point_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				chip_col.add_child(point_label)
			evo_row.add_child(chip)
	col.add_child(ui_section_label("LEVEL CURVE · 升级前 → 升级后", accent))
	# 塞梅尔维斯走三列表格（等级 / before→after / Δ），数字全部来自
	# SemRules.preview()；其他角色仍用一行一句的旧版式，行为不变。
	var use_rule_rows := hero_id == "semmelweis" and SemRules.BRANCHES.has(branch)
	if use_rule_rows:
		var curve := GridContainer.new()
		curve.columns = 3
		curve.add_theme_constant_override("h_separation", 10)
		curve.add_theme_constant_override("v_separation", 3)
		col.add_child(curve)
		for header in ["等级", "升级前 → 升级后", "变化"]:
			curve.add_child(make_label(header, 9, Color("697386")))
		for level in range(1, 10):
			var next_level := level + 1
			var milestone := LevelPips.MILESTONES.has(next_level)
			var color := Color("8ee6a8") if milestone else Color("a4b2c4")
			var rows := SemRules.preview(branch, level)
			var before_after := "—"
			var delta_text := "—"
			if not rows.is_empty():
				var parts: Array = []
				for row in rows.slice(0, 2):
					parts.append(SemRules.row_text(row, true))
				before_after = " · ".join(parts)
				delta_text = SemRules.row_delta_text(rows[0])
			curve.add_child(make_label("Lv%d→%d" % [level, next_level], 9, color))
			curve.add_child(make_label(before_after, 9, color))
			curve.add_child(make_label(delta_text, 9, Color("7fe0b4") if milestone else Color("6f8fa8")))
	else:
		for level in range(1, 10):
			var next_level := level + 1
			var milestone := LevelPips.MILESTONES.has(next_level)
			var line := make_label("Lv%d → %d    %s" % [level, next_level, SkillText.delta(branch, level)], 10, Color("8ee6a8") if milestone else Color("a4b2c4"))
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			col.add_child(line)
	return panel

func toggle_codex_branch(hero_id: String, branch: String) -> void:
	codex_expanded_branch = "" if codex_expanded_branch == branch else branch
	show_hero_overview(hero_id)

func show_achievements() -> void:
	title.text = "// 成就与个人纪录"
	var ach: Array = profile.get("achievements", [])
	var names = {"first_run":"初次出击","first_win":"首次胜利","hundred_kills":"百人斩","thousand_kills":"千人斩","level_ten":"构筑成形","first_elite":"精英猎手","first_boss":"终局清除","all_heroes":"全员出战"}
	var offers = []
	for id in names:
		var unlocked = ach.has(id)
		offers.append({"id":"achievement_entry","tag":"已解锁" if unlocked else "未解锁","name":names[id],"desc":"已达成" if unlocked else "继续远征以达成此目标。","color":Color("ffd23f") if unlocked else Color("697386")})
	# 1.2 新增成就（撤离 / 挑战类）。
	for id in Achievements1_2.DEFINITIONS:
		if names.has(id):
			continue
		var unlocked := ach.has(id)
		var hidden := bool(Achievements1_2.DEFINITIONS[id].get("hidden", false))
		# §9.2 隐藏成就：未解锁前只显示"隐藏"，不泄露名称与条件。
		if hidden and not unlocked:
			offers.append({"id":"achievement_entry","tag":"隐藏","name":"？？？","desc":"达成后才会揭示。","color":Color("697386")})
			continue
		offers.append({"id":"achievement_entry","tag":"已解锁" if unlocked else "未解锁","name":str(Achievements1_2.DEFINITIONS[id]["name"]),"desc":"已达成" if unlocked else "继续远征以达成此目标。","color":Color("ffd23f") if unlocked else Color("697386")})
	var total_ach := Achievements1_2.DEFINITIONS.size()
	info.text = "已解锁成就：%d / %d · 累计出击 %d · 胜利 %d · 击杀 %d" % [ach.size(), total_ach, int(profile.stats.get("runs",0)), int(profile.stats.get("wins",0)), int(profile.stats.get("kills",0))]
	offers.append({"id":"records","tag":"RECORDS","name":"详细纪录","desc":"按模式与地图查看个人最佳","color":Color("55d9e8")})
	offers.append({"id":"back_menu","tag":"BACK","name":"返回主菜单","desc":"","color":Color("697386")})
	show_cards(offers)

func format_record_detail(result: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("%s · 击杀 %d · 等级 %d · %s" % [format_time(float(result.get("time", 0.0))), int(result.get("kills", 0)), int(result.get("level", 1)), "完成" if result.get("success", false) else "撤离/失败"])
	lines.append("伤害 %.0f · 承受伤害 %d · HP损失 %d · 实际治疗 %d" % [float(result.get("damage_dealt", 0.0)), int(result.get("damage_taken", 0)), int(result.get("hp_damage", result.get("damage_taken", 0))), int(result.get("healing", 0))])
	if result.has("shield_gained"):
		lines.append("临时护盾：获得 %d · 吸收 %d · 到期 %d · 溢出 %d · 剩余 %d" % [int(result.get("shield_gained", 0)), int(result.get("shield_absorbed", 0)), int(result.get("shield_expired", 0)), int(result.get("shield_overflow", 0)), int(result.get("shield_remaining", 0))])
	else:
		lines.append("临时护盾：旧纪录未区分获得/吸收/剩余量")
	if bool(result.get("boss_spawned", false)):
		if float(result.get("boss_kill_time", -1.0)) >= 0.0:
			lines.append("Boss 用时 %.1fs · 预警攻击命中 %d 次" % [float(result.get("boss_kill_time", 0.0)), int(result.get("boss_attack_player_hits", 0))])
		else:
			lines.append("Boss 战未完成 · 已遭遇攻击命中 %d 次" % int(result.get("boss_attack_player_hits", 0)))
		var phase_times: Dictionary = result.get("boss_phase_times", {})
		var phase_lines: Array[String] = []
		for phase_key in phase_times: phase_lines.append("阶段%s %.1fs" % [str(phase_key), float(phase_times[phase_key])])
		if not phase_lines.is_empty(): lines.append("Boss 阶段耗时：" + " · ".join(phase_lines))
		var weakpoint_times: Array = result.get("boss_weakpoint_break_times", [])
		if not weakpoint_times.is_empty(): lines.append("弱点破坏时间：" + " · ".join(weakpoint_times.map(func(value): return "%.1fs" % float(value))))
	var control_sources: Dictionary = result.get("control_by_source", {})
	if not control_sources.is_empty():
		var control_lines: Array[String] = []
		for control_source in control_sources: control_lines.append("%s %.1fs" % [str(control_source), float(control_sources[control_source])])
		lines.append("有效控制：" + " · ".join(control_lines))
		lines.append("控制尝试 %d · 有效 %d" % [int(result.get("control_attempts", 0)), int(result.get("control_effective", 0))])
	var sources: Dictionary = result.get("damage_by_source", {})
	if sources.is_empty():
		lines.append("伤害来源：旧纪录未包含来源账本")
	else:
		var source_ids = sources.keys()
		source_ids.sort_custom(func(a, b): return float(sources[a]) > float(sources[b]))
		var source_names := {"sniper_main":"狙击主炮", "sniper_side_beam":"狙击副光束", "sniper_back":"背射光束", "sniper_trail":"灼痕光束", "sniper_drone":"狙击僚机", "sniper_orbital":"卫星炮", "sniper_mine":"磁轨雷", "engineer_drone":"工程无人机", "engineer_drone_pulse":"无人机脉冲", "engineer_turret":"哨戒炮", "engineer_tesla":"电塔", "engineer_overload":"超载打击", "mage_blade":"环绕火刃", "mage_thunder":"雷击", "mage_thunder_blast":"雷暴范围", "mage_explosion":"爆炸", "mage_cluster":"连锁爆炸", "mage_corona":"日冕热浪", "warden_well":"引力井", "warden_ripple":"震荡波", "knight_slash":"骑士斩击", "knight_dash":"骑士冲锋", "knight_lance":"骑士长枪", "phase_dash":"相位穿梭", "phase_resonance":"共振爆发", "phase_rift_collapse":"裂隙坍缩", "phase_final_resonance":"终末共振", "dimension_hunt_fold_execute":"折跃处决", "electro_fire_net_arc":"电磁火网", "continuous_zone":"持续区域", "projectile":"投射物", "projectile_blast":"弹体爆炸", "area_skill":"范围技能", "mage_bullet":"法师火球", "mage_ember_ring":"余烬环", "engineer_smg":"工程冲锋弹", "warden_orbital":"守望轨道炮", "warden_orbital_zone":"轨道轰炸区", "warden_wave":"震荡波", "knight_singularity":"奇点", "knight_singularity_combo":"迟滞奇点", "phase_riftblade":"相位星刃", "phase_riftblade_back":"星刃回旋", "phase_afterimage":"相位残影", "phase_afterimage_zone":"残影裂隙", "phase_rift":"空间裂隙", "phase_rift_network":"裂隙网络", "magma_burst":"熔核连爆"}
		var source_lines: Array[String] = []
		for source_id in source_ids.slice(0, 4):
			source_lines.append("%s %.0f" % [str(source_names.get(source_id, source_id)), float(sources[source_id])])
		lines.append("主要伤害来源：" + " · ".join(source_lines))
	var relic_sources: Dictionary = result.get("damage_by_relic", {})
	if relic_sources.is_empty():
		lines.append("藏品伤害贡献：旧纪录未包含该账本")
	else:
		var relic_ids = relic_sources.keys().filter(func(id): return float(relic_sources[id]) > 0.0)
		relic_ids.sort_custom(func(a, b): return float(relic_sources[a]) > float(relic_sources[b]))
		var relic_lines: Array[String] = []
		for relic_id in relic_ids.slice(0, 4):
			relic_lines.append("%s %.0f" % [str(Data.RELICS[relic_id].name) if Data.RELICS.has(relic_id) else str(relic_id), float(relic_sources[relic_id])])
		lines.append("藏品伤害贡献：" + (" · ".join(relic_lines) if not relic_lines.is_empty() else "本局无直接伤害贡献"))
		var owned_relics: Array = result.get("relic_ids", [])
		var indirect_relics: Array[String] = []
		for relic_id in owned_relics:
			if float(relic_sources.get(relic_id, 0.0)) <= 0.0 and Data.RELICS.has(relic_id):
				indirect_relics.append(str(Data.RELICS[relic_id].name))
		if not indirect_relics.is_empty(): lines.append("辅助/间接效果藏品：" + "、".join(indirect_relics))
	var healing_sources: Dictionary = result.get("healing_by_source", {})
	if healing_sources.is_empty():
		lines.append("治疗来源：旧纪录未包含来源字段")
	else:
		var healing_lines: Array[String] = []
		for source_id in healing_sources:
			healing_lines.append("%s %d" % [str(source_id), int(healing_sources[source_id])])
		lines.append("治疗来源：" + " · ".join(healing_lines))
	var combos: Dictionary = result.get("combo_triggers", {})
	if combos.is_empty():
		lines.append("组合触发：无记录")
	else:
		var combo_lines: Array[String] = []
		for combo_id in combos:
			var combo_name := str(Catalog.COMBO_EVOLUTIONS[combo_id].name) if Catalog.COMBO_EVOLUTIONS.has(combo_id) else str(combo_id)
			combo_lines.append("%s ×%d" % [combo_name, int(combos[combo_id])])
		lines.append("组合触发：" + " · ".join(combo_lines))
	return "\n".join(lines)

func show_records() -> void:
	title.text = "// 个人纪录"
	var rec := RecordStore.load_all()
	var offers: Array = []
	for mode in ["survival", "infinite", "challenge_best"]:
		var mode_records = rec.get(mode, {})
		if not mode_records is Dictionary:
			continue
		for key in mode_records:
			var result = mode_records[key]
			if not result is Dictionary:
				continue
			var tag := "CHALLENGE" if mode == "challenge_best" else str(mode).to_upper()
			var desc := "%s · 击杀 %d · 等级 %d" % [format_time(float(result.get("time",0.0))),int(result.get("kills",0)),int(result.get("level",1))]
			if mode == "challenge_best":
				desc += " · " + str({"clear":"通关","bronze":"铜章","silver":"银章","gold":"金章"}.get(str(result.get("rating_tier","clear")), "未评级"))
			offers.append({"id":"record_entry","tag":tag,"name":str(key),"desc":desc,"record_data":result.duplicate(true),"color":Color("55d9e8")})
	var legacy: Dictionary = rec.get("legacy_unclassified", {})
	info.text = "已保存最佳纪录 %d 条。挑战最佳成绩按挑战、难度与规则版本分别保存。" % offers.size()
	if not legacy.is_empty():
		info.text += "\n另有 %d 条旧挑战纪录保留在待分类区，原始数据未删除。" % legacy.size()
	if RecordStore.write_protected or record_write_error != "":
		info.text += "\n纪录文件写入异常：" + (record_write_error if record_write_error != "" else RecordStore.last_error)
	if offers.is_empty():
		offers.append({"id":"record_entry","tag":"EMPTY","name":"暂无纪录","desc":"完成一次远征后会在这里显示个人最佳。","color":Color("697386")})
	offers.append({"id":"back_achievements","tag":"BACK","name":"返回成就","desc":"","color":Color("697386")})
	show_cards(offers)

func _flash_level_name() -> String:
	return ["关闭", "减弱", "标准"][clampi(settings_flash_level, 0, 2)]


## 受击/爆炸震屏。只动 Camera2D 的 offset，HUD 在 CanvasLayer 上不受影响。
func _add_shake(power: float) -> void:
	if not settings_screen_shake or camera == null:
		return
	shake_power = maxf(shake_power, clampf(power, 0.0, 12.0))
	shake_time = maxf(shake_time, 0.18)


func _update_shake(delta: float) -> void:
	if shake_time <= 0.0:
		if camera != null and camera.offset != Vector2.ZERO:
			camera.offset = Vector2.ZERO
		shake_power = 0.0
		return
	shake_time = maxf(0.0, shake_time - delta)
	var falloff := shake_time / 0.18
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_power * falloff


## 地图探索：只点亮玩家附近 2 格，远处保持暗底（§11.2 未探索遮罩）。
func _update_map_exploration(delta: float) -> void:
	if mode_id != "extraction" or world_map.is_empty():
		return
	map_explore_timer -= delta
	if map_explore_timer > 0.0:
		return
	map_explore_timer = 0.4
	var center := Vector2i(int(pos.x / MapLayout.CELL), int(pos.y / MapLayout.CELL))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			map_explored[Vector2i(center.x + dx, center.y + dy)] = true


func toggle_map_overlay() -> void:
	if mode_id != "extraction":
		return
	map_overlay_open = not map_overlay_open
	if is_instance_valid(map_button):
		map_button.text = "关闭" if map_overlay_open else "地图"
	ui_click()


## §11.2 地图浮层：图例区分玩家/任务/设施/撤离点/事件，关键提示永远可见。
func _draw_map_overlay(screen_width: float, screen_height: float) -> void:
	var cells: Array = world_map.get("cells", [])
	if cells.is_empty():
		return
	var rows := cells.size()
	var cols := str(cells[0]).length()
	var panel_w := screen_width * 0.86
	var panel_h := screen_height * 0.72
	var cell_px := minf((panel_w - 24.0) / float(cols), (panel_h - 78.0) / float(rows))
	var map_px := Vector2(float(cols), float(rows)) * cell_px
	var origin := Vector2((screen_width - map_px.x) * 0.5, (screen_height - map_px.y) * 0.5 + 10.0)
	panel_shape(Rect2(origin - Vector2(14, 34), map_px + Vector2(28, 66)))
	text_at(origin + Vector2(0, -18), "区域地图 · 按 M 或点「关闭」返回（战斗未暂停）", 10, Color("cdd6e6"))
	for y in range(rows):
		var row := str(cells[y])
		for x in range(cols):
			if not map_explored.has(Vector2i(x, y)):
				continue
			var ch := row.substr(x, 1)
			var color := Color("233a44")
			if ch == "#":
				color = Color("39425e")
			elif ch == "?":
				color = Color("2f6b62")
			elif ch == "S":
				color = Color("3a4a6b")
			hud.draw_rect(Rect2(origin + Vector2(x, y) * cell_px, Vector2(cell_px + 0.4, cell_px + 0.4)), color)
	# 关键提示不随探索隐藏：终端、撤离台、设施、事件。
	_draw_map_pin(origin, cell_px, extraction_device_pos, Color("69b9a2"), "终端")
	_draw_map_pin(origin, cell_px, extraction_pad_pos, Color("ffd23f"), "撤离台")
	for site in facility_sites:
		_draw_map_pin(origin, cell_px, Vector2((site as Dictionary)["pos"]), Color("c9a45b"), "")
	if ext_event_id != "":
		_draw_map_pin(origin, cell_px, ext_event_pos, Color("ff875c"), "事件")
	# 玩家
	var player_at: Vector2 = origin + (pos / MapLayout.CELL) * cell_px
	hud.draw_rect(Rect2(player_at - Vector2(3, 3), Vector2(6, 6)), Color("bfe4ff"))
	# 距离与方向：给数字和箭头，避免只有一个无法判断远近的图标。
	var info_lines: Array[String] = []
	info_lines.append("距终端 %s %s · 距撤离台 %s %s" % [
		str(int(pos.distance_to(extraction_device_pos))), _map_dir_arrow(pos.direction_to(extraction_device_pos)),
		str(int(pos.distance_to(extraction_pad_pos))), _map_dir_arrow(pos.direction_to(extraction_pad_pos))])
	info_lines.append("图例：■玩家 ●终端 ◆撤离台 ▣设施 !事件 · 暗区=未探索")
	text_at(origin + Vector2(0, map_px.y + 8.0), "\n".join(info_lines), 9, Color("cdd6e6"))


func _draw_map_pin(origin: Vector2, cell_px: float, world_pos: Vector2, color: Color, label: String) -> void:
	var at := origin + (world_pos / MapLayout.CELL) * cell_px
	hud.draw_circle(at, 4.0, color)
	hud.draw_arc(at, 6.0, 0.0, TAU, 12, color, 1.0)
	if label != "":
		text_at(at + Vector2(8, -5), label, 8, color)


func _map_dir_arrow(dir: Vector2) -> String:
	var ang := dir.angle()
	if absf(ang) <= PI * 0.25:
		return "→"
	if absf(ang) >= PI * 0.75:
		return "←"
	return "↓" if ang > 0.0 else "↑"


func show_settings() -> void:
	title.text = "// 系统设置"
	var music_pct := int(round(audio_mgr.music_volume * 100.0)) if audio_mgr != null else 70
	var sfx_pct := int(round(audio_mgr.sfx_volume * 100.0)) if audio_mgr != null else 70
	var ui_pct := int(round(audio_mgr.ui_volume * 100.0)) if audio_mgr != null else 80
	info.text = "音乐 %d%% · 音效 %d%% · 界面 %d%%（音效总开关：%s）\n震动：%s · 摇杆尺寸：%.0f%%\n本地档案自动备份最近三份；局内进度不保存。" % [music_pct,sfx_pct,ui_pct,"开" if settings_sfx else "关","开启" if settings_vibration else "关闭",joystick_scale*100.0]
	if profile_write_error != "" or SaveManager.write_protected: info.text += "\n档案写入状态：" + (profile_write_error if profile_write_error != "" else SaveManager.last_error)
	show_cards([{"id":"toggle_sfx","tag":"AUDIO","name":"音效总开关："+("开启" if settings_sfx else "关闭"),"desc":"一键静音所有战斗/界面音效","color":Color("55d9e8")},
	{"id":"music_vol_down","tag":"MUSIC","name":"音乐音量 -10%","desc":"当前 %d%%" % music_pct,"color":Color("c9a45b")},
	{"id":"music_vol_up","tag":"MUSIC","name":"音乐音量 +10%","desc":"当前 %d%%" % music_pct,"color":Color("c9a45b")},
	{"id":"sfx_vol_down","tag":"SFX","name":"音效音量 -10%","desc":"当前 %d%%" % sfx_pct,"color":Color("63b6c7")},
	{"id":"sfx_vol_up","tag":"SFX","name":"音效音量 +10%","desc":"当前 %d%%" % sfx_pct,"color":Color("63b6c7")},
	{"id":"ui_vol_down","tag":"UI","name":"界面音量 -10%","desc":"当前 %d%%" % ui_pct,"color":Color("8fd0a0")},
	{"id":"ui_vol_up","tag":"UI","name":"界面音量 +10%","desc":"当前 %d%%" % ui_pct,"color":Color("8fd0a0")},{"id":"toggle_vibration","tag":"HAPTIC","name":"震动："+("开启" if settings_vibration else "关闭"),"desc":"仅在支持震动的设备生效","color":Color("8b96aa")},{"id":"toggle_flash","tag":"ACCESS","name":"闪光强度："+_flash_level_name(),"desc":"降低爆炸、受击与技能闪光；关闭后只保留轮廓提示","color":Color("8b96aa")},{"id":"toggle_screen_shake","tag":"ACCESS","name":"屏幕震动："+("开启" if settings_screen_shake else "关闭"),"desc":"关闭后镜头不再随受击与爆炸抖动","color":Color("8b96aa")},{"id":"stick_size_down","tag":"CONTROL","name":"缩小摇杆","desc":"当前 %.0f%%" % (joystick_scale*100.0),"color":Color("8b96aa")},{"id":"stick_size_up","tag":"CONTROL","name":"放大摇杆","desc":"当前 %.0f%%" % (joystick_scale*100.0),"color":Color("8b96aa")},{"id":"aim_left","tag":"LAYOUT","name":"瞄准区左移","desc":"调整右下摇杆位置","color":Color("8b96aa")},{"id":"aim_right","tag":"LAYOUT","name":"瞄准区右移","desc":"调整右下摇杆位置","color":Color("8b96aa")},{"id":"aim_up","tag":"LAYOUT","name":"瞄准区上移","desc":"调整右下摇杆位置","color":Color("8b96aa")},{"id":"aim_down","tag":"LAYOUT","name":"瞄准区下移","desc":"调整右下摇杆位置","color":Color("8b96aa")},{"id":"layout_reset","tag":"LAYOUT","name":"恢复默认触控布局","desc":"尺寸与位置恢复默认","color":Color("697386")},{"id":"layout_editor","tag":"LAYOUT","name":"编辑触控布局","desc":"拖动移动区、瞄准区与界面按钮；预览后保存","color":Color("55d9e8")},{"id":"backup_create","tag":"BACKUP","name":"立即创建备份","desc":"手动保存当前本地档案","color":Color("8b96aa")},{"id":"backup_restore","tag":"RESTORE","name":"恢复历史备份","desc":"选择备份并二次确认","color":Color("e8a800")},{"id":"credits","tag":"CREDITS","name":"素材与许可（Credits）","desc":"第三方素材署名与许可条款","color":Color("c9a45b")},{"id":"back_menu","tag":"BACK","name":"返回主菜单","desc":"","color":Color("697386")}])

## 1.2 P2-02 Credits：游戏内可见的素材署名入口，覆盖 CC BY 4.0 的强制署名行。
func show_credits() -> void:
	title.text = "// 素材与许可（Credits）"
	info.text = "逐项署名：素材 / 作者 / 来源 / 许可 / 修改 / 使用位置。列表可上下滚动，窄屏自动换行。"
	# 改成可滚动清单：许可条目会随版本增加，塞进一个 Label 早就在窄屏上溢出过。
	for child in detail_list.get_children():
		detail_list.remove_child(child)
		child.queue_free()
	set_pinned_back("back_settings", "‹ 返回设置")
	detail_scroll.scroll_vertical = 0
	detail_list.add_theme_constant_override("separation", 6)
	var credit_rows: Array = [
		{
			"name": "Pixel UI Sci-Fi Free",
			"author": "heyheythere", "url": "https://heyheythere.itch.io/pixel-ui-scifi-free",
			"license": "CC BY 4.0", "modified": "青色主题重染为暖金派生主题",
			"used": "设置/暂停/结算等界面按钮与图标",
		},
		{
			"name": "Kenney UI Pack 2.0",
			"author": "Kenney", "url": "https://kenney.nl/assets",
			"license": "CC0 1.0", "modified": "未修改",
			"used": "基础界面底图与九宫格",
		},
		{
			"name": "Open Game SFX Index",
			"author": "Open Game Art 社区索引", "url": "https://opengameart.org",
			"license": "音效 CC0 1.0 · 索引代码 MIT", "modified": "部分音效做了裁剪与音量归一",
			"used": "技能、敌人、设施、撤离反馈音",
		},
		{
			"name": "5 Action Chiptunes",
			"author": "Juhani Junkala", "url": "https://juhanijunkala.com",
			"license": "CC0 1.0", "modified": "按挑战做了移调与段落截取（不再新增素材）",
			"used": "战斗/撤离/主菜单/结算 BGM",
		},
		{
			"name": "PVFX Foundry 1.3.0",
			"author": "PVFX Foundry", "url": "https://pixelfx.dev",
			"license": "限定范围 CC0（pixelfx 工具 MIT，仅作署名）", "modified": "未修改",
			"used": "命中、爆裂、拾取等像素特效",
		},
	]
	for row in credit_rows:
		var entry: Dictionary = row
		detail_list.add_child(make_label("● " + str(entry["name"]), 11, Color("c9a45b")))
		detail_list.add_child(make_label("作者：%s" % str(entry["author"]), 9, Color("aab4c4")))
		detail_list.add_child(make_label("来源：%s" % str(entry["url"]), 9, Color("8fb8d8")))
		detail_list.add_child(make_label("许可：%s" % str(entry["license"]), 9, Color("c9d6e6")))
		detail_list.add_child(make_label("修改：%s" % str(entry["modified"]), 9, Color("94a0b2")))
		detail_list.add_child(make_label("使用：%s" % str(entry["used"]), 9, Color("94a0b2")))
		detail_list.add_child(make_label("", 6, Color("00000000")))
	detail_list.add_child(make_label("未采用的资源不进入发行包；完整清单与文件级映射见 docs/ASSET_LICENSES.md。", 9, Color("7d8798")))
	detail_scroll.visible = true
	card_scroll.visible = false
	relic_scroll.visible = false
	overlay.visible = true
func show_layout_editor() -> void:
	choosing = true
	release_sticks()
	layout_draft = touch_layout.duplicate(true)
	layout_original_scale = joystick_scale
	layout_selected_control = "aim_center"
	pinned_back_button.visible = false
	pinned_back_action = ""
	title.text = "// 触控布局编辑器"
	info.text = "选择一个控制区域后，在预览中拖动它。拖动范围受安全边界限制；保存前会检查重叠。"
	card_scroll.visible = false
	relic_scroll.visible = false
	for child in detail_list.get_children():
		detail_list.remove_child(child)
		child.queue_free()
	layout_preview = Control.new()
	layout_preview.custom_minimum_size = Vector2(480, 210)
	layout_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	layout_preview.draw.connect(_draw_layout_preview)
	layout_preview.gui_input.connect(_on_layout_preview_input)
	detail_list.add_child(layout_preview)
	_add_layout_button("aim_center", "瞄准摇杆")
	_add_layout_button("move_center", "移动区域")
	_add_layout_button("pause_center", "暂停按钮")
	_add_layout_button("facility_center", "设施按钮")
	_add_layout_button("size_down", "缩小瞄准摇杆")
	_add_layout_button("size_up", "放大瞄准摇杆")
	_add_layout_button("reset", "重置预览")
	_add_layout_button("save", "保存布局")
	_add_layout_button("cancel", "取消返回")
	detail_scroll.visible = true
	overlay.visible = true
	layout_preview.queue_redraw()

func _add_layout_button(action: String, label_text: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_layout_editor_action.bind(action))
	detail_list.add_child(button)

func _layout_editor_action(action: String) -> void:
	match action:
		"aim_center", "move_center", "pause_center", "facility_center":
			layout_selected_control = action
			info.text = "当前调整：" + {"aim_center":"瞄准摇杆","move_center":"移动区域","pause_center":"暂停按钮","facility_center":"设施按钮"}[action] + "。在预览区拖动。"
		"size_down":
			if layout_selected_control == "aim_center": joystick_scale = maxf(0.75, joystick_scale - 0.05)
			else:
				var scale_key := str({"move_center":"move_scale", "pause_center":"pause_scale", "facility_center":"facility_scale"}.get(layout_selected_control, "move_scale"))
				layout_draft[scale_key] = maxf(0.75, float(layout_draft.get(scale_key, 1.0)) - 0.05)
		"size_up":
			if layout_selected_control == "aim_center": joystick_scale = minf(1.35, joystick_scale + 0.05)
			else:
				var scale_key := str({"move_center":"move_scale", "pause_center":"pause_scale", "facility_center":"facility_scale"}.get(layout_selected_control, "move_scale"))
				layout_draft[scale_key] = minf(1.35, float(layout_draft.get(scale_key, 1.0)) + 0.05)
		"reset":
			layout_draft = _default_touch_layout()
			joystick_scale = 1.0
		"save":
			var issue := _validate_touch_layout(layout_draft)
			if issue != "":
				info.text = issue
				return
			touch_layout = layout_draft.duplicate(true)
			joystick_offset = Vector2.ZERO
			profile.settings.touch_layout = touch_layout.duplicate(true)
			profile.settings.joystick_scale = joystick_scale
			profile.settings.joystick_offset = [0.0, 0.0]
			if not _save_profile_checked():
				info.text = "保存失败：" + SaveManager.last_error
				return
			apply_touch_layout()
			show_settings()
			return
		"cancel":
			joystick_scale = layout_original_scale
			show_settings()
			return
	if is_instance_valid(layout_preview): layout_preview.queue_redraw()

func _validate_touch_layout(layout: Dictionary) -> String:
	var points := {}
	for key in ["aim_center", "move_center", "pause_center", "facility_center"]:
		var value = layout.get(key, [])
		if not value is Array or value.size() < 2:
			return "布局数据不完整，请重置后重新调整。"
		var point := Vector2(float(value[0]), float(value[1]))
		if point.x < 0.06 or point.x > 0.94 or point.y < 0.08 or point.y > 0.92:
			return "有控制区域超出安全边界，请拖回预览区域内。"
		points[key] = point
	if points.aim_center.distance_to(points.pause_center) < 0.16 or points.aim_center.distance_to(points.facility_center) < 0.18:
		return "瞄准摇杆与按钮重叠，请拉开距离。"
	if points.move_center.distance_to(points.aim_center) < 0.34:
		return "移动区域与瞄准区域过近，请分开左右操作区。"
	if absf(points.move_center.x - points.facility_center.x) < 0.48 and absf(points.move_center.y - points.facility_center.y) < 0.42:
		return "设施按钮落在移动触控区域内，请调整位置。"
	if absf(points.move_center.x - points.pause_center.x) < 0.48 and absf(points.move_center.y - points.pause_center.y) < 0.42:
		return "暂停按钮落在移动触控区域内，请调整位置。"
	if points.pause_center.distance_to(points.facility_center) < 0.18:
		return "暂停按钮与设施按钮重叠，请拉开距离。"
	for scale_key in ["move_scale", "pause_scale", "facility_scale"]:
		var scale_value := float(layout.get(scale_key, 1.0))
		if scale_value < 0.75 or scale_value > 1.35: return "控件尺寸超出允许范围，请重置或微调。"
	return ""

func _on_layout_preview_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		layout_dragging = event.pressed
		if event.pressed: _move_layout_control(event.position)
	elif event is InputEventScreenDrag and layout_dragging:
		_move_layout_control(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		layout_dragging = event.pressed
		if event.pressed: _move_layout_control(event.position)
	elif event is InputEventMouseMotion and layout_dragging:
		_move_layout_control(event.position)

func _move_layout_control(local_position: Vector2) -> void:
	if not is_instance_valid(layout_preview) or layout_preview.size.x <= 0.0 or layout_preview.size.y <= 0.0:
		return
	var point := (local_position / layout_preview.size).clamp(Vector2(0.06, 0.08), Vector2(0.94, 0.92))
	layout_draft[layout_selected_control] = [point.x, point.y]
	layout_preview.queue_redraw()

func _draw_layout_preview() -> void:
	if not is_instance_valid(layout_preview):
		return
	var canvas := layout_preview
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("101827"), true)
	canvas.draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color("53677d"), false, 1.0)
	var move := _layout_preview_point("move_center") * size
	var aim := _layout_preview_point("aim_center") * size
	var pause := _layout_preview_point("pause_center") * size
	var facility := _layout_preview_point("facility_center") * size
	var move_scale := float(layout_draft.get("move_scale", 1.0))
	var pause_scale := float(layout_draft.get("pause_scale", 1.0))
	var facility_scale := float(layout_draft.get("facility_scale", 1.0))
	canvas.draw_rect(Rect2(move - Vector2(size.x * 0.23, size.y * 0.32) * move_scale, Vector2(size.x * 0.46, size.y * 0.64) * move_scale), Color(0.25, 0.75, 0.95, 0.10), true)
	canvas.draw_circle(aim, 18.0 * joystick_scale, Color(0.20, 0.85, 1.0, 0.25))
	canvas.draw_arc(aim, 18.0 * joystick_scale, 0.0, TAU, 32, Color("55d9e8"), 2.0)
	canvas.draw_rect(Rect2(pause - Vector2(22, 10) * pause_scale, Vector2(44, 20) * pause_scale), Color("d5b56b"), true)
	canvas.draw_rect(Rect2(facility - Vector2(22, 10) * facility_scale, Vector2(44, 20) * facility_scale), Color("69b9a2"), true)
	canvas.draw_string(ThemeDB.fallback_font, move + Vector2(-24, 4), "移动区", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	canvas.draw_string(ThemeDB.fallback_font, aim + Vector2(-24, 4), "瞄准", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	canvas.draw_string(ThemeDB.fallback_font, pause + Vector2(-18, 4), "暂停", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	canvas.draw_string(ThemeDB.fallback_font, facility + Vector2(-18, 4), "交互", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)

func _layout_preview_point(key: String) -> Vector2:
	var value = layout_draft.get(key, _default_touch_layout()[key])
	return Vector2(float(value[0]), float(value[1]))

func show_backup_list() -> void:
	title.text = "// 选择要恢复的备份"
	var offers = []
	for backup_name in SaveManager.list_backups():
		offers.append({"id":"restore_backup:"+backup_name,"tag":"LOCAL BACKUP","name":backup_name,"desc":"恢复前会自动备份当前档案。","color":Color("e8a800")})
	if offers.is_empty(): info.text = "目前没有可恢复的历史备份。"
	offers.append({"id":"back_settings","tag":"BACK","name":"返回设置","desc":"","color":Color("697386")})
	show_cards(offers)

func format_time(value: float) -> String:
	return "%02d:%02d" % [int(value)/60,int(value)%60]

func phase_attack_path_intersects(start: Vector2, finish: Vector2, attack: Dictionary) -> bool:
	var danger_start: Vector2 = attack.get("origin", Vector2.ZERO)
	var danger_end: Vector2 = danger_start + attack.get("direction", Vector2.RIGHT) * float(attack.get("length", 0.0))
	if Geometry2D.segment_intersects_segment(start, finish, danger_start, danger_end) != null:
		return true
	var a := Geometry2D.get_closest_point_to_segment(start, danger_start, danger_end)
	var b := Geometry2D.get_closest_point_to_segment(finish, danger_start, danger_end)
	var c := Geometry2D.get_closest_point_to_segment(danger_start, start, finish)
	var d := Geometry2D.get_closest_point_to_segment(danger_end, start, finish)
	var distance := minf(minf(a.distance_to(start), b.distance_to(finish)), minf(c.distance_to(danger_start), d.distance_to(danger_end)))
	return distance <= float(attack.get("width", 0.0)) * 0.5 + 20.0

func register_phase_dash_candidate(start: Vector2, finish: Vector2) -> void:
	if mode_id != "challenge" or challenge_id != "phase_dodge" or float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0:
		return
	var attacks: Array = phase_dodge_state.get("attacks", [])
	for attack in attacks:
		if not bool(attack.get("active", false)) or bool(attack.get("hit", false)) or bool(attack.get("crossed", false)):
			continue
		var time_to_impact := float(attack.get("time_to_impact", 9.0))
		if time_to_impact < -0.10 or time_to_impact > 0.30:
			continue
		if phase_attack_path_intersects(start, finish, attack):
			attack["cross_candidate"] = true

func award_phase_crossing(attack: Dictionary) -> void:
	var attack_id := str(attack.get("id", ""))
	var crossed_ids: Array = phase_dodge_state.get("crossed_attack_ids", [])
	if attack_id == "" or crossed_ids.has(attack_id) or bool(attack.get("hit", false)):
		return
	crossed_ids.append(attack_id)
	phase_dodge_state["crossed_attack_ids"] = crossed_ids
	phase_dodge_state["last_crossed_id"] = attack_id
	phase_dodge_state["effective_crossings"] = int(phase_dodge_state.get("effective_crossings", 0)) + 1
	var crossing_gain := 25.0
	if lv("pd_echo") > 0 and skills.has("pd_echo_charge"):
		crossing_gain += 10.0
	phase_dodge_state["meter"] = minf(100.0, float(phase_dodge_state.get("meter", 0.0)) + crossing_gain)
	if float(phase_dodge_state.meter) >= 100.0 and float(phase_dodge_state.get("exposed_time", 0.0)) <= 0.0:
		phase_dodge_state["pending_time"] = 8.0
	say("精准相位穿越！破绽值 +%d" % int(crossing_gain))
	_apply_phase_branch_on_crossing()
	try_open_phase_exposure()

func _apply_phase_branch_on_crossing() -> void:
	var tuning: Dictionary = ChallengeSkills.PHASE_TUNING
	if lv("pd_afterimage") > 0:
		var count := 2 if skills.has("pd_afterimage_double") else 1
		for index in count:
			pd_afterimages.append({
				"pos": pos,
				"wait": float(tuning.afterimage_delay) + 0.12 * float(index),
				"damage": bp("pd_afterimage") * float(tuning.afterimage_damage),
				"lure": bool(skills.has("pd_afterimage_lure") and index == count - 1)
			})
	if lv("pd_mark") > 0:
		var mark_target := int(phase_dodge_state.get("exposed_uid", -1))
		if mark_target < 0:
			# Priority is boss > elite > ordinary, matching the level spec, so a
			# mark always lands on something the player can actually fight.
			var nearest_elite := -1
			var nearest_any := -1
			var best := 99999.0
			var best_any := 99999.0
			for enemy in enemies:
				if float(enemy.get("hp", 0.0)) <= 0.0:
					continue
				var dist: float = Vector2(enemy.pos).distance_to(pos)
				if bool(enemy.get("boss", false)) or bool(enemy.get("elite", false)):
					if dist < best:
						best = dist
						nearest_elite = int(enemy.get("uid", -1))
				elif dist < best_any:
					best_any = dist
					nearest_any = int(enemy.get("uid", -1))
			mark_target = nearest_elite if nearest_elite >= 0 else nearest_any
		if mark_target >= 0:
			pd_mark_uid = mark_target
			# 追猎印记: stronger but shorter; the base mark keeps its duration.
			var hunt_mark := skills.has("pd_mark_hunt")
			pd_mark_time = float(tuning.mark_time) * (0.7 if hunt_mark else 1.0)
			pd_mark_strength = 0.10 if hunt_mark else float(tuning.mark_bonus)
	if lv("pd_guard") > 0:
		pd_guard_time = float(tuning.guard_time) + (0.5 if skills.has("pd_guard_dusk") else 0.0)
		# 临界偏移: independent cooldown, only under 35% HP.
		if skills.has("pd_guard_critical") and hp <= int(ceil(float(max_hp) * 0.35)) and pd_guard_cd <= 0.0:
			pd_guard_time += float(tuning.guard_time)
			pd_guard_cd = 8.0
	if lv("pd_echo") > 0 and pd_echo_cd <= 0.0:
		var refund := float(tuning.echo_refund)
		# 连续相位: chaining a different attack instance refunds a little more.
		var this_attack := str(phase_dodge_state.get("last_crossed_id", ""))
		if skills.has("pd_echo_chain") and this_attack != "" and this_attack != pd_last_cross_attack:
			refund += 6.0
		pd_last_cross_attack = this_attack
		phase_charge = minf(280.0, phase_charge + refund)
		pd_echo_cd = float(tuning.echo_cd)
	if lv("pd_counter") > 0:
		pd_return_time = float(tuning.return_window)

func _update_pd_afterimages(delta: float) -> void:
	if pd_afterimages.is_empty():
		return
	var remaining: Array = []
	for image in pd_afterimages:
		image["wait"] = float(image.get("wait", 0.0)) - delta
		if float(image.wait) > 0.0:
			remaining.append(image)
			continue
		var center := Vector2(image.pos)
		var radius := 44.0
		var damage := float(image.get("damage", 0.0))
		for enemy in enemies:
			if float(enemy.get("hp", 0.0)) <= 0.0:
				continue
			if bool(enemy.get("boss", false)):
				continue
			if Vector2(enemy.pos).distance_to(center) <= radius:
				hit(enemy, damage, "pd_afterimage", false, false)
		if bool(image.get("lure", false)):
			# 诱敌回刺: small retaliation instead of a taunt.
			fx.append({"type": "ring", "pos": center, "radius": radius + 12.0, "life": 0.25, "color": Color("b07cff")})
			for enemy in enemies:
				if float(enemy.get("hp", 0.0)) <= 0.0 or bool(enemy.get("boss", false)):
					continue
				if Vector2(enemy.pos).distance_to(center) <= radius + 12.0:
					hit(enemy, bp("pd_afterimage") * 0.5, "pd_afterimage_lure", false, false)
		fx.append({"type": "ring", "pos": center, "radius": radius, "life": 0.22, "color": Color("9b7bff")})
	# Hard cap so a long fight cannot accumulate ghosts.
	while remaining.size() > 12:
		remaining.pop_front()
	pd_afterimages = remaining

func try_open_phase_exposure() -> void:
	if float(phase_dodge_state.get("meter", 0.0)) < 100.0 or float(phase_dodge_state.get("exposed_time", 0.0)) > 0.0:
		return
	var target: Dictionary = {}
	for enemy in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if bool(enemy.get("boss", false)):
			target = enemy
			break
		if bool(enemy.get("elite", false)) and target.is_empty():
			target = enemy
	if target.is_empty():
		return
	phase_dodge_state["exposed_uid"] = int(target.get("uid", -1))
	phase_dodge_state["exposed_time"] = 4.0
	phase_dodge_state["pending_time"] = 0.0
	phase_dodge_state["meter"] = 0.0
	phase_dodge_state["exposure_count"] = int(phase_dodge_state.get("exposure_count", 0)) + 1
	pd_harvest_used = false
	pd_execute_used = false
	fx.append({"type":"ring", "pos":target.pos, "radius":64.0, "life":0.35, "color":Color("55d9e8")})
	say("目标进入破绽窗口！伤害提高 20%")

func update_phase_dodge_challenge(delta: float) -> void:
	if phase_dodge_state.is_empty():
		return
	pd_echo_cd = maxf(0.0, pd_echo_cd - delta)
	pd_guard_cd = maxf(0.0, pd_guard_cd - delta)
	pd_mark_time = maxf(0.0, pd_mark_time - delta)
	pd_guard_time = maxf(0.0, pd_guard_time - delta)
	pd_return_time = maxf(0.0, pd_return_time - delta)
	_update_pd_afterimages(delta)
	var exposed_time := float(phase_dodge_state.get("exposed_time", 0.0))
	if exposed_time > 0.0:
		var exposed_uid := int(phase_dodge_state.get("exposed_uid", -1))
		var target_alive := enemies.any(func(enemy): return int(enemy.get("uid", -2)) == exposed_uid and float(enemy.get("hp", 0.0)) > 0.0)
		if not target_alive:
			phase_dodge_state["exposed_time"] = 0.0
			phase_dodge_state["exposed_uid"] = -1
			phase_dodge_state["meter"] = 0.0
		else:
			phase_dodge_state["exposed_time"] = maxf(0.0, exposed_time - delta)
			if float(phase_dodge_state.exposed_time) <= 0.0:
				phase_dodge_state["exposed_uid"] = -1
				phase_dodge_state["meter"] = 0.0
	var attacks: Array = phase_dodge_state.get("attacks", [])
	for attack in attacks:
		if float(attack.get("warn_remaining", 0.0)) > 0.0:
			attack["warn_remaining"] = maxf(0.0, float(attack.warn_remaining) - delta)
			if float(attack.warn_remaining) <= 0.0:
				attack["active"] = true
				attack["time_to_impact"] = 0.30
		elif bool(attack.get("active", false)):
			var time_to_impact := float(attack.get("time_to_impact", 0.0)) - delta
			attack["time_to_impact"] = time_to_impact
			if time_to_impact <= 0.0 and not bool(attack.get("resolved", false)):
				var danger_end: Vector2 = attack.origin + attack.direction * float(attack.length)
				var closest := Geometry2D.get_closest_point_to_segment(pos, attack.origin, danger_end)
				if closest.distance_to(pos) <= float(attack.width) * 0.5 + 10.0:
					attack["hit"] = true
					hurt_player(1, "phase_attack", str(attack.id))
				attack["resolved"] = true
			if time_to_impact < -0.10:
				if bool(attack.get("cross_candidate", false)) and not bool(attack.get("hit", false)):
					attack["crossed"] = true
					if float(phase_dodge_state.get("exposed_time", 0.0)) <= 0.0:
						award_phase_crossing(attack)
	attacks = attacks.filter(func(attack): return float(attack.get("time_to_impact", 9.0)) >= -0.10 or float(attack.get("warn_remaining", 0.0)) > 0.0)
	phase_dodge_state["attacks"] = attacks
	if float(phase_dodge_state.get("exposed_time", 0.0)) <= 0.0:
		var pending_time := float(phase_dodge_state.get("pending_time", 0.0))
		if pending_time > 0.0:
			phase_dodge_state["pending_time"] = maxf(0.0, pending_time - delta)
			try_open_phase_exposure()
			if float(phase_dodge_state.get("pending_time", 0.0)) <= 0.0 and int(phase_dodge_state.get("exposed_uid", -1)) < 0:
				phase_dodge_state["meter"] = maxf(0.0, float(phase_dodge_state.get("meter", 0.0)) - 20.0 * delta)
		var attack_timer := float(phase_dodge_state.get("attack_timer", 0.0)) - delta
		if attack_timer <= 0.0 and time < 390.0:
			var angle := randf() * TAU
			var origin := (pos + Vector2.from_angle(angle) * 260.0).clamp(Vector2(40, 40), MAP.size - Vector2(40, 40))
			var seq := int(phase_dodge_state.get("attack_seq", 0)) + 1
			phase_dodge_state["attack_seq"] = seq
			var attack_id := str(run_config.get("run_id", "run")) + "-phase-" + str(seq)
			attacks = phase_dodge_state.get("attacks", [])
			attacks.append({"id":attack_id,"origin":origin,"direction":origin.direction_to(pos),"length":320.0,"width":34.0,"warn_remaining":1.2,"time_to_impact":0.30,"active":false,"resolved":false,"hit":false,"cross_candidate":false,"crossed":false})
			phase_dodge_state["attacks"] = attacks
			phase_dodge_state["attack_timer"] = 4.5
		else:
			phase_dodge_state["attack_timer"] = maxf(0.0, attack_timer)
	try_open_phase_exposure()

func update_mode_rules(delta: float) -> void:
	if mode_id == "survival" and time >= 1200.0 and not boss_spawned:
		spawn_boss(); boss_spawned = true; say("终局警报：地图 Boss 已进入战场！")
	elif mode_id == "infinite":
		var stage = int(time / 300.0) + 1
		if int((time-delta)/300.0) < int(time/300.0):
			say("无限模式 · 阶段 %d" % stage)
			var reinforcement_count := mini(1 + int((stage - 2) / 2), 3)
			for reinforcement_index in reinforcement_count:
				spawn_elite()
			spawn_timer = 0.0
	elif mode_id == "challenge":
		var challenge = ModeRegistry.CHALLENGES[challenge_id]
		if float(challenge.get("time", -1.0)) > 0.0 and time >= float(challenge.time):
			finish_run(false, "挑战超时")
			return
		if challenge_id == "breakout" and kills >= int(challenge.kills) and not boss_spawned:
			spawn_boss(); boss_spawned = true; say("悬赏目标出现！")
		if challenge_id == "trial" and int(time/90.0) > challenge_wave and challenge_wave < 5:
			challenge_wave += 1; say("精英试炼 · 第 %d / 5 波" % challenge_wave)
			for i in 2 + challenge_wave: spawn_elite()
			if challenge_wave == 5 and not boss_spawned: spawn_boss(); boss_spawned = true
		if challenge_id == "machine" and time >= 540.0 and not boss_spawned:
			spawn_boss(); boss_spawned = true; say("机械军团核心已出现！")
		if challenge_id == "phase_dodge":
			update_phase_dodge_challenge(delta)
			if time >= 390.0 and not boss_spawned:
				spawn_boss()
				boss_spawned = true
				say("裂隙猎手已锁定目标！")
		if challenge_id == "crimson_circulation" and time >= 240.0 and not boss_spawned:
			spawn_boss()
			boss_spawned = true
			say("无脉之核现身！重建循环并击败核心。")
		if challenge_id == "crimson_circulation" and crimson_runner != null:
			crimson_runner.update(delta)
			crimson_runner.update_cooldowns(delta)
			crimson_runner.update_runes(delta)
		if challenge_id == "flame_calamity":
			if flame_runner != null:
				flame_runner.update(delta)
			if flame_branches != null:
				flame_branches.update(delta)
			if time >= 420.0 and not boss_spawned:
				spawn_boss()
				boss_spawned = true
				say("烬灾之心现身！剩余火种为其提供防护。")
	if mode_id == "survival" and time >= 1800.0 and not boss_defeated:
		finish_run(false,"终局时间耗尽")
	if mode_id == "extraction":
		_update_extraction(delta)
	if mode_id == "challenge" and not trial_state.is_empty():
		_update_trial(delta)
	update_events(delta)

func update_events(delta: float) -> void:
	# 1.1 生存向事件池只服务生存/挑战；撤离模式改用独立的 §20.4 事件池，
	# 两套同时在撤离局里跑会让玩家一局遇到 8 个事件，节奏完全失真。
	if mode_id == "challenge" or mode_id == "extraction" or boss_spawned:
		return
	event_timer -= delta
	if active_event == "":
		var scheduled_event := ""
		if time >= 180.0 and not event_seen.has("drop"): scheduled_event = "drop"
		elif map_id == "rift" and time >= 240.0 and not event_seen.has("fracture"): scheduled_event = "fracture"
		elif time >= 300.0 and not event_seen.has("bounty"): scheduled_event = "bounty"
		elif time >= 360.0 and not event_seen.has("storm"): scheduled_event = "storm"
		elif time >= 480.0 and not event_seen.has("seal"): scheduled_event = "seal"
		if scheduled_event != "":
			active_event = scheduled_event
			event_seen[scheduled_event] = true
		elif event_timer <= 0.0:
			var keys = Catalog.EVENTS.keys()
			if map_id != "rift": keys.erase("fracture")
			active_event = str(keys.pick_random())
		if active_event != "":
			event_timer = 240.0
			event_pos = (pos + Vector2.from_angle(randf() * TAU) * randf_range(180.0, 260.0)).clamp(Vector2(40, 40), MAP.size - Vector2(40, 40))
			match active_event:
				"drop":
					event_state = "drop_warning"; event_time = 4.0
					if randf() < 0.25: event_target_uid = spawn_elite(event_pos)
				"storm": event_state = "storm_warning"; event_time = 5.0
				"seal": event_state = "seal_warning"; event_time = 5.0
				"bounty":
					event_state = "bounty"; event_time = 30.0; event_target_uid = spawn_elite()
					if event_target_uid >= 0: event_pos = _enemy_position_by_uid(event_target_uid)
				"fracture": event_state = "fracture_warning"; event_time = 3.0
			say("战场事件：%s · 标记区域已出现" % Catalog.EVENTS[active_event].name)
	if active_event == "": return
	if event_target_uid >= 0 and event_state in ["bounty", "fracture_ambush"]: event_pos = _enemy_position_by_uid(event_target_uid)
	match event_state:
		"drop_warning":
			event_time -= delta
			if event_time <= 0.0: event_state = "drop_ready"; event_time = 45.0; say("空投已落地，补给位置已标记！")
		"drop_ready":
			event_time -= delta
			if pos.distance_to(event_pos) < 34.0: resolve_event()
			elif event_time <= 0.0:
				_remove_event_target(); _clear_event("空投已撤离。")
		"storm_warning":
			event_time -= delta
			if event_time <= 0.0: event_state = "storm_active"; event_time = 35.0; storm_active = true; say("能量风暴开始！边界内敌人加速，经验价值提高。")
		"storm_active":
			event_time -= delta
			if event_time <= 0.0:
				storm_active = false; xp += 8; _clear_event("能量风暴结束，获得经验补给。")
		"seal_warning":
			event_time -= delta
			if event_time <= 0.0: event_state = "seal_ready"; event_time = 45.0; say("封印核心已显现，靠近后启动防守。")
		"seal_ready":
			event_time -= delta
			if pos.distance_to(event_pos) < 38.0:
				event_state = "seal_defense"; event_time = 25.0; event_wave_timer = 0.0; event_waves_spawned = 0; say("封印防守开始：守住三波敌潮！")
			elif event_time <= 0.0: _clear_event("封印核心消失。")
		"seal_defense":
			if pos.distance_to(event_pos) <= 180.0: event_time -= delta
			event_wave_timer -= delta
			if event_wave_timer <= 0.0 and event_waves_spawned < 3:
				event_waves_spawned += 1; event_wave_timer = 8.0
				for i in 2 + event_waves_spawned: spawn_enemy(pick_kind(), event_pos + Vector2.from_angle(randf() * TAU) * randf_range(90.0, 150.0))
				if event_waves_spawned == 3: spawn_elite()
			if event_time <= 0.0:
				chests.append({"pos":event_pos, "taken":false, "relic_bonus":true}); _clear_event("封印核心守卫已清除，奖励箱已解锁。")
		"bounty":
			event_time -= delta
			if event_time <= 0.0:
				_remove_event_target(); _clear_event("悬赏目标撤离，未获得奖励。")
		"fracture_warning":
			event_time -= delta
			if event_time <= 0.0: event_state = "fracture_ready"; event_time = 45.0; say("空间裂隙路径稳定，穿越后会触发伏击。")
		"fracture_ready":
			event_time -= delta
			if pos.distance_to(event_pos) < 34.0: resolve_event()
			elif event_time <= 0.0: _clear_event("空间裂隙已闭合。")
		"fracture_ambush":
			event_time -= delta
			if event_time <= 0.0:
				_remove_event_target(); _clear_event("伏击目标逃离，裂隙奖励失效。")

func _enemy_position_by_uid(uid: int) -> Vector2:
	for enemy in enemies:
		if int(enemy.get("uid", -1)) == uid: return enemy.pos
	return event_pos

func _remove_event_target() -> void:
	if event_target_uid >= 0:
		enemies = enemies.filter(func(enemy): return int(enemy.get("uid", -1)) != event_target_uid)
	event_target_uid = -1

func _clear_event(message_text: String) -> void:
	active_event = ""; event_state = ""; event_time = 0.0; event_target_uid = -1; storm_active = false
	if message_text != "": say(message_text)

func update_facilities(delta: float) -> void:
	if facility_seal_active:
		if pos.distance_to(facility_seal_pos) <= 170.0: facility_seal_timer -= delta
		facility_seal_wave_timer -= delta
		if facility_seal_wave_timer <= 0.0 and facility_seal_waves < 2:
			facility_seal_waves += 1; facility_seal_wave_timer = 10.0
			for wave_enemy in 2 + facility_seal_waves:
				spawn_enemy(pick_kind(), facility_seal_pos + Vector2.from_angle(randf() * TAU) * randf_range(90.0, 140.0))
			if facility_seal_waves == 2: spawn_elite()
		if facility_seal_timer <= 0.0:
			facility_seal_active = false
			chests.append({"pos":facility_seal_pos, "taken":false})
			say("封印核心防守成功，奖励箱已解锁。")
	temporary_bonus_time = maxf(0.0,temporary_bonus_time-delta)
	if temporary_bonus_time <= 0.0: temporary_damage_bonus = 0.0; temporary_area_bonus = 0.0
	nearby_facility = -1
	for i in facility_nodes.size():
		if not facility_nodes[i].used and pos.distance_to(facility_nodes[i].pos) < 58.0:
			nearby_facility = i; break
	# 1.2 六类撤离设施：靠近判定 + 每帧状态机（引导/区域/出口）。
	facility_site_near = -1
	if mode_id == "extraction" and not facility_sites.is_empty():
		facility_site_near = FacilitySites.nearest_interactive(facility_sites, pos)
		_apply_facility_site_events(FacilitySites.tick(facility_sites, pos, delta))
	city_area_banner_left = maxf(0.0, city_area_banner_left - delta)
	if mode_id == "extraction":
		_update_city_area()
	nearby_trial_node = -1
	nearby_trial_repair = -1
	if not trial_state.is_empty():
		var trial_radius := float((trial_state.get("config", {}) as Dictionary).get("node_radius", 58.0))
		nearby_trial_node = TrialRunner.nearest_node(trial_state, pos, trial_radius)
		if nearby_trial_node < 0:
			nearby_trial_repair = TrialRunner.nearest_unstable(trial_state, pos, trial_radius)
	extraction_interact = ""
	if mode_id == "extraction" and not extraction_flow.is_empty():
		if pos.distance_to(extraction_device_pos) < 58.0:
			extraction_interact = "device"
		elif pos.distance_to(extraction_pad_pos) < 74.0:
			extraction_interact = "pad"
	var focus_candidates := _lappland_focus_candidates() if hero == "lappland" else []
	focus_button.visible = not focus_candidates.is_empty() and not choosing and not paused and not dead
	if focus_button.visible:
		var focus_label := "集火"
		if lappland_focus_id != "":
			for candidate in focus_candidates:
				if str(int((candidate as Dictionary)["uid"])) == lappland_focus_id:
					focus_label = "集火 %d/%d" % [focus_candidates.find(candidate) + 1, focus_candidates.size()]
					break
		else:
			focus_label = "集火 自动"
		focus_button.text = focus_label
	# 1.2 诱饵信号器：持有且可部署时显示按钮，冷却中显示剩余秒数。
	if is_instance_valid(decoy_button):
		decoy_button.visible = _relic_1_2_held("decoy_beacon") and not choosing and not paused and not dead
		if decoy_button.visible:
			var db_st: Dictionary = relic_1_2_state.get("decoy_beacon", {})
			var db_used := int(db_st.get("used", 0))
			var db_cap := int(Relics1_2.DEFINITIONS["decoy_beacon"].get("per_run_limit", 2))
			if db_used >= db_cap:
				decoy_button.text = "诱饵 耗尽"
				decoy_button.disabled = true
			elif decoy_beacon_cooldown > 0.0:
				decoy_button.text = "诱饵 %.0f" % decoy_beacon_cooldown
				decoy_button.disabled = true
			else:
				decoy_button.text = "诱饵 %d/%d" % [db_used, db_cap]
				decoy_button.disabled = false
	# 1.2 佩施塔：三形态按钮 + 上下文按钮（召回/终曲/百怨）。当前形态高亮，休眠禁用。
	if not form_buttons.is_empty():
		var peschta_active := hero == "peschta" and not peschta_companion.is_empty()
		var peschta_dormant := peschta_active and bool(peschta_companion.get("dormant", false))
		var forms := [PeschtaCompanion.FORM_GUARD, PeschtaCompanion.FORM_LURE, PeschtaCompanion.FORM_HUNT]
		for i in form_buttons.size():
			var fb: Button = form_buttons[i]
			if not is_instance_valid(fb):
				continue
			fb.visible = peschta_active and not choosing and not paused and not dead
			if not fb.visible:
				continue
			var form_id := str(forms[i])
			var current := str(peschta_companion.get("form", PeschtaCompanion.FORM_GUARD)) == form_id
			fb.text = ("▣ " if current else "□ ") + _peschta_form_label(form_id)
			fb.disabled = peschta_dormant
			fb.modulate = Color(1, 1, 1, 1) if current else Color(0.82, 0.86, 0.94, 1)
		if is_instance_valid(companion_button):
			var action := companion_action_kind() if hero == "peschta" else ""
			companion_button.visible = action != "" and not choosing and not paused and not dead
			if companion_button.visible:
				match action:
					"recall":
						companion_button.text = "召回 %d" % PeschtaCompanion.recall_cost(peschta_companion)
						companion_button.disabled = false
					"finale":
						companion_button.text = "终曲"
						companion_button.disabled = false
					"counter":
						companion_button.text = "反击 30"
						companion_button.disabled = false
					"hunt_boost":
						companion_button.text = "强化 25"
						companion_button.disabled = false
	if is_instance_valid(burst_button):
		var burst_visible := hero == "lappland" and not lappland_state.is_empty() and not choosing and not paused and not dead
		burst_button.visible = burst_visible
		if burst_visible:
			var cap := LapplandBlades.moon_trace_cap(lappland_state)
			var trace := float(lappland_state.get("moon_trace", 0.0))
			if float(lappland_state.get("burst_time", 0.0)) > 0.0:
				burst_button.text = "群刃 %.0fs" % float(lappland_state.get("burst_time", 0.0))
				burst_button.disabled = true
			elif trace >= cap:
				burst_button.text = "群刃 就绪"
				burst_button.disabled = false
			else:
				burst_button.text = "群刃 %d%%" % int(round(trace / maxf(cap, 1.0) * 100.0))
				burst_button.disabled = true
	facility_button.visible = (nearby_facility >= 0 or facility_site_near >= 0 or extraction_interact != "" or nearby_trial_node >= 0 or nearby_trial_repair >= 0) and not choosing and not paused and not dead
	if nearby_trial_node >= 0:
		var trial_nodes: Array = trial_state.get("nodes", [])
		var trial_node: Dictionary = trial_nodes[nearby_trial_node]
		var trial_label := str(trial_node.get("label", "节点"))
		if bool(trial_node.get("guard_alive", false)):
			facility_button.text = "交互 · " + str((trial_state.get("config", {}) as Dictionary).get("guard_kind", "守卫"))
		else:
			facility_button.text = "交互 · " + trial_label
	elif nearby_trial_repair >= 0:
		facility_button.text = "交互 · 修复节点"
	elif extraction_interact == "device":
		facility_button.text = "交互 · 信标终端"
	elif extraction_interact == "pad":
		facility_button.text = "交互 · 撤离平台"
	elif facility_site_near >= 0:
		facility_button.text = "交互 · " + FacilitySites.hud_line(facility_sites[facility_site_near])
	elif nearby_facility >= 0:
		facility_button.text = "交互 · " + str(Catalog.FACILITIES[facility_nodes[nearby_facility].id].name)

## 六类撤离设施的效果落地：状态机只产出事件，主流程负责改规则/刷区域/发经验/发声。
## 这样设施模块不需要认识 main.gd 的任何字段，也不会绕开既有系统另造一套伤害或音效。
func _apply_facility_site_events(out: Dictionary) -> void:
	for audio_key in (out.get("audio", []) as Array):
		if str(audio_key) != "":
			sfx(str(audio_key))
	for raw_event in (out.get("events", []) as Array):
		var event: Dictionary = raw_event
		match str(event.get("kind", "")):
			"beacon_scale":
				var rules: Dictionary = extraction_flow.get("rules", {})
				var scaled := float(rules.get("beacon_seconds", 8.0)) * float(event.get("scale", 1.0))
				rules["beacon_seconds"] = maxf(scaled, float(event.get("min_seconds", 4.0)))
				say("电力节点接通：信标充能时间缩短。")
			"burn_zone":
				add_zone((event["pos"] as Vector2), float(event.get("radius", 130.0)),
					float(event.get("damage", 1.0)), float(event.get("life", 5.0)),
					float(event.get("slow", 0.15)), 0.0, Color("ff8b43"), "facility_furnace")
				say("熔炉阀门开启：高温蒸汽清理了这片区域。")
			"spawn_block":
				facility_spawn_block = maxf(facility_spawn_block, float(event.get("seconds", 20.0)))
				say("警报塔已静默：敌人暂时停止增援。")
			"reveal":
				facility_reveal_left = maxf(facility_reveal_left, float(event.get("seconds", 8.0)))
				facility_scan_left = maxf(facility_scan_left, 3.0)
				xp += int(event.get("xp", 12))
				say("监控终端接入：设施与敌情已标记。")
			"transfer_online":
				var bonus := float(event.get("countdown_bonus", 30.0))
				var flow_rules: Dictionary = extraction_flow.get("rules", {})
				flow_rules["countdown_seconds"] = float(flow_rules.get("countdown_seconds", 90.0)) + bonus
				say("转移撤离点上线：撤离倒计时延长 %.0f 秒。" % bonus)
			# §20.4 临时电力故障：抢修成功/超时由设施模块的真实状态驱动。
			"fault_repair":
				if ext_event_id == "power_fault":
					energy_fragments += 1
					xp += 25
					say("抢修成功：获得能量碎片 1 与经验 25。")
					_finish_ext_event("success")
			"fault_timeout":
				if ext_event_id == "power_fault":
					say("电力自行恢复，但没拿到抢修奖励。")
					_finish_ext_event("timeout")
			_:
				pass

func open_facility() -> void:
	if nearby_trial_node >= 0 or nearby_trial_repair >= 0:
		_trial_interact()
		return
	if extraction_interact != "":
		_extraction_interact()
		return
	# 1.2 六类设施：按键即开始引导（不再是"选一张卡→瞬间生效"）。
	if facility_site_near >= 0:
		var started := FacilitySites.begin_channel(facility_sites, facility_site_near, pos)
		if bool(started.get("ok", false)):
			facility_channel_index = facility_site_near
			var channel_audio := str(started.get("audio", ""))
			if channel_audio != "":
				sfx(channel_audio)
			say("%s：引导中，离开范围或受击会中断。" % str((facility_sites[facility_site_near] as Dictionary).get("name", "设施")))
		else:
			match str(started.get("reason", "")):
				"used":
					say("这处设施本局已经用过了。")
				"already_channeling":
					say("正在引导中。")
				_:
					say("距离太远，无法操作。")
		return
	if nearby_facility < 0: return
	active_facility = str(facility_nodes[nearby_facility].id)
	title.text = "// 地图设施：" + str(Catalog.FACILITIES[active_facility].name)
	info.text = Catalog.FACILITIES[active_facility].effect + "\n" + Catalog.FACILITIES[active_facility].limit + "\n能量碎片：" + str(energy_fragments)
	var offers = []
	match active_facility:
		"altar":
			offers = [{"id":"facility:altar_damage","tag":"TRADE","name":"牺牲生命·强化伤害","desc":"支付 1 HP，伤害 +12%，持续 120 秒","color":Color("ff875c")},{"id":"facility:altar_area","tag":"TRADE","name":"牺牲生命·扩张范围","desc":"支付 1 HP，范围 +15%，持续 120 秒","color":Color("b78bff") }]
		"repair":
			if energy_fragments > 0:
				if hp < max_hp: offers.append({"id":"facility:repair_hp","tag":"REPAIR · 1 碎片","name":"恢复生命","desc":"消耗 1 能量碎片，回复 2 HP","color":Color("65d6a6")})
				if temp_hearts.size() < TEMP_CAP: offers.append({"id":"facility:repair_shield","tag":"REPAIR · 1 碎片","name":"临时护盾","desc":"消耗 1 能量碎片，获得 2 点限时生命","color":Color("55d9e8")})
			else:
				offers = [{"id":"facility_no_resource","tag":"LOCKED","name":"能量碎片不足","desc":"击败精英或累计击杀敌人以获得能量碎片。","color":Color("697386")}]
		"seal":
			offers = [{"id":"facility:seal","tag":"RISK","name":"启动封印核心","desc":"召唤两波精英，成功防守后获得高价值奖励","color":Color("e8a800")}]
		"warehouse":
			offers = [{"id":"facility:warehouse_supply","tag":"SUPPLY","name":"安全补给","desc":"获得 1 点临时生命","color":Color("65d6a6")},{"id":"facility:warehouse_experience","tag":"EXPERIENCE","name":"回收经验","desc":"立即获得 12 点经验","color":Color("55d9e8")},{"id":"facility:warehouse_risk","tag":"RISK","name":"开启风险宝箱","desc":"召唤守卫精英，击败后获得藏品宝箱","color":Color("e8434f")}]
	offers.append({"id":"facility_cancel","tag":"LEAVE","name":"暂不互动","desc":"不消耗设施次数","color":Color("697386")})
	choosing = true; release_sticks(); show_cards(offers)

func resolve_facility_action(action: String) -> void:
	if nearby_facility < 0 or facility_nodes[nearby_facility].used: return
	var facility_index := nearby_facility
	match action:
		"altar_damage":
			if hp <= 1: say("生命不足，无法支付祭坛代价。"); return
			hp -= 1; run_damage_taken += 1; run_hp_damage += 1; temporary_damage_bonus = 0.12; temporary_area_bonus = 0.0; temporary_bonus_time = 120.0
		"altar_area":
			if hp <= 1: say("生命不足，无法支付祭坛代价。"); return
			hp -= 1; run_damage_taken += 1; run_hp_damage += 1; temporary_area_bonus = 0.15; temporary_damage_bonus = 0.0; temporary_bonus_time = 120.0
		"repair_hp":
			if energy_fragments <= 0: say("能量碎片不足。"); return
			energy_fragments -= 1; heal(2, "facility_repair")
		"repair_shield":
			if energy_fragments <= 0: say("能量碎片不足。"); return
			energy_fragments -= 1; add_temp(2)
		"seal":
			facility_seal_active = true; facility_seal_timer = 20.0; facility_seal_wave_timer = 0.0; facility_seal_waves = 0; facility_seal_pos = facility_nodes[facility_index].pos; say("封印核心启动：守住两波敌潮和一名精英！")
		"warehouse_supply": add_temp(1)
		"warehouse_experience": xp += 12
		"warehouse_risk":
			var warehouse_pos: Vector2 = facility_nodes[facility_index].pos
			var guard_spawn_pos := warehouse_pos + pos.direction_to(warehouse_pos) * 220.0
			facility_guard_uid = spawn_elite(guard_spawn_pos)
			if facility_guard_uid < 0: say("当前战场过于拥挤，暂时无法召唤守卫。"); return
			facility_guard_pos = warehouse_pos
	facility_nodes[facility_index].used = true
	active_facility = ""; overlay.visible = false; choosing = false; release_sticks()

func update_map_hazards(delta: float) -> void:
	if mode_id == "challenge" and challenge_id == "crimson_circulation":
		map_hazards.clear()
		return
	map_hazard_timer -= delta
	if map_hazard_timer <= 0.0:
		map_hazard_timer = 38.0 if map_id == "industrial" else 32.0
		var center = (pos + Vector2.from_angle(randf()*TAU)*randf_range(110.0,240.0)).clamp(Vector2(50,50),MAP.size-Vector2(50,50))
		# 危险区必须落在可站立的地面上：墙里的红圈既打不到人，又会被当成 bug 上报。
		center = MapLayout.snap_to_open(world_map, center, 8.0)
		map_hazards.append({"pos":center,"radius":62.0 if map_id != "rift" else 72.0,"warning":1.4,"life":2.2,"active":false})
		if extraction_variant_id != "signal_silence":
			say("地图危险预警！观察地面标记并移动。")
	for hazard in map_hazards:
		if not hazard.active:
			hazard.warning -= delta
			if hazard.warning <= 0.0: hazard.active = true
		else:
			hazard.life -= delta
			if pos.distance_to(hazard.pos) < hazard.radius:
				# 1.2 绝缘涂层：概率减免环境伤害（1 点整型伤害按百分比折算成减免概率）。
				if _insulation_reduces():
					pass
				elif map_id == "industrial": hurt_player(1, "map_hazard")
				elif map_id == "wastes":
					if invincible <= 0.0: hurt_player(1, "map_hazard")
				else:
					pos = pos.move_toward(hazard.pos,delta*38.0)
	map_hazards = map_hazards.filter(func(h): return not h.active or h.life > 0.0)

func resolve_event() -> void:
	var event_id := active_event
	match event_id:
		"drop":
			add_temp(1); gems.append({"pos":event_pos,"value":12,"pulled":false}); energy_fragments += 1; _remove_event_target(); _clear_event("空投补给已回收！")
		"fracture":
			phase_charge = minf(280.0, phase_charge + 80.0); xp += 12
			event_target_uid = spawn_elite()
			if event_target_uid >= 0:
				event_pos = _enemy_position_by_uid(event_target_uid); event_state = "fracture_ambush"; event_time = 45.0; say("空间裂变穿越成功！伏击精英出现。")
			else: _clear_event("空间裂变穿越成功！")

func spawn_elite(at: Vector2 = Vector2(-1.0, -1.0)) -> int:
	var elite_type: String = Catalog.ELITES.keys().pick_random()
	if at.x < 0.0 or at.y < 0.0: at = pos + Vector2.from_angle(randf()*TAU)*380.0
	var before_count = enemies.size()
	spawn_enemy("tank", at, true, elite_type)
	if enemies.size() > before_count:
		enemies[-1].speed *= float(Catalog.ELITES[elite_type].speed)
		return int(enemies[-1].uid)
	return -1

func spawn_boss() -> void:
	sfx("boss")
	play_jingle("jingle_boss_intro")
	var at = pos + Vector2(0,-340)
	# 撤离模式：首领落在城区最深的竞技场里；竞技场不可用或离玩家过近时才退回旧逻辑。
	if mode_id == "extraction" and not city_route.is_empty():
		at = CityRoute.boss_spawn_point(city_route, world_map, pos)
	var before_count = enemies.size()
	spawn_enemy("tank",at)
	if enemies.size() <= before_count: return
	var boss = enemies[-1]
	boss.boss = true; boss.elite = true; boss.boss_phase = 1; boss.boss_timer = 2.0
	var boss_difficulty = ModeRegistry.DIFFICULTIES[difficulty_id]
	boss.hp = 1800.0 * float(boss_difficulty.hp); boss.max_life = boss.hp; boss.size = 46.0; boss.speed = 24.0
	boss.boss_name = Catalog.BOSSES.get(map_id, Catalog.BOSSES["industrial"]).name
	if mode_id == "challenge" and challenge_id == "phase_dodge":
		boss.boss_name = "裂隙猎手"
	elif mode_id == "challenge" and challenge_id == "flame_calamity":
		boss.boss_name = "烬灾之心"
		boss.hp = 2000.0 * float(boss_difficulty.hp); boss.max_life = boss.hp
		boss.speed = 20.0
	elif mode_id == "challenge" and challenge_id == "winter_return":
		boss.boss_name = "枯冠猎主"
		boss.hp = 1400.0 * float(boss_difficulty.hp); boss.max_life = boss.hp
		boss.speed = 21.0
	elif mode_id == "challenge" and challenge_id == "moonhunt":
		boss.boss_name = "狩场主宰"
		boss.hp = 1500.0 * float(boss_difficulty.hp); boss.max_life = boss.hp
		boss.speed = 23.0
	elif mode_id == "challenge" and challenge_id == "crimson_circulation":
		boss.boss_name = "无脉之核"
		boss.hp = 1350.0 * float(boss_difficulty.hp); boss.max_life = boss.hp
		boss.speed = 20.0
		var crimson_adds: Array = []
		for candidate in enemies:
			if int(candidate.get("uid", -1)) != int(boss.get("uid", -2)) and not bool(candidate.get("boss", false)) and float(candidate.get("hp", 0.0)) > 0.0:
				crimson_adds.append(candidate)
		crimson_adds.sort_custom(func(a, b): return Vector2(a.pos).distance_to(pos) < Vector2(b.pos).distance_to(pos))
		while crimson_adds.size() > 6:
			enemies.erase(crimson_adds.pop_back())
	boss.boss_map = map_id
	# 撤离模式换 1.2 主题 Boss（熔炉监管者 / 零号监管 AI）；其他模式继续用 1.1 的地图 Boss。
	var profile_id := BossProfiles.for_map(map_id, mode_id)
	if profile_id != "":
		var boss_profile: Dictionary = BossProfiles.get_boss(profile_id)
		boss.boss_id = profile_id
		boss.boss_name = str(boss_profile["name"])
		boss.hp = float(boss_profile["hp"]) * float(boss_difficulty.hp); boss.max_life = boss.hp
		boss.size = float(boss_profile["size"]); boss.speed = float(boss_profile["speed"])
		boss.boss_expose_time = 0.0
		boss.boss_reboot_time = 0.0
	var encountered_bosses: Array = profile.get("codex", {}).get("bosses_encountered", [])
	if not encountered_bosses.has(map_id):
		encountered_bosses.append(map_id); profile.codex.bosses_encountered = encountered_bosses; _save_profile_checked()
	if str(boss.get("boss_id", "")) != "" and not encountered_bosses.has(str(boss.boss_id)):
		encountered_bosses.append(str(boss.boss_id)); profile.codex.bosses_encountered = encountered_bosses; _save_profile_checked()
	boss.weak_node_hps = []
	# Weak-point armour belongs to the three map-boss challenges. The two
	# character challenges bring their own boss mechanics (exposure window and
	# seed guard layers), so a 65% armour multiplier on top would break the
	# numbers frozen in design 5.1.5.
	var boss_has_weak_points := mode_id != "challenge" or challenge_id in ["breakout", "trial", "machine"]
	if boss_has_weak_points:
		var node_count := int(Catalog.BOSSES[map_id].get("weakness_nodes", 2))
		if str(boss.get("boss_id", "")) != "":
			node_count = int(BossProfiles.get_boss(str(boss.boss_id)).get("weakness_nodes", 2))
		for node_index in node_count:
			boss.weak_node_hps.append(90.0)
	boss.weak_nodes = boss.weak_node_hps.size()
	boss.boss_warning = false
	boss.boss_attack_spec = []
	boss.boss_attack_origin = boss.pos
	boss.boss_attack_seq = 0
	boss.boss_phase_started_at = time
	boss_started_at = time

## Every number a rating tier can reference, gathered once. Flame seed timings
## are derived here so the tier table in ModeRegistry stays declarative.
func rating_metrics() -> Dictionary:
	var metrics := {
		"time": time,
		"breakout_kill_time": breakout_kill_time,
		"boss_kill_time": boss_kill_time,
		"boss_attack_player_hits": boss_attack_player_hits,
		"hp_damage": run_hp_damage,
		"effective_crossings": int(phase_dodge_state.get("effective_crossings", 0)),
		"exposure_count": int(phase_dodge_state.get("exposure_count", 0)),
		"trial_nodes_activated": int(trial_state.get("nodes_activated", 0)),
		"trial_boss_time": float(trial_state.get("boss_time", -1.0)),
		"attack_hits": int(phase_dodge_state.get("attack_hits", 0)),
		"extinguish_success": 0,
		"env_hp": 0,
		"fast_seeds": 0,
		"mid_seeds": 0,
		"gold_seeds": 0,
		"extraction_time": extraction_complete_time if extraction_complete_time >= 0.0 else time,
		"high_value_carried": extraction_high_value_carried,
		"elite_kills": int(profile.stats.get("elite_kills", 0))
	}
	if challenge_id == "crimson_circulation" and crimson_runner != null:
		metrics.merge(crimson_runner.metrics(), true)
	if challenge_id == "flame_calamity" and flame_runner != null:
		metrics["extinguish_success"] = int(flame_runner.state.get("extinguish_success", 0))
		metrics["env_hp"] = int(flame_runner.state.get("env_damage_taken", 0))
		var stamps: Array = flame_runner.state.get("seed_destroyed_at", [])
		var open_times: Array = ChallengeSkills.FLAME_TUNING.seed_open_at
		for index in mini(stamps.size(), 3):
			var elapsed := float(stamps[index]) - float(open_times[index])
			if elapsed <= 90.0:
				metrics["fast_seeds"] = int(metrics["fast_seeds"]) + 1
			if elapsed <= 75.0:
				metrics["mid_seeds"] = int(metrics["mid_seeds"]) + 1
			if elapsed <= 60.0:
				metrics["gold_seeds"] = int(metrics["gold_seeds"]) + 1
	return metrics

func calculate_challenge_rating(success: bool) -> Dictionary:
	# 1.2 撤离规则变体：mode_id 已切到 extraction，但评级仍按 challenge 语义计算。
	var is_variant := extraction_variant_id != ""
	if mode_id != "challenge" and not is_variant:
		return {"tier":"none", "conditions":{}}
	if not success:
		return {"tier":"failed", "conditions":{}}
	var metrics := rating_metrics()
	var conditions := {}
	for tier in ["bronze", "silver", "gold"]:
		conditions[tier] = ModeRegistry.tier_met(challenge_id, tier, metrics)
	return {"tier": ModeRegistry.best_tier(challenge_id, metrics), "conditions":conditions}

func build_challenge_reward_events(rating_tier: String) -> Array:
	var rank := {"clear":0, "bronze":1, "silver":2, "gold":3}
	var current_rank := int(rank.get(rating_tier, -1))
	var rewards: Array = []
	if current_rank < 0:
		return rewards
	var ids: Dictionary = ModeRegistry.reward_ids(challenge_id)
	var prefix := challenge_id + ":" + difficulty_id
	var run_tag := str(run_config.get("run_id", ""))
	rewards.append({"reward_id":prefix+":clear", "unlock_id":str(ids.get("archive", "challenge_archive_" + challenge_id)), "challenge_id":challenge_id, "difficulty_id":difficulty_id, "tier":"clear", "run_id":run_tag})
	for tier in ["bronze", "silver", "gold"]:
		if int(rank[tier]) <= current_rank:
			rewards.append({"reward_id":prefix+":"+tier, "unlock_id":str(ids.get("badge", "badge_" + challenge_id)) + "_" + tier, "challenge_id":challenge_id, "difficulty_id":difficulty_id, "tier":tier, "run_id":run_tag})
	if rating_tier == "gold":
		rewards.append({"reward_id":prefix+":gold_title", "unlock_id":str(ids.get("title", "title_" + challenge_id)), "challenge_id":challenge_id, "difficulty_id":difficulty_id, "tier":"gold_title", "run_id":run_tag})
	var hero_unlock_id := str(ids.get("hero_unlock", ""))
	if hero_unlock_id != "":
		rewards.append({"reward_id":prefix+":hero_unlock", "unlock_id":"hero:" + hero_unlock_id, "challenge_id":challenge_id, "difficulty_id":difficulty_id, "tier":"clear", "run_id":run_tag})
	return rewards

func challenge_result_metrics() -> Dictionary:
	var metrics := {
		"trial_nodes_activated":int(trial_state.get("nodes_activated", 0)),
		"trial_boss_time":float(trial_state.get("boss_time", -1.0)),
		"breakout_kill_time":breakout_kill_time,
		"boss_started_at":boss_started_at,
		"boss_fight_time":boss_kill_time,
		"boss_attack_player_hits":boss_attack_player_hits,
		"hp_damage":run_hp_damage,
		"trial_wave":challenge_wave,
		"phase_effective_crossings":int(phase_dodge_state.get("effective_crossings", 0)),
		"phase_exposure_count":int(phase_dodge_state.get("exposure_count", 0)),
		"phase_attack_hits":int(phase_dodge_state.get("attack_hits", 0))
	}
	if crimson_runner != null:
		metrics.merge(crimson_runner.metrics(), true)
	return metrics

func resolve_pending_run_end() -> void:
	if pending_run_result.is_empty():
		return
	var resolved_result := pending_run_result.duplicate(true)
	pending_run_result.clear()
	_finalize_run(bool(resolved_result.success), str(resolved_result.reason))

func _run_end_priority(success: bool, reason: String) -> int:
	if hp <= 0 or reason == "玩家阵亡" or reason.contains("关键目标失败"):
		return 4
	if reason == "主动撤离":
		return 0
	if reason.contains("超时") or reason.contains("耗尽"):
		return 3
	if reason.contains("失败"):
		return 4
	if success:
		return 1
	return 2

func finish_run(success: bool, reason: String) -> void:
	if dead:
		return
	play_bgm("ending")
	play_jingle("jingle_victory" if success else "jingle_defeat")
	# 通关演出：先让角色摆一下再走结算，输了不演。
	if success and victory_time <= 0.0:
		victory_time = 2.0
		vfx_play("level_up", pos + Vector2(0, 6), 1.0, 1.1)
		fx.append({"type": "shock", "pos": pos, "radius": 96.0, "life": 0.34, "color": Color(CHAR_COLOR(), 0.75)})
	if hp <= 0:
		success = false
		reason = "玩家阵亡"
	var candidate := {"success":success, "reason":reason, "priority":_run_end_priority(success, reason)}
	if pending_run_result.is_empty() or int(candidate.priority) > int(pending_run_result.get("priority", -1)):
		pending_run_result = candidate


func _reason_id_for(success: bool, reason: String) -> String:
	if success:
		return "cleared"
	if reason.contains("主动撤离"):
		return "aborted_by_player"
	if reason.contains("阵亡") or reason.contains("死亡"):
		return "player_dead"
	if mode_id == "challenge" and boss_started_at >= 0.0 and boss_kill_time < 0.0:
		return "boss_alive_at_deadline"
	if reason.contains("时间") or reason.contains("超时") or reason.contains("耗尽") or reason.contains("倒计时"):
		return "time_expired"
	return "objective_failed"

func _finalize_run(success: bool, reason: String) -> void:
	if dead: return
	if boss_started_at >= 0.0 and boss_kill_time < 0.0:
		for enemy in enemies:
			if enemy.get("boss", false):
				var phase_key := str(int(enemy.get("boss_phase", 1)))
				boss_phase_times[phase_key] = float(boss_phase_times.get(phase_key, 0.0)) + maxf(0.0, time - float(enemy.get("boss_phase_started_at", time)))
				break
	dead = true; choosing = true; paused = false; release_sticks()
	challenge_success = success
	var challenge_rating := calculate_challenge_rating(success)
	if reason == "主动撤离":
		challenge_rating = {"tier":"none", "conditions":{}}
	var rating_tier := str(challenge_rating.get("tier", "none"))
	var reward_events := build_challenge_reward_events(rating_tier)
	run_result = {"rating_tier":rating_tier,"rating_conditions":challenge_rating.get("conditions", {}),"reward_events":reward_events,"challenge_metrics":challenge_result_metrics(),"run_id":run_config.get("run_id", ""),"mode_id":mode_id,"map_id":map_id,"difficulty_id":difficulty_id,"challenge_id":challenge_id,"hero_id":hero,"time":time,"kills":kills,"level":level,"healing":run_healing_total,"healing_by_source":healing_by_source.duplicate(true),"damage_dealt":run_damage_total,"damage_taken":run_damage_taken,"hp_damage":run_hp_damage,"shield_gained":run_shield_gained,"shield_absorbed":run_shield_absorbed,"shield_expired":run_shield_expired,"shield_overflow":run_shield_overflow,"shield_remaining":temp_hearts.size() + chest_shields.size(),"control_by_source":control_by_source.duplicate(true),"control_attempts":run_control_attempts,"control_effective":run_control_effective,"boss_phase_times":boss_phase_times.duplicate(true),"boss_weakpoint_break_times":boss_weakpoint_break_times.duplicate(true),"boss_attack_player_hits":boss_attack_player_hits,"boss_kill_time":boss_kill_time,"boss_spawned":boss_started_at >= 0.0,"damage_by_source":damage_by_source.duplicate(true),"damage_by_relic":damage_by_relic.duplicate(true),"relic_ids":relics.keys(),"relic_upgrades":relic_upgrades.duplicate(true),"combo_triggers":run_combo_triggers.duplicate(true),"success":success,"reason":reason,"reason_id":_reason_id_for(success, reason),"blood_sacrifice_hp":sem_sacrifice_hp,"domains_opened":sem_domains_opened,"seed":run_config.get("seed",0),"rules_version":run_config.get("rules_version",2),"started_at":run_config.get("started_at",0.0),"finished_at":Time.get_unix_time_from_system()}
	if mode_id == "challenge" and reason == "主动撤离":
		RecordStore.register_challenge_abandon(run_result)
	else:
		RecordStore.submit(run_result)
	if RecordStore.last_error != "": record_write_error = RecordStore.last_error
	else: record_write_error = ""
	DevLog.write_run(run_result)
	profile.stats.kills = int(profile.stats.get("kills",0)) + kills
	profile.stats.healing = int(profile.stats.get("healing",0)) + run_healing_total
	profile.stats.damage_dealt = float(profile.stats.get("damage_dealt", 0.0)) + run_damage_total
	profile.stats.damage_taken = int(profile.stats.get("damage_taken", 0)) + run_damage_taken
	profile.stats.hp_damage = int(profile.stats.get("hp_damage", 0)) + run_hp_damage
	profile.stats.shield_gained = int(profile.stats.get("shield_gained", 0)) + run_shield_gained
	profile.stats.shield_absorbed = int(profile.stats.get("shield_absorbed", 0)) + run_shield_absorbed
	profile.stats.shield_expired = int(profile.stats.get("shield_expired", 0)) + run_shield_expired
	profile.stats.shield_overflow = int(profile.stats.get("shield_overflow", 0)) + run_shield_overflow
	profile.stats.control_attempts = int(profile.stats.get("control_attempts", 0)) + run_control_attempts
	profile.stats.control_effective = int(profile.stats.get("control_effective", 0)) + run_control_effective
	var lifetime_control: Dictionary = profile.stats.get("control_by_source", {})
	for control_source in control_by_source: lifetime_control[control_source] = float(lifetime_control.get(control_source, 0.0)) + float(control_by_source[control_source])
	profile.stats.control_by_source = lifetime_control
	profile.stats.boss_attack_hits = int(profile.stats.get("boss_attack_hits", 0)) + boss_attack_player_hits
	profile.stats.boss_weakpoint_breaks = int(profile.stats.get("boss_weakpoint_breaks", 0)) + boss_weakpoint_break_times.size()
	var lifetime_phase_times: Dictionary = profile.stats.get("boss_phase_times", {})
	for phase_key in boss_phase_times: lifetime_phase_times[phase_key] = float(lifetime_phase_times.get(phase_key, 0.0)) + float(boss_phase_times[phase_key])
	profile.stats.boss_phase_times = lifetime_phase_times
	if boss_kill_time >= 0.0:
		var boss_bests: Dictionary = profile.stats.get("boss_kill_times_best", {})
		var previous_best := float(boss_bests.get(map_id, 0.0))
		if previous_best <= 0.0 or boss_kill_time < previous_best: boss_bests[map_id] = boss_kill_time
		profile.stats.boss_kill_times_best = boss_bests
	var lifetime_damage: Dictionary = profile.stats.get("damage_by_source", {})
	for source_id in damage_by_source:
		lifetime_damage[source_id] = float(lifetime_damage.get(source_id, 0.0)) + float(damage_by_source[source_id])
	profile.stats.damage_by_source = lifetime_damage
	var lifetime_relic_damage: Dictionary = profile.stats.get("damage_by_relic", {})
	for relic_id in damage_by_relic:
		lifetime_relic_damage[relic_id] = float(lifetime_relic_damage.get(relic_id, 0.0)) + float(damage_by_relic[relic_id])
	profile.stats.damage_by_relic = lifetime_relic_damage
	var lifetime_combos: Dictionary = profile.stats.get("combo_triggers", {})
	for combo_id in run_combo_triggers:
		lifetime_combos[combo_id] = int(lifetime_combos.get(combo_id, 0)) + int(run_combo_triggers[combo_id])
	profile.stats.combo_triggers = lifetime_combos
	var lifetime_heals: Dictionary = profile.stats.get("healing_by_source", {})
	for source_id in healing_by_source:
		lifetime_heals[source_id] = int(lifetime_heals.get(source_id, 0)) + int(healing_by_source[source_id])
	profile.stats.healing_by_source = lifetime_heals
	var seen_bosses: Array = profile.codex.get("bosses",[])
	if boss_defeated and not seen_bosses.has(map_id): seen_bosses.append(map_id)
	profile.codex.bosses = seen_bosses
	var seen_heroes: Array = profile.codex.get("heroes",[])
	if not seen_heroes.has(hero): seen_heroes.append(hero)
	profile.codex.heroes = seen_heroes
	if success: profile.stats.wins = int(profile.stats.get("wins",0)) + 1
	profile.stats.max_level = maxi(int(profile.stats.get("max_level", 0)), level)
	var achievements: Array = profile.get("achievements",[])
	var unlocks = {"first_run":int(profile.stats.runs)>=1,"first_win":int(profile.stats.wins)>=1,"hundred_kills":int(profile.stats.kills)>=100,"thousand_kills":int(profile.stats.kills)>=1000,"level_ten":int(profile.stats.get("max_level", 0))>=10,"first_elite":int(profile.stats.get("elite_kills",0))>0,"first_boss":int(profile.stats.get("boss_kills",0))>0,"all_heroes":profile.stats.get("heroes_used",[]).size()>=Data.CHARACTERS.size()}
	for id in unlocks:
		if unlocks[id] and not achievements.has(id): achievements.append(id)
	# 1.2 成就扩展：由实际游戏事件记录的撤离/挑战成就，幂等写入。
	var ach_result := {
		"success": success, "mode_id": mode_id, "challenge_id": challenge_id, "map_id": map_id,
		"kills": kills, "time": time, "elite_kills": int(profile.stats.get("elite_kills", 0)),
		"final_stage_extracted": false, "high_value_carried": extraction_high_value_carried > 0,
		"no_side_used": false, "all_sides_done": false, "beacon_never_failed": false,
		"damage_less": run_hp_damage == 0, "rapid_action": false, "main_done": bool(extraction_flow.get("mission", {}).get("nodes", []).size() > 0),
	}
	for new_ach in Achievements1_2.evaluate(profile, ach_result):
		if not achievements.has(new_ach): achievements.append(new_ach)
	profile.achievements = achievements
	# 1.2 局外战区档案：记录本次远征。
	if success or mode_id == "extraction":
		# 1.2 战场记录仪：成功撤离时额外记入一项支线（不增加战斗属性）。
		var side_recorded := false
		if success and mode_id == "extraction" and _relic_1_2_held("battle_recorder"):
			side_recorded = true
		WarArchive.record(profile, {
			"success": success, "mode_id": mode_id, "challenge_id": challenge_id, "map_id": map_id,
			"hero": hero, "time": time, "kills": kills,
			"elite_kills": int(profile.stats.get("elite_kills", 0)),
			"boss_kills": 0, "resources_carried": extraction_high_value_carried,
			"main_done": bool(extraction_flow.get("mission", {}).get("nodes", []).size() > 0),
			"side_done": side_recorded,
		})
	var trial_unlock_granted := HeroUnlocks.grant_after_trial(profile, hero, mode_id, challenge_id, success)
	# 授权后立刻把 1.2 命名空间的解锁镜像对齐（旧数组仍是唯一权威）。
	SaveMigration.ensure(profile)
	var profile_saved := _save_profile_checked()
	if trial_unlock_granted and not profile_saved:
		# 写档失败就撤销本次授予，避免「内存已解锁、磁盘没解锁」的两套状态。
		HeroUnlocks.revoke(profile, hero)
		SaveMigration.ensure(profile)
	title.text = "// 远征完成" if success else "// 信号丢失"
	info.text = "%s\n%s · %s · %s\n生存 %s · 等级 %d · 击杀 %d\n本局种子 %d（可复现同一地图与事件）" % [reason,ModeRegistry.MODES[mode_id].name,ModeRegistry.MAPS[map_id].name,Data.CHARACTERS[hero].name,format_time(time),level,kills,int(run_config.get("seed", 0))]
	var result_cards := []
	if mode_id == "challenge":
		var rating_names := {"clear":"通关", "bronze":"铜章", "silver":"银章", "gold":"金章", "failed":"未评级", "none":"未评级"}
		info.text += "\n挑战评级：" + str(rating_names.get(rating_tier, "未评级"))
		var best_key := "%s:%s:v%d" % [str(challenge_id), str(difficulty_id), int(run_config.get("rules_version", 2))]
		var best_record: Dictionary = RecordStore.load_all().get("challenge_best", {}).get(best_key, {})
		if not best_record.is_empty() and bool(best_record.get("success", false)):
			info.text += "\n历史最佳：" + str(rating_names.get(best_record.get("rating_tier", "clear"), "通关")) + " · " + format_time(float(best_record.get("time", 0.0)))
		var rating_conditions: Dictionary = run_result.get("rating_conditions", {})
		if not rating_conditions.is_empty():
			var marks: Array = []
			for tier_key in ["bronze", "silver", "gold"]:
				if rating_conditions.has(tier_key):
					marks.append("%s%s" % [str(rating_names.get(tier_key, tier_key)), " 已达成" if bool(rating_conditions[tier_key]) else " 未达成"])
			if not marks.is_empty():
				info.text += "\n评级条件：" + " · ".join(marks)
		var metrics: Dictionary = run_result.get("challenge_metrics", {})
		if challenge_id == "phase_dodge":
			info.text += "\n有效穿越 %d 次 · 破绽触发 %d 次" % [int(metrics.get("phase_effective_crossings", 0)), int(metrics.get("phase_exposure_count", 0))]
		elif challenge_id == "flame_calamity" and flame_runner != null:
			info.text += "\n火种 %d/3 · 环境火焰伤害 %d" % [flame_runner.seeds_destroyed(), int(flame_runner.state.get("env_damage_taken", 0))]
		elif challenge_id == "crimson_circulation":
			info.text += "\n循环节点 %d/3 · 节点失守 %d 次 · 污染伤害 %d · Boss 打断 %d 次" % [int(metrics.get("crimson_nodes_activated", 0)), int(metrics.get("crimson_node_breaks", 0)), int(metrics.get("crimson_contamination_damage", 0)), int(metrics.get("crimson_boss_interrupts", 0))]
		if success and record_write_error == "":
			info.text += "\n挑战记录与可解锁奖励已提交（重复奖励不会重复发放）"
		if success and HeroUnlocks.trial_for(hero) == challenge_id:
			# 三名试炼解锁角色共用同一段结算反馈；角色名与试炼名从数据层取。
			var trial_hero_name := _hero_display_name(hero)
			if trial_unlock_granted and profile_saved:
				sfx("crimson_unlock")
				play_jingle("jingle_unlock")
				crimson_unlock_flash = 2.0
				info.text += "\n%s已永久解锁！" % trial_hero_name
				result_cards.append({"id":"codex_hero:" + hero,"tag":"NEW HERO","name":"查看%s档案" % trial_hero_name,"desc":"新角色已加入可用角色名单","color":Color("c34c66")})
			elif not HeroUnlocks.is_unlocked(profile, hero):
				info.text += "\n角色解锁存档未成功；胜利纪录保留后可在此重试。"
				result_cards.append({"id":"retry_hero_unlock:" + hero,"tag":"SAVE RETRY","name":"重试角色解锁存档","desc":"不重打挑战；从已保存的首通纪录恢复解锁","color":Color("a84a5c")})
		elif success:
			info.text += "\n奖励保存未确认，请保留本次结果并检查纪录文件。"
		result_cards.append({"id":"retry_run","tag":"RETRY","name":"重新挑战","desc":"保留本关与当前难度；新局使用新的随机种子","color":Color("e8a800")})
		result_cards.append({"id":"back_challenge_list","tag":"CHALLENGES","name":"返回挑战列表","desc":"查看其他挑战任务","color":Color("b78bff")})
	else:
		result_cards.append({"id":"retry_run","tag":"REDEPLOY","name":"再次出击","desc":"重新选择模式与角色","color":Color("e8a800")})
		result_cards.append({"id":"back_menu","tag":"EXIT","name":"返回主菜单","desc":"查看基地与纪录","color":Color("697386")})
	if profile_write_error != "": info.text += "\n档案写入失败：" + profile_write_error
	if record_write_error != "": info.text += "\n纪录写入失败：" + record_write_error
	if crimson_runner != null:
		crimson_runner.clear()
		crimson_runner = null
	show_cards(result_cards)

func level_up() -> void:
	xp -= xp_need
	level += 1
	sfx("level")
	play_jingle("jingle_levelup")
	vfx_play("level_up", pos + Vector2(0, 8), 0.75, 1.3)
	xp_need = 3 + level * 2 + int(level * level / 12.0)
	choosing = true; choose_delay = 0.4; release_sticks()
	title.text = "// 战术升级  Lv.%d" % level
	info.text = "专属候选 3 项 + 通用候选 2 项；进化占用专属槽位。"
	var skill_data := active_skill_data()
	var exclusive = skill_data.get("exclusive", Data.CHARACTERS[hero].exclusive)
	var evolutions = skill_data.get("evolutions", Data.CHARACTERS[hero].evolutions)
	for delayed_branch in evolution_delay.keys(): evolution_delay[delayed_branch] = maxi(0,int(evolution_delay[delayed_branch])-1)
	for branch in evolutions:
		if lv(branch) >= 3 and not evos_owned(branch) and int(evolution_delay.get(branch,0)) <= 0 and not evolution_queue.has(branch): evolution_queue.append(branch)
	var offers: Array = []
	if not evolution_queue.is_empty():
		var branch = evolution_queue.pop_front()
		pending_evolution_branch = branch
		for evo_id in evolutions[branch]:
			if not skills.has(evo_id):
				var card := {"id":evo_id,"tag":"进化·"+exclusive[branch][0],"name":evolutions[branch][evo_id][0],"desc":evolutions[branch][evo_id][1],"color":Color("e8a800")}
				# 塞梅尔维斯：卡面列出该方案的数值要点，info 行同时给出另一方案，
				# 两张卡并排时可以直接对照，不必来回翻图鉴。
				if hero == "semmelweis" and SemRules.BRANCHES.has(branch):
					card["points"] = SemRules.evolution_points(branch, evo_id)
				offers.append(card)
		if hero == "semmelweis" and SemRules.BRANCHES.has(branch):
			info.text = "两方案对照　" + SemRules.evolution_compare(branch)
	if offers.size() < 3:
		var branches = exclusive.keys().filter(func(k): return lv(k) < _branch_level_cap())
		var focus := str(skill_data.get("focus", ""))
		# 规格 4.3：基础权重 100，已投入 +8/级（上限 +32），最近 2 次出现 ×0.65，
		# 连续 3 次未出现 ×1.20；挑战指定的 focus 分支仍排在最前。
		branches = _weighted_branch_order(branches, focus)
		for branch in branches:
			if offers.size() >= 3: break
			if not offers.any(func(o): return o.id == branch):
				var upcoming = lv(branch)+1
				# R7：佩施塔 18 节点——每张卡就是分支的下一阶节点，抽到即升 1 阶。
				var node_id := HeroSpec.next_node(branch, lv(branch))
				if hero == "peschta" and node_id != "":
					var node := HeroSpec.node_data(node_id)
					offers.append({"id":node_id,"tag":"角色专属","name":str(node["name"]),"desc":str(node["desc"]),"delta":"%s 第 %d/3 阶" % [exclusive[branch][0], upcoming],"rows":[],"color":CHAR_COLOR()})
					continue
				var card_desc := str(exclusive[branch][1])
				if upcoming % 5 == 0:
					card_desc += _awakening_note()
				offers.append({"id":branch,"tag":"专属·觉醒" if upcoming % 5 == 0 else "角色专属","name":"%s %d" % [exclusive[branch][0],upcoming],"desc":card_desc,"delta":SkillText.delta(branch, lv(branch)),"rows":SemRules.preview(branch, lv(branch)),"color":CHAR_COLOR()})
	for combo_id in Catalog.COMBO_EVOLUTIONS:
		var combo = Catalog.COMBO_EVOLUTIONS[combo_id]
		if skills.has(combo_id): continue
		if combo.requires.all(func(req): return exclusive.has(req) and lv(req) >= 3 and evos_owned(req)):
			var combo_offer = {"id":combo_id,"tag":"组合进化","name":combo.name,"desc":combo.desc,"color":Color("ffca5c")}
			if offers.size() >= 3: offers[2] = combo_offer
			else: offers.append(combo_offer)
			break
	var pool = Data.COMMON.keys().filter(func(k): return lv(k) < Data.COMMON[k].max)
	pool.shuffle()
	for common_id in pool:
		if offers.size() >= 5: break
		if not offers.any(func(o): return o.id == common_id): offers.append({"id":common_id,"tag":"通用强化","name":"%s %d" % [Data.COMMON[common_id].name,lv(common_id)+1],"desc":Data.COMMON[common_id].desc,"color":Color("3d4652")})
	while offers.size() < 5:
		var fallback_id = "resource_supply_" + str(offers.size())
		offers.append({"id":fallback_id,"tag":"资源补给","name":"战地补给","desc":"回复 2 生命并获得 1 点限时生命","color":Color("65d6a6")})
	_note_draft_offers(offers, exclusive)
	show_cards(offers)

## 升级候选动态权重排序（规格 4.3）。只影响抽取概率，不改变节点效果。
func _branch_weight(branch: String) -> float:
	var weight := 100.0 + 8.0 * float(mini(lv(branch), 4))
	var recent_hits := 0
	for i in range(maxi(0, draft_history.size() - 2), draft_history.size()):
		if (draft_history[i] as Array).has(branch):
			recent_hits += 1
	if recent_hits > 0:
		weight *= 0.65
	if draft_history.size() >= 3:
		var misses := 0
		for i in range(draft_history.size() - 3, draft_history.size()):
			if not (draft_history[i] as Array).has(branch):
				misses += 1
		if misses == 3:
			weight *= 1.20
	# 最低权重地板：任何合法分支长期都不会被饿死。
	return maxf(weight, 20.0)


func _weighted_branch_order(branches: Array, focus: String) -> Array:
	var pool: Array = []
	for branch in branches:
		pool.append({"id": branch, "weight": _branch_weight(str(branch))})
	var ordered: Array = []
	if focus != "" and branches.has(focus):
		ordered.append(focus)
		pool = pool.filter(func(entry): return str(entry["id"]) != focus)
	while not pool.is_empty():
		var total := 0.0
		for entry in pool:
			total += float(entry["weight"])
		var roll := randf() * total
		var picked := 0
		for i in pool.size():
			roll -= float(pool[i]["weight"])
			if roll <= 0.0:
				picked = i
				break
		ordered.append(str(pool[picked]["id"]))
		pool.remove_at(picked)
	return ordered


## 觉醒卡注：觉醒是 bp() 的 5 级阶跃。拉普兰德把真实系数写在卡面，其他角色保持原标签。
func _awakening_note() -> String:
	if hero == "lappland":
		return "；觉醒：该分支伤害系数 +0.2×BP"
	return ""


## 记录本次升级实际出现的分支，供下一级的动态权重使用。
func _note_draft_offers(offers: Array, exclusive: Dictionary) -> void:
	var seen: Array = []
	for offer in offers:
		var offer_id := str(offer.get("id", ""))
		var card_branch := HeroSpec.node_branch(offer_id)
		if card_branch == "" and exclusive.has(offer_id):
			card_branch = offer_id
		if card_branch != "" and not seen.has(card_branch):
			seen.append(card_branch)
	draft_history.append(seen)
	if draft_history.size() > 6:
		draft_history.pop_front()


## 分支等级上限：拉普兰德无数值上限；佩施塔按 18 节点规格是每分支 3 阶。
func _branch_level_cap() -> int:
	if hero == "lappland":
		return 999
	if hero == "peschta":
		return HeroSpec.PESCHTA_NODE_CAP
	return 10


func evos_owned(branch: String) -> bool:
	var choices = active_skill_data().get("evolutions", Data.CHARACTERS[hero].evolutions).get(branch,{})
	for evo_id in choices:
		if skills.has(evo_id): return true
	return false

# ================= UI 素材与通用样式 =================
# 按钮边框、箭头、星标、条形底纹取自 Kenney「UI Pack」(CC0)。这批贴图本身是
# 灰白色，靠 modulate_color 染色，一套素材就能覆盖全游戏的强调色。
# 来源与许可见 docs/ASSET_SOURCES.md。
const UI_TEXTURE_PATHS := {
	"btn_border": "res://assets/ui/button_rectangle_border.png",
	"btn_depth": "res://assets/ui/button_rectangle_depth_border.png",
	"btn_flat": "res://assets/ui/button_rectangle_flat.png",
	"arrow_back": "res://assets/ui/arrow_back.png",
	"arrow_next": "res://assets/ui/arrow_next.png",
	"star": "res://assets/ui/star.png",
	"bar": "res://assets/ui/bar.png",
	# 1.2 自制图标（assets/art_1_2/icon_*.png）：界面里缺箭头/暂停/设置这类小图，
	# Kenney 包里没有对应的，就自己画一套 16×16 的，风格和场景像素一致。
	"icon_back": "res://assets/art_1_2/icon_back.png",
	"icon_pause": "res://assets/art_1_2/icon_pause.png",
	"icon_settings": "res://assets/art_1_2/icon_settings.png",
	"icon_volume": "res://assets/art_1_2/icon_volume.png",
	"icon_close": "res://assets/art_1_2/icon_close.png",
	"icon_star": "res://assets/art_1_2/icon_star.png",
	"icon_skull": "res://assets/art_1_2/icon_skull.png",
	"icon_bolt": "res://assets/art_1_2/icon_bolt.png",
	"icon_map": "res://assets/art_1_2/icon_map.png",
	"icon_bag": "res://assets/art_1_2/icon_bag.png",
	# 第三批：HUD 与卡片上的动作按钮全部配图，文字退成陪衬。
	"icon_play": "res://assets/art_1_2/icon_play.png",
	"icon_restart": "res://assets/art_1_2/icon_restart.png",
	"icon_retreat": "res://assets/art_1_2/icon_retreat.png",
	"icon_focus": "res://assets/art_1_2/icon_focus.png",
	"icon_burst": "res://assets/art_1_2/icon_burst.png",
	"icon_recall": "res://assets/art_1_2/icon_recall.png",
	"icon_decoy": "res://assets/art_1_2/icon_decoy.png",
	"icon_interact": "res://assets/art_1_2/icon_interact.png",
	"icon_heart": "res://assets/art_1_2/icon_heart.png",
	"icon_coin": "res://assets/art_1_2/icon_coin.png",
	"icon_lock": "res://assets/art_1_2/icon_lock.png",
	"icon_book": "res://assets/art_1_2/icon_book.png",
}

var ui_tex := {}


## 等级条：10 格对应 Lv.1–10，第 3/5/10 级是里程碑，画得更高更亮。
## 图鉴里一眼能看出"这条分支还有几级、质变在哪一级"。
class LevelPips extends Control:
	const COUNT := 10
	const MILESTONES := [3, 5, 10]
	var accent: Color = Color.WHITE

	func _draw() -> void:
		var gap := 3.0
		var pip_w := maxf((size.x - gap * float(COUNT - 1)) / float(COUNT), 1.0)
		# 一条底线把 10 格连成"尺"，否则一排长短不一的色块读起来像噪点。
		draw_line(Vector2(0.0, size.y - 1.0), Vector2(size.x, size.y - 1.0), Color(accent, 0.18), 1.0)
		for i in COUNT:
			var level := i + 1
			var milestone := MILESTONES.has(level)
			var pip_h := 10.0 if milestone else 5.0
			var at := Vector2(float(i) * (pip_w + gap), size.y - 2.0 - pip_h)
			draw_rect(Rect2(at, Vector2(pip_w, pip_h)), Color(accent, 0.85 if milestone else 0.26))


func setup_ui_textures() -> void:
	for key in UI_TEXTURE_PATHS:
		var path: String = UI_TEXTURE_PATHS[key]
		if ResourceLoader.exists(path):
			ui_tex[key] = load(path)


## Kenney 的按钮贴图是 192×64 的九宫格，四角约 14 px 不随尺寸拉伸。
## 素材缺失时退回同尺寸的 StyleBoxFlat，界面照常能用。
func ui_button_style(tint: Color, depth: bool = true, inset: float = 9.0) -> StyleBox:
	var key := "btn_depth" if depth else "btn_border"
	if not ui_tex.has(key):
		var fallback := StyleBoxFlat.new()
		fallback.bg_color = tint
		fallback.border_color = tint.lightened(0.30)
		fallback.set_border_width_all(1)
		fallback.set_corner_radius_all(4)
		fallback.content_margin_left = inset
		fallback.content_margin_right = inset
		fallback.content_margin_top = 4.0
		fallback.content_margin_bottom = 4.0
		return fallback
	var box := StyleBoxTexture.new()
	box.texture = ui_tex[key]
	box.texture_margin_left = 14.0
	box.texture_margin_right = 14.0
	box.texture_margin_top = 8.0
	box.texture_margin_bottom = 8.0
	box.modulate_color = tint
	box.content_margin_left = inset
	box.content_margin_right = inset
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box


## 细滚动条：默认主题那根 12 px 的亮灰长条，在 640×360 的弹窗里比内容还显眼。
## batch 28：正文高度自适应。短文本按内容高，长文本最多占屏幕减去标题/卡片后的余量，
## 再靠 info_scroll 纵向滚动读完；360 高的手机上结算页不再被上下裁掉。
func _fit_info_scroll(view_height: float = -1.0) -> void:
	if not is_instance_valid(info_scroll) or not is_instance_valid(info):
		return
	var screen_h := view_height if view_height > 0.0 else get_viewport_rect().size.y
	var content_h := maxf(14.0, info.get_combined_minimum_size().y)
	var cap := maxf(72.0, screen_h - 214.0)
	info_scroll.custom_minimum_size.y = minf(content_h, cap)
	info_scroll.scroll_vertical = clampi(info_scroll.scroll_vertical, 0, int(maxf(0.0, content_h - cap)))

func style_scrollbar(scroll: ScrollContainer, vertical: bool = true) -> void:
	var bar: ScrollBar = scroll.get_v_scroll_bar() if vertical else scroll.get_h_scroll_bar()
	bar.custom_minimum_size = Vector2(3, 0) if vertical else Vector2(0, 3)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.04)
	track.set_corner_radius_all(2)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.62, 0.68, 0.85, 0.32)
	grab.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab)
	bar.add_theme_stylebox_override("grabber_pressed", grab)


## 小标题：左侧一条竖色条 + 全大写英文，用来分隔图鉴里的各个小节。
func ui_section_label(text: String, accent: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var tick := ColorRect.new()
	tick.color = accent
	tick.custom_minimum_size = Vector2(3, 10)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tick)
	var label := make_label(text, 9, accent.lightened(0.25))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# HBox 里不给 EXPAND，Label 只拿到自己的最小宽度；加上自动换行就是
	# 一列竖排的单字（"E/V/O/L/U/T/I/O/N"）。这里必须关换行并撑满。
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


## 嵌入式面板：比弹窗外框更暗一档，用于卡片内部的分区。
func ui_inset_style(accent: Color, strength: float = 0.10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.r * strength, accent.g * strength, accent.b * strength, 0.55)
	style.border_color = Color(accent, 0.22)
	style.border_width_left = 2
	style.set_corner_radius_all(3)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style


func make_label(text: String, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_size < 18:
		# WORD_SMART 会按字形断中文，并且不让逗号、句号落在行首；ARBITRARY
		# 是纯按宽度切，五字卡里经常出现"），之后加伤"这种以标点开头的行。
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## 简报/档案这类长正文统一走这里：正文放进可滚动的 detail_scroll。
## 以前直接写 info.text，正文一超过面板高度就从屏幕底边漏出去，且没有任何滚动入口，
## 暂停页的「关卡简报」在 576×384 这种窗口下只有前 4 行能看到。
func show_scroll_body(text: String) -> void:
	for child in detail_list.get_children():
		detail_list.remove_child(child)
		child.queue_free()
	detail_scroll.scroll_vertical = 0
	var body := make_label(text, 10, Color("c8cbe0"))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(_overlay_body_width(), 0)
	detail_list.add_child(body)
	# 高度按窗口算：先扣掉标题、返回键和边距，剩下多少给正文。
	# 上限 300 是为了在大窗口里也别把正文拉成一条超长的窄带。
	var avail := get_viewport_rect().size.y - 168.0
	detail_scroll.custom_minimum_size = Vector2(_overlay_body_width(), clampf(avail, 120.0, 300.0))
	detail_scroll.visible = true

func _overlay_body_width() -> float:
	return minf(540.0, maxf(280.0, get_viewport_rect().size.x - 56.0))

## 长正文页：收起卡片行，顶部固定一个返回键，把高度让给可滚动正文。
## 卡片行本身 176 px，在本作常见的 576×384 窗口下留着它正文就只剩几十像素。
func show_scroll_page(heading: String, body: String, back_action: String, back_label: String) -> void:
	title.text = heading
	info.text = "正文可滚动：滚轮 / 拖动，或方向键上下翻"
	show_cards([{"id": back_action, "tag": "BACK", "name": "返回", "desc": "", "color": Color("697386")}])
	card_scroll.visible = false
	pinned_back_action = back_action
	pinned_back_button.text = back_label
	pinned_back_button.visible = true
	show_scroll_body(body)

func card_style(color: Color, fill: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = color.darkened(0.12)
	style.border_width_top = 2
	style.border_width_bottom = 1
	style.border_width_left = 1
	style.border_width_right = 1
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.corner_detail = 4
	return style

func show_cards(offers: Array) -> void:
	_fit_info_scroll()
	if pinned_back_requested:
		pinned_back_requested = false
	else:
		pinned_back_button.visible = false
		pinned_back_action = ""
	detail_scroll.visible = false
	detail_scroll.custom_minimum_size = Vector2(_overlay_body_width(), 224)
	card_scroll.visible = true
	if not paused:
		relic_scroll.visible = false
	for child in card_row.get_children():
		card_row.remove_child(child)
		child.queue_free()
	card_buttons.clear()
	cards = offers
	# 卡片宽度按可视区等分：640 宽下 5 张升级卡刚好排满一行，不会再有
	# 第五张被切掉一半、描述文字掉到卡片外面。6 张以上仍可横滑，但每张
	# 不会窄于 96 px，中文不至于挤成竖排。
	var compact_cards = offers.size() <= 2 and (offers[0].id == "resume" or offers[0].id == "start_run" or offers[0].id == "confirm_restart")
	var view_w := minf(540.0, maxf(280.0, get_viewport_rect().size.x - 56.0))
	var card_gap := 6.0
	var card_w := clampf((view_w - card_gap * float(maxi(offers.size() - 1, 0))) / float(maxi(offers.size(), 1)), 100.0, 124.0)
	# 先按最长的一条描述算出整排需要的高度，所有卡统一用这个值：
	# 一是不会再有文字从底边掉出去，二是同一排不会高矮不齐。
	# 描述长度只做粗估（10 px 汉字在 78 px 宽的卡里一行大约 7 个），
	# 多留一行余量 —— 比在 headless 里测字体度量可靠，那里可能没有中文字形。
	var card_h := 104.0
	for item in offers:
		# 卡片内宽扣掉左右各 9 px 内边距。10 px 汉字一行放得下"内宽/10"个，
		# 再乘 0.9 留出标点与西文混排的余量，否则估算偏乐观、最后一行被裁。
		var inner_w := (118.0 if compact_cards else card_w) - 18.0
		var per_line := maxf(floor(inner_w / 10.0 * 0.9), 5.0)
		var desc_lines: float = clampf(ceil(float(str(item.get("desc", "")).length()) / per_line), 1.0, 7.0)
		var rows: Array = item.get("rows", [])
		var delta_lines := 0.0
		if not rows.is_empty():
			# 结构化 before/after 行在 9 px 下比正文多放约 15% 的字，逐行估算再合计。
			for row in rows.slice(0, 2):
				delta_lines += ceil(float(SemRules.row_text(row, true).length()) / (per_line * 1.15))
			if rows.size() == 1:
				delta_lines += 1.0
		else:
			var delta_text := str(item.get("delta", ""))
			# "→ " 前缀也占两个字符；不计进去，最后两三个字就会掉到卡片外面。
			delta_lines = ceil((float(delta_text.length()) + 2.0) / per_line) if delta_text != "" else 0.0
		# 进化要点每条按一行小字算。
		for point in (item.get("points", []) as Array).slice(0, 2):
			delta_lines += ceil(float(str(point).length()) / (per_line * 0.92))
		# 10 px / 9 px 字号的实际行高约 15 px（不是字号的 1.3 倍），
		# 基数 70 覆盖标签行、名称行、行距与上下内边距。
		# 基数里再留 6 px 余量：7 张角色卡被挤到最小宽度 100 px 时，描述会多折
		# 一行，180 px 的卡高曾经把最后一行顶出底边（ui_layout 回归量到 183 px）。
		card_h = maxf(card_h, (desc_lines + delta_lines) * 15.0 + (111.0 if item.has("icon") else 74.0))
	# 滚动区跟着卡片长高，描述再长也不会被纵向裁掉；短卡则收窄，
	# 主菜单不再有一大片空白。
	card_scroll.custom_minimum_size.y = maxf(88.0, (78.0 if compact_cards else card_h) + 8.0)
	# 内容比可视区窄时把行撑满，ALIGNMENT_CENTER 才会真的居中；
	# 否则三张卡贴在左边、右边留一大块空。
	var used_w := 118.0 if compact_cards else card_w
	var row_w := used_w * float(offers.size()) + card_gap * float(maxi(offers.size() - 1, 0))
	card_row.custom_minimum_size.x = maxf(row_w, view_w)
	for i in offers.size():
		var offer = offers[i]
		var button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(118, 78) if compact_cards else Vector2(card_w, card_h)
		button.disabled = choose_delay > 0.0
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.add_theme_stylebox_override("normal", card_style(offer.color, Color("151a33")))
		button.add_theme_stylebox_override("hover", card_style(offer.color, Color("252d55")))
		button.add_theme_stylebox_override("pressed", card_style(Color.WHITE, Color("353f72")))
		button.pressed.connect(ui_click)
		button.pressed.connect(choose.bind(offer))
		card_row.add_child(button)
		card_buttons.append(button)
		var layout = VBoxContainer.new()
		layout.set_anchors_preset(Control.PRESET_FULL_RECT)
		layout.offset_left = 9
		layout.offset_right = -9
		layout.offset_top = 10
		layout.offset_bottom = -8
		layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layout.add_theme_constant_override("separation", 6)
		button.add_child(layout)
		layout.add_child(make_label(offer.tag, 9, offer.color.lightened(0.35)))
		if offer.has("icon"):
			var picture = TextureRect.new()
			# 角色/敌人图标与藏品图标由不同字典提供；宝箱卡片必须优先查藏品图标，
			# 并使用安全查询，避免字典缺键导致 show_cards 中断、choosing=true 却没有弹窗。
			var icon_id := str(offer.icon)
			if relic_textures.has(icon_id):
				picture.texture = relic_textures[icon_id]
			elif textures.has(icon_id):
				picture.texture = textures[icon_id]
			elif ui_tex.has(icon_id):
				# 界面动作卡（继续/结束/简报/音量…）不挂立绘，走 1.2 自制图标。
				picture.texture = ui_tex[icon_id]
			else:
				picture.visible = false
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size = Vector2(0, 40 if not ui_tex.has(str(offer.icon)) else 18)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layout.add_child(picture)
		layout.add_child(make_label(offer.name, 14, Color.WHITE))
		var desc_label := make_label(offer.desc, 10, Color("aab0d0"))
		# 三行是常态；最长的一条（塞梅尔维斯）四行，卡片高度已经留出余量。
		# 不用 clip_text：它会把 Label 的最小高度压成 1 px，文字直接消失。
		desc_label.max_lines_visible = 4
		layout.add_child(desc_label)
		# 塞梅尔维斯：直接给"升级前 → 升级后"的真实数值，最多两行，
		# 数据来自 SemRules.preview()，与运行时、图鉴同一份规则。
		var rows: Array = offer.get("rows", [])
		if not rows.is_empty():
			for row in rows.slice(0, 2):
				var row_label := make_label(SemRules.row_text(row, true), 9, Color("7fe0b4"))
				row_label.max_lines_visible = 1
				layout.add_child(row_label)
			if rows.size() == 1:
				var delta_label := make_label(SemRules.row_delta_text(rows[0]), 9, Color("6f8fa8"))
				delta_label.max_lines_visible = 1
				layout.add_child(delta_label)
		elif str(offer.get("delta", "")) != "":
			var delta_label := make_label("→ " + str(offer.delta), 9, Color("7fe0b4"))
			delta_label.max_lines_visible = 2
			layout.add_child(delta_label)
		# 进化方案要点：两条以内，金色小字，和另一张卡并排即构成对照。
		for point in (offer.get("points", []) as Array).slice(0, 2):
			var point_label := make_label("· " + str(point), 9, Color("d8b96a"))
			point_label.max_lines_visible = 1
			layout.add_child(point_label)
	overlay.visible = true

func choose(offer: Dictionary) -> void:
	var id = str(offer.id)
	if id == "start_run": show_mode_select(); return
	if id == "base": show_base(); return
	if id == "codex": show_codex(); return
	if id.begins_with("codex_category:"): show_codex_category(id.trim_prefix("codex_category:")); return
	if id.begins_with("codex_hero:"): show_hero_overview(id.trim_prefix("codex_hero:")); return
	if id == "back_codex": show_codex(); return
	if id == "back_hero_roster": show_hero_roster(); return
	if id == "back_challenges": show_challenge_select(); return
	if id == "record_entry":
		info.text = format_record_detail(offer.get("record_data", {})); return
	if id == "codex_entry" or id == "achievement_entry":
		info.text = str(offer.get("desc","")); return
	if id == "achievements": show_achievements(); return
	if id == "challenge_archive": show_challenge_archive(); return
	if id == "records": show_records(); return
	if id == "war_archive": show_war_archive(); return
	if id == "war_archive_back": show_base(); return
	if id == "settings": show_settings(); return
	if id == "credits": show_credits(); return
	if id == "layout_editor": show_layout_editor(); return
	if id == "toggle_vibration":
		settings_vibration = not settings_vibration; profile.settings.vibration = settings_vibration; _save_profile_checked(); show_settings(); return
	if id == "toggle_flash":
		settings_flash_level = (settings_flash_level + 1) % 3
		profile.settings.flash_level = settings_flash_level
		_save_profile_checked(); show_settings(); return
	if id == "toggle_screen_shake":
		settings_screen_shake = not settings_screen_shake
		profile.settings.screen_shake = settings_screen_shake
		if not settings_screen_shake:
			shake_time = 0.0; shake_power = 0.0
			if camera != null: camera.offset = Vector2.ZERO
		_save_profile_checked(); show_settings(); return
	if id == "stick_size_down":
		joystick_scale = maxf(0.75,joystick_scale-0.1); profile.settings.joystick_scale = joystick_scale; _save_profile_checked(); show_settings(); return
	if id == "stick_size_up":
		joystick_scale = minf(1.35,joystick_scale+0.1); profile.settings.joystick_scale = joystick_scale; _save_profile_checked(); show_settings(); return
	if id in ["aim_left","aim_right","aim_up","aim_down"]:
		var shift = Vector2.ZERO
		if id == "aim_left": shift.x = -10.0
		elif id == "aim_right": shift.x = 10.0
		elif id == "aim_up": shift.y = -10.0
		else: shift.y = 10.0
		joystick_offset = (joystick_offset + shift).clamp(Vector2(-70,-50),Vector2(70,50))
		profile.settings.joystick_offset = [joystick_offset.x,joystick_offset.y]; _save_profile_checked(); show_settings(); return
	if id == "layout_reset":
		joystick_scale = 1.0; joystick_offset = Vector2.ZERO; touch_layout = _default_touch_layout(); profile.settings.joystick_scale = 1.0; profile.settings.joystick_offset = [0.0,0.0]; profile.settings.touch_layout = touch_layout.duplicate(true); _save_profile_checked(); apply_touch_layout(); show_settings(); return
	if id == "toggle_sfx":
		settings_sfx = not settings_sfx; profile.settings.sfx = settings_sfx
		if audio_mgr != null: audio_mgr.set_sfx_enabled(settings_sfx); _persist_audio_settings()
		_save_profile_checked(); ui_click(); show_settings(); return
	if id == "music_vol_down" or id == "music_vol_up" or id == "sfx_vol_down" or id == "sfx_vol_up" or id == "ui_vol_down" or id == "ui_vol_up":
		_adjust_volume(id); show_settings(); return
	if id == "backup_info":
		info.text = "档案与设置保存在 user://profile.json；个人最佳纪录单独保存在 records.json。档案自动备份最近三份，局内进度不保存。恢复档案备份不会覆盖独立个人纪录。"; return
	if id == "backup_create":
		var backup_name = SaveManager.create_manual_backup()
		info.text = "备份已创建：" + backup_name if backup_name != "" else "备份创建失败，请检查存储空间。"
		return
	if id == "backup_restore": show_backup_list(); return
	if id == "back_settings": show_settings(); return
	if id.begins_with("restore_backup:"):
		pending_restore = id.trim_prefix("restore_backup:")
		title.text = "// 确认恢复备份？"
		info.text = "将使用 %s 覆盖设置、解锁、成就与累计统计。当前档案会先自动备份；独立个人最佳纪录不会被本次恢复覆盖。" % pending_restore
		show_cards([{"id":"confirm_restore","tag":"CONFIRM","name":"确认恢复","desc":"覆盖当前本地档案","color":Color("e8434f")},{"id":"cancel_restore","tag":"CANCEL","name":"取消","desc":"返回备份列表","color":Color("697386")}]); return
	if id == "confirm_restore":
		if SaveManager.restore_backup(pending_restore):
			profile = SaveManager.load_profile()
			profile_write_error = ""
			settings_sfx = bool(profile.get("settings", {}).get("sfx", true))
			if audio_mgr != null:
				audio_mgr.load_settings(profile.get("settings", {}))
				audio_mgr.set_sfx_enabled(settings_sfx)
			settings_vibration = bool(profile.get("settings", {}).get("vibration", true))
			settings_flash_level = clampi(int(profile.get("settings", {}).get("flash_level", 2)), 0, 2)
			settings_screen_shake = bool(profile.get("settings", {}).get("screen_shake", true))
			extraction_rules_seen = bool(profile.get("settings", {}).get("extraction_rules_seen", false))
			joystick_scale = clampf(float(profile.get("settings", {}).get("joystick_scale", 1.0)), 0.75, 1.35)
			var restored_offset: Array = profile.get("settings", {}).get("joystick_offset", [0.0, 0.0])
			joystick_offset = Vector2(float(restored_offset[0]), float(restored_offset[1])) if restored_offset.size() >= 2 else Vector2.ZERO
			var restored_layout = profile.get("settings", {}).get("touch_layout", _default_touch_layout())
			touch_layout = restored_layout.duplicate(true) if restored_layout is Dictionary else _default_touch_layout()
			if int(touch_layout.get("version", 0)) != 1 or _validate_touch_layout(touch_layout) != "":
				profile.settings.touch_layout_invalid_backup = touch_layout.duplicate(true)
				touch_layout = _default_touch_layout()
				profile.settings.touch_layout = touch_layout.duplicate(true)
				_save_profile_checked()
			apply_touch_layout()
			info.text = "备份恢复完成，音效、震动和触控布局已重新加载。"
		else: info.text = "备份恢复失败；当前档案保持不变。"
		pending_restore = ""; show_settings(); return
	if id == "cancel_restore": pending_restore = ""; show_backup_list(); return
	if id == "back_menu": show_main_menu(); return
	if id == "back_modes": show_mode_select(); return
	if id == "back_challenges": show_challenge_select(); return
	if id == "back_challenge_detail": show_challenge_detail(); return
	if id == "back_heroes": show_heroes(); return
	if id == "back_maps": show_map_select(); return
	if id == "back_setup":
		if mode_id == "challenge": show_challenge_detail()
		else: show_map_select()
		return
	if id == "challenge_begin":
		var challenge: Dictionary = ModeRegistry.CHALLENGES.get(challenge_id, {})
		var required_hero := str(challenge.get("hero_id", ""))
		if required_hero != "":
			hero = required_hero
			show_map_select()
		else:
			show_heroes()
		return
	if id == "back_achievements": show_achievements(); return
	if id.begins_with("mode:"):
		mode_id = id.trim_prefix("mode:")
		difficulty_id = "normal"
		if mode_id == "challenge":
			show_challenge_select()
		elif mode_id == "extraction" and not extraction_rules_seen:
			# 首次进入撤离模式：先给短说明，可跳过；不阻断后续选择。
			show_extraction_rules(true)
		else:
			show_heroes()
		return
	if id == "extraction_rules": show_extraction_rules(false); return
	if id == "rules_continue" or id == "rules_skip":
		extraction_rules_seen = true
		profile.settings.extraction_rules_seen = true
		_save_profile_checked()
		show_heroes(); return
	if id == "rules_back": show_mode_select(); return
	if id.begins_with("challenge:"):
		challenge_id = id.trim_prefix("challenge:"); show_challenge_detail(); return
	if id.begins_with("hero_locked:"):
		# 锁定卡片 → 该角色自己的专属试炼。映射只查 HeroUnlocks.TRIAL_CHALLENGES，
		# 新增试炼解锁角色时这里无需再改。
		var locked_hero := id.trim_prefix("hero_locked:")
		var locked_trial := HeroUnlocks.trial_for(locked_hero)
		if locked_trial == "":
			info.text = "%s尚未解锁，暂无解锁试炼。" % _hero_display_name(locked_hero)
			return
		mode_id = "challenge"
		challenge_id = locked_trial
		show_challenge_detail()
		return
	if id.begins_with("hero:"):
		hero = id.trim_prefix("hero:")
		if not HeroUnlocks.can_use(profile, hero, mode_id, challenge_id):
			info.text = _locked_hero_notice(hero)
			return
		if mode_id == "challenge" and challenge_id == "machine" and hero != "engineer":
			info.text = "机械军团挑战限定星舰工程师。请选择工程师。"; return
		show_map_select(); return
	if id.begins_with("map:"):
		map_id = id.trim_prefix("map:")
		# 1.2：撤离模式与生存/挑战一样可选难度（难度直接决定压力曲线与伤害倍率）；
		# 无限模式保持既有行为，选图即开局。
		if mode_id == "survival" or mode_id == "challenge" or mode_id == "extraction": show_difficulty_select()
		else: start_new_run()
		return
	if id.begins_with("difficulty:"):
		difficulty_id = id.trim_prefix("difficulty:"); start_new_run(); return
	if id.begins_with("facility:"):
		resolve_facility_action(id.trim_prefix("facility:")); return
	if id == "facility_cancel":
		active_facility = ""; overlay.visible = false; choosing = false; release_sticks(); return
	if id == "facility_no_resource":
		say("能量碎片不足，击败精英或累计击杀敌人后再来。"); return
	if id.begins_with("resource_supply_"):
		heal(2, "resource_supply"); add_temp(1); overlay.visible = false; choosing = false; release_sticks(); return
	if id.begins_with("relic:"):
		grant_relic(id.trim_prefix("relic:")); return
	if id == "skip_relic":
		pending_relic = ""; overlay.visible = false; choosing = false; release_sticks(); return
	if id.begins_with("chest_"):
		match id:
			"chest_heal": heal(2, "chest_heal")
			"chest_shield": add_temp(2)
			"chest_refresh": heal(1, "chest_refresh"); add_temp(1)
		overlay.visible = false; choosing = false; release_sticks(); return
	if id == "cancel_restart":
		restart_confirm_open = false; paused = true; title.text = "// 作战暂停"; show_pause_cards(); return
	if id == "confirm_restart": finish_run(false,"主动撤离"); return
	if id.begins_with("retry_hero_unlock:"):
		var retry_hero := id.trim_prefix("retry_hero_unlock:")
		var retry_trial := HeroUnlocks.trial_for(retry_hero)
		var durable_clear: bool = retry_trial != "" and HeroUnlocks.has_successful_trial_record(RecordStore.load_all(), retry_trial)
		if not bool(run_result.get("success", false)) or retry_trial == "" or challenge_id != retry_trial or not durable_clear:
			info.text = "未找到可恢复的有效首通纪录；请勿关闭本次结果页面。"
			return
		HeroUnlocks.grant_after_trial(profile, retry_hero, "challenge", retry_trial, true)
		SaveMigration.ensure(profile)
		if _save_profile_checked():
			sfx("crimson_unlock")
			play_jingle("jingle_unlock")
			crimson_unlock_flash = 2.0
			info.text += "\n%s已永久解锁！" % _hero_display_name(retry_hero)
			title.text = "// 角色解锁成功"
			show_cards([{"id":"retry_run","tag":"REPLAY","name":"再次挑战","desc":"已解锁角色，可重玩本关","color":Color("a84a5c")},{"id":"back_challenge_list","tag":"CHALLENGES","name":"返回挑战列表","desc":"继续其他挑战","color":Color("b78bff")}])
		else:
			HeroUnlocks.revoke(profile, retry_hero)
			SaveMigration.ensure(profile)
			info.text += "\n仍未能写入角色解锁；已保存的胜利纪录不会丢失。"
		return
	if id == "retry_run":
		var now_seconds := float(Time.get_ticks_msec()) / 1000.0
		if now_seconds < retry_guard_until:
			# Single-tap only: ignore repeats until the new run is initialised.
			return
		retry_guard_until = now_seconds + 1.0
		if mode_id == "challenge": start_new_run()
		else: show_mode_select()
		return
	if id == "back_challenge_list":
		show_challenge_select()
		return
	if id.begins_with("brief:"):
		var target_id := id.trim_prefix("brief:")
		for brief in ChallengeBriefing.upcoming_texts():
			if str(brief.get("challenge_id", "")) == target_id:
				show_scroll_page("// " + str(brief["title"]), str(brief["text"]),
					"brief_back", "‹ 返回挑战档案")
				return
		title.text = "// 挑战档案"
		show_challenge_archive()
		return
	if id == "brief_back":
		show_challenge_archive()
		return
	if id == "mission_brief" or id == "crimson_rules":
		# 1.2：关卡简报页。目标 / 失败条件 / 机制详解 / 操作引导，全部来自数据层。
		var brief := ChallengeBriefing.briefing_for(mode_id, challenge_id)
		show_scroll_page("// " + str(brief.get("title", "关卡简报")),
			ChallengeBriefing.text_for(mode_id, challenge_id),
			"mission_brief_back", "‹ 返回暂停菜单")
		return
	if id == "mission_brief_back":
		title.text = "// 作战暂停"
		show_pause_cards()
		return
	if id == "resume": toggle_pause(); return
	if id == "restart" and paused:
		restart_confirm_open = true; title.text = "// 确认撤离？"; info.text = "离开将结束当前对局，未结算进度不会保留。"
		show_cards([{"id":"confirm_restart","tag":"CONFIRM","name":"确认撤离","desc":"结束当前对局","color":Color("e8434f")},{"id":"cancel_restart","tag":"CANCEL","name":"返回暂停","desc":"继续当前对局","color":Color("697386")}]); return
	if choose_delay > 0.0 or not choosing: return
	if id.begins_with("hero:"): return
	if pending_evolution_branch != "":
		var pending_choices = active_skill_data().get("evolutions", Data.CHARACTERS[hero].evolutions).get(pending_evolution_branch,{})
		if not pending_choices.has(id): evolution_delay[pending_evolution_branch] = 3
		pending_evolution_branch = ""
	if Catalog.COMBO_EVOLUTIONS.has(id):
		skills[id] = 1
		vfx_play("lock_unlock", pos + Vector2(0, -14), 0.75, 1.2)
		var seen_combos: Array = profile.get("codex",{}).get("skills",[])
		if not seen_combos.has(id): seen_combos.append(id)
		profile.codex.skills = seen_combos
		say("组合进化已完成：%s" % Catalog.COMBO_EVOLUTIONS[id].name)
	elif HeroSpec.node_branch(id) != "":
		# R7：节点卡只提升所属分支的阶数，节点本身留痕用于图鉴/存档核对。
		var node_branch_id := HeroSpec.node_branch(id)
		if lv(node_branch_id) >= HeroSpec.PESCHTA_NODE_CAP: return
		skills[id] = 1
		skills[node_branch_id] = mini(lv(node_branch_id) + 1, HeroSpec.PESCHTA_NODE_CAP)
	elif Data.COMMON.has(id) and lv(id) >= int(Data.COMMON[id].max): return
	else: skills[id] = mini(lv(id) + 1, _branch_level_cap())
	var seen_skills: Array = profile.get("codex",{}).get("skills",[])
	if not seen_skills.has(id): seen_skills.append(id)
	profile.codex.skills = seen_skills
	_save_profile_checked()
	if id == "heart": max_hp = mini(max_hp + 1, HP_CAP); heal(1, "upgrade_heart")
	elif id == "supply": heal(2, "upgrade_supply"); add_temp(1)
	overlay.visible = false; choosing = false; restart_confirm_open = false; release_sticks()

func game_over() -> void:
	finish_run(false,"玩家阵亡")

# ================= HUD =================
func panel_shape(rect: Rect2) -> void:
	# 面板改用和按钮同一套九宫格贴图：HUD 的框、按钮、弹窗共用一个"金属牌"语言，
	# 不再出现"圆角按钮 + 尖角面板"两种风格并排。贴图缺失时退回切角多边形。
	if ui_tex.has("btn_depth"):
		var style := ui_button_style(Color(0.10, 0.13, 0.23, 0.92), true, 10.0)
		hud.draw_style_box(style, rect)
	else:
		var cut = 10.0
		var a = rect.position
		var b = rect.end
		hud.draw_colored_polygon(PackedVector2Array([a, Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), b, Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut)]), Color(0.06, 0.08, 0.17, 0.85))
	hud.draw_rect(Rect2(rect.position, Vector2(3, rect.size.y - 10.0)), CHAR_COLOR())

func text_at(at: Vector2, text: String, font_size: int, color: Color = Color.WHITE, width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	hud.draw_string(ThemeDB.fallback_font, at, text, align, width, font_size, color)

func draw_crimson_interact_button() -> void:
	var rect := _crimson_interact_rect()
	var cost: int = crimson_runner.nearest_interactable_cost() if crimson_runner != null else 0
	var nearby: bool = cost > 0
	var available: bool = nearby and crimson_runner.has_interactable_node()
	var pressed := bool(get_meta("cc_interact_pressed", false))
	var fill := Color("7d283d", 0.94) if available else Color("35323a", 0.72)
	if pressed and available:
		fill = Color("a83c56", 0.98)
	hud.draw_rect(rect, fill, true)
	hud.draw_rect(rect, Color("f2b5c1", 0.95) if available else Color("777078", 0.65), false, 2.0)
	var label := "靠近循环节点"
	if nearby and not available:
		label = "血液不足 · 需要 %d" % cost
	elif available:
		label = "按住 · 激活节点" if not pressed else "保持按住…"
		label += " · %d 血液" % cost
	hud.draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 33), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, 14, Color("fff0f3") if available else Color("aaa1a5"))

func draw_hud() -> void:
	if hero == "":
		return
	var width = hud.size.x
	var center_span: Rect2 = HudLayout12.center_span(width)
	hud.draw_rect(Rect2(0, 0, width, 4), Color("14182e"))
	hud.draw_rect(Rect2(0, 0, width * clampf(float(xp) / xp_need, 0.0, 1.0), 4), Color("4de1ff"))
	# 左栏面板高度按实际有几行（生命 / 护盾 / 临时生命 / 血液）决定，
	# 没有护盾时不留下大片空白，有护盾时也不会画到面板外面。
	var left_panel_h := 42.0
	if not chest_shields.is_empty():
		left_panel_h += 12.0
	if not temp_hearts.is_empty():
		left_panel_h += 12.0
	if hero == "semmelweis":
		left_panel_h += 26.0
	panel_shape(Rect2(6, 10, 200, left_panel_h))
	text_at(Vector2(16, 23), "%s  Lv.%d" % [Data.CHARACTERS[hero].name, level], 11)
	for i in max_hp:
		hud.draw_rect(Rect2(16 + i * 12, 30, 10, 12), Color("ff5468") if i < hp else Color("3a3f5c"))
	for i in chest_shields.size():
		hud.draw_rect(Rect2(16 + i * 12, 46, 10, 6), Color("55d9e8"))
		hud.draw_rect(Rect2(16 + i * 12, 53, 10.0 * chest_shields[i] / 10.0, 2), Color("55d9e8"))
	for i in temp_hearts.size():
		hud.draw_rect(Rect2(16 + i * 12, 61, 10, 8), Color("ffc62e"))
		hud.draw_rect(Rect2(16 + i * 12, 65, 10.0 * temp_hearts[i] / TEMP_TIME, 2), Color("ffc62e"))
	if hero == "semmelweis":
		hud.draw_rect(Rect2(16, 72, 120, 6), Color("3a1e26"))
		hud.draw_rect(Rect2(16, 72, 120.0 * sem_blood / SEM_BLOOD_MAX, 6), Color("c94b63"))
		var blood_label := "血液 %d / 100" % int(sem_blood)
		if sem_domain_time > 0.0:
			blood_label = "血红之域 %.1fs" % sem_domain_time
		elif sem_blood >= SEM_BLOOD_MAX and hp < 2:
			blood_label = "生命不足，无法开启领域"
		elif sem_blood >= SEM_BLOOD_MAX:
			blood_label = "领域就绪"
		text_at(Vector2(16, 90), blood_label, 9, Color("ffc9d3"))
	var timer_rect := Rect2(center_span.position.x + (center_span.size.x - 100.0) * 0.5, 10, 100, 30)
	panel_shape(timer_rect)
	var hud_kind := "elapsed"
	if mode_id == "challenge":
		hud_kind = str(ModeRegistry.CHALLENGES[challenge_id].get("hud", "timer"))
	# 1.2 拉普兰德：当前集火目标名称与血量条，让手动指派看得见。
	if hero == "lappland" and lappland_focus_id != "":
		for e in enemies:
			if int(e.get("uid", -1)) != int(lappland_focus_id):
				continue
			var focus_label := "集火：%s" % ("首领" if bool(e.get("boss", false)) else ("精英" if bool(e.get("elite", false)) else "普通敌人"))
			text_at(Vector2(16, 84), focus_label, 9, Color("bfe4ff"))
			var ratio := clampf(float(e.get("hp", 0.0)) / maxf(1.0, float(e.get("max_life", 1.0))), 0.0, 1.0)
			hud.draw_rect(Rect2(16, 96, 120, 5), Color("14182e"))
			hud.draw_rect(Rect2(16, 96, 120.0 * ratio, 5), Color("bfe4ff"))
			break
	# 1.2 撤离 HUD：阶段文本 + 进度条 + 危险等级，颜色之外还有文字，不靠单一通道。
	if mode_id == "extraction" and not extraction_flow.is_empty():
		var ex_hud := ExtractionFlow.hud_state(extraction_flow)
		var ex_color := Color("69b9a2")
		match str(ex_hud.get("danger", "none")):
			"medium": ex_color = Color("ffc62e")
			"high": ex_color = Color("ff875c")
			"critical": ex_color = Color("ff5468")
		# batch 28：右上角改成一列（计数行 + 目标面板），不再和暂停/地图按钮互相压字。
		var ex_rect: Rect2 = (HudLayout12.top_right(width)["extraction"] as Rect2)
		panel_shape(ex_rect)
		text_at(Vector2(ex_rect.position.x + 12, ex_rect.position.y + 12), str(ex_hud.get("label", "")), 10, ex_color)
		hud.draw_rect(Rect2(ex_rect.position.x + 12, ex_rect.position.y + 30, ex_rect.size.x - 22, 8), Color("14182e"))
		hud.draw_rect(Rect2(ex_rect.position.x + 12, ex_rect.position.y + 30, (ex_rect.size.x - 22) * clampf(float(ex_hud.get("progress", 0.0)), 0.0, 1.0), 8), ex_color)
		var ex_phase := str(ex_hud.get("phase", ""))
		var ex_detail := "信标就绪" if bool(ex_hud.get("can_start_beacon", false)) else "守点区 %d px" % int(float((extraction_flow.get("rules", {}) as Dictionary).get("hold_radius", 96.0)))
		if ex_phase == RunContext.PHASE_COUNTDOWN:
			ex_detail = "撤离倒计时 " + format_time(float(ex_hud.get("countdown_remaining", 0.0)))
		text_at(Vector2(ex_rect.position.x + 12, ex_rect.position.y + 46), ex_detail, 9, Color("cdd6e6"))
		text_at(Vector2(ex_rect.position.x + 12, ex_rect.position.y + 60), "主任务：%s · 干扰 %d 次" % ["已完成" if MissionGraph.main_done(extraction_mission) else "未完成", int(ex_hud.get("interrupt_count", 0))], 9, Color("cdd6e6"))
		# 城区分区：当前区域名 + 颜色，换区时顶部再给一句「为什么危险」的提示。
		if city_area_role != "":
			text_at(Vector2(ex_rect.position.x + 12, ex_rect.position.y + 74), "区域：%s" % city_area_role, 9, city_area_color)
		if city_area_banner_left > 0.0 and city_area_hint != "":
			var banner_alpha := clampf(city_area_banner_left / 0.8, 0.0, 1.0)
			text_at(Vector2(center_span.position.x, 68), city_area_role + " · " + city_area_hint, 9,
				Color(city_area_color, banner_alpha), center_span.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var time_text := format_time(time)
	if hud_kind == "waves":
		time_text = "第 %d / %d 波" % [maxi(1, challenge_wave), int(ModeRegistry.CHALLENGES[challenge_id].get("waves", 5))]
	elif hud_kind != "elapsed":
		var limit := float(ModeRegistry.CHALLENGES[challenge_id].get("time", 0.0))
		if limit > 0.0:
			time_text = format_time(maxf(0.0, limit - time))
	text_at(Vector2(timer_rect.position.x, 32), time_text, 20, Color.WHITE, 100, HORIZONTAL_ALIGNMENT_CENTER)
	var mode_label = "常规"
	if mode_id == "infinite": mode_label = "无限·阶段 %d" % (int(time/300.0)+1)
	elif mode_id == "challenge": mode_label = str(ModeRegistry.CHALLENGES.get(challenge_id, {}).get("name", "挑战"))
	elif mode_id == "extraction": mode_label = "限时撤离"
	if mode_id == "challenge" and challenge_id == "crimson_circulation" and crimson_runner != null:
		mode_label += " · 节点 %d/3" % crimson_runner.active_node_count()
	text_at(Vector2(center_span.position.x, 52), mode_label + " · " + str(ModeRegistry.MAPS[map_id].name), 8, Color("c8cbe0"), center_span.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if active_event != "": text_at(Vector2(center_span.position.x,72),"事件："+str(Catalog.EVENTS[active_event].name)+" · "+str(ceil(event_time))+"s",9,Color("ffc62e"),center_span.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	# §20.4 撤离事件 HUD：名称 + 剩余时间；救援事件额外给进度百分比（不只靠颜色）。
	if mode_id == "extraction" and ext_event_id != "":
		var ext_data: Dictionary = Catalog.EXTRACTION_EVENTS.get(ext_event_id, {})
		var ext_left := maxf(0.0, ext_event_time)
		var ext_text := "撤离事件：%s · %s" % [str(ext_data.get("name", ext_event_id)), format_time(ext_left)]
		if ext_event_id == "distress_signal":
			ext_text = "求救信号 · 救援 %d%% · %s" % [int(clampf(ext_event_progress / 6.0, 0.0, 1.0) * 100.0), format_time(ext_left)]
		text_at(Vector2(center_span.position.x, 116), ext_text, 9, Color("ffc62e"), center_span.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if facility_seal_active: text_at(Vector2(center_span.position.x,112),"封印防守 · "+str(ceil(facility_seal_timer))+"s",9,Color("e8a800"),center_span.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	for enemy in enemies:
		if enemy.get("boss",false):
			var boss_bar_label := str(enemy.boss_name)
			if int(enemy.get("weak_nodes", 0)) > 0:
				boss_bar_label += "  ·  弱点节点 " + str(enemy.get("weak_nodes", 0))
			hud.draw_rect(Rect2(center_span.position.x,82,center_span.size.x,6),Color("392b3b")); hud.draw_rect(Rect2(center_span.position.x,82,center_span.size.x*maxf(0.0,enemy.hp/enemy.max_life),6),Color("ef5364")); text_at(Vector2(center_span.position.x,98),boss_bar_label,9,Color("ffb7c0"),center_span.size.x,HORIZONTAL_ALIGNMENT_CENTER); break
	# batch 28：计数行与目标面板同一列、同宽；击败在左，碎片在下一行，字号分层。
	var kill_rect: Rect2 = (HudLayout12.top_right(width)["kills"] as Rect2)
	panel_shape(kill_rect)
	text_at(Vector2(kill_rect.position.x + 12, kill_rect.position.y + 28), "击败  %d" % kills, 14)
	text_at(Vector2(kill_rect.position.x + 12, kill_rect.position.y + 42), "能量碎片 %d" % energy_fragments, 9, Color("55d9e8"))
	# 藏品栏：边框颜色代表状态
	var index = 0
	for id in relics:
		var state = relic_state(id)
		var at = Vector2(8 + (index % 5) * 34, 74 + int(index / 5.0) * 40)
		hud.draw_rect(Rect2(at, Vector2(30, 26)), Color(0.06, 0.08, 0.17, 0.85))
		hud.draw_rect(Rect2(at, Vector2(30, 26)), state[1], false, 2)
		if relic_textures.has(id):
			hud.draw_texture_rect(relic_textures[id], Rect2(at + Vector2(4, 2), Vector2(22, 22)), false)
		text_at(at + Vector2(-2, 36), state[0], 8, state[1], 34, HORIZONTAL_ALIGNMENT_CENTER)
		index += 1
	# 1.2 精英追踪器：HUD 显示高威胁目标方向（箭头朝向目标，随提示计时消退）。
	if elite_tracker_hint > 0.0:
		var arrow := "•"
		var ang := elite_tracker_dir.angle()
		if absf(ang) < 0.78: arrow = "→"
		elif absf(ang) > 2.36: arrow = "←"
		elif ang > 0.0: arrow = "↓"
		else: arrow = "↑"
		hud.draw_circle(Vector2(width / 2.0, 130.0), 14.0, Color(0.06, 0.08, 0.17, 0.85))
		text_at(Vector2(width / 2.0 - 50.0, 120.0), "高威胁 %s" % arrow, 12, Color("ff6b6b"), 100, HORIZONTAL_ALIGNMENT_CENTER)
	if mode_id == "challenge" and challenge_id == "phase_dodge":
		hud.draw_rect(Rect2(8, 188, 112, 6), Color("26364b"))
		hud.draw_rect(Rect2(8, 188, 112.0 * float(phase_dodge_state.get("meter", 0.0)) / 100.0, 6), Color("55d9e8"))
		text_at(Vector2(8, 204), "破绽值 %d/100 · 穿越 %d · 窗口 %0.1fs" % [int(phase_dodge_state.get("meter", 0.0)), int(phase_dodge_state.get("effective_crossings", 0)), float(phase_dodge_state.get("exposed_time", 0.0))], 9, Color("a5f4ff"))
	if mode_id == "challenge" and challenge_id == "crimson_circulation":
		draw_crimson_interact_button()
	if mode_id == "challenge" and challenge_id == "flame_calamity" and flame_runner != null:
		var seeds_done := int(flame_runner.seeds_destroyed())
		hud.draw_rect(Rect2(8, 188, 112, 6), Color("392b3b"))
		hud.draw_rect(Rect2(8, 188, 112.0 * float(seeds_done) / 3.0, 6), Color("ff9c45"))
		text_at(Vector2(8, 204), "灾厄火种 %d/3 · 核心防护 %d 层" % [seeds_done, 3 - seeds_done], 9, Color("ffb07a"))
	if map_overlay_open:
		_draw_map_overlay(width, hud.size.y)
		if flame_branches != null:
			var branch_line := ""
			if lv("fc_resonance") > 0:
				branch_line = "共鸣 %d/100" % int(flame_branches.charge)
			if lv("fc_ritual") > 0:
				var top_stacks := 0.0
				for uid in flame_branches.ritual:
					var ritual_entry: Dictionary = flame_branches.ritual[uid]
					top_stacks = maxf(top_stacks, float(ritual_entry.get("stacks", 0.0)))
				if branch_line != "":
					branch_line += " · "
				branch_line += "仪式 %d" % int(top_stacks)
			if branch_line != "":
				text_at(Vector2(8, 220), branch_line, 9, Color("ffd9a8"))
	if hero == "peschta" and not peschta_companion.is_empty():
		# 伙伴状态独立成行：生命、形态、雪恨、休眠/召回条件，全部带文字不只靠颜色。
		var comp := peschta_companion
		var comp_ratio := clampf(float(comp.get("hp", 0.0)) / maxf(float(comp.get("max_hp", 1.0)), 1.0), 0.0, 1.0)
		hud.draw_rect(Rect2(8, 158, 112, 5), Color("26364b"))
		hud.draw_rect(Rect2(8, 158, 112.0 * comp_ratio, 5), Color("7fe3b0"))
		var comp_state := "休眠 · 召回 %d" % PeschtaCompanion.recall_cost(comp) if bool(comp.get("dormant", false)) else _peschta_form_label(str(comp.get("form", "")))
		text_at(Vector2(8, 174), "旅伴 %d%% · %s · 雪恨 %d/%d" % [int(round(comp_ratio * 100.0)), comp_state, int(float(comp.get("resource", 0.0))), int(PeschtaCompanion.resource_cap(comp))], 9, Color("b8f5d4"))
	if hero == "lappland" and not lappland_state.is_empty():
		var moon_cap := LapplandBlades.moon_trace_cap(lappland_state)
		var moon := float(lappland_state.get("moon_trace", 0.0))
		hud.draw_rect(Rect2(8, 158, 112, 5), Color("26364b"))
		hud.draw_rect(Rect2(8, 158, 112.0 * clampf(moon / maxf(moon_cap, 1.0), 0.0, 1.0), 5), Color("bfe4ff"))
		var focus_label := "自动"
		if lappland_focus_manual and lappland_focus_id != "":
			focus_label = "手动 " + lappland_focus_id
		var burst_label := "爆发中 %.0fs" % float(lappland_state.get("burst_time", 0.0)) if float(lappland_state.get("burst_time", 0.0)) > 0.0 else ("就绪" if moon >= moon_cap else "%d%%" % int(round(moon / maxf(moon_cap, 1.0) * 100.0)))
		text_at(Vector2(8, 174), "四刃 %d · 集火 %s · 月痕 %s" % [(lappland_state.get("blades", []) as Array).size(), focus_label, burst_label], 9, Color("cfe8ff"))
	if not trial_state.is_empty():
		# 试炼进度：点亮/失守节点、当前阶段、临时强化条数。
		var trial_nodes_total := (trial_state.get("nodes", []) as Array).size()
		var stage_id := ChallengeFramework.stage_at(time, TrialRunner.timeline_id(challenge_id))
		var stage_label := str(((ChallengeFramework.timeline_for(TrialRunner.timeline_id(challenge_id))["stages"] as Array)[mini(stage_id, 3)] as Dictionary).get("label", ""))
		text_at(Vector2(8, 190), "%s · 节点 %d/%d · 失守 %d · 强化 %d" % [stage_label, int(trial_state.get("nodes_activated", 0)), trial_nodes_total, int(trial_state.get("node_lost", 0)), (trial_state.get("temporary_buffs", []) as Array).size()], 9, Color("d9c8ff"))
	if hero == "phase":
		hud.draw_rect(Rect2(8, 158, 112, 5), Color("26364b"))
		hud.draw_rect(Rect2(8, 158, 112.0 * phase_charge / 280.0, 5), Color("55d9e8"))
		text_at(Vector2(8, 174), "相位充能  %d%%  ·  连锁 %d/5" % [int(phase_charge / 2.8), phase_chain], 9, Color("a5f4ff"))
	# 右下瞄准摇杆
	var c = stick_center()
	hud.draw_circle(c, STICK_RADIUS, Color(1, 1, 1, 0.1))
	hud.draw_arc(c, STICK_RADIUS, 0, TAU, 32, Color(CHAR_COLOR(), 0.8), 2)
	hud.draw_circle(c + aim_stick * STICK_RADIUS, 14, Color(CHAR_COLOR(), 0.8))
	text_at(c + Vector2(-40, 50), "手动瞄准" if aim_finger >= 0 else "自动瞄准", 10, Color("c8cbe0"), 80, HORIZONTAL_ALIGNMENT_CENTER)
	if message_time > 0:
		text_at(Vector2(0, hud.size.y - 14), message, 12, Color("ffc62e"), width, HORIZONTAL_ALIGNMENT_CENTER)
	if crimson_unlock_flash > 0.0:
		var reveal_ratio := clampf(crimson_unlock_flash / 2.0, 0.0, 1.0)
		var reveal_center := Vector2(width * 0.5, hud.size.y * 0.42)
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(0.48, 0.035, 0.12, 0.10 * reveal_ratio), true)
		hud.draw_arc(reveal_center, 38.0 + (1.0 - reveal_ratio) * 70.0, 0.0, TAU, 48, Color("ffb8c6", reveal_ratio), 4.0)
		hud.draw_rect(Rect2(reveal_center - Vector2(5, 20), Vector2(10, 40)), Color("ffd6df", reveal_ratio))
		hud.draw_rect(Rect2(reveal_center - Vector2(20, 5), Vector2(40, 10)), Color("ffd6df", reveal_ratio))
		text_at(reveal_center + Vector2(-130, 54), "塞梅尔维斯 · 永久解锁", 15, Color("fff0f3", reveal_ratio), 260, HORIZONTAL_ALIGNMENT_CENTER)

# ================= 场景绘制 =================
func box(center: Vector2, size: float, color: Color) -> void:
	draw_rect(Rect2((center - Vector2(size, size) / 2).round(), Vector2(size, size)), color)

# ================= 精灵特效 =================
# 一次性播放 PVFX 素材。位置用世界坐标，跟随相机；离玩家太远的直接不生成，
# 免得屏幕外的特效也占 draw call。
#
# 缺素材、缺 .tres、素材没导入都不会报错：VfxLibrary 返回 null 时这里直接
# 跳过，原有的程序化绘制照常发生。这是刻意设计的降级路径。
## 技能施法特效（batch 7）：收束 → 爆发 → 消散三格，形状按技能族固定。
## 只影响绘制，伤害判定仍由各技能自己的 hurt_area / hit 负责。
func skill_fx(kind: String, at: Vector2, radius: float = 48.0, total: float = 0.34) -> void:
	var spec: Dictionary = SkillFx12.spec(kind)
	var col := Color(str(spec.get("color", "ffffff")))
	var prio := int(spec.get("prio", 1))
	# 同位置、同技能、还在收束格：刷新那一条，而不是再叠一张同形特效。
	for entry in fx:
		if str(entry.get("type", "")) != "cast" or str(entry.get("kind", "")) != kind:
			continue
		var live_total := maxf(float(entry.get("total", 0.001)), 0.001)
		if float(entry.get("life", 0.0)) < live_total * SkillFx12.MERGE_WINDOW:
			continue
		if Vector2(entry.get("pos", at)).distance_to(at) > SkillFx12.MERGE_DISTANCE:
			continue
		entry["life"] = total
		entry["total"] = total
		entry["pos"] = at
		entry["radius"] = radius
		return
	# 施法特效单独限额：满了就先淘汰优先级最低、剩得最少的那条。
	var cast_count := 0
	var weakest := -1
	var weakest_score := 999.0
	for i in fx.size():
		var e: Dictionary = fx[i]
		if str(e.get("type", "")) != "cast":
			continue
		cast_count += 1
		var e_prio := int(e.get("prio", 1))
		var e_life := float(e.get("life", 0.0))
		var score := float(e_prio) * 10.0 + e_life
		if score < weakest_score:
			weakest_score = score
			weakest = i
	if cast_count >= SkillFx12.MAX_LIVE and weakest >= 0:
		fx.remove_at(weakest)
	fx.append({"type": "cast", "kind": kind, "shape": str(spec.get("shape", "ring")),
		"pos": at, "radius": radius, "life": total, "total": total, "color": col, "prio": prio})

func vfx_play(id: String, at: Vector2, scale: float = 1.0, speed: float = 1.0, alpha: float = 1.0, tint: Color = Color.WHITE, angle: float = 0.0) -> void:
	if not VFX_SPRITES:
		return
	if at.distance_to(pos) > VFX_VIEW_MARGIN:
		return
	var clip = VfxLibrary.clip(id)
	if clip == null:
		return
	var live := 0
	var oldest := -1
	for i in fx.size():
		if str(fx[i].get("type", "")) == "sprite":
			live += 1
			if oldest < 0:
				oldest = i
	if live >= VFX_MAX_LIVE and oldest >= 0:
		fx.remove_at(oldest)
	var total: float = clip.total / maxf(speed, 0.05)
	fx.append({
		"type": "sprite", "id": id, "pos": at, "scale": scale,
		"life": total, "total": total, "alpha": alpha, "tint": tint, "angle": angle,
	})

## 带节流的播放：同一 id 在 wait 秒内只放一次。
func vfx_throttle(id: String, at: Vector2, wait: float, scale: float = 1.0, speed: float = 1.0) -> void:
	if time - float(_vfx_cd.get(id, -999.0)) < wait:
		return
	_vfx_cd[id] = time
	vfx_play(id, at, scale, speed)


## 命中类特效的节流入口。按 id 各自计时，所以命中、暴击、格挡互不挤占。
## 尺寸跟着伤害走，但上限只到 0.62 —— 素材原图 64-96 像素，角色才 12-24，
## 1.0 倍会有五倍大，一放出来就盖住整个屏幕。
func vfx_impact(id: String, at: Vector2, amount: float, cooldown: float = VFX_HIT_COOLDOWN) -> void:
	var scale := clampf(0.35 + amount * 0.03, 0.35, 0.62)
	vfx_throttle(id, at, cooldown, scale, 1.9)


## 开火瞬间的施法特效。按角色各自节流，0.22 秒内同一角色只放一次：
## 工程师 0.28 秒一发，不节流会和上一发叠在一起糊成一团。
func vfx_cast(who: String, dir: Vector2) -> void:
	if not VFX_SPRITES or dir.length() < 0.1:
		return
	var spec: Dictionary = VFX_CAST.get(who, {})
	var id := str(spec.get("id", ""))
	if id == "":
		return
	var key := "cast_" + who
	if time - float(_vfx_cd.get(key, -999.0)) < 0.22:
		return
	_vfx_cd[key] = time
	var at: Vector2 = pos + dir.normalized() * float(spec.get("reach", 0.0))
	var angle := dir.angle() if bool(spec.get("rotate", false)) else 0.0
	vfx_play(id, at, float(spec.get("scale", 1.0)), 1.4, 1.0, spec.get("tint", Color.WHITE), angle)

## 动作帧：受击 > 技能 > 攻击 > 移动 > 待机。
## 优先级把"挨打"放在最前面：被围住的时候如果还在播攻击帧，
## 玩家根本看不出自己正在掉血。
func hero_anim_frame() -> int:
	# 结算胜利姿态排在阵亡之后：死了不会摆姿势。
	if victory_time > 0.0:
		return 3
	# 阵亡优先于一切：宁可少播一次受击，也不要让尸体还在做攻击动作。
	if dead:
		return 7
	if hero_hit_time > 0.0:
		return 4
	if hero_skill_time > 0.0:
		return 3
	if hero_cast_time > 0.0:
		return 2
	# 领域开着的时候没有新动作可播，就在技能帧和待机帧之间慢速交替，
	# 读作"持续施法"，而不是站着不动。
	if hero == "semmelweis" and sem_domain_time > 0.0 and move_stick.length() < 0.1:
		return 3 if int(time * 3.0) % 2 == 0 else 1
	if move_stick.length() > 0.1:
		# 5/6 两拍交替：只切 5/待机 时，待机帧的腿和行走帧差得太多，跑起来像在抽搐。
		return 5 if int(time * 8.0) % 2 == 0 else 6
	return int(time * 2.4) % 2

func sprite(id: String, center: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	var sheet_key := id + "_sheet"
	if textures.has(sheet_key):
		var sheet: Texture2D = textures[sheet_key]
		var sprite_size := Vector2(width, width * 1.25)
		var source := Rect2(hero_anim_frame() * 16, 0, 16, 20)
		draw_texture_rect_region(sheet, Rect2((center - sprite_size / 2.0).round(), sprite_size), source, tint)
		return
	# A missing sheet must never abort _draw; fall back to a plain marker so
	# the rest of the frame still renders.
	if not textures.has(id):
		draw_circle(center, width * 0.4, Color(CHAR_COLOR()))
		return
	var texture = textures[id]
	var size = Vector2(width, width * texture.get_height() / texture.get_width())
	draw_texture_rect(texture, Rect2((center - size / 2).round(), size), false, tint)

## 柔和圆盘：一张 128×128 的径向渐变贴图 + modulate 染色，一次绘制搞定。
## 试过用多层同心圆模拟衰减，但相邻层的圆边会在暗背景上叠出一圈圈"靶心"，
## 比原来的实心块还难看。渐变贴图边缘真正收到 0，中心浓度由 peak 控制。
func soft_disc(center: Vector2, radius: float, tint: Color, peak: float = 0.18, _layers: int = 5) -> void:
	if radius <= 0.5 or peak <= 0.001:
		return
	if radial_soft_texture == null:
		var grad := Gradient.new()
		# 线性 1→0 会在边缘留下一条可见的弧，这里把中段压下去做缓出。
		grad.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		grad.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.78), Color(1, 1, 1, 0.36), Color(1, 1, 1, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		radial_soft_texture = tex
	var box := Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	draw_texture_rect(radial_soft_texture, box, false, Color(tint, clampf(peak, 0.0, 1.0)))


func draw_space() -> void:
	var bg = Color("0b0d22")
	if map_id == "wastes": bg = Color("21130f")
	elif map_id == "rift": bg = Color("100f25")
	elif map_id == "crimson_clinic": bg = Color("170b16")
	elif map_id == "winter_forest": bg = Color("101a18")
	elif map_id == "moon_hunt": bg = Color("0d1424")
	elif map_id == "city": bg = Color("161310")
	draw_rect(MAP, bg)
	# 撤离模式有真实墙体：地面 + 墙块 + 外墙描边。旧模式继续走下面的程序化装饰，
	# 两套画法不混用，避免墙体被星云圆斑盖成一片糊。
	if not world_map.is_empty():
		_draw_world_walls()
		draw_rect(MAP, Color("4de1ff"), false, 4)
		return
	# 星云原来是 4 层各 12% 的同心圆，叠到中心约 40% —— 在远景里就是一块
	# 230 px 的纯紫膏药。改成同一套衰减，边缘几乎透明。
	for n in [[Vector2(350, 300), 230.0, Color("3b1f6b")], [Vector2(1200, 850), 280.0, Color("0f4a66")], [Vector2(1150, 220), 170.0, Color("5c1f4a")]]:
		soft_disc(n[0], n[1], n[2], 0.20, 6)
	if map_id == "industrial":
		for x in range(80,1600,160): draw_line(Vector2(x,0),Vector2(x,1200),Color(0.32,0.38,0.48,0.14),2)
		for y in range(80,1200,160): draw_line(Vector2(0,y),Vector2(1600,y),Color(0.32,0.38,0.48,0.14),2)
	elif map_id == "wastes":
		for i in range(9): draw_arc(Vector2(240+i*145,300+(i%3)*250),70+(i%4)*18,0.2,2.8,24,Color(0.9,0.48,0.2,0.12),5)
	elif map_id == "crimson_clinic":
		for x in range(80, 1600, 80):
			draw_line(Vector2(x, 0), Vector2(x, 1200), Color("a13b55", 0.08), 1.0)
		for y in range(80, 1200, 80):
			draw_line(Vector2(0, y), Vector2(1600, y), Color("a13b55", 0.08), 1.0)
		draw_rect(Rect2(118, 214, 84, 52), Color("2a1420"))
		draw_rect(Rect2(118, 214, 84, 52), Color("874052", 0.55), false, 2.0)
		draw_rect(Rect2(154, 222, 12, 36), Color("bd526c", 0.65))
		draw_rect(Rect2(142, 234, 36, 12), Color("bd526c", 0.65))
		draw_rect(Rect2(1398, 214, 84, 52), Color("2a1420"))
		draw_rect(Rect2(1398, 214, 84, 52), Color("874052", 0.55), false, 2.0)
		draw_rect(Rect2(1434, 222, 12, 36), Color("bd526c", 0.65))
		draw_rect(Rect2(1422, 234, 36, 12), Color("bd526c", 0.65))
		draw_rect(Rect2(118, 934, 84, 52), Color("2a1420"))
		draw_rect(Rect2(118, 934, 84, 52), Color("874052", 0.55), false, 2.0)
		draw_rect(Rect2(154, 942, 12, 36), Color("bd526c", 0.65))
		draw_rect(Rect2(142, 954, 36, 12), Color("bd526c", 0.65))
		draw_rect(Rect2(1398, 934, 84, 52), Color("2a1420"))
		draw_rect(Rect2(1398, 934, 84, 52), Color("874052", 0.55), false, 2.0)
		draw_rect(Rect2(1434, 942, 12, 36), Color("bd526c", 0.65))
		draw_rect(Rect2(1422, 954, 36, 12), Color("bd526c", 0.65))
	else:
		for i in range(10): draw_arc(Vector2(800,600),90+i*52,0,TAU,64,Color(0.48,0.4,0.9,0.10),2)
	for s in stars:
		draw_rect(Rect2(s[0], Vector2(s[1], s[1])), Color(0.85, 0.9, 1.0, s[2]))
	draw_circle(Vector2(1380, 360), 60, Color("2a3566"))
	draw_circle(Vector2(1362, 345), 40, Color("364380"))
	# 受光面：一颗纯色圆读起来像 UI 占位块，加一层偏移高光才有体积。
	draw_circle(Vector2(1356, 340), 16, Color("4a5c9e", 0.55))
	draw_arc(Vector2(1380, 360), 88, 0.2, 2.9, 32, Color("5a66a8"), 4)
	draw_circle(Vector2(260, 940), 38, Color("5a3550"))
	draw_circle(Vector2(250, 930), 12, Color("7a4c72", 0.55))
	draw_rect(MAP, Color("4de1ff"), false, 4)


## ===== 美术层（1.2 收尾）=====
## 目标：让地图从「纯色地板 + 一格格墙」变成有颗粒、有层次、有区域差异的空间。
## 约束：只复用项目已有素材，不新增贴图文件；纹理与装饰全部程序化生成，
## 同一 seed 每次生成完全一致，且不改变任何碰撞/寻路/战斗判定。

func _build_map_art() -> void:
	map_floor_tex = _themed_tile_texture("floor")
	map_wall_tex = _themed_tile_texture("wall")
	# 第二套地面/墙体：只在部分格子/墙段上盖一层，打散整张图同一张 64 px 贴图的重复感。
	map_floor_tex_b = _themed_tile_texture("floor_b")
	map_wall_tex_b = _themed_tile_texture("wall_broken")
	# 顶盖只有 impeccable 主题两张，没有就退回原来的程序化亮线。
	map_wall_cap_tex = Art12.tex("wall_cap_" + ("city" if map_id == "city" else "industrial"))
	map_decals = _build_map_decals()


## 主题贴图：城区用 city 包、其余用 industrial 包；没有位图就退回程序化地面。
func _themed_tile_texture(kind: String) -> Texture2D:
	var theme_name := "city" if map_id == "city" else "industrial"
	var tex: Texture2D = Art12.tex("%s_%s" % [kind, theme_name])
	if tex != null:
		return tex
	return _make_floor_texture() if kind == "floor" else null


## 64×64 的地面颗粒纹理：细噪点 + 少量 2×2 补丁，平铺后不像棋盘。
## 颜色从主题地板色派生，所以工业区偏暖、城区偏灰、诊疗所偏紫，风格不会打架。
func _make_floor_texture() -> ImageTexture:
	var tile := 64
	var img := Image.create(tile, tile, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var theme: Dictionary = world_map.get("theme", {}) if not world_map.is_empty() else {}
	var floor_color := Color(str(theme.get("floor", "101522")))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(str(world_map.get("layout_hash", "plain")) + ":floor"))
	var light := floor_color.lightened(0.12)
	var dark := floor_color.darkened(0.26)
	for y in range(tile):
		for x in range(tile):
			var roll := rng.randf()
			if roll < 0.09:
				img.set_pixel(x, y, Color(light.r, light.g, light.b, 0.55))
			elif roll < 0.17:
				img.set_pixel(x, y, Color(dark.r, dark.g, dark.b, 0.55))
	for patch in range(22):
		var px := rng.randi_range(0, tile - 2)
		var py := rng.randi_range(0, tile - 2)
		var tone := light if rng.randf() < 0.5 else dark
		for dy in 2:
			for dx in 2:
				img.set_pixel(px + dx, py + dy, Color(tone.r, tone.g, tone.b, 0.5))
	return ImageTexture.create_from_image(img)


## 地表装饰：裂缝、碎屑、电缆、撤离台/终端旁的警示条。
## 位置全部用 seed 生成并过滤到空地上，不会画进墙里，也不参与碰撞。
func _build_map_decals() -> Array:
	var out: Array = []
	if world_map.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(str(world_map.get("layout_hash", "plain")) + ":decals"))
	var theme: Dictionary = world_map.get("theme", {})
	var edge := Color(str(theme.get("edge", "5b6a80")))
	for i in range(16):
		var origin := _decal_open_point(rng)
		if origin == Vector2.ZERO:
			continue
		var angle := rng.randf() * TAU
		var step := rng.randf_range(9.0, 20.0)
		var points := PackedVector2Array([origin])
		var cursor := origin
		for seg in 3:
			angle += rng.randf_range(-0.7, 0.7)
			cursor += Vector2.from_angle(angle) * step
			points.append(cursor)
		out.append({"kind": "crack", "points": points, "width": rng.randf_range(1.0, 2.5)})
	# 积水：工业区与城区都有，压在空心地面上的深色椭圆，给地面一点"环境"。
	for i in range(7):
		var at := _decal_open_point(rng)
		if at == Vector2.ZERO:
			continue
		out.append({"kind": "puddle", "pos": at, "size": Vector2(rng.randf_range(26.0, 54.0), rng.randf_range(12.0, 22.0))})
	for i in range(14):
		var at := _decal_open_point(rng)
		if at == Vector2.ZERO:
			continue
		var side := rng.randf_range(5.0, 11.0)
		out.append({"kind": "debris", "rect": Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)),
			"color": Color(edge.r, edge.g, edge.b, 0.22)})
	for i in range(5):
		var at := _decal_open_point(rng)
		if at == Vector2.ZERO:
			continue
		var horizontal := rng.randf() < 0.5
		var length := rng.randf_range(160.0, 320.0)
		var points := PackedVector2Array()
		for seg in range(5):
			var t := float(seg) / 4.0
			var offset := Vector2(0, rng.randf_range(-6.0, 6.0)) if horizontal else Vector2(rng.randf_range(-6.0, 6.0), 0)
			points.append(at + (Vector2(length * t, 0) if horizontal else Vector2(0, length * t)) + offset)
		out.append({"kind": "cable", "points": points})
	# 工业道具：木箱/油桶/管道/通风口/碎石/警示牌贴着道具房的墙根摆，
	# 让设施房从「空地上插一根柱子」变成有堆物的房间。只用空地锚点，不挡路。
	var prop_keys := ["prop_crate", "prop_barrel", "prop_pipe", "prop_vent", "prop_rubble", "prop_sign"]
	for i in range(10):
		var spot := _decal_open_point(rng)
		if spot == Vector2.ZERO:
			continue
		out.append({"kind": "prop", "key": prop_keys[i % prop_keys.size()], "pos": spot,
			"scale": rng.randf_range(22.0, 30.0), "flip": rng.randf() < 0.5})
	# 城区的建筑断墙与大型机械残骸：只做背景压在地面上（不挡路、不参与碰撞），
	# 让"失控城区"有街区体量，而不是一片只有裂缝的空地。
	if map_id == "city":
		var facades := ["building_ruin_1", "building_ruin_2", "building_ruin_1", "building_ruin_2"]
		for i in range(4):
			var at := _decal_open_point(rng)
			if at == Vector2.ZERO:
				continue
			out.append({"kind": "building", "key": facades[i % facades.size()], "pos": at,
				"scale": rng.randf_range(58.0, 86.0), "flip": i % 2 == 1})
		for i in range(2):
			var at := _decal_open_point(rng)
			if at == Vector2.ZERO:
				continue
			out.append({"kind": "wreck", "key": "machine_wreck", "pos": at,
				"scale": rng.randf_range(46.0, 62.0), "flip": i == 1})
	# 警示条只放在终端与撤离台旁边：不是为了好看，是告诉玩家「这里有交互」。
	for anchor in [world_map.get("device", Vector2.ZERO), world_map.get("pad", Vector2.ZERO)]:
		var at: Vector2 = anchor
		if at == Vector2.ZERO:
			continue
		for i in range(4):
			var from := at + Vector2(-34.0 + float(i) * 18.0, 40.0)
			out.append({"kind": "stripe", "from": from, "to": from + Vector2(9.0, -9.0)})
	return out


func _decal_open_point(rng: RandomNumberGenerator) -> Vector2:
	for attempt in range(12):
		var point := Vector2(rng.randf_range(40.0, MAP.size.x - 40.0), rng.randf_range(40.0, MAP.size.y - 40.0))
		if MapLayout.blocks_point(world_map, point):
			continue
		return point
	return Vector2.ZERO


func _draw_map_decals() -> void:
	for entry in map_decals:
		var decal: Dictionary = entry
		match str(decal.get("kind", "")):
			"crack":
				draw_polyline(decal["points"], Color(0.02, 0.03, 0.05, 0.55), float(decal.get("width", 2.0)))
			"debris":
				draw_rect(decal["rect"], decal["color"])
			"cable":
				draw_polyline(decal["points"], Color(0.03, 0.05, 0.08, 0.45), 3.0)
				draw_polyline(decal["points"], Color(0.30, 0.62, 0.68, 0.14), 1.0)
			"stripe":
				draw_line(decal["from"], decal["to"], Color(0.92, 0.68, 0.22, 0.26), 3.0)
			"puddle":
				var puddle: Vector2 = decal["pos"]
				var puddle_size: Vector2 = decal["size"]
				draw_set_transform(puddle, 0.0, Vector2(1.0, puddle_size.y / maxf(puddle_size.x, 1.0)))
				draw_circle(Vector2.ZERO, puddle_size.x * 0.5, Color(0.06, 0.08, 0.11, 0.42))
				draw_circle(Vector2.ZERO, puddle_size.x * 0.42, Color(0.30, 0.42, 0.52, 0.10))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"building":
				var facade: Texture2D = Art12.tex(str(decal["key"]))
				if facade == null:
					continue
				var fspan := float(decal.get("scale", 64.0))
				var fbox := Vector2(fspan, fspan * float(facade.get_height()) / float(facade.get_width()))
				var fat: Vector2 = decal["pos"]
				draw_rect(Rect2((fat + Vector2(-fspan * 0.42, fspan * 0.16)).round(), Vector2(fspan * 0.84, fspan * 0.20)), Color(0, 0, 0, 0.26))
				if bool(decal.get("flip", false)):
					draw_texture_rect(facade, Rect2((fat + Vector2(fspan * 0.5, -fbox.y * 0.62)).round(), Vector2(-fbox.x, fbox.y)), false, Color(1, 1, 1, 0.92))
				else:
					draw_texture_rect(facade, Rect2((fat - Vector2(fbox.x * 0.5, fbox.y * 0.62)).round(), fbox), false, Color(1, 1, 1, 0.92))
			"wreck":
				var wreck: Texture2D = Art12.tex(str(decal["key"]))
				if wreck == null:
					continue
				var wspan := float(decal.get("scale", 52.0))
				var wbox := Vector2(wspan, wspan * float(wreck.get_height()) / float(wreck.get_width()))
				var wat: Vector2 = decal["pos"]
				if bool(decal.get("flip", false)):
					draw_texture_rect(wreck, Rect2((wat + Vector2(wspan * 0.5, -wbox.y * 0.30)).round(), Vector2(-wbox.x, wbox.y)), false, Color(1, 1, 1, 0.95))
				else:
					draw_texture_rect(wreck, Rect2((wat - Vector2(wbox.x * 0.5, wbox.y * 0.30)).round(), wbox), false, Color(1, 1, 1, 0.95))
			"prop":
				var prop: Texture2D = Art12.tex(str(decal["key"]))
				if prop == null:
					continue
				var span := float(decal.get("scale", 24.0))
				var box := Vector2(span, span * float(prop.get_height()) / float(prop.get_width()))
				var at: Vector2 = decal["pos"]
				draw_rect(Rect2((at + Vector2(-span * 0.36, span * 0.20)).round(), Vector2(span * 0.72, span * 0.16)), Color(0, 0, 0, 0.22))
				if bool(decal.get("flip", false)):
					draw_texture_rect(prop, Rect2((at + Vector2(span * 0.5, 0)).round(), Vector2(-box.x, box.y)), false)
				else:
					draw_texture_rect(prop, Rect2((at - Vector2(span * 0.5, box.y * 0.62)).round(), box), false)


## 分区底色：同一张图里不同功能区的色调不同，玩家不用读文字也能感到「换了地方」。
## 首领/精英竞技场额外描一圈边，作为进区预警。
func _draw_zone_tints() -> void:
	if city_route.is_empty():
		return
	for entry in city_route.get("zones", []):
		var zone: Dictionary = entry
		var tint := Color(str(zone.get("color", "6f7f9a")))
		var rect: Rect2 = zone["rect"]
		draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.045))
		if str(zone.get("tag", "")) in ["首领", "精英"]:
			draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.16), false, 2.0)


## 暗角：四边各 5 条 10 px 的渐变带，把视线收到中间；只压边缘，不压战斗区域。
func _draw_vignette() -> void:
	var band := 10.0
	for i in range(5):
		var alpha := 0.10 - float(i) * 0.019
		var inset := float(i) * band
		var color := Color(0.01, 0.01, 0.03, alpha)
		draw_rect(Rect2(0, inset, MAP.size.x, band), color)
		draw_rect(Rect2(0, MAP.size.y - inset - band, MAP.size.x, band), color)
		draw_rect(Rect2(inset, 0, band, MAP.size.y), color)
		draw_rect(Rect2(MAP.size.x - inset - band, 0, band, MAP.size.y), color)


func _draw_world_walls() -> void:
	# 墙块的填充与描边在一次生成里算好（见 map_layout_1_2._pack），
	# 这一帧只负责把预计算的矩形和线段画出去，不做逐格邻居判断。
	var theme: Dictionary = world_map.get("theme", {})
	var floor_color := Color(str(theme.get("floor", "101522")))
	var wall_color := Color(str(theme.get("wall", "232a36")))
	var edge_color := Color(str(theme.get("edge", "5b6a80")))
	var cell := float(world_map.get("cell", 50.0))
	draw_rect(MAP, floor_color)
	# 地面颗粒：一张 64×64 的主题色纹理平铺，一次 draw call，不做逐格噪点。
	if map_floor_tex != null:
		draw_texture_rect(map_floor_tex, MAP, true)
	# 第二套地面按 256 px 分块稀疏替换（约每 7 块换一块），
	# 位置由 layout_hash 决定，所以同一 seed 每次落在同样的地方。
	if map_floor_tex_b != null:
		var step := 256.0
		var bx := 0.0
		while bx < MAP.size.x:
			var by := 0.0
			while by < MAP.size.y:
				var cell_hash := int(hash(str(world_map.get("layout_hash", "")) + ":floor_b:%d:%d" % [int(bx), int(by)]))
				if absi(cell_hash) % 7 == 0:
					draw_texture_rect(map_floor_tex_b, Rect2(bx, by, minf(step, MAP.size.x - bx), minf(step, MAP.size.y - by)), true)
				by += step
			bx += step
	var grid := Color(edge_color, 0.06)
	var x := 0.0
	while x <= MAP.size.x:
		draw_line(Vector2(x, 0), Vector2(x, MAP.size.y), grid, 1.0)
		x += cell
	var y := 0.0
	while y <= MAP.size.y:
		draw_line(Vector2(0, y), Vector2(MAP.size.x, y), grid, 1.0)
		y += cell
	# 区域底色与地表装饰都在墙体之下：只影响「地面看上去是哪种地方」。
	_draw_zone_tints()
	_draw_map_decals()
	# 墙体投影：每块墙向下偏移一层暗影，墙看起来是立起来的，而不是贴在地上的色块。
	for rect in world_map.get("wall_rects", []):
		var wall_shadow: Rect2 = rect
		draw_rect(Rect2(wall_shadow.position + Vector2(0, 6), wall_shadow.size), Color(0, 0, 0, 0.16))
	var wall_tex_alt := map_wall_tex_b if map_wall_tex_b != null else map_wall_tex
	for rect in world_map.get("wall_rects", []):
		var wall: Rect2 = rect
		if map_wall_tex != null:
			# 墙体走贴图：面板接缝、铆钉、混凝土裂纹都在纹理里，比纯色块更像墙。
			# 每 6 段墙换一次破损变体，长墙不会一路都是同一块面板。
			var segment_hash := int(hash(str(world_map.get("layout_hash", "")) + ":wall:%d:%d" % [int(wall.position.x), int(wall.position.y)]))
			var tex_pick: Texture2D = wall_tex_alt if absi(segment_hash) % 6 == 0 else map_wall_tex
			draw_texture_rect(tex_pick, wall, true)
			# 顶盖：横向平铺，只覆盖墙的上沿，给墙一个"顶面"。
			if map_wall_cap_tex != null:
				# 压暗一档：盖片是"墙的顶面"，不该比墙身还亮，否则读成一排横梁。
				draw_texture_rect(map_wall_cap_tex, Rect2(wall.position, Vector2(wall.size.x, minf(12.0, wall.size.y))),
					true, Color(0.74, 0.74, 0.80, 0.92))
		else:
			draw_rect(wall, wall_color)
	# 顶面高光：只有上边缘受光，和投影一起构成「顶面 + 立面」的读法。
	if map_wall_cap_tex == null:
		# 没顶盖时才用这条 2px 亮线兜底，避免和盖片的上缘叠成一条粗白边。
		for rect in world_map.get("wall_rects", []):
			var wall_top: Rect2 = rect
			draw_line(Vector2(wall_top.position.x + 2.0, wall_top.position.y + 1.0),
				Vector2(wall_top.end.x - 2.0, wall_top.position.y + 1.0), Color(edge_color, 0.32), 2.0)
	for segment in world_map.get("wall_edges", []):
		var pair: Array = segment
		draw_line(pair[0], pair[1], Color(edge_color, 0.62), 2.0)


func _draw_flame_branches() -> void:
	if flame_branches == null:
		return
	for zone in flame_branches.embers:
		var ember_pos := Vector2(zone.pos)
		var ember_radius := float(zone.radius)
		# Ember reads as a cool, broken ring so it never looks like live fire.
		soft_disc(ember_pos, ember_radius, Color(0.42, 0.20, 0.13), 0.20, 4)
		draw_arc(ember_pos, ember_radius, 0, TAU, 18, Color(0.58, 0.32, 0.22, 0.60), 2.0)
		for speck in 3:
			var angle := TAU * float(speck) / 3.0 + float(zone.life) * 0.8
			draw_rect(Rect2(ember_pos + Vector2.from_angle(angle) * ember_radius * 0.5 - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color("c98a5a"))
	for wall in flame_branches.walls:
		var wall_pos := Vector2(wall.pos)
		var fading := clampf(float(wall.life) / 2.5, 0.0, 1.0)
		if str(wall.get("kind", "line")) == "ring":
			draw_arc(wall_pos, float(wall.radius), 0, TAU, 26, Color(1.0, 0.61, 0.27, 0.70), 4.0)
			draw_arc(wall_pos, float(wall.radius) - 4.0, 0, TAU, 26, Color(1.0, 0.85, 0.55, 0.55 * fading), 2.0)
		else:
			var direction := Vector2(wall.dir).normalized()
			var half := direction * float(wall.length) * 0.5
			draw_line(wall_pos - half, wall_pos + half, Color(1.0, 0.61, 0.27, 0.70), 5.0)
			draw_line(wall_pos - half, wall_pos + half, Color(1.0, 0.85, 0.55, 0.85 * fading), 2.0)

func _draw_flame_nodes() -> void:
	# Edges first so node discs sit on top of their connections.
	for node in flame_runner.nodes:
		for link in node.links:
			if int(link) < int(node.index):
				continue
			var other = flame_runner.nodes[int(link)]
			var lit := int(node.status) == 2 or int(other.status) == 2
			draw_line(Vector2(node.pos), Vector2(other.pos), Color(0.55, 0.30, 0.16, 0.45 if lit else 0.18), 3.0)
	for node in flame_runner.nodes:
		var status := int(node.status)
		var node_pos := Vector2(node.pos)
		var radius := float(node.radius)
		match status:
			0:
				draw_arc(node_pos, radius, 0, TAU, 28, Color(0.42, 0.36, 0.30, 0.45), 2.0)
			1:
				# Pre-burn: dashed ring + cross, readable without relying on colour.
				for segment in 8:
					var a0 := TAU * float(segment) / 8.0
					draw_arc(node_pos, radius, a0, a0 + TAU / 16.0, 6, Color("ffb03a"), 3.0)
				draw_line(node_pos - Vector2(6, 6), node_pos + Vector2(6, 6), Color("ffb03a"), 2.0)
				draw_line(node_pos + Vector2(-6, 6), node_pos + Vector2(6, -6), Color("ffb03a"), 2.0)
			2:
				soft_disc(node_pos, radius, Color(1.0, 0.61, 0.27), 0.16, 4)
				draw_arc(node_pos, radius, 0, TAU, 28, Color("ff9c45"), 3.0)
				draw_arc(node_pos, radius * 0.55, 0, TAU, 20, Color(1.0, 0.72, 0.32, 0.55), 2.0)
			3:
				draw_circle(node_pos, radius * 0.35, Color(0.45, 0.22, 0.14, 0.30))
				draw_arc(node_pos, radius * 0.35, 0, TAU, 16, Color(0.55, 0.32, 0.22, 0.55), 2.0)
	for seed in flame_runner.seeds:
		var seed_pos := Vector2(seed.pos)
		if bool(seed.destroyed):
			draw_arc(seed_pos, 30.0, 0, TAU, 20, Color(0.30, 0.30, 0.30, 0.5), 2.0)
			continue
		if time < float(seed.open_at):
			draw_arc(seed_pos, 34.0, 0, TAU, 24, Color(0.45, 0.45, 0.55, 0.6), 2.0)
			continue
		var max_hp := maxf(float(seed.max_hp), 1.0)
		var ratio := clampf(float(seed.hp) / max_hp, 0.0, 1.0)
		draw_rect(Rect2(seed_pos + Vector2(-34, -46), Vector2(68, 5)), Color("392b3b"))
		draw_rect(Rect2(seed_pos + Vector2(-34, -46), Vector2(68.0 * ratio, 5)), Color("ff9c45"))
		draw_arc(seed_pos, 34.0, 0, TAU, 24, Color("ff9c45"), 2.0)

## 帧表缺失时的回退画法：肩 → 肘 → 手 → 武器，用几何线拼一条手臂。
## 抽成函数只是为了让 draw_boss_silhouette 主干不再被二十多行绘制细节占满。
func _draw_boss_limbs(at: Vector2, size: float, lean_px: float, hover: float, base: Color, tint: Color, anim: Dictionary) -> void:
	var arm_reach := float(anim["arm_reach"])
	var arm_vec: Vector2 = anim["arm_dir"]
	if arm_reach <= 0.01:
		return
	var shoulder := at + Vector2(lean_px * 0.6, -size * 0.16 + hover)
	# 两段式前臂：肩→肘→手，挥击时手肘先抬起来再甩出去，单段直线读不出"关节"。
	var elbow := shoulder + arm_vec * size * arm_reach * 0.55 + Vector2(-arm_vec.y, arm_vec.x) * size * 0.06
	var hand := shoulder + arm_vec * size * arm_reach
	var limb := Color(base.r * 0.92, base.g * 0.92, base.b * 0.92, tint.a)
	var bone := Color(0.04, 0.05, 0.07, tint.a)
	var limb_w := maxf(3.0, size * 0.155)
	draw_line(shoulder, elbow, bone, limb_w + 2.0)
	draw_line(elbow, hand, bone, limb_w)
	draw_line(shoulder, elbow, limb, limb_w - 1.0)
	draw_line(elbow, hand, limb, limb_w - 2.0)
	draw_circle(elbow, maxf(1.5, size * 0.075), base)
	draw_circle(hand, maxf(2.0, size * 0.10), Color(base.r, base.g, base.b, tint.a))
	# 武器：短而宽的刃 + 十字护手，避免细长白线看起来像一道划痕。
	var blade_tip := hand + arm_vec * size * 0.30
	var guard := Vector2(-arm_vec.y, arm_vec.x) * size * 0.12
	draw_line(hand - guard, hand + guard, bone, maxf(2.0, size * 0.065))
	draw_line(hand - guard, hand + guard, Color(0.82, 0.86, 0.90, tint.a), maxf(1.0, size * 0.035))
	draw_line(hand, blade_tip, bone, maxf(3.0, size * 0.10))
	draw_line(hand, blade_tip, Color(0.88, 0.92, 0.97, tint.a), maxf(1.5, size * 0.055))
	draw_circle(blade_tip, maxf(1.0, size * 0.035), Color(1.0, 1.0, 1.0, tint.a))


## 1.2 主题 Boss 的像素剪影（P1-01 代码侧）。
##
## 目标：两名 Boss 不再共用「放大坦克 + 红环」，而是各自有可辨认的躯干、部件和状态：
##   - 熔炉监管者：铸铁胸腔 + 吊臂 + 喷管；核心暴露时胸腔整块亮起，重启时指示灯转青。
##   - 零号监管 AI：悬浮菱形核心 + 三段断裂监测环；假身没有核心光点、整体半透明。
## 所有部件都由 draw_rect / draw_polyline / draw_arc 拼出，不新增贴图，也不改命中判定。
func draw_boss_silhouette(e: Dictionary) -> void:
	var at: Vector2 = e.pos
	var size := float(e.size)
	var exposed := float(e.get("boss_expose_time", 0.0)) > 0.0
	var reboot := float(e.get("boss_reboot_time", 0.0)) > 0.0
	var decoy := bool(e.get("decoy", false))
	var boss_id := str(e.get("boss_id", ""))
	var spec: Dictionary = BossProfiles.get_boss(boss_id)
	var base := Color(str(spec.get("color", "ff8b43")))
	var boss_tex: Texture2D = Art12.tex("boss_" + boss_id)
	# P1-01 终稿：优先用 4×4 逐帧帧表（96×96 ×16 格），动作直接读图。
	var sheet_tex: Texture2D = Art12.tex(BossSheet.sheet_key(boss_id))
	if sheet_tex != null or boss_tex != null:
		# 手工像素立绘：96×96 一张，按 3.1 倍放大保持像素边。
		# 假身半透明、暴露期叠一层核心光、重启期指示灯转蓝，状态差异仍然可读。
		# 没有逐帧序列时用"程序化姿态"承担动作：呼吸缩放、悬浮起伏、朝玩家侧倾、
		# 阶段/暴露/重启三种染色。这些都不改判定，只改绘制。
		var phase := int(e.get("boss_phase", 1))
		# 攻击动作逐帧分解：蓄力后仰 → 压缩闪光 → 前扑释放 → 回收。
		var anim: Dictionary = BossAnim12.pose(e, time, Vector2(pos))
		var span := size * 3.1 * float(anim["scale"])
		var hover := sin(time * (1.7 if boss_id == "warden_zero_ai" else 1.2)) * (size * 0.06 if boss_id == "warden_zero_ai" else size * 0.02)
		var face: Vector2 = Vector2(pos) - at
		var lean_px := float(anim["lean"]) * size
		if face.length() > 1.0 and str(anim["stage"]) == "idle":
			lean_px = clampf(face.normalized().x, -1.0, 1.0) * size * 0.05
		var rect := Rect2((at + Vector2(lean_px, hover) - Vector2(span, span) * 0.5).round(), Vector2(span, span))
		var tint := Color(1, 1, 1, 0.42 if decoy else 1.0)
		if phase >= 2:
			# 二阶段整体压红：和"暴露期"的亮光区分开，前者是常驻，后者是瞬态。
			tint = Color(1.0, 0.86, 0.82, tint.a)
		if reboot:
			tint = Color(0.72, 0.90, 1.0, tint.a)
		if sheet_tex != null:
			var frame_idx: int = BossSheet.frame_for(str(anim["stage"]), int(anim["frame"]),
				exposed, reboot, phase, time)
			draw_texture_rect_region(sheet_tex, rect, BossSheet.region(frame_idx), tint)
		else:
			draw_texture_rect(boss_tex, rect, false, tint)
		var anim_glow := float(anim["glow"])
		if anim_glow > 0.01:
			# 蓄力/释放的核心亮度：叠在立绘中心，颜色跟 Boss 主题色走。
			draw_circle(at + Vector2(0, size * 0.02), size * (0.30 + 0.16 * anim_glow), Color(base.r, base.g, base.b, 0.30 * anim_glow))
			var arm_vec: Vector2 = anim["arm_dir"]
			if sheet_tex == null:
				# 帧表已经把手臂烘进图里；只有缺图回退时才临时拼一条。
				_draw_boss_limbs(at, size, lean_px, hover, base, tint, anim)
			var slash := float(anim["slash"])
			if slash > 0.01:
				# 斩击弧：跟着手臂走的窄扇面，只在挥击三格里出现，亮度和手臂同帧。
				var sweep := deg_to_rad(68.0)
				var mid_angle := arm_vec.angle()
				var arc_center := at + Vector2(lean_px * 0.5, size * 0.02)
				draw_arc(arc_center, size * (0.70 + 0.34 * slash),
					mid_angle - sweep * 0.5, mid_angle + sweep * 0.5, 18,
					Color(base.r, base.g, base.b, 0.55 * slash), maxf(2.0, size * 0.075), true)
				draw_arc(arc_center, size * (0.60 + 0.30 * slash),
					mid_angle - sweep * 0.38, mid_angle + sweep * 0.38, 14,
					Color(1.0, 0.97, 0.90, 0.50 * slash), maxf(1.0, size * 0.035), true)
		if float(anim["ring"]) > 0.0:
			# 释放冲击环：只画 0.24 秒，读到「打出去了」而不是常驻光效。
			var ring_p := float(anim["ring"])
			var ring_r := size * (0.45 + 1.55 * ring_p)
			draw_arc(at + Vector2(0, size * 0.10), ring_r, 0.0, TAU, 28, Color(base.r, base.g, base.b, 0.55 * (1.0 - ring_p)), 2.0, true)
		if exposed:
			var flash := 0.16 + 0.10 * sin(time * 9.0)
			draw_circle(at + Vector2(0, size * 0.06), size * 0.34, Color(base.r, base.g, base.b, flash))
		draw_circle(at + Vector2(0, -size * 0.70 + hover), 3.0, Color("7fd6ff") if reboot else Color("ffd05e"))
		return
	if boss_id == "furnace_overseer":
		draw_rect(Rect2(at + Vector2(-size * 0.60, -size * 0.50), Vector2(size * 1.20, size * 1.06)), Color("1d1512"))
		draw_rect(Rect2(at + Vector2(-size * 0.50, -size * 0.74), Vector2(size * 1.00, size * 0.22)), Color("3a2a24"))
		var swing := sin(time * 1.6) * size * 0.14
		draw_rect(Rect2(at + Vector2(-size * 0.98, -size * 0.30 + swing), Vector2(size * 0.34, size * 0.14)), base)
		draw_rect(Rect2(at + Vector2(size * 0.64, -size * 0.30 - swing), Vector2(size * 0.34, size * 0.14)), base)
		draw_rect(Rect2(at + Vector2(-size * 0.16, -size * 0.94), Vector2(size * 0.32, size * 0.20)), Color("4a332a"))
		draw_rect(Rect2(at + Vector2(-size * 0.42, size * 0.52), Vector2(size * 0.84, size * 0.10)), Color("2b2320"))
		for rivet in 3:
			draw_rect(Rect2(at + Vector2(-size * 0.34 + float(rivet) * size * 0.28, size * 0.30), Vector2(size * 0.06, size * 0.06)), Color("6b4a3a"))
		var glow := 0.45 + 0.22 * sin(time * 3.2)
		if exposed:
			glow = 0.95
		draw_rect(Rect2(at + Vector2(-size * 0.28, -size * 0.14), Vector2(size * 0.56, size * 0.40)), Color(base.r, base.g, base.b, glow))
		if exposed:
			draw_rect(Rect2(at + Vector2(-size * 0.12, -size * 0.04), Vector2(size * 0.24, size * 0.20)), Color("fff0c2"))
		draw_circle(at + Vector2(0, -size * 0.60), 3.0, Color("7fd6ff") if reboot else Color("ffd05e"))
		return
	var spin: float = float(time) * 1.1
	var rim := base if not decoy else Color(base.r, base.g, base.b, 0.45)
	var core := PackedVector2Array([
		at + Vector2(0, -size * 0.52), at + Vector2(size * 0.46, 0),
		at + Vector2(0, size * 0.52), at + Vector2(-size * 0.46, 0),
	])
	draw_colored_polygon(core, Color("0c161d", 0.9 if decoy else 1.0))
	var closed := PackedVector2Array([core[0], core[1], core[2], core[3], core[0]])
	draw_polyline(closed, rim, 2.0)
	var ring_radius := size * (0.72 if reboot else 0.92)
	for seg in 3:
		var start := spin + TAU * float(seg) / 3.0
		draw_arc(at, ring_radius, start, start + TAU / 3.0 - 0.35, 12, Color(rim.r, rim.g, rim.b, 0.55), 2.0)
	if decoy:
		draw_arc(at, size * 0.22, 0.0, TAU, 12, Color(0.10, 0.14, 0.18, 0.85), 2.0)
	else:
		draw_circle(at, size * 0.20, Color(base.r, base.g, base.b, 0.95 if exposed else 0.7))
		if exposed:
			draw_circle(at, size * 0.10, Color("eafaff"))
	var hover := sin(time * 2.4) * 2.0
	draw_rect(Rect2(at + Vector2(-size * 0.30, size * 0.56 + hover), Vector2(size * 0.14, size * 0.10)), Color("28414c"))
	draw_rect(Rect2(at + Vector2(size * 0.16, size * 0.56 - hover), Vector2(size * 0.14, size * 0.10)), Color("28414c"))

## 佩施塔旅伴：世界里的独立实体绘制（batch 14）。
## 之前只有 HUD 的「旅伴 xx%」文字，世界里没有图形，实机表现就是"召唤物看不见"。
## 三形态各自的剪影不同，便于一眼分辨当前形态；休眠态灰化并画虚线圈。
func _draw_peschta_companion() -> void:
	if hero != "peschta" or peschta_companion.is_empty():
		return
	var comp := peschta_companion
	var form := str(comp.get("form", "guard"))
	var dormant := bool(comp.get("dormant", false))
	var p := Vector2(comp.get("pos", pos))
	if p.distance_squared_to(Vector2.ZERO) < 1.0:
		return
	var alpha := 0.55 if dormant else 1.0
	var at := p + Vector2(0.0, sin(time * 2.4 + 1.3) * 1.1)
	# 牵引提示：离玩家较远时用三点虚线连回去，说明"这是我的旅伴"。
	if not dormant and p.distance_to(pos) > 96.0:
		var link := (p - pos).normalized()
		for i in 3:
			draw_circle(pos + link * (32.0 + 20.0 * float(i)), 1.0, Color(0.78, 0.92, 1.0, 0.22 * alpha))
	draw_circle(p + Vector2(0, 11), 8.0, Color(0, 0, 0, 0.22 * alpha))
	match form:
		"lure":
			# 引猎：悬浮灯芯，菱形本体 + 两粒绕行火星。
			draw_circle(at, 9.0, Color(1.0, 0.72, 0.42, 0.16 * alpha))
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0),
			]), Color(0.95, 0.60, 0.42, alpha))
			box(at, 5, Color(1.0, 0.86, 0.62, alpha))
			for i in 2:
				var orbit := at + Vector2.from_angle(time * 2.2 + PI * float(i)) * 13.0
				draw_circle(orbit, 1.8, Color(1.0, 0.74, 0.45, 0.85 * alpha))
		"hunt":
			# 狩猎：瘦长斗篷 + 弓，弓侧有一根弦，和守誓的方形剪影区分。
			box(at + Vector2(0, 2), 12, Color(0.52, 0.66, 0.84, alpha))
			box(at + Vector2(0, -8), 8, Color(0.80, 0.90, 1.0, alpha))
			box(at + Vector2(-4, -13), 4, Color(0.62, 0.50, 0.78, alpha))
			draw_arc(at + Vector2(6, 0), 8.0, -PI * 0.45, PI * 0.45, 10, Color(0.85, 0.92, 1.0, 0.9 * alpha), 1.5)
			draw_line(at + Vector2(6, -6), at + Vector2(6, 6), Color(0.90, 0.95, 1.0, 0.5 * alpha), 1.0)
		_:
			# 守誓：盾卫，宽肩 + 正面盾牌（盾心一块暖色徽记）。
			box(at + Vector2(0, 1), 15, Color(0.42, 0.55, 0.72, alpha))
			box(at + Vector2(0, -8), 9, Color(0.78, 0.88, 0.98, alpha))
			box(at + Vector2(0, 8), 11, Color(0.32, 0.42, 0.58, alpha))
			draw_rect(Rect2((at + Vector2(-11, -6)).round(), Vector2(7, 14)), Color(0.62, 0.82, 0.96, alpha))
			draw_rect(Rect2((at + Vector2(-9, -2)).round(), Vector2(3, 6)), Color(1.0, 0.92, 0.55, alpha))
	var ratio := clampf(float(comp.get("hp", 0.0)) / maxf(float(comp.get("max_hp", 1.0)), 1.0), 0.0, 1.0)
	var ring := Color(0.55, 0.90, 0.72, 0.9 * alpha) if not dormant else Color(0.70, 0.70, 0.74, 0.7)
	draw_arc(at + Vector2(0, -18), 9.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 20, ring, 2.0)
	if dormant:
		for i in 6:
			var a0 := TAU * float(i) / 6.0
			draw_arc(at + Vector2(0, -18), 13.0, a0, a0 + 0.5, 6, Color(0.78, 0.78, 0.84, 0.55), 1.0)
		for i in 3:
			var ph := fmod(time * 0.7 + float(i) * 0.33, 1.0)
			draw_circle(at + Vector2(0, -14.0 - ph * 14.0), 1.4, Color(0.80, 0.86, 0.95, 0.55 * (1.0 - ph)))

func _draw() -> void:
	draw_space()
	if hero == "lappland" and lappland_focus_id != "":
		for e in enemies:
			if int(e.get("uid", -1)) != int(lappland_focus_id):
				continue
			if float(e.get("hp", 0.0)) <= 0.0:
				break
			var focus_pos: Vector2 = e.pos
			var focus_radius := float(e.get("size", 12.0)) + 10.0
			draw_arc(focus_pos, focus_radius, 0.0, TAU, 24, Color("bfe4ff", 0.85), 2.0)
			draw_line(focus_pos + Vector2(-focus_radius - 6.0, 0), focus_pos + Vector2(-focus_radius + 2.0, 0), Color("bfe4ff", 0.9), 2.0)
			draw_line(focus_pos + Vector2(focus_radius - 2.0, 0), focus_pos + Vector2(focus_radius + 6.0, 0), Color("bfe4ff", 0.9), 2.0)
			break
	if mode_id == "extraction" and not extraction_flow.is_empty():
		draw_extraction_markers()
		# 六类撤离设施：各自形状/状态色/引导进度环，全部走同一个绘制入口。
		FacilitySites.draw_all(self, facility_sites, time, facility_reveal_left)
		# 监控终端/电力节点给出的扫描窗口：把附近敌人位置标出来（只画圈，不改实体）。
		if facility_scan_left > 0.0:
			for scanned in enemies:
				var scanned_pos: Vector2 = scanned.pos
				if scanned_pos.distance_to(pos) > 520.0:
					continue
				draw_arc(scanned_pos, float(scanned.get("size", 10.0)) + 6.0, 0.0, TAU, 16,
					Color(0.5, 0.85, 1.0, 0.45), 1.0)
	if active_event != "":
		var marker_radius := 180.0 if active_event == "storm" else (130.0 if active_event == "seal" else 24.0)
		soft_disc(event_pos, marker_radius, Color(1.0, 0.78, 0.2), 0.10, 4); draw_arc(event_pos,marker_radius,0,TAU,32,Color("ffc62e"),3)
		if active_event == "fracture": draw_line(pos, event_pos, Color(0.55, 0.40, 1.0, 0.75), 4.0)
	if mode_id == "challenge" and challenge_id == "crimson_circulation" and crimson_runner != null:
		draw_rect(Rect2(Vector2.ZERO, MAP.size), Color(0.16, 0.025, 0.055, 0.22))
		for grid_x in range(80, int(MAP.size.x), 80):
			draw_line(Vector2(grid_x, 0), Vector2(grid_x, MAP.size.y), Color("9c3a55", 0.10), 1.0)
		for grid_y in range(80, int(MAP.size.y), 80):
			draw_line(Vector2(0, grid_y), Vector2(MAP.size.x, grid_y), Color("9c3a55", 0.10), 1.0)
		draw_arc(MAP.size * 0.5, 330.0, 0.0, TAU, 64, Color("a63e5a", 0.18), 5.0)
		draw_arc(MAP.size * 0.5, 350.0, 0.0, TAU, 64, Color("a63e5a", 0.10), 2.0)
		draw_rect(Rect2(Vector2(24, 24), MAP.size - Vector2(48, 48)), Color("b04a64", 0.24), false, 2.0)
		crimson_runner.draw_world()
	if mode_id == "challenge" and challenge_id == "phase_dodge":
		for attack in phase_dodge_state.get("attacks", []):
			var attack_end: Vector2 = attack.origin + attack.direction * float(attack.length)
			var warning_color := Color("ffc62e") if float(attack.get("warn_remaining", 0.0)) > 0.0 else Color("ff5368")
			draw_line(attack.origin, attack_end, Color(warning_color, 0.58), float(attack.width))
			draw_line(attack.origin, attack_end, Color("fff0c2", 0.75), 2.0)
	for image in pd_afterimages:
		var ghost := Vector2(image.pos)
		draw_circle(ghost, 16.0, Color(0.60, 0.45, 1.0, 0.18))
		draw_arc(ghost, 16.0, 0, TAU, 16, Color(0.70, 0.58, 1.0, 0.65), 2.0)
	for zone in delayed_zones:
		var zone_pos := Vector2(zone.pos)
		var zone_radius := float(zone.get("radius", 50.0))
		var zone_color := Color(str(zone.get("color", "b07cff")))
		if not bool(zone.get("detonated", false)):
			var warn_left := maxf(float(zone.get("warn", 0.0)), 0.0)
			var warn_total := maxf(float(zone.get("warn_total", warn_left)), 0.001)
			var ratio := clampf(warn_left / warn_total, 0.0, 1.0)
			draw_arc(zone_pos, zone_radius, 0, TAU, 30, Color(zone_color, 0.50), 3.0)
			# Shrinking ring + cross: timing stays readable without relying on colour.
			draw_arc(zone_pos, zone_radius * ratio, 0, TAU, 26, Color(zone_color, 0.90), 2.0)
			draw_line(zone_pos + Vector2(-6, 0), zone_pos + Vector2(6, 0), Color(zone_color, 0.70), 2.0)
			draw_line(zone_pos + Vector2(0, -6), zone_pos + Vector2(0, 6), Color(zone_color, 0.70), 2.0)
		else:
			soft_disc(zone_pos, zone_radius, zone_color, 0.42, 4)
			draw_arc(zone_pos, zone_radius, 0, TAU, 30, Color(zone_color, 0.90), 3.0)
	if flame_runner != null:
		_draw_flame_nodes()
		_draw_flame_branches()
	for facility in facility_nodes:
		if not facility.used:
			draw_rect(Rect2(facility.pos-Vector2(8,8),Vector2(16,16)),Color("55d9e8")); draw_arc(facility.pos,14,0,TAU,20,Color("55d9e8"),2)
		if not trial_state.is_empty():
			# 腐化区：只画边界与斜纹，避免遮住节点与敌人；颜色之外另有交叉标记可读。
			for zone in trial_state.get("corruption", []):
				var zone_pos := Vector2(zone.get("pos", Vector2.ZERO))
				var zone_radius := float(zone.get("radius", 110.0))
				soft_disc(zone_pos, zone_radius, Color(0.38, 0.16, 0.52), 0.10, 5)
				draw_arc(zone_pos, zone_radius, 0.0, TAU, 40, Color(0.62, 0.34, 0.85, 0.55), 2.0)
				for mark in 4:
					var mark_angle := TAU * float(mark) / 4.0 + PI * 0.25
					var mark_pos := zone_pos + Vector2.from_angle(mark_angle) * zone_radius * 0.72
					draw_line(mark_pos + Vector2(-5, -5), mark_pos + Vector2(5, 5), Color(0.70, 0.45, 0.92, 0.65), 2.0)
					draw_line(mark_pos + Vector2(-5, 5), mark_pos + Vector2(5, -5), Color(0.70, 0.45, 0.92, 0.65), 2.0)
			for node in trial_state.get("nodes", []):
				var node_pos := Vector2(node.get("pos", Vector2.ZERO))
				var active := bool(node.get("active", false))
				var contested := bool(node.get("guard_alive", false))
				var stability := clampf(float(node.get("stability", 1.0)), 0.0, 1.0)
				var node_color := Color("6fe3a8") if active else (Color("ff6b81") if contested else Color("cfd6e4"))
				draw_rect(Rect2((node_pos - Vector2(7, 7)).round(), Vector2(14, 14)), node_color)
				draw_rect(Rect2((node_pos - Vector2(3, 3)).round(), Vector2(6, 6)), Color(0.05, 0.06, 0.09, 0.85))
				# 稳定度用弧长表达（不只靠颜色）：满圈=满稳定，残圈=正在失稳。
				draw_arc(node_pos, 15.0, -PI * 0.5, -PI * 0.5 + TAU * stability, 28, node_color, 3.0)
				if stability < 0.35 and not contested:
					draw_line(node_pos + Vector2(-16, -16), node_pos + Vector2(-9, -9), Color("ffd166"), 2.0)
					draw_line(node_pos + Vector2(9, -16), node_pos + Vector2(16, -9), Color("ffd166"), 2.0)
				if contested:
					draw_arc(node_pos, 22.0, 0.0, TAU, 20, Color(1.0, 0.36, 0.42, 0.75), 2.0)
	for hazard in map_hazards:
		var hazard_color = Color("ff9c45") if map_id == "wastes" else (Color("55d9e8") if map_id == "rift" else Color("f4e45c"))
		soft_disc(hazard.pos, hazard.radius, hazard_color, 0.14 if hazard.active else 0.06, 4)
		draw_arc(hazard.pos,hazard.radius,0,TAU,28,hazard_color,3 if not hazard.active else 1)
	if hero == "lappland" and not lappland_state.is_empty():
		# 四刃持续可见：待机绕身浮游，锁定目标时画一条细指向线，爆发中刃体放大。
		var blades: Array = lappland_state.get("blades", [])
		var burst_on := float(lappland_state.get("burst_time", 0.0)) > 0.0
		for blade in blades:
			var blade_id := int(blade.get("blade_id", 0))
			var orbit_angle: float = time * 1.4 + TAU * float(blade_id) / 4.0
			var orbit: Vector2 = pos + Vector2.from_angle(orbit_angle) * (34.0 + (6.0 if bool(blade.get("phantom", false)) else 0.0))
			var blade_color := Color("d8c8ff") if bool(blade.get("phantom", false)) else Color("bfe4ff")
			var blade_size := 7.0 if burst_on else 6.0
			var target_id := str(blade.get("target_id", ""))
			if target_id != "":
				var target_pos := target_pos_for(int(target_id))
				draw_line(orbit, target_pos, Color(blade_color, 0.35), 1.5)
			draw_colored_polygon(PackedVector2Array([
				orbit + Vector2(0, -blade_size),
				orbit + Vector2(blade_size * 0.55, 0),
				orbit + Vector2(0, blade_size),
				orbit + Vector2(-blade_size * 0.55, 0),
			]), blade_color)
			draw_arc(orbit, blade_size + 2.5, 0.0, TAU, 12, Color(blade_color, 0.45), 1.0)
	if hero == "semmelweis":
		if sem_domain_time > 0.0:
			var domain_radius := _sem_domain_radius()
			var domain_ratio := clampf(sem_domain_time / maxf(sem_domain_total, 0.001), 0.0, 1.0)
			# 领域底色只做"站在血里"的提示，不能抢视野：多层同心圆叠出
			# 由内到外的衰减，原来的单层 10% 在 640×360 上是一整块红纱。
			soft_disc(pos, domain_radius, Color(0.79, 0.29, 0.39), 0.075, 6)
			draw_arc(pos, domain_radius, 0, TAU, 48, Color("c94b63"), 3.0)
			draw_arc(pos, domain_radius * domain_ratio, 0, TAU, 40, Color(1.0, 0.55, 0.62, 0.85), 2.0)
			draw_arc(pos, domain_radius * 0.72, 0, TAU, 40, Color(0.86, 0.28, 0.40, 0.28), 1.5)
			for seal_index in range(8):
				var seal_angle: float = time * 0.75 + TAU * float(seal_index) / 8.0
				var seal_pos: Vector2 = pos + Vector2.from_angle(seal_angle) * domain_radius * 0.88
				draw_rect(Rect2((seal_pos - Vector2(2, 2)).round(), Vector2(4, 4)), Color("f2a0ad"))
				draw_line(seal_pos + Vector2(-4, 0), seal_pos + Vector2(4, 0), Color("8f203c", 0.8), 1.0)
		for rune in sem_runes:
			if not bool(rune.get("done", false)):
				draw_arc(Vector2(rune.pos), float(rune.radius), 0, TAU, 20, Color(0.85, 0.30, 0.42, 0.55), 2.0)
				draw_line(Vector2(rune.pos) + Vector2(-5, 0), Vector2(rune.pos) + Vector2(5, 0), Color("f2a0ad", 0.8), 1.5)
				draw_line(Vector2(rune.pos) + Vector2(0, -5), Vector2(rune.pos) + Vector2(0, 5), Color("f2a0ad", 0.8), 1.5)
		for pool in sem_pools:
			var pool_pos := Vector2(pool.pos)
			var pool_radius := float(pool.radius)
			var pool_fade := clampf(float(pool.time) / 1.5, 0.0, 1.0)
			# 血池原来是一块 28% 不透明的实心暗红，半径 50+ 时直接把池里的敌人
			# 糊掉。分层衰减 + 收缩水线 + 气泡，既保留"站上去掉血"的提示，
			# 又能看见池里的东西。
			soft_disc(pool_pos, pool_radius, Color(0.62, 0.13, 0.22), 0.26 * (0.45 + 0.55 * pool_fade))
			draw_arc(pool_pos, pool_radius * (0.55 + 0.45 * pool_fade), 0, TAU, 22, Color(0.86, 0.30, 0.42, 0.45 * pool_fade), 2.0)
			for bubble in 3:
				var bubble_angle := TAU * float(bubble) / 3.0 + float(pool.time) * 1.6
				var bubble_pos := pool_pos + Vector2.from_angle(bubble_angle) * pool_radius * (0.30 + 0.18 * float(bubble))
				draw_rect(Rect2((bubble_pos - Vector2(1, 1)).round(), Vector2(2, 2)), Color(0.95, 0.45, 0.52, 0.55 * pool_fade))
	for z in zones:
		var z_color: Color = z.color
		var z_fade := clampf(float(z.life) / 1.2, 0.0, 1.0)
		soft_disc(z.pos, z.radius, z_color, 0.20 * (0.5 + 0.5 * z_fade))
		draw_arc(z.pos, z.radius, 0, TAU, 24, Color(z_color, 0.6), 1)
	for trail in slash_trails:
		var alpha := clampf(float(trail.life) / 0.7, 0.0, 1.0)
		draw_line(trail.from, trail.to, Color(0.55, 0.42, 1.0, alpha * 0.65), float(trail.width))
	for t in turrets:
		match t.kind:
			"gun":
				box(t.pos, 12, Color("8890a8"))
				box(t.pos + Vector2(0, -5), 7, Color("ffd23f"))
			"tesla":
				draw_line(t.pos + Vector2(0, 7), t.pos + Vector2(0, -9), Color("8890a8"), 4)
				draw_circle(t.pos + Vector2(0, -10), 5, Color("6fd8ff"))
			"repair":
				draw_arc(t.pos, t.radius, 0, TAU, 24, Color(0.3, 1.0, 0.5, 0.5), 1)
				draw_rect(Rect2(t.pos - Vector2(2, 7), Vector2(4, 14)), Color("4dff88"))
				draw_rect(Rect2(t.pos - Vector2(7, 2), Vector2(14, 4)), Color("4dff88"))
			"mine":
				box(t.pos, 8, Color("35d0ff"))
				box(t.pos, 3, Color.RED)
	for g in gems:
		if g.pos.distance_squared_to(pos) > 460.0 * 460.0: continue
		draw_colored_polygon(PackedVector2Array([g.pos + Vector2(0, -4), g.pos + Vector2(3, 0), g.pos + Vector2(0, 4), g.pos + Vector2(-3, 0)]), Color("4de1ff"))
	for h in hearts:
		if h.pos.distance_squared_to(pos) > 460.0 * 460.0: continue
		box(h.pos, 9, Color.WHITE)
		box(h.pos, 5, Color("ff5468"))
	for c in chests:
		if c.pos.distance_squared_to(pos) > 460.0 * 460.0: continue
		box(c.pos, 14, Color("ffc62e"))
		box(c.pos, 6, Color("7a4a12"))
	for e in enemies:
		if e.kind == "shooter" and e.seen and e.timer < 0.6:
			draw_line(e.pos, e.pos + e.aim * 300.0, Color(1, 0.2, 0.2, 0.4), 1)
		if e.kind == "dasher" and e.state == 1:
			draw_line(e.pos, e.pos + e.aim * 180.0, Color(1, 0.4, 0.9, 0.5), 3)
		if float(e.get("cooperative_mark_time", 0.0)) > 0.0:
			draw_arc(e.pos, e.size + 6.0, 0, TAU, 20, Color("f0d27a"), 2)
		if e.elite:
			draw_arc(e.pos, e.size, 0, TAU, 20, Color("ffc62e"), 2)
		if bool(e.get("decoy", false)):
			# 假身：只有一段空心弧、没有核心光点，和真 Boss 的红圈区分。
			draw_arc(e.pos, e.size + 4.0, 0.4, TAU - 0.4, 18, Color("7fd6ff", 0.55), 1)
		if e.elite:
			# 词缀标记：精英头顶按词缀色点出识别色块（隐匿在透明度上也看得出来）。
			var affix_list: Array = e.get("affixes", [])
			for affix_index in range(affix_list.size()):
				var affix_spec: Dictionary = EliteAffixes.AFFIXES.get(str(affix_list[affix_index]), {})
				var pip: Vector2 = Vector2(e["pos"]) + Vector2(-5.0 + 10.0 * float(affix_index), -float(e["size"]) - 9.0)
				box(pip, 5, Color(str(affix_spec.get("color", "ffc62e"))))
		if e.get("boss",false):
			draw_arc(e.pos, e.size+7.0, 0, TAU, 28, Color("ff5368"), 3)
			# 暴露期（输出窗口）与重启期（减伤）用一圈彩色弧表达，颜色和词缀色不冲突。
			if float(e.get("boss_expose_time", 0.0)) > 0.0:
				draw_arc(e.pos, e.size + 13.0, 0, TAU, 30, Color("ffd23f"), 2)
			elif float(e.get("boss_reboot_time", 0.0)) > 0.0:
				draw_arc(e.pos, e.size + 13.0, 0, TAU, 30, Color("7fd6ff"), 3)
			if e.get("boss_warning", false):
				var warning_origin: Vector2 = e.get("boss_attack_origin", e.pos)
				for shot_spec in e.get("boss_attack_spec", []):
					var warning_end: Vector2 = warning_origin + shot_spec.direction * shot_spec.speed * shot_spec.life
					draw_line(warning_origin, warning_end, Color(1.0, 0.30, 0.25, 0.55), 5.0)
			for node in _boss_weak_node_positions(e):
				draw_circle(node.pos, float(node.radius), Color("55d9e8")); draw_arc(node.pos, 11.0, 0, TAU, 16, Color("b8f7ff"), 2)
		if e.get("shield_time",0.0) > 0.0 and e.get("shield_hp", 0.0) > 0.0:
			draw_arc(e.pos,e.size+3.0,0,TAU,20,Color("55d9e8"),2)
		var tint = Color(0.55, 0.75, 1.0) if e.slow_time > 0 or e.stun > 0 else Color.WHITE
		var affix_alpha := float(e.get("affix_alpha", 1.0))
		if affix_alpha < 1.0:
			tint = Color(tint.r, tint.g, tint.b, tint.a * affix_alpha)
		if bool(e.get("seed", false)):
			# Fire seed reads as a brazier, not a creature: hollow disc + core.
			soft_disc(e.pos, e.size, Color(1.0, 0.61, 0.27), 0.16, 4)
			draw_arc(e.pos, e.size, 0, TAU, 24, Color("ff9c45"), 2)
			box(e.pos, 9, Color("ffb03a"))
			box(e.pos, 4, Color("fff0c2"))
		else:
			if str(e.get("boss_id", "")) == "furnace_overseer" or str(e.get("boss_id", "")) == "warden_zero_ai":
				# 1.2 主题 Boss：用矩形/多边形拼独立轮廓与部件，不新增美术资源。
				draw_boss_silhouette(e)
			else:
				# 接触阴影：个体位置在整体上「落」到地面，不再是漂浮的方块。
				var enemy_size := float(e.get("size", 12.0))
				draw_circle(Vector2(e.pos) + Vector2(0, enemy_size * 0.62), enemy_size * 0.70, Color(0, 0, 0, 0.18))
				sprite(e.kind, e.pos, e.size * 1.5, tint)
		if str(e.get("boss_name", "")) == "无脉之核":
			# Hand-authored chunky pixel silhouette; no smooth vector dependency.
			draw_rect(Rect2(e.pos + Vector2(-20, -20), Vector2(40, 40)), Color("351321"))
			draw_rect(Rect2(e.pos + Vector2(-12, -28), Vector2(24, 8)), Color("b83d5c"))
			draw_rect(Rect2(e.pos + Vector2(-28, -12), Vector2(8, 24)), Color("b83d5c"))
			draw_rect(Rect2(e.pos + Vector2(20, -12), Vector2(8, 24)), Color("b83d5c"))
			draw_rect(Rect2(e.pos + Vector2(-12, 20), Vector2(24, 8)), Color("b83d5c"))
			draw_rect(Rect2(e.pos + Vector2(-12, -12), Vector2(24, 24)), Color("a52c4c"))
			draw_rect(Rect2(e.pos + Vector2(-4, -8), Vector2(8, 16)), Color("ffb6c4"))
			draw_rect(Rect2(e.pos + Vector2(-8, -4), Vector2(16, 8)), Color("ffb6c4"))
			draw_rect(Rect2(e.pos + Vector2(-32, -32), Vector2(8, 8)), Color("c34c66"))
			draw_rect(Rect2(e.pos + Vector2(24, -32), Vector2(8, 8)), Color("c34c66"))
			draw_rect(Rect2(e.pos + Vector2(-32, 24), Vector2(8, 8)), Color("c34c66"))
			draw_rect(Rect2(e.pos + Vector2(24, 24), Vector2(8, 8)), Color("c34c66"))

	_draw_peschta_companion()
	if hero != "":
		draw_arc(pos, 14, 0, TAU, 24, Color(CHAR_COLOR(), 0.7), 1)
		# 接触阴影 + 步伐起伏/侧倾：站桩时呼吸，移动时上下起伏，横向移动带一点倾斜。
		# 偏移只作用在贴图上，判定仍用 pos，所以不会因为动画改变受击范围。
		var bob := 0.0
		var lean := 0.0
		if hero_move_dir.length() > 0.5:
			bob = -absf(sin(hero_anim_phase)) * 2.0
			lean = hero_move_dir.x * 1.6
		else:
			bob = sin(time * 2.2) * 0.8
		draw_circle(pos + Vector2(0, 12), 11.0, Color(0, 0, 0, 0.22))
		# 移动扬尘：脚下两粒渐隐的浅灰圆点，只在真的在走时出现。
		# 站桩时不做任何描边，避免角色周围常年挂一圈脏点。
		if hero_move_dir.length() > 0.5:
			var step := fmod(hero_anim_phase, 3.14159)
			var fade := 0.16 * (1.0 - absf(sin(step)))
			draw_circle(pos + Vector2(-hero_move_dir.x * 8.0, 10.0), 3.0, Color(0.72, 0.74, 0.78, fade))
			draw_circle(pos + Vector2(-hero_move_dir.x * 12.0, 12.0), 2.0, Color(0.72, 0.74, 0.78, fade * 0.7))
		if invincible <= 0 or int(invincible * 12) % 2 == 0:
			sprite(hero, pos + Vector2(lean, bob), 22)
		if aim_stick.length() > 0.25:
			draw_line(pos + aim_stick.normalized() * 18, pos + aim_stick.normalized() * 60, Color(1, 1, 1, 0.6), 2)
	for s in shots:
		# 塞梅尔维斯飞弹拖尾：三段渐隐短划线，方向跟随速度。
		# 只给带 trail 标记的弹体加，其他角色的弹道完全不变。
		if bool(s.get("trail", false)):
			var dir: Vector2 = (s.vel as Vector2).normalized()
			if dir != Vector2.ZERO:
				for i in range(3):
					var head: Vector2 = s.pos - dir * (4.0 + 6.0 * float(i))
					draw_line(head, head - dir * 6.0, Color(s.color, 0.40 - 0.11 * float(i)), 3.0 - float(i))
		draw_circle(s.pos, s.size / 2 + 1, s.color)
		box(s.pos, 2, Color.WHITE)
	for s in enemy_shots:
		if str(s.get("type", "")) == "disruptor_zone":
			soft_disc(s.pos, float(s.radius), Color(1.0, 0.38, 0.20), 0.14, 4)
			draw_arc(s.pos, float(s.radius), 0.0, TAU, 32, Color("ff875d"), 2.0)
		else:
			draw_circle(s.pos, 5, Color("b6ff5c"))
			box(s.pos, 3, Color.WHITE)
	for p in blade_positions():
		draw_circle(p, blade_size() / 2 + 1, Color("ff7a2f"))
	for a in phase_afterimages:
		draw_circle(a.pos, 12.0, Color(0.35, 0.9, 1.0, 0.28))
	if hero == "phase" and phase_charge >= 280.0:
		draw_arc(pos, 24.0, 0, TAU, 24, Color("8bf4ff"), 2)
	if hero == "sniper" and lv("drone") > 0:
		box(pos + Vector2(24, -18), 6, Color("35d0ff"))
		if skills.has("evo_twin"):
			box(pos + Vector2(-24, -18), 6, Color("35d0ff"))
	if hero == "engineer" and lv("drone") > 0:
		draw_circle(pos + Vector2.from_angle(time * 2.0) * 30.0, 5.0, Color("ffd23f"))
		if skills.has("evo_swarm"):
			draw_circle(pos + Vector2.from_angle(time * 2.0 + PI) * 30.0, 5.0, Color("ffd23f"))
	if victory_time > 0.0:
		# 结算演出：七颗火星从脚下往上飘，读作"这局结束了，赢了"。
		var fade := clampf(victory_time / 2.0, 0.0, 1.0)
		for i in range(7):
			var ph := fmod(time * 1.4 + float(i) * 0.37, 1.0)
			var spark_at: Vector2 = pos + Vector2(sin(float(i) * 2.1 + time * 2.0) * 22.0, -16.0 - ph * 56.0)
			draw_circle(spark_at, 1.6 + 1.2 * (1.0 - ph), Color(1.0, 0.86, 0.45, 0.8 * fade * (1.0 - ph)))
	for f in fx:
		match f.type:
			"ring":
				_draw_fx_ring(f)
			"flash":
				_draw_fx_flash(f)
			"beam":
				draw_line(f.pos, f.to, Color(0.3, 0.85, 1.0, 0.6), f.width)
				draw_line(f.pos, f.to, Color.WHITE, 2)
			"bolt":
				draw_line(f.pos + Vector2(0, -140), f.pos, Color("fff36b"), 3)
			"arc":
				draw_arc(f.pos, f.radius * 0.8, f.angle - f.half, f.angle + f.half, 24, Color(0.5, 1.0, 0.75, 0.8), 8)
			"rune":
				_draw_fx_rune(f)
			"sparks":
				_draw_fx_sparks(f)
			"blood":
				_draw_fx_blood(f)
			"shock":
				_draw_fx_shock(f)
			"cast":
				_draw_fx_cast(f)
			"sprite":
				_draw_vfx_sprite(f)
	# 暗角最后画：压在场景最外层，只收边缘视线，不影响中心战斗区与 HUD（HUD 是独立 CanvasLayer）。
	_draw_vignette()


## 血术阵符文：六边形外框 + 三条内刻线 + 中心血点，随寿命缓慢旋转并淡出。
## 纯程序化绘制，不依赖新素材；落点先看到符文，0.45 秒后才是伤害环。
func _draw_fx_rune(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 1.0)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var center := Vector2(f.get("pos", Vector2.ZERO))
	var radius := float(f.get("radius", 32.0))
	var col: Color = f.get("color", Color("b8364e"))
	var spin := float(f.get("spin", 0.0)) + (1.0 - k) * 1.2
	var points := PackedVector2Array()
	for i in range(6):
		points.append(center + Vector2.from_angle(spin + TAU * float(i) / 6.0) * radius)
	points.append(points[0])
	draw_polyline(points, Color(col, col.a * k), 2.0)
	for i in range(3):
		var angle := spin + TAU * float(i) / 3.0
		draw_line(center + Vector2.from_angle(angle) * radius * 0.52,
			center + Vector2.from_angle(angle) * radius * 0.90, Color(col, col.a * k * 0.75), 1.5)
	draw_circle(center, maxf(radius * 0.14, 1.0), Color(col, col.a * k * 0.85))



## 命中火花：六条向外的短线 + 中心亮点，0.16 秒内收干净。
## 命中反馈原来只有一个环，打在盾兵和 Boss 上几乎看不出来；短线比圆更"尖锐"，
## 一眼能分出这是挨了一下，而不是范围技能。
func _draw_fx_sparks(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 0.16)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var center := Vector2(f.get("pos", Vector2.ZERO))
	var col: Color = f.get("color", Color("ffd98a"))
	var reach := float(f.get("radius", 22.0)) * (0.5 + 0.9 * (1.0 - k))
	for i in range(6):
		var angle := float(i) * TAU / 6.0 + float(f.get("angle", 0.0))
		var from := center + Vector2.from_angle(angle) * reach * 0.30
		var to := center + Vector2.from_angle(angle) * reach
		draw_line(from, to, Color(col, col.a * k), 1.5)
	draw_circle(center, 2.2 * k + 0.8, Color(1, 1, 1, 0.85 * k))


## 玩家受击：四颗血点往下坠，比屏幕闪红更不打扰操作。
func _draw_fx_blood(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 0.3)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var center := Vector2(f.get("pos", Vector2.ZERO))
	var col: Color = f.get("color", Color("c2414f"))
	var spread := 20.0 * (1.0 - k)
	for i in range(4):
		var side := -1.0 if i % 2 == 0 else 1.0
		var drop := center + Vector2(side * (4.0 + float(i) * 3.0) * (1.0 + spread * 0.06), -6.0 + (1.0 - k) * 26.0 + float(i) * 2.0)
		draw_circle(drop, 1.4 + 1.0 * k, Color(col, 0.85 * k))


## 大事件冲击波：两圈不同速度的扩散弧，用于护盾破裂、设施点亮、通关瞬间。
func _draw_fx_shock(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 0.34)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var center := Vector2(f.get("pos", Vector2.ZERO))
	var col: Color = f.get("color", Color.WHITE)
	var grow := 1.0 - k
	var base := float(f.get("radius", 64.0))
	draw_arc(center, base * (0.35 + 0.65 * grow), 0.0, TAU, 36, Color(col, col.a * k), 2.0)
	if grow > 0.25:
		draw_arc(center, base * (0.20 + 0.42 * grow), 0.0, TAU, 28, Color(col, col.a * k * 0.55), 1.2)

## 技能施法：三格（收束 → 爆发 → 消散），形状按技能族固定。
## 每一格内部不再插值，所以看到的是"一格一格"的施法，而不是一圈慢慢放大。
func _draw_fx_cast(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 0.34)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var frame := SkillFx12.frame_of(k)
	var center := Vector2(f.get("pos", Vector2.ZERO))
	var col: Color = f.get("color", Color.WHITE)
	var base := float(f.get("radius", 48.0))
	var shape := str(f.get("shape", "ring"))
	# 三格的尺寸：收束收紧、爆发满格、消散撑开并变淡。
	var grow := 0.42 if frame == 0 else (1.0 if frame == 1 else 1.18)
	var alpha := (0.82 if frame == 0 else (1.0 if frame == 1 else 0.62)) * clampf(0.45 + 0.55 * k, 0.0, 1.0)
	var r := base * grow
	var c := Color(col, alpha)
	match shape:
		"diamond":
			var pts := PackedVector2Array([center + Vector2(0, -r), center + Vector2(r * 0.62, 0),
				center + Vector2(0, r), center + Vector2(-r * 0.62, 0)])
			var loop := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
			draw_polyline(loop, c, 2.0, true)
			if frame == 1:
				var inner := PackedVector2Array()
				for p_i in 5:
					inner.append(center + (pts[p_i % 4] - center) * 0.55)
				draw_polyline(inner, Color(1, 1, 1, alpha * 0.8), 1.0, true)
		"fan":
			for i in 3:
				var off := -0.40 + 0.40 * float(i)
				draw_arc(center, r * (0.75 + 0.12 * float(i)), -0.9 + off, 0.9 + off, 14, c, 2.0)
		"crosshair":
			draw_arc(center, r * 0.8, 0.0, TAU, 22, c, 1.5)
			if frame < 2:
				draw_arc(center, r * 0.34, 0.0, TAU, 16, c, 1.0)
			for i in 4:
				var d := Vector2.from_angle(TAU * float(i) / 4.0 + PI * 0.25)
				draw_line(center + d * r * 0.86, center + d * r * 1.12, c, 2.0)
			draw_circle(center, 1.6, Color(c, alpha))
		"gear":
			for i in 8:
				var d := Vector2.from_angle(TAU * float(i) / 8.0)
				draw_line(center + d * r * 0.78, center + d * r * 1.06, c, 2.0)
			draw_arc(center, r * 0.78, 0.0, TAU, 24, c, 1.5)
			if frame == 1:
				draw_arc(center, r * 0.44, 0.0, TAU, 18, Color(c, alpha * 0.8), 1.0)
		"implode":
			for i in 3:
				var a := TAU * float(i) / 3.0 + 0.4
				var d := Vector2.from_angle(a)
				var tip := center + d * r * (0.42 if frame == 0 else 0.30)
				var tail := center + d * r * 1.05
				draw_line(tail, tip, c, 2.0)
				draw_line(tip, tip + d.rotated(0.4) * r * 0.14, c, 2.0)
				draw_line(tip, tip + d.rotated(-0.4) * r * 0.14, c, 2.0)
			draw_arc(center, r * 0.30, 0.0, TAU, 16, Color(c, alpha * 0.9), 1.0)
		"blades":
			var count := 3 if frame == 0 else (6 if frame == 1 else 4)
			for i in count:
				var a := TAU * float(i) / float(count)
				var d := Vector2.from_angle(a)
				draw_line(center + d * r * 0.30, center + d * r, Color(c, alpha), 2.0)
				draw_circle(center + d * r, 1.4, Color(1, 1, 1, alpha * 0.9))
		"sigil":
			draw_arc(center, r * 0.82, 0.0, TAU, 24, c, 2.0)
			draw_line(center + Vector2(0, -r * 0.82), center + Vector2(0, r * 0.82), Color(c, alpha * 0.9), 2.0)
			draw_line(center + Vector2(-r * 0.5, -r * 0.18), center + Vector2(r * 0.5, -r * 0.18), Color(c, alpha * 0.7), 1.5)
			if frame == 2:
				for i in 3:
					var d := Vector2.from_angle(TAU * float(i) / 3.0 + 1.0)
					draw_circle(center + d * r * 1.08, 1.6, Color(c, alpha * 0.8))
		"rift":
			var zig := PackedVector2Array()
			for i in 6:
				var t := float(i) / 5.0
				var dx := (r * 0.9) * (t - 0.5) * 1.2
				var dy := r * (0.28 if i % 2 == 0 else -0.22)
				zig.append(center + Vector2(dx, dy))
			draw_polyline(zig, c, 2.0, true)
			if frame == 1:
				draw_polyline(PackedVector2Array([center + Vector2(-r * 0.5, r * 0.42), center + Vector2(r * 0.15, r * 0.10),
					center + Vector2(-r * 0.12, -r * 0.30)]), Color(1, 1, 1, alpha * 0.75), 1.0)
		"bramble":
			for i in 6:
				var d := Vector2.from_angle(TAU * float(i) / 6.0 + 0.3)
				draw_line(center + d * r * 0.26, center + d * r, c, 2.0)
				draw_circle(center + d * r, 1.8, Color(c, alpha * 0.9))
			if frame == 1:
				draw_arc(center, r * 0.34, 0.0, TAU, 16, Color(c, alpha * 0.8), 1.0)
		_:
			draw_arc(center, r, 0.0, TAU, 28, c, 2.0)

## 以前这里画的是实心圆，还是完全不透明的队伍色；血红之域每次脉冲都甩出
## 一张 145–200 px 的纯红大盘，法师爆炸是一张 100 px 的橙盘 —— 屏幕被糊住
## 就是这么来的。环的伤害判定仍按声明的 radius，视觉上不会骗人。
func _draw_fx_ring(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 1.0)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var col: Color = f.get("color", Color.WHITE)
	var grow := 1.0 - k
	# 前 60% 把环推到最大，剩下时间只淡出，读起来像一次冲击而不是呼吸。
	var radius: float = float(f.get("radius", 0.0)) * (0.45 + 0.55 * minf(grow / 0.6, 1.0))
	draw_arc(Vector2(f.get("pos", Vector2.ZERO)), radius, 0.0, TAU, 32, Color(col, col.a * k), 1.5 + 1.5 * k)


## 实心爆闪：只给"爆炸范围"这类需要一眼看出覆盖面的效果用，上限压到 45%
## 不透明度，并随寿命一起收掉，不会像以前那样瞬间出现一块纯色。
func _draw_fx_flash(f: Dictionary) -> void:
	var total := maxf(float(f.get("total", 1.0)), 0.001)
	var k := clampf(float(f.get("life", 0.0)) / total, 0.0, 1.0)
	if k <= 0.0:
		return
	var col: Color = f.get("color", Color.WHITE)
	var radius: float = float(f.get("radius", 0.0)) * (0.70 + 0.30 * (1.0 - k))
	# 覆盖面照样一眼可见，但边缘不再是硬切的一圈，收尾也不会"啪"地消失。
	# §34 强光强度：0 关闭 / 1 减弱 / 2 标准。关闭时仍保留轮廓，不让危险提示只剩声音。
	var flash_scale: float = [0.0, 0.45, 1.0][clampi(settings_flash_level, 0, 2)]
	if flash_scale <= 0.0:
		return
	soft_disc(Vector2(f.get("pos", Vector2.ZERO)), radius, col, col.a * k * 0.45 * float(flash_scale), 5)


## 画一帧精灵特效。任何一步拿不到数据就返回，绝不让 _draw 中断。
func _draw_vfx_sprite(f: Dictionary) -> void:
	var clip = VfxLibrary.clip(str(f.get("id", "")))
	if clip == null or clip.regions.is_empty():
		return
	var total := maxf(float(f.get("total", 0.0)), 0.001)
	var elapsed := total - float(f.get("life", 0.0))
	var idx: int = clip.index_at(clampf(elapsed, 0.0, clip.total))
	if idx < 0 or idx >= clip.regions.size():
		return
	var region: Rect2 = clip.regions[idx]
	var s := float(f.get("scale", 1.0))
	var origin: Vector2 = clip.origin_for(Vector2(f.get("pos", Vector2.ZERO)), s)
	var tint: Color = f.get("tint", Color.WHITE)
	tint.a = clampf(tint.a * float(f.get("alpha", 1.0)), 0.0, 1.0)
	var angle := float(f.get("angle", 0.0))
	if absf(angle) < 0.001:
		draw_texture_rect_region(clip.texture, Rect2(origin.round(), region.size * s), region, tint)
		return
	# 挥砍一类的特效要跟着朝向转。以 pivot 在屏幕上的位置为轴：origin 是
	# "pivot 对齐 pos" 时的左上角，减去 pos 就得到相对轴心的矩形。
	var pivot_pos := Vector2(f.get("pos", Vector2.ZERO))
	draw_set_transform(pivot_pos, angle, Vector2.ONE)
	draw_texture_rect_region(clip.texture, Rect2((origin - pivot_pos).round(), region.size * s), region, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ================= 短乐句 jingle（1.2 batch 10）=================
## 6 条 Kenney CC0 短乐句：升级 / 开箱 / 解锁 / 首领登场 / 通关 / 失败。
## 与一次性池位分开：jingle 长 0.5~1.8 秒，塞进池位会把打击音挤掉；它还要压 BGM，需要独立播放器。
## 选曲、优先级与打断规则在 systems/jingle_1_2.gd（纯计算，可单测）。
func _setup_jingles() -> void:
	jingle_player = AudioStreamPlayer.new()
	jingle_player.volume_db = -6.0
	if audio_mgr != null and audio_mgr.bus_index(AudioMgr.BUS_MUSIC) >= 0:
		jingle_player.bus = AudioMgr.BUS_MUSIC
	add_child(jingle_player)
	for id in Jingle12.keys():
		var path := str((Jingle12.entry(str(id)) as Dictionary).get("file", ""))
		if path == "" or not ResourceLoader.exists(path):
			continue  # 缺素材就跳过，静默降级而不是报错
		var stream = load(path)
		if stream != null:
			jingle_streams[str(id)] = stream


## 播一条 jingle。低优先级会被正在响的高优先级挡掉；同一条在冷却内不重放。
func play_jingle(id: String) -> void:
	if not settings_sfx or jingle_player == null or not jingle_streams.has(id):
		return
	var current := jingle_key if jingle_player.playing else ""
	if not Jingle12.should_play(current, jingle_elapsed, id):
		return
	jingle_player.stream = jingle_streams[id]
	jingle_player.volume_db = Jingle12.volume_db(id)
	jingle_player.play()
	jingle_key = id
	jingle_elapsed = 0.0


## 每帧推进 jingle 计时，并按「有没有 jingle 在响」压/放 BGM。
func _update_jingle(delta: float) -> void:
	if jingle_player == null:
		return
	if jingle_player.playing:
		jingle_elapsed += delta
	else:
		jingle_key = ""
		jingle_elapsed = 0.0
	if bgm_player != null:
		var want := Jingle12.bgm_duck_db(BGM_BASE_DB, jingle_player.playing and not _jingle_duck_blocked())
		if absf(bgm_player.volume_db - want) > 0.01:
			bgm_player.volume_db = want


## 暂停/结算界面里不压 BGM：那里 BGM 本来就被别的逻辑管着。
func _jingle_duck_blocked() -> bool:
	return paused or dead
