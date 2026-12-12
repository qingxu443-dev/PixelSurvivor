# 素材来源与许可

本仓库的**音频与 Kenney UI 贴图**来自公开发布的 CC0 1.0 素材包，可以商用、
可以修改、无需署名；例外是 `pickup.ogg`，它是为了"清脆有力短促"的听感
用代码合成的 100 ms 单声道 OGG（无外部依赖）。

**但这不代表全仓库都是 CC0**：`addons/pixel_ui_scifi/` 的 Pixel UI Sci-Fi Free
是 **CC BY 4.0，必须署名**；资料库中的 Crisp Pixel Free Theme 美术资源同样是
CC BY 4.0（未采纳）；PVFX Foundry 的 CC0 只覆盖指定文件，不含 VFX Studio 软件与
效果程序源码。完整授权速查表与署名行见 [ASSET_LICENSES.md](ASSET_LICENSES.md)，
特效来源与版本见
[VFX_RESOURCE_SELECTION_AND_INTEGRATION.md](VFX_RESOURCE_SELECTION_AND_INTEGRATION.md)。
下面按用途列出实际接入的文件和对应来源。

## 音效 · `assets/audio/sfx/`

来源：**Open Game SFX Index**（Kenney.nl 与 OpenGameArt CC0 音效的索引合集，
共 1451 条，全部 CC0 1.0）。仓库内文件已按游戏用途重命名并统一转成 44.1 kHz
单声道 OGG（`libvorbis -q:a 4`），体积从约 1.1 MB 压到 296 KB。

| 文件 | 用途 | 触发点 |
| --- | --- | --- |
| `shot_mage.ogg` | 法师火球 | `main_attack` 的火系分支 |
| `shot_rail.ogg` | 狙击光束 | 轨道狙击手主炮 |
| `shot_smg.ogg` | 工程冲锋弹 | 星舰工程师普攻 |
| `swing.ogg` | 近战挥砍 | 剑刃/星刃普攻 |
| `hit.ogg` | 命中 | `hit()` 每次结算 |
| `explode.ogg` | 爆炸 | 爆炎、熔核等范围伤害 |
| `pickup.ogg` | 拾取 | 经验碎片、能量碎片；1.0 后改为程序生成（100 ms，C6 基音 + 两个泛音 + 2 ms 起音噪声，指数衰减 20 ms） |
| `level.ogg` | 升级 | `level_up()` |
| `heal.ogg` | 治疗 | `heal()`（0.35 s 节流） |
| `hurt.ogg` | 受伤 | 玩家掉血 |
| `phase.ogg` | 相位穿梭 | 相位使位移技能 |
| `boss.ogg` | Boss 登场 | `spawn_boss()` |
| `ui_click.ogg` | 界面点击 | 所有卡片与按钮 |
| `ui_hover.ogg` | 悬停 | 预留，触屏下基本不触发 |
| `ui_confirm.ogg` | 确认 | 开始战斗、确认弹窗 |
| `ui_back.ogg` | 返回 | 固定返回按钮 |
| `ui_error.ogg` | 无效操作 | 资源不足、角色未解锁 |
| `extraction_beacon_start.ogg` | 信标启动 | WP11 第一批，`core/extraction_feedback.gd: beacon_start` |
| `extraction_beacon_interrupt.ogg` | 信标受干扰 | `beacon_interrupt` / `hold_interrupted` |
| `extraction_countdown_warn.ogg` | 全局倒计时开始 | `countdown_started` |
| `extraction_countdown_tick.ogg` | 倒计时提示 | `countdown_tick`（0.45 s 冷却） |
| `extraction_success.ogg` | 撤离成功 | `extraction_success` |
| `extraction_fail.ogg` | 撤离失败 / 超时 | `extraction_failure` / `countdown_expired` |
| `extraction_signal_ready.ogg` | 信号就绪 / 信标完成 | `signal_ready` / `beacon_complete` |
| `extraction_elite.ogg` | 精英登场 / Boss 弱点 | `elite_spawned` / `boss_weakpoint_opened` |
| `fac_power_on.ogg` / `fac_power_off.ogg` | 电力节点通电 / 断电 | 设施 `power_node`（WP3 待接） |
| `fac_valve_open.ogg` / `fac_valve_lock.ogg` | 熔炉阀门开阀 / 闭锁 | 设施 `furnace_valve`（WP3 待接） |
| `fac_alarm_trigger.ogg` / `fac_alarm_clear.ogg` | 警报塔触发 / 解除 | 设施 `alarm_tower`（WP3 待接，关键预警另需文本） |
| `fac_terminal_access.ogg` / `fac_terminal_denied.ogg` | 监控终端接入 / 拒绝 | 设施 `surveillance_terminal`（WP3 待接） |
| `fac_jam_enter.ogg` / `fac_jam_exit.ogg` | 进入 / 离开电子干扰区 | 设施 `jam_zone`（WP3 待接） |
| `fac_transfer_online.ogg` / `fac_transfer_lost.ogg` | 转移撤离点激活 / 失效 | 设施 `transfer_point`（WP3 待接） |
| `foe_drone_approach.ogg` / `foe_drone_down.ogg` | 追踪无人机接近（循环）/ 击落 | 敌人 `tracking_drone`（WP4 待接） |
| `foe_jammer_cast.ogg` | 干扰者施放 | 敌人 `jammer`（WP4 待接） |
| `foe_bomber_arm.ogg` / `foe_bomber_detonate.ogg` | 自爆倒计时 / 爆炸 | 敌人 `bomber`（WP4 待接） |
| `foe_guard_step.ogg` / `foe_guard_plate.ogg` | 装甲守卫重步 / 格挡 | 敌人 `armored_guard`（WP4 待接） |
| `foe_summoner_chant.ogg` | 信号召唤者吟唱 | 敌人 `signal_summoner`（WP4 待接） |
| `foe_looter_grab.ogg` | 物资掠夺者抢物资 | 敌人 `looter`（WP4 待接） |
| `boss_warden_enter.ogg` / `boss_warden_phase.ogg` / `boss_warden_weak.ogg` | 熔炉监管者登场 / 阶段 / 弱点 | Boss `furnace_warden`（WP4 待接） |
| `boss_overseer_enter.ogg` / `boss_overseer_phase.ogg` / `boss_overseer_weak.ogg` | 零号监管 AI 登场 / 阶段 / 弱点 | Boss `overseer_ai`（WP4 待接） |
| `world_gate_open.ogg` / `world_gate_close.ogg` | 封锁门开 / 关 | 地图门禁实体（WP2 待接） |
| `world_facility_hum.ogg` | 设施低频嗡鸣（循环，batch 16 改为 SpritePilot `ambient/city-night` 采样 + 400 Hz 低通） | 设施存活期间的环境层与逐地图环境底噪 |
| `lappland_burst.ogg` / `lappland_burst_end.ogg` | 拉普兰德刃爆 / 收刃（batch 16 改为 Kenney Impact 采样） | `run_audio_1_2.gd` 的 `lappland_burst*` |
| `swing.ogg` | 近战挥砍（batch 16 改为 SpritePilot `combat/sword-swing` 采样） | 剑刃/星刃普攻 |

1.2 第一批 8 条音效全部为 44.1 kHz **单声道** OGG、原样复制仅重命名，SHA-256 与
`index.json` 官方值一致；逐文件许可、作者、来源页、修改说明见
[ASSET_LICENSES.md](ASSET_LICENSES.md)「1.2 第一批素材」。原候选中的
`error_002.ogg` / `switch_001.ogg` 为立体声，已替换为同系列单声道版本
`error_005.ogg` / `pepSound1.ogg`，保持与 1.1 音频口径一致。

1.2 第二批 30 条同样统一为 44.1 kHz 单声道 OGG（`libvorbis -q:a 4`）；索引里原本
是立体声的 13 条也在这一轮重编码成单声道，理由与第一批相同。逐文件的上游哈希与
仓库哈希见 [ASSET_LICENSES.md](ASSET_LICENSES.md)「1.2 第二批素材」。

1.2 第三批是 **6 条短乐句（jingle）**，取自同一个索引的 `music-jingles/`（Kenney
《Music Jingles》，CC0 1.0，共 85 条，本轮只用 6 条）。源文件是 44.1 kHz 立体声 OGG，
统一转 44.1 kHz 单声道 OGG（`libvorbis -q:a 4`），未裁剪、未变速。用途与选曲口径见
[AUDIO_1_2_JINGLES.md](AUDIO_1_2_JINGLES.md)，逐文件哈希见
[ASSET_LICENSES.md](ASSET_LICENSES.md)「1.2 第三批素材」。

运行时通过 `main.gd` 的 `SFX_PATHS` 查表加载；任何一个文件缺失都不会报错，
`setup_audio()` 会退回合成音，所以删掉素材也能跑。撤离状态机新增音效的 bus、优先级、
冷却与并发上限由 `core/extraction_feedback.gd` 统一登记；场景实体（设施 / 敌人 /
Boss / 门禁）的 30 条由 `core/entity_feedback.gd` 登记，两者都只作用于新增键，
不改写 1.1 旧音效参数。

## 背景音乐 · `assets/audio/bgm/`

来源：全部五条为 **Juhani Junkala《5 Action Chiptunes》**（CC0 1.0，
<https://opengameart.org/content/5-chiptunes-action>）里的真人作曲成品，batch 15 用无损源 WAV
重新母带（去直流 / 6 kHz 高频架式 −4 dB / 14 kHz 低通 / RMS 定值）后转 Ogg Vorbis q5，
**不含代码合成的乐章**。逐曲来源、源哈希、谱学断言见
[AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)；batch 13 的临时自制曲已作废。
全部在运行时设置 `AudioStreamOggVorbis.loop = true`，否则 OGG 播完会静音。

| 文件 | 原曲 | 场景 |
| --- | --- | --- |
| `title.ogg` | Title Screen | 主菜单与所有准备界面（`show_main_menu`） |
| `combat.ogg` | Level 1 | 对局中（`start_new_run`，挑战与常规模式） |
| `ending.ogg` | Ending | 结算页（`finish_run`） |
| `extraction.ogg` | Level 2 | 撤离对局探索层（`start_new_run` 中 `mode_id == "extraction"` 分流） |
| `extraction_hold.ogg` | Level 3 | 撤离守点与全局倒计时层（`beacon_complete` 事件切曲） |

| 文件 | 场景 |
| --- | --- |
| `title.ogg` | 主菜单与所有准备界面（`show_main_menu`） |
| `combat.ogg` | 对局中（`start_new_run`，挑战与常规模式） |
| `ending.ogg` | 结算页（`finish_run`） |
| `extraction.ogg` | 撤离对局探索层（`start_new_run` 中 `mode_id == "extraction"` 分流） |
| `extraction_hold.ogg` | 撤离守点与全局倒计时层（`beacon_complete` 事件切曲） |

## UI 贴图 · `assets/ui/`

来源：**Kenney — UI Pack 2.0**（CC0，<https://kenney.nl>）。贴图本身是灰白色的，
运行时用 `StyleBoxTexture.modulate_color` 染色，因此一套素材可以覆盖每个界面的
强调色（角色色、稀有度色、警示色）。

| 文件 | 用途 |
| --- | --- |
| `button_rectangle_depth_border.png` | 主按钮九宫格底（带下沉边，按下有实感） |
| `button_rectangle_border.png` | 次级按钮/返回按钮 |
| `button_rectangle_flat.png` | 预留：扁平强调按钮 |
| `arrow_back.png` | 返回按钮图标 |
| `arrow_next.png` | 预留：分页箭头 |
| `star.png` | 预留：评级星级 |
| `bar.png` | 预留：进度条底纹 |
| `extraction_fail.png` | WP11 第一批：撤离失败 / 受干扰图标（灰白底，运行时染红） |
| `extraction_success.png` | 撤离成功 / 信号就绪图标（灰白底，运行时染金） |
| `extraction_warning.png` | 撤离危险预警图标（灰白底，运行时染橙） |

九宫格边距取 14 px（横向）/ 8 px（纵向），素材原图 192×64。
三张 1.2 图标沿用「灰白底 + `StyleBoxTexture.modulate_color` 运行时染色」的做法，
不引入预着色版本，避免与暖金全局主题冲突；导入设置为无损、无 mipmap。
来源与逐文件 SHA-256 见 [ASSET_LICENSES.md](ASSET_LICENSES.md)。

## 特效贴图 · `assets/vfx/`（1.1 已接入，1.2 深挖复用）

19 个 PVFX Foundry 1.3.0 的 `strict/grid` 效果已由 `tools/pvfx_*.gd` 生成
`SpriteFrames`，经 `systems/vfx_library.gd` 供 `main.gd` 的 `_draw` 消费。
1.2 **未新增精灵表**，而是把 1.2 的 16 类事件重新映射到这 19 个既有 clip
（映射表 `core/extraction_feedback.gd`），例如信标启动 `arcane_cast`、
弱点暴露 `crit_hit`、精英出现 `lock_on_reticle`、撤离结算 `level_up` / `death_poof`。
来源、版本、CC0 适用范围与导入工具见
[VFX_RESOURCE_SELECTION_AND_INTEGRATION.md](VFX_RESOURCE_SELECTION_AND_INTEGRATION.md)。

## 角色动作表 · `art.gd`（程序生成，无外部素材）

七个可玩角色的小人都是运行时用 `Image.set_pixel` 画出来的，不使用任何图片文件。
每个角色一张 96×20 的图集，六帧 16×20：

| 帧 | 用途 | 触发条件 |
| --- | --- | --- |
| 0 / 1 | 待机（呼吸） | 默认，按 2.4 Hz 交替 |
| 2 | 攻击 | `hero_cast_time > 0`，每次普攻置为 `interval × 0.45` |
| 3 | 技能 | `hero_skill_time > 0`，各角色招牌技能触发时置 0.26–0.34 s |
| 4 | 受击 | `hero_hit_time > 0`，受伤置 0.28 s |
| 5 | 行走 | 摇杆推进时与帧 1 以 8 Hz 交替 |

帧的优先级是 **受击 > 技能 > 攻击 > 移动 > 待机**：被围住时如果还盖着攻击帧，
玩家看不出自己在掉血。

骨架统一（头 `x4-11 / y1-7`、躯干 `x3-12 / y8-17`、脚 `y18-19`），与塞梅尔维斯
一致；差异只放在配色、头饰和武器三处，所以七个人像同一套素材。相位体是唯一
例外：它没有实体脚，下半身是一段渐隐尾迹。

改配色请编辑 `art.gd` 顶部的 `HERO_LOOKS`，改形状改 `_hero_head` / `_hero_weapon`
里的 `match` 分支。`tests/probes/hero_sheet_preview.gd` 会把七张表放大拼成一张图，
改完先跑它看一眼。

## 没有采用的素材

资料库里的 **Crisp Pixel Free Theme**（木纹/金属面板主题，含 4 套缩放比例的
`.tres`）评估后没有接入。其美术资源为 **CC BY 4.0（需署名 Anipixels）**，
只有 GDScript 是 MIT；若采用必须补署名，不能按 CC0 处理（详见
[ASSET_LICENSES.md](ASSET_LICENSES.md)）。未采纳理由：

- 该主题是暖木色奇幻风（棕黄 + 深褐描边），与本作的深灰冷黑 + 暖金科幻底色冲突，
  整屏换肤会让人物的霓虹描边失去对比；
- 它的价值主要在 `panel.png` / `window.png` 这类大面板，而本作弹窗宽度在
  640×360 基准分辨率下只有 580 px，九宫格拉伸后木纹会明显重复；
- 结构性的东西（分组小标题、等级刻度尺、嵌入式分区）已经用 `StyleBoxFlat` +
  自制 `LevelPips` 实现，不需要引入额外主题依赖。

如果以后要换成像素面板风，建议先统一调色板（把木纹整体染色成 `#1b2436`），
再替换 `ui_button_style()` 的贴图来源，其余布局无需改动。

## 自制素材：1.2 美术终稿批次（batch 11）

`assets/art_1_2/` 里的两张 Boss 逐帧帧表（384×384）、两张墙顶盖（64×12）与撤离台地标（128×128）
全部由 `tools/art_1_2/gen_extra.py` 用 PIL 生成，无外部来源、无 AI 生成，随项目发布。
帧号与取帧规则见 [ART_1_2_BATCH11.md](ART_1_2_BATCH11.md)。
