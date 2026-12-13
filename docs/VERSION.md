# 1.2 版本状态（唯一口径）

Last updated: 2026-12-13（batch 28）

这份文档是 1.2 分支状态的唯一口径：仓库里其他文档如果与本文冲突，以本文为准。
本文不记录具体 run 号与提交 SHA（会漂），只记录“哪些门禁存在、哪些结论由 Actions 决定”。

## 一、当前版本是什么

| 项 | 值 |
| --- | --- |
| 版本 | 1.2（开发中，未发 Release） |
| 分支 | `dev/1.2` |
| 引擎 | Godot 4.7.2（`config/features` 已按 4.7 写） |
| 构建 | 桌面 Windows / Linux；Android Debug（arm64 + armeabi-v7a） |
| 逻辑分辨率 | 640×360，`stretch=canvas_items` + `expand` |
| 存档 | `user://profile.json`，原子写 + 临时路径校验 |

## 二、状态表

| 维度 | 状态 |
| --- | --- |
| 模块（九角色×3 战术） | **不做**（已裁决） |
| 角色 | 9 名可玩角色；塞梅尔维斯 / 佩施塔 / 拉普兰德 / 轨道狙击手 4 名 1.2 新角色已完成基础重设计与进化 |
| 进化解锁 | 佩施塔 12 个、拉普兰德 12 个，均走真实获取链路（升级三选一 / 挑战奖励 / 基地解锁），不是测试构造 |
| 关卡 | 4 张地图（含失控城区）+ 11 关逐挑战段落 |
| 模式 | 生存 / 撤离 / 挑战 / 无尽 / 日常 / 基地 / 图鉴 / 设置 |
| 音频 | 五条 CC0 原曲 BGM（batch 26 二次降噪母带）；11 关逐挑战段落（不升调）；新角色/设施/敌人音效；升级乐句 batch 28 换为 PIZZI06；环境声改为仅 `LoopAmbience` 按距离触发；`tests/audio_spectrum_audit.py` 守住刺耳度 |
| 美术 | 72 张自绘像素图（Boss / 六类设施四态 / 城区 / 22 图标）+ batch 11 帧表与地标 |
| 本地全量套件 | **88 个 GDScript 套件**（`for f in tests/*.gd` 全跑） |
| 专项门禁 | `hero-r9-gaps-tests.yml` 8 套件；**`batch28-ui-audio.yml` 4 套件 + 频谱审计**（HUD 布局 / 触屏滚动 / 长正文高度 / 升级音与降噪）；`audio-1-2-tests.yml` 4 套件；`presentation-1-2-check.yml` 5 套件；`audio-spectrum-1-2.yml` 1 项频谱审计；`art-land-1-2.yml` 资源落地；**`batch27-events.yml` 3 套件**（撤离事件池 / 事件场景接线 / 成就档案回归；batch 27 起新套件单独成门禁，主门禁不再逐批膨胀） |
| CI 结论 | 以 Actions 为准，本文不锁 run 号；batch 26 记录见 `docs/CI_BATCH_26.md`，batch 27 记录见 `docs/CI_BATCH_27.md`，batch 28 记录见 `docs/CI_BATCH_28.md`；APK 取最近一次全绿运行的 `PixelSurvivor-1.2-Android-debug` artifact |

## 三、1.2 新增内容索引

| 章节 | 内容 | 代码位置 |
| --- | --- | --- |
| §20.4 | 撤离随机事件池（5 条，按种子抽 2–3 个） | `systems/extraction_events_1_2.gd` + `data/content_catalog.gd::EXTRACTION_EVENTS` |
| §11.2 | 局内地图浮层（终端/撤离台/设施/事件、未探索遮罩） | `main.gd::_draw_map_overlay` |
| §34 | 撤离规则说明、闪光强度、屏幕震动开关 | `main.gd`（设置页） |
| §93.4 | 暂停/结算显示本局种子，事件序列写 `dev_events` | `main.gd` |
| §10 | 最高单局回收 + 战区档案 | `systems/war_archive.gd` |
| §9.2 | 3 项隐藏成就 | `systems/achievements_1_2.gd` |
| §20.4 设施断电 | 4 秒抢修、超时恢复、不消耗次数 | `systems/facility_sites_1_2.gd` |

## 四、batch 28（HUD 与音频）

| 项 | 位置 |
| --- | --- |
| 右上角一列 HUD | `systems/hud_layout_1_2.gd` + `main.gd::draw_hud` |
| 暂停/地图按钮避让 | `main.gd::apply_touch_layout` |
| 长正文可滚动 + 触屏拖动 | `main.gd::_fit_info_scroll` + `systems/touch_scroll_1_2.gd` |
| 升级乐句 | `assets/audio/sfx/jingle_levelup.ogg`（PIZZI06）+ `systems/jingle_1_2.gd` |
| 降噪音效 17 条 | `tools/audio_1_2/tame_sfx.py` |

## 五、仍需真机完成

1. Android 真机 P0-01 与 P16–P28（见 `docs/ANDROID_ACCEPTANCE_1_2_R9.md`）。
2. 实机平衡数据回填（`BALANCE_VERIFIED` 仍为 false，DPS/击杀时间表见 `docs/AUDIT_1_2_BATCH25.md`）。
3. Release keystore（1.2 Release APK 需要）。
