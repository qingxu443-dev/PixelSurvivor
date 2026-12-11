# 第三方资源授权清单

本文件按 1.1 预案第五节要求，逐项记录实际进入仓库的第三方资源：名称、作者、来源、
下载信息、许可、实际采用的文件与修改说明。原则：只登记实际引用的文件；未采用的
素材不进入发行包。原包归档在 `assets/ui/_source/`，只读留存，不覆盖、不再分发。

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

**必须保留的署名行**（已写入游戏 credits 与本节）：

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
- **接入状态**：主题已导入并通过 `theme_audit`（暖金调色板、九宫格、字体、无资源
  错误），三张样板页（主菜单 / 战斗 HUD / 升级选择）见 `theme_showcase`。
  按预案"先样板、用户确认后再推广"，主题**尚未**设为全项目默认 Theme，正式 UI
  暂不改动。

## 其他素材授权

音效、BGM、特效、Kenney UI 零件的来源与许可见 [ASSET_SOURCES.md](ASSET_SOURCES.md)。
统一口径：A-01 / A-02 / U-01 来源页标示 CC0；U-02 已弃用（理由见前述文档的
"没有采用的素材"一节）。
