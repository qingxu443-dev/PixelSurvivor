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
| Juhani Junkala — 5 Action Chiptunes | 是（5/5 首全部在发行包） | CC0 1.0 | 无（建议保留来源） | batch 15 起五条 BGM 全部回到本包原曲，见 [AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md) |
| Kenney Impact Sounds | 是（2 条采样，batch 16） | CC0 1.0 | 无 | 刃爆 `impactMining_000`、收刃 `impactMetal_medium_003` |
| Kenney RPG Audio | 部分（仅取 `knifeSlice` 等做对照，最终未采用） | CC0 1.0 | 无 | 亮度过高，不用于最终音效 |
| SpritePilot Sound Effects | 是（2 条采样，batch 16） | CC0 1.0 | 无（建议留链接） | 挥砍与城市夜晚底噪来源 |
| Kenney UI Pack 2.0 | 是 | CC0 1.0 | 无 | 灰白底运行时染色 |
| Kenney Music Jingles | 是 | CC0 1.0 | 无 | 6 条短乐句（1.2 第三批），见下节专表 |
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

## 1.2 第二批素材（WP11 第二批，2026-12-11）

来源与第一批相同：`open-game-sfx-index-main.zip`（索引代码 MIT / 音效本体 **CC0 1.0**）、
`5ActionChiptunesByJuhaniJunkala.zip`（Juhani Junkala Retro Game Music Pack，**CC0 1.0**）。
**本批不新增署名义务**，作者仍为 Kenney（<https://kenney.nl>）与 Juhani Junkala。

处理方式（与 1.1 / 1.2 第一批口径对齐）：

- 30 条音效统一为 **44.1 kHz 单声道 OGG**，从源解码后用 `libvorbis -q:a 4` 重编码，
  未重采样、未混音；体积 938 KB → 476 KB。
- `fac_alarm_trigger`、`foe_summoner_chant` 的源是 OGA WAV：前者裁到 **2.6 s**（尾部
  0.4 s 淡出，峰值 +1.9 dB 补偿），后者全长保留（峰值 +1.8 dB），再转单声道 OGG。
- 因为是重编码，仓库文件哈希与上游**不再相同**，所以下表同时记录上游哈希，
  便于逐条追溯"改的是哪一条、改成什么样"。

### 音效（30 条，`assets/audio/sfx/`）

| 仓库文件 | 原始文件 | 时长 | 上游 SHA-256（前 12） | 仓库 SHA-256（前 12） | 许可 | 来源页 |
|---|---|---|---|---|---|---|
| `fac_power_on.ogg` | `audio/digital-audio/powerUp4.ogg` | 0.56 s | `df6992456056` | `83f1f625ba4f` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `fac_power_off.ogg` | `audio/digital-audio/phaserDown2.ogg` | 0.32 s | `0eaadbbc5c25` | `4e303aa5c6aa` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `fac_valve_open.ogg` | `audio/sci-fi-sounds/thrusterFire_001.ogg` | 5.00 s | `924636edc923` | `9801b7d654c5` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `fac_valve_lock.ogg` | `audio/impact-sounds/impactMetal_heavy_003.ogg` | 0.21 s | `b0f2ba4dabde` | `87463ef8154d` | CC0-1.0 | https://kenney.nl/assets/impact-sounds |
| `fac_alarm_trigger.ogg` | `audio/oga-levelup-powerup/Alarm.wav` | 2.60 s | `2b12f753ad2d` | `e58a4a099fd5` | CC0-1.0 | OpenGameArt（索引分发，原页面未在索引内单列） |
| `fac_alarm_clear.ogg` | `audio/digital-audio/lowDown.ogg` | 0.80 s | `e0215fcfd8b9` | `cd7e9d348d98` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `fac_terminal_access.ogg` | `audio/interface-sounds/confirmation_002.ogg` | 0.56 s | `33b17a9a9a23` | `62156929ecfa` | CC0-1.0 | https://kenney.nl/assets/interface-sounds |
| `fac_terminal_denied.ogg` | `audio/interface-sounds/error_004.ogg` | 0.11 s | `0b574cea597d` | `e7dce89ee479` | CC0-1.0 | https://kenney.nl/assets/interface-sounds |
| `fac_jam_enter.ogg` | `audio/digital-audio/spaceTrash1.ogg` | 1.46 s | `8f702781627c` | `aba2aa696fb7` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `fac_jam_exit.ogg` | `audio/digital-audio/phaserUp3.ogg` | 0.55 s | `d6edcbde2c71` | `d2fbeb9a8756` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `fac_transfer_online.ogg` | `audio/sci-fi-sounds/forceField_001.ogg` | 0.97 s | `5574e69dd04e` | `b05d1f9d9e06` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `fac_transfer_lost.ogg` | `audio/sci-fi-sounds/forceField_004.ogg` | 0.95 s | `05609bb296cb` | `7aba1b8b48e0` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `foe_drone_approach.ogg` | `audio/sci-fi-sounds/spaceEngineSmall_002.ogg` | 5.00 s | `3d7da67ca2d2` | `136b0e725312` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `foe_drone_down.ogg` | `audio/sci-fi-sounds/explosionCrunch_001.ogg` | 1.36 s | `fdd04d6f0032` | `ad695cdebfa8` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `foe_jammer_cast.ogg` | `audio/digital-audio/spaceTrash3.ogg` | 1.56 s | `03fd29fd857c` | `f6027c6300e5` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `foe_bomber_arm.ogg` | `audio/interface-sounds/tick_001.ogg` | 0.05 s | `9d057b918024` | `20725f7bbf8d` | CC0-1.0 | https://kenney.nl/assets/interface-sounds |
| `foe_bomber_detonate.ogg` | `audio/sci-fi-sounds/lowFrequency_explosion_000.ogg` | 2.01 s | `3cb48d86dab6` | `4890f8e79c2a` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `foe_guard_step.ogg` | `audio/impact-sounds/footstep_concrete_003.ogg` | 0.11 s | `8b513c2f0316` | `89531c444735` | CC0-1.0 | https://kenney.nl/assets/impact-sounds |
| `foe_guard_plate.ogg` | `audio/impact-sounds/impactMetal_medium_001.ogg` | 0.16 s | `e8a9eaba7c4d` | `4a9b3cd0365e` | CC0-1.0 | https://kenney.nl/assets/impact-sounds |
| `foe_summoner_chant.ogg` | `audio/oga-levelup-powerup/Rise03.wav` | 1.56 s | `11e9c529952e` | `42a97bdb63e5` | CC0-1.0 | OpenGameArt（索引分发，原页面未在索引内单列） |
| `foe_looter_grab.ogg` | `audio/interface-sounds/drop_002.ogg` | 0.20 s | `4ac4d1cef7e9` | `74fb3892e890` | CC0-1.0 | https://kenney.nl/assets/interface-sounds |
| `boss_warden_enter.ogg` | `audio/sci-fi-sounds/lowFrequency_explosion_001.ogg` | 1.01 s | `cdda50600a49` | `f0144e68ef74` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `boss_warden_phase.ogg` | `audio/impact-sounds/impactBell_heavy_000.ogg` | 1.49 s | `94b8bb5f2d43` | `a5e830fe5c0d` | CC0-1.0 | https://kenney.nl/assets/impact-sounds |
| `boss_warden_weak.ogg` | `audio/interface-sounds/bong_001.ogg` | 0.13 s | `d21d0f0b7824` | `1d77aad5bb80` | CC0-1.0 | https://kenney.nl/assets/interface-sounds |
| `boss_overseer_enter.ogg` | `audio/sci-fi-sounds/computerNoise_001.ogg` | 5.00 s | `29b4842f6d8c` | `6448d964991a` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `boss_overseer_phase.ogg` | `audio/digital-audio/phaseJump4.ogg` | 0.47 s | `90e1c90b9da3` | `aa7b5976fbf4` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `boss_overseer_weak.ogg` | `audio/digital-audio/threeTone2.ogg` | 0.89 s | `124198c80ff2` | `2b93d121a3e9` | CC0-1.0 | https://kenney.nl/assets/digital-audio |
| `world_gate_open.ogg` | `audio/sci-fi-sounds/doorOpen_001.ogg` | 0.54 s | `8c204ca94eb7` | `0c189f4c616b` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `world_gate_close.ogg` | `audio/sci-fi-sounds/doorClose_001.ogg` | 0.53 s | `2153e83ff988` | `b879c50e10a1` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |
| `world_facility_hum.ogg` | `audio/sci-fi-sounds/engineCircular_003.ogg` | 5.00 s | `f592ec530438` | `9a99be6a819e` | CC0-1.0 | https://kenney.nl/assets/sci-fi-sounds |

### 背景音乐（2 首，`assets/audio/bgm/`）

| 仓库文件 | 原始文件 | 时长 | 上游 SHA-256（前 12） | 仓库 SHA-256（前 12） | 许可 | 来源页 |
|---|---|---|---|---|---|---|
| `extraction.ogg` | `Juhani Junkala [Retro Game Music Pack] Level 2.wav` | 72.80 s | `c782eccc0634` | `dc0a9c7d72e8` | CC0-1.0 | OpenGameArt — Juhani Junkala Retro Game Music Pack |
| `extraction_hold.ogg` | `Juhani Junkala [Retro Game Music Pack] Level 3.wav` | 81.90 s | `c30ae8521119` | `4d38cf0d7977` | CC0-1.0 | OpenGameArt — Juhani Junkala Retro Game Music Pack |

两首保留**立体声**（与既有 `title` / `combat` / `ending` 一致），`libvorbis -q:a 5`，
44.1 kHz；运行时不额外增益，沿用 `bgm_player.volume_db = -16.0`。

### 使用位置与当前状态

- 注册：`main.gd` 的 `SFX_PATHS`（25 → 55）、`BGM_PATHS`（3 → 5）；
  策略表在 `core/entity_feedback.gd`（30 条，含 `loop` 标记）。
- **已接线**：`extraction`（撤离对局探索层，`start_new_run` 分流）、
  `extraction_hold`（`beacon_complete` 起进入守点与倒计时层）。
- **未接线**：30 条实体音效只做到「资源完成 + 注册完成」，触发点要等 WP3（设施）
  与 WP4（敌人）的实体存在。按《资源补齐与美术交付验收标准》§10，这部分记为
  **延期待替换 / 集成未开始**，不得算作已交付。

### 批次与回滚

本批独立提交，回滚 `git revert <TS 第二批 SHA>`；二进制回退需同时删除上述
32 个 `.ogg` 与对应 `.import`，并把 `SFX_PATHS` / `BGM_PATHS` / `core/entity_feedback.gd`
一并回退，否则 `feedback_mapping_regression` 会因为键数不符而失败。

## 1.2 第三批素材（WP11 第三批：短乐句 jingle，2026-12-12）

来源：仍为 `open-game-sfx-index-main.zip` 内的 `audio/music-jingles/`，原始上游是
**Kenney《Music Jingles》**（<https://kenney.nl/assets/music-jingles>，**CC0 1.0**）。
**本批不新增署名义务**，作者仍为 Kenney；索引代码/文档的 MIT 不覆盖音效本体。

处理方式：源为 44.1 kHz **立体声** OGG，统一转 44.1 kHz **单声道** OGG
（`libvorbis -q:a 4`），未裁剪、未变速、未混音。因为重编码，仓库哈希与上游不同，
下表同时记录上游哈希以便逐条追溯。

| 仓库文件 | 原始文件 | 时长 | 用途 | 上游 SHA-256（前 12） | 仓库 SHA-256（前 12） | 许可 | 来源页 |
|---|---|---|---|---|---|---|---|
| `jingle_victory.ogg` | `music-jingles/jingles_NES00.ogg` | 1.76 s | 通关 / 撤离成功 | `1010c9b566d6` | `18cd3b5d0f5b` | CC0-1.0 | https://kenney.nl/assets/music-jingles |
| `jingle_defeat.ogg` | `music-jingles/jingles_SAX07.ogg` | 1.74 s | 阵亡 / 撤离失败 | `241c8570fbde` | `5e92ba7898c8` | CC0-1.0 | https://kenney.nl/assets/music-jingles |
| `jingle_boss_intro.ogg` | `music-jingles/jingles_STEEL07.ogg` | 1.58 s | 首领登场 | `206b5cb18870` | `cb5f1cbc0c1c` | CC0-1.0 | https://kenney.nl/assets/music-jingles |
| `jingle_unlock.ogg` | `music-jingles/jingles_PIZZI14.ogg` | 0.93 s | 节点 / 藏品解锁 | `b6c0e64f9e69` | `57750f189ab9` | CC0-1.0 | https://kenney.nl/assets/music-jingles |
| `jingle_levelup.ogg` | `music-jingles/jingles_PIZZI06.ogg` | 0.70 s | 升级三选一（batch 28 换掉原先的 NES13 芯片音） | `6389d8d473c7` | `2a26d197acd9` | CC0-1.0 | https://kenney.nl/assets/music-jingles |
| `jingle_chest.ogg` | `music-jingles/jingles_NES16.ogg` | 0.54 s | 开补给箱 | `f39a24acc1a4` | `8cb7df4b2a85` | CC0-1.0 | https://kenney.nl/assets/music-jingles |

### 使用位置与当前状态

- 表：`systems/jingle_1_2.gd`（6 条，含优先级、音量、时长、来源文件名）。
- 接线：`main.gd` 的 `_setup_jingles()` / `play_jingle()` / `_update_jingle()`，
  六个触发点均已接线（升级、开箱、解锁 ×2、首领登场、局终按成败分叉）。
- 独立 `AudioStreamPlayer` 走 **Music** 总线，播放时 BGM 压低 9 dB，不占一次性 SFX 池位。
- **已完成**：资源 + 注册 + 接线 + 回归（74 断言）。**未完成**：真机混音与听感确认。

### 批次与回滚

本批独立提交，回滚 `git revert <TS 第三批 SHA>`；二进制回退需同时删除 6 个
`jingle_*.ogg` 与 6 个 `.import`，并把 `systems/jingle_1_2.gd`、`main.gd` 的 jingle 段
与 `tests/jingles_1_2_regression.gd` 一并回退。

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

## 1.2 自制像素贴图（assets/art_1_2）

- 来源：本项目自制，`tools/art_1_2/gen_art.py` 用 PIL 逐像素绘制，无第三方素材、无 AI 生成。
- 许可：随项目发布，视同项目自有素材（CC0 口径），不含外部署名义务。
- 清单：2 套地面、2 套墙体、6 件道具、6 类设施、2 个 Boss 立绘；`_contact_sheet.png` 仅审阅用。
- 1.2 美术终稿批次（batch 11，由 `tools/art_1_2/gen_extra.py` 生成）：

| 文件 | 尺寸 | sha256（前 16 位） |
|---|---|---|
| `boss_furnace_overseer_sheet.png` | 384×384 | `1fcfd3e59d1b59cb` |
| `boss_warden_zero_ai_sheet.png` | 384×384 | `50ba5aa70ad53f0f` |
| `wall_cap_industrial.png` | 64×12 | `6c363c596880a2f7` |
| `wall_cap_city.png` | 64×12 | `77a8adc024061a7a` |
| `evac_pad.png` | 128×128 | `1eaf52b0ffc454b3` |

  同口径：自制、CC0、无外部署名义务；改图先改生成器（`gen_extra.py`）再重跑。
- 维护：改图先改生成器再重跑，不要手改 PNG，否则下次生成会把改动覆盖。

## 背景音乐：素材包原曲（batch 15 起）

五条 BGM 全部是 **Juhani Junkala《5 Action Chiptunes》**（CC0 1.0）里的真人作曲成品，
用无损源 WAV 重新母带、转 Ogg Vorbis q5；**不含任何代码合成的乐章**。
完整来源、母带链、谱学校验与逐曲哈希见
[AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)。

| 仓库文件 | 原曲 | 时长 | 仓库 SHA-256（前 12） | 许可 |
|---|---|---|---|---|
| `assets/audio/bgm/title.ogg` | Title Screen | 11.30 s | `a68b325f65a5` | CC0 1.0 |
| `assets/audio/bgm/combat.ogg` | Level 1 | 74.25 s | `61feaa066aea` | CC0 1.0 |
| `assets/audio/bgm/extraction.ogg` | Level 2 | 72.80 s | `73283ba98014` | CC0 1.0 |
| `assets/audio/bgm/extraction_hold.ogg` | Level 3 | 81.90 s | `4e7512ddd4a1` | CC0 1.0 |
| `assets/audio/bgm/ending.ogg` | Ending | 44.65 s | 未改动 | CC0 1.0 |

batch 13 那版四条自制曲**已作废并从发行包移除**（`gen_bgm.py` 的合成 BGM 段已删除），
旧哈希 `aad8b61091a0` / `9b675f76c139` / `6fbf26e29381` / `b98c37deb88f` 仅留档，
用于识别历史构建。

## 音效：素材包采样（batch 16 起）

batch 13–15 里这 4 条是代码合成的，batch 16 全部换成素材包真采样，只做裁剪/滤波/定值 RMS；
逐条处理参数与谱学断言见 [AUDIO_1_2_SFX_PACK.md](AUDIO_1_2_SFX_PACK.md)。

| 仓库文件 | 采样来源 | 时长 | 许可 |
|---|---|---|---|
| `assets/audio/sfx/world_facility_hum.ogg` | SpritePilot `ambient/city-night`（HP 38 / LP 400，尾部交叉淡化） | 12.97 s | CC0 1.0 |
| `assets/audio/sfx/lappland_burst.ogg` | Kenney Impact `impactMining_000`（截 0.55 s） | 0.56 s | CC0 1.0 |
| `assets/audio/sfx/lappland_burst_end.ogg` | Kenney Impact `impactMetal_medium_003`（LP 3.2 k） | 0.27 s | CC0 1.0 |
| `assets/audio/sfx/swing.ogg` | SpritePilot `combat/sword-swing`（取 0.12–0.28 s） | 0.18 s | CC0 1.0 |

复现：`python3 tools/audio_1_2/pack_sfx.py --src <素材库> --check`。
`tools/audio_1_2/gen_bgm.py`（batch 13 的合成器）已随本批删除，仓库里不再有合成音频的
生成代码；1.0 遗留的 `pickup.ogg` 100 ms 合成短音仍是唯一例外，见本文开头说明。

## 自制音频补充（batch 14：交战音效降噪 / 挥砍重制）

原始文件已归档到 `assets/audio/_source/pre_tame/`（只读留存），发行包里换成降噪版本；
`swing.ogg` 直接换成合成波形。全部为自制处理，不新增第三方素材与署名义务。

| 仓库文件 | 处理 | 仓库 SHA-256（前 12） |
| --- | --- | --- |
| `assets/audio/sfx/shot_mage.ogg` | 低通 6k + 削 3.2k/5.2k + RMS -16 dB | `d673fd15e09d` |
| `assets/audio/sfx/shot_smg.ogg` | 低通 4.5k + 削 3.2k/5.2k + RMS -16 dB | `f8698137a89f` |
| `assets/audio/sfx/shot_rail.ogg` | 低通 5k + 削 3.4k/5.6k + RMS -17 dB | `f5dca2845f6b` |
| `assets/audio/sfx/explode.ogg` | 低通 6k + 削 3k/5.2k + RMS -17 dB | `b954df4c711b` |
| `assets/audio/sfx/level.ogg` | 低通 6k + 削 3.2k/5.2k + RMS -18 dB | `529e4b7fbf03` |
| `assets/audio/sfx/pickup.ogg` | 低通 7k + 削 3.2k + RMS -17 dB | `a30b23d9fd85` |
| `assets/audio/sfx/swing.ogg` | 合成（1.4k→0.6k 暗扫频，0.16 s） | `83d2abb8975e` |

复现：`python3 tools/audio_1_2/tame_sfx.py`（含 `--check` 阈值断言）。判定依据见
[AUDIO_1_2_SFX_TAME.md](AUDIO_1_2_SFX_TAME.md)。

