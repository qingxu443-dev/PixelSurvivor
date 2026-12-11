# 素材来源与许可

本仓库的音频与 UI 贴图来自公开发布的 CC0（公有领域）素材包，可以商用、
可以修改、无需署名；例外是 `pickup.ogg`，它是为了"清脆有力短促"的听感
用代码合成的 100 ms 单声道 OGG（无外部依赖）。下面按用途列出实际接入的
文件和对应来源。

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

运行时通过 `main.gd` 的 `SFX_PATHS` 查表加载；任何一个文件缺失都不会报错，
`setup_audio()` 会退回合成音，所以删掉素材也能跑。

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

九宫格边距取 14 px（横向）/ 8 px（纵向），素材原图 192×64。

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
`.tres`）评估后没有接入：

- 该主题是暖木色奇幻风（棕黄 + 深褐描边），与本作的深蓝/青色太空底色直接冲突，
  整屏换肤会让人物的霓虹描边失去对比；
- 它的价值主要在 `panel.png` / `window.png` 这类大面板，而本作弹窗宽度在
  640×360 基准分辨率下只有 580 px，九宫格拉伸后木纹会明显重复；
- 结构性的东西（分组小标题、等级刻度尺、嵌入式分区）已经用 `StyleBoxFlat` +
  自制 `LevelPips` 实现，不需要引入额外主题依赖。

如果以后要换成像素面板风，建议先统一调色板（把木纹整体染色成 `#1b2436`），
再替换 `ui_button_style()` 的贴图来源，其余布局无需改动。
