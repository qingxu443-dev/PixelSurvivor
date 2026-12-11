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

1.2 第一批 8 条音效全部为 44.1 kHz **单声道** OGG、原样复制仅重命名，SHA-256 与
`index.json` 官方值一致；逐文件许可、作者、来源页、修改说明见
[ASSET_LICENSES.md](ASSET_LICENSES.md)「1.2 第一批素材」。原候选中的
`error_002.ogg` / `switch_001.ogg` 为立体声，已替换为同系列单声道版本
`error_005.ogg` / `pepSound1.ogg`，保持与 1.1 音频口径一致。

运行时通过 `main.gd` 的 `SFX_PATHS` 查表加载；任何一个文件缺失都不会报错，
`setup_audio()` 会退回合成音，所以删掉素材也能跑。新增音效的 bus、优先级、
冷却与并发上限由 `core/extraction_feedback.gd` 统一登记，且只作用于新增键，
不改写 1.1 旧音效参数。

## 背景音乐 · `assets/audio/bgm/`

来源：**Juhani Junkala — Retro Game Music Pack**（CC0）。已统一转为 OGG 并在运行时
设置 `AudioStreamOggVorbis.loop = true`，否则 OGG 播完 30 秒会静音。

| 文件 | 场景 |
| --- | --- |
| `title.ogg` | 主菜单与所有准备界面（`show_main_menu`） |
| `combat.ogg` | 对局中（`start_new_run`） |
| `ending.ogg` | 结算页（`finish_run`） |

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
