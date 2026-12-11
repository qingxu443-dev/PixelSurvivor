# 第三方资源授权清单

本文件按 1.1 预案第五节要求，逐项记录实际进入仓库的第三方资源：名称、作者、来源、
下载信息、许可、实际采用的文件与修改说明。原则：只登记实际引用的文件；未采用的
素材不进入发行包。原包归档在 `assets/ui/_source/`，只读留存，不覆盖、不再分发。

> **授权口径总览（2026-12-11 修订）**：本仓库并非「全部 CC0、无需署名」。
> Pixel UI Sci-Fi Free 是 **CC BY 4.0，必须署名**；Crisp Pixel Free Theme 的美术
> 资源同样为 **CC BY 4.0**（此前误记为「免费版，允许使用与修改」，已更正）。
> 其余音频 / UI / 特效资源按各自条款执行，见下节与各专表。
> 特效（PVFX）来源与版本记录在
> [VFX_RESOURCE_SELECTION_AND_INTEGRATION.md](VFX_RESOURCE_SELECTION_AND_INTEGRATION.md)，
> 不在 `ASSET_SOURCES.md`（此前存在悬空引用，已更正）。

## 授权口径速查

| 资源包 | 进入发行包 | 许可 | 署名义务 | 说明 |
|---|---|---|---|---|
| Pixel UI Sci-Fi Free 1.0.2 | 是 | CC BY 4.0 | **必须** | 暖金派生主题，署名行见下 |
| Open Game SFX Index | 是 | 音效本体 CC0 1.0；索引代码/文档 MIT | 无（建议保留来源） | MIT 只覆盖索引代码，不覆盖音效 |
| Juhani Junkala — 5 Action Chiptunes | 是 | CC0 1.0 | 无 | 5 首 WAV，已接入 3 首 |
| Kenney UI Pack 2.0 | 是 | CC0 1.0 | 无 | 灰白底运行时染色 |
| PVFX Foundry 1.3.0 | 是 | **限定范围 CC0** | 无（pixelfx 工具为 MIT，仅作 credit） | 只覆盖指定文件，不含 VFX Studio 软件与效果程序源码 |
| Crisp Pixel Free Theme | **否** | 美术 CC BY 4.0 / GDScript MIT | 若采用则必须 | 风格冲突，未采纳 |

## Pixel UI Sci-Fi Free（已接入，基础主题）

| 项目 | 内容 |
|---|---|
| 资源名 | Pixel UI Sci-Fi Free 1.0.2 |
| 作者 | heyheythere（https://heyheythere.itch.io） |
| 来源页 | https://heyheythere.itch.io/pixel-ui-scifi-free |
| Godot Asset Library | Pixel UI Sci-Fi Free |
| 下载日期 | 2026-12-11 |
| 归档文件 | `assets/ui/_source/pixel-ui-scifi-free-1.0.2.zip` |
| 许可 | CC BY 4.0（Creative Commons Attribution 4.0 International） |
| 许可原文 | `addons/pixel_ui_scifi/LICENSE.txt`（随包保留完整法律文本） |
| 署名要求 | **是**，见下方署名行；必须在游戏 credits 或文件旁保留 |
| 商业使用 | 允许（含修改与再发布，署名前提下） |
| 原始素材再分发 | 完整包（Pixel UI Sci-Fi）单独授权，本仓库只含免费版且仅分发实际使用文件 |

**必须保留的署名行**（已写入 `main.gd` 音频段注释与本节；**游戏内暂无独立 credits
页面，正式发布前须补上可见署名入口**）：

> Pixel UI Sci-Fi Free by heyheythere - https://heyheythere.itch.io/pixel-ui-scifi-free - CC BY 4.0

### 采用方式与修改说明

预案第十一节决定"借用基础，不照搬成品"：默认青色霓虹不适配本作深色科幻像素风，
因此只借用通用控件的结构与九宫格，整体重染为暖金配色。

- **原始副本**：`addons/pixel_ui_scifi/` 完整保留（README.md、LICENSE.txt、font、
  icons、bars、cyan 主题），作为可追溯来源。
- **派生主题**：`addons/pixel_ui_scifi/themes/pixel_survivor_gold.tres` 与
  `addons/pixel_ui_scifi/themes/gold/*.png` 是由 cyan 版**修改而来**：
  - 逐色重染：青色强调 `#40d0ec` → 暖金 `#ffc430`，边框 `#207092` → `#a86c22`，
    深底 `#08121e` → `#141820`；九宫格边距、纹理尺寸、控件状态机保持不变。
  - 字体/图标颜色同步由青转金（在 `.tres` 的 `Color` 常量中修改）。
  - 依据 CC BY 4.0 第 3(a)(1)(B) 条，已标注"修改自原作"。
- **职责划分**：外部主题只覆盖 Button / Panel / 滚动条 / 滑块 / 进度条 / Tooltip /
  Popup 等通用控件；血条、经验条、战斗 HUD、角色卡、藏品稀有度、挑战标识仍由本作
  自绘（`art.gd` / `main.gd`），不由外部素材决定风格。
- **全局接入（1.1 阶段3）**：派生主题 `project_global.tres` 已设为 `project.godot`
  的 `gui/theme/custom` 全局默认主题。它保留暖金九宫格/颜色，但**移除了 ASCII-only
  像素字体**（否则中文界面变方块），中文交给系统默认字体；既有页面的显式
  StyleBox/font override 仍优先，已重做的图鉴等页面不被覆盖。`theme_audit` 校验
  暖金配色、九宫格、全局主题 CJK 安全与配置指向。视觉规范见 `docs/UI_VISUAL_SPEC.md`。
- **三张隔离样板**：主菜单 / 战斗 HUD / 升级选择见 `theme_showcase`（仅英文展示原
  字体质感，不代表正式页面）。

## 1.2 第一批素材（WP11，2026-12-11）

来源包：`open-game-sfx-index-main.zip`（Open Game SFX Index，索引代码 MIT /
音效本体 **CC0 1.0**）与 `kenney_ui-pack.zip`（Kenney UI Pack 2.0，**CC0 1.0**）。
资料库个人空间为唯一原始来源；本地校验副本在 `.cache/library_zip_check/`（不进仓库）。
作者/来源：**Kenney**（<https://kenney.nl>），经 Open Game SFX Index 索引分发。

### 音效（8 条，`assets/audio/sfx/`）

全部为 **44.1 kHz 单声道 OGG Vorbis**，与 1.1 音频口径一致；**原样复制、仅重命名**，
未转码、未重采样、未混音。SHA-256 与索引 `index.json` 内记录的官方值逐条比对一致。

| 仓库文件 | 原始文件 | 时长 | 许可 | 来源页 | SHA-256（前 12 位） |
|---|---|---|---|---|---|
| `extraction_beacon_start.ogg` | `audio/sci-fi-sounds/forceField_000.ogg` | 0.954 s | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds | `c2916f2a062c…` |
| `extraction_beacon_interrupt.ogg` | `audio/interface-sounds/error_005.ogg` | 0.500 s | CC0-1.0 | https://kenney.nl/assets/interface-sounds | `3f75b11df5b0…` |
| `extraction_countdown_warn.ogg` | `audio/digital-audio/highUp.ogg` | 0.549 s | CC0-1.0 | https://kenney.nl/assets/digital-audio | `cbc1c3c7ccf5…` |
| `extraction_countdown_tick.ogg` | `audio/interface-sounds/bong_001.ogg` | 0.123 s | CC0-1.0 | https://kenney.nl/assets/interface-sounds | `d21d0f0b7824…` |
| `extraction_success.ogg` | `audio/interface-sounds/confirmation_001.ogg` | 0.290 s | CC0-1.0 | https://kenney.nl/assets/interface-sounds | `063564703b60…` |
| `extraction_fail.ogg` | `audio/digital-audio/lowDown.ogg` | 0.784 s | CC0-1.0 | https://kenney.nl/assets/digital-audio | `e0215fcfd8b9…` |
| `extraction_signal_ready.ogg` | `audio/digital-audio/pepSound1.ogg` | 0.522 s | CC0-1.0 | https://kenney.nl/assets/digital-audio | `f2f44effce08…` |
| `extraction_elite.ogg` | `audio/digital-audio/powerUp1.ogg` | 1.202 s | CC0-1.0 | https://kenney.nl/assets/digital-audio | `8c361b624b56…` |

**实际使用位置**：`main.gd` 的 `SFX_PATHS`（8 个 `extraction_*` 键）与
`core/extraction_feedback.gd` 的 16 条事件映射。音频策略（bus、优先级、冷却、
并发上限）由 `ExtractionFeedback.audio_registration()` 统一登记进
`_register_audio_throttles()`，**只作用于新增键**，不改写 1.1 旧音效参数。
资源缺失时 `setup_audio()` 的既有合成音兜底与 `FALLBACK_SFX = "ui_click"` 共同保证
不会静默失败。关键预警在映射表里同时带文本标签与危险等级，不是纯声音提示。

### UI 图标（3 张，`assets/ui/`）

沿用 1.1 的「灰白底 + 运行时染色」做法，避免把 Kenney 预着色版本塞进暖金主题。

| 仓库文件 | 原始文件 | 许可 | SHA-256 |
|---|---|---|---|
| `extraction_fail.png` | `PNG/Grey/Default/icon_cross.png` | CC0-1.0 | `37ac947fa3871df803773f2d006d50ba456167cfc76a167963d4d1f67ebcf9c6` |
| `extraction_success.png` | `PNG/Grey/Default/icon_checkmark.png` | CC0-1.0 | `bcc81a549873637299ce71085948339e17f4faac927a319fe68bf3c2dc9dde15` |
| `extraction_warning.png` | `PNG/Grey/Default/icon_outline_cross.png` | CC0-1.0 | `36db4cf4cc72db2d02fdae505aa743ca24b65c6e9196a3148473dbd0a13a5dbe` |

修改说明：**原样复制、仅重命名**；导入设置由 Godot 4.7.2 生成，
`compress/mode=0`（无损）与 `mipmaps/generate=false` 经
`tests/feedback_mapping_regression.gd` 与 `tests/asset_integrity_audit.py` 双重校验。

### 既有特效的深挖（无新增文件）

1.2 事件**复用 1.1 已接入的 19 个 PVFX `strict/grid` clip**（`systems/vfx_library.gd`），
不新增精灵表、不复制框架：信标启动 `arcane_cast`、弱点暴露 `crit_hit`、
精英出现 `lock_on_reticle`、撤离结算 `level_up` / `death_poof` 等。
映射完整性由 `tests/feedback_mapping_regression.gd` 校验 `VfxLibrary.ids()`。

### 批次与回滚

本批为**第一批**，独立提交，回滚方式为 `git revert <WP11 SHA>`（会同时移除
`SFX_PATHS` 新键、映射表与 `main.gd` 登记代码；删除上述 11 个二进制文件即可）。
后续批次按同一模板登记，不得跳过来源 / 许可 / 作者 / 修改 / 使用位置五项。

## Crisp Pixel Free Theme（评估后未采纳，未进入发行包）

| 项目 | 内容 |
|---|---|
| 资源名 | Crisp Pixel Free Theme 1.0 |
| 作者 | Anipixels（原包 `LICENSE.txt` / `README.md`） |
| 归档位置 | 资料库 `crisp-pixel-free-theme-main.zip`（未导入本项目） |
| 许可 | **美术资源（PNG / `.tres` / `.tscn`）为 CC BY 4.0，必须署名「Crisp Pixel Free Theme by Anipixels」；GDScript 为 MIT**。此前记为「免费版，允许使用与修改」，遗漏署名义务，已更正 |
| 采纳情况 | **未采纳**：暖木色奇幻风（`#e0b574` 橡木棕 / `#8c4a30` 深褐）与本作深灰冷黑 + 暖金科幻风冲突；大面板九宫格在 640×360 基准分辨率下木纹重复明显 |
| 发行包影响 | 无任何文件进入本项目，不增加发布包体积；评估理由详见 [ASSET_SOURCES.md](ASSET_SOURCES.md) 的"没有采用的素材" |

按"未采用的素材不进入发行包"原则，本包只做评估记录，不导入贴图、不随版本分发。
1.2 若确需引入，须先取得用户对风格与署名义务的明确批准（预案 35.2 / 42.2）。

## 其他素材授权

音效、BGM、Kenney UI 零件的来源与逐文件清单见
[ASSET_SOURCES.md](ASSET_SOURCES.md)；PVFX 特效来源、版本与 CC0 适用范围见
[VFX_RESOURCE_SELECTION_AND_INTEGRATION.md](VFX_RESOURCE_SELECTION_AND_INTEGRATION.md)。
统一口径：A-01 / A-02 / U-01 来源页标示 CC0；U-02 已弃用；**像素 UI Sci-Fi 与
Crisp 均为 CC BY 4.0，需署名**，不可笼统写作「全部 CC0」。
