# 版本说明

Last updated: 2026-12-13（batch 28）

本文是**唯一权威版本口径**：版本号、引擎版本、分支、门禁覆盖、CI 结论、验收状态都只在这里写一次。
其他文档一律引用本文，不再各自维护一套数字；历史批次文档里出现的旧数字是**当时快照**，不作为当前口径。

## 1.2 当前口径

| 项 | 值 |
|---|---|
| 版本号 / 代码 | **1.2 / 3**（`export_presets.cfg`；测试有版本断言） |
| 引擎 | **Godot 4.7.2.stable**（CI `setup-godot@v2` 固定，本地复验一致） |
| 分支 | `dev/1.2`（远端已存在；未合 `main`） |
| 当前提交 | 以 `git rev-parse dev/1.2` 为准；本文**不锁具体 SHA**（审计快照写在各批次 `AUDIT_*` / `CI_BATCH_*` 文档） |
| 本地全量套件 | **88 个 GDScript 套件**（`for f in tests/*.gd` 全跑） |
| 主门禁 | `godot-validation.yml`：**62 个显式套件步骤** + 内容/主题/VFX 探针 + **5 项 Python 静态审计**（source / regression / gdscript_sanity / upgrade / asset_integrity）；另有 Android debug APK 导出 job |
| 专项门禁 | `hero-r9-gaps-tests.yml` 8 套件；**`batch28-ui-audio.yml` 4 套件 + 频谱审计**（HUD 布局 / 触屏滚动 / 长正文高度 / 升级音与降噪）；`audio-1-2-tests.yml` 4 套件；`presentation-1-2-check.yml` 5 套件；`audio-spectrum-1-2.yml` 1 项频谱审计；`art-land-1-2.yml` 资源落地；**`batch27-events.yml` 3 套件**（撤离事件池 / 事件场景接线 / 成就档案回归；batch 27 起新套件单独成门禁，主门禁不再逐批膨胀） |
| CI 结论 | 以 Actions 为准，本文不锁 run 号；batch 26 记录见 `docs/CI_BATCH_26.md`，batch 27 记录见 `docs/CI_BATCH_27.md`，batch 28 记录见 `docs/CI_BATCH_28.md`；APK 取最近一次全绿运行的 `PixelSurvivor-1.2-Android-debug` artifact |
| 状态 | **候选版本 待验收** |
| 未完成（阻塞发版） | Android 真机验收（含音频与新角色听感，见 `ANDROID_ACCEPTANCE_1_2_R9.md`）；实机平衡 `BALANCE_VERIFIED=false`；Release keystore Secrets |
| 发布状态 | 未发布、未合 `main`；`android-release.yml` 缺 Secrets 会明确失败（设计如此） |

## 文档分工

| 文档 | 只负责 |
|---|---|
| `VERSION.md`（本文） | 版本号、提交、门禁覆盖、CI 结论、验收状态 |
| `CHECKLIST_1_2_STATUS.md` | 1.2 剩余项与逐项状态 |
| `DEV_1_2_DELIVERY_REPORT.md` | 已交付内容与逐批实现说明 |
| `ANDROID_ACCEPTANCE_1_2_R9.md` | 真机验收步骤与判定标准 |
| `AUDIT_1_2_BATCH25.md` / `AUDIT_1_2_BATCH26.md` / `AUDIT_1_2_BATCH27.md` / `AUDIT_1_2_BATCH28.md` | 各批次审计证据与结论 |
| `AUDIO_1_2_*.md`、`ART_1_2_*.md`、`CI_BATCH_*.md` | 资产来源、母带、门禁细节与 CI 记录 |

## 已发布基线：1.1（历史，不作 1.2 口径）

| 项 | 值 |
|---|---|
| 版本 | 1.1 / code 2 |
| 分支 / 提交 | `dev/1.0`，测试源码 `b6f5240` |
| 门禁 | 27 个 Godot 套件 + 主题审计探针 + 5 项静态审计（Godot job 38 步骤） |
| CI | [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) `success`（2026-12-11） |
| Android | [debug APK](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)，version 1.1 / code 2 |

## 分支状态

| 分支 | 说明 |
|---|---|
| `dev/1.2` | 1.2 全部改动（WP0–WP11 + 美术/音频批次）；门禁覆盖见上表；未合 `main` |
| `dev/1.0` | 1.1 发布基线，停在 1.1 |
| `main` | 停在 1.0 发布状态（`57776f1`）；与 `dev/1.0` 是分叉关系，发布时须显式同步 |

## 1.0 → 1.1 变更摘要（历史）

| 领域 | 1.1 变更 |
|---|---|
| 音频 | 三总线音频管理、静音记忆、节流、并发与优先级、淡入淡出、设置持久化；独立 UI 音量 |
| UI | 暖金派生主题设为全局默认；角色图鉴重做；卡高自适应 |
| 素材 | 17 音效 + 3 BGM + 7 UI 贴图接入，缺失静默降级；来源与授权入档 |
| 平衡 | 塞梅尔维斯两轮加强；引力使控制转伤害；难度倍率未动 |
| 动画 | 七角色各六帧动作表（待机/呼吸/攻击/技能/受击/行走） |
| 文本 | `data/skill_text.gd` 单一文案源，42 分支 × 0–9 级与实现对齐 |
| CI | 引擎 4.4.1 → 4.7.2；27 套件 + 主题探针 + 5 静态审计；debug APK 签名与 Manifest 校验 |

## 1.1 → 1.2 已交付（`dev/1.2`）

| 领域 | 内容 |
|---|---|
| 数据契约 | `core/run_context.gd`、`core/reward_snapshot.gd`（`run_id + reward_id` 复合去重）、`core/challenge_definition.gd`、`core/extraction_rules.gd` |
| 地图 | `systems/map_chunks.gd`、`map_generator.gd`（固定种子 + 生成后验证）、`map_navigation.gd`（语义网格 BFS） |
| 撤离 | `systems/mission_graph.gd`、`extraction_flow.gd`（六阶段 + 幂等结算）、`encounter_director.gd`（精英与 Boss 阶段） |
| 角色 | `core/hero_spec_1_2.gd`（佩施塔 6 分支 / 18 节点 / 12 互斥进化 + 唯一伙伴三形态；拉普兰德无封顶成长 + 四刃集火）、`core/challenge_framework.gd` |
| 音频 | 五条 CC0 原曲 BGM（batch 26 二次降噪母带，`tools/audio_1_2/tame_bgm.py`）；11 关逐挑战段落（不升调）；新角色/设施/敌人音效；环境声改为仅 `LoopAmbience` 按距离触发；升级乐句 batch 28 换为 PIZZI06；`tests/audio_spectrum_audit.py` 守住刺耳度 |
| 美术 | 72 张自绘像素图（Boss / 六类设施四态 / 城区 / 22 图标）+ batch 11 帧表与地标 |
| 测试 | 本地 88 套件；主门禁 62 套件 + 5 项静态审计；专项门禁见上表 |

## 口径约定

1. 版本号、提交、门禁数字只以本文为准；历史文档里的旧数字不再维护。
2. `source-recovered / statically audited / headless green` ≠ `Android-exported / real-device tested / release-ready`。
3. 改版本号须同步 `export_presets.cfg` 的 `version/*` 与本文。
