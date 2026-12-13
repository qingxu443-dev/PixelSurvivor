# 版本说明

Last updated: 2026-12-13

本文是当前版本的**唯一权威版本信息源**：版本号、引擎版本、分支/commit、CI 门禁与验收结论都以这里为准。
其他文档引用版本信息时应指向本文，避免各处数字不一致。

## 当前开发版本（1.2）

| 项 | 值 | 依据 |
|---|---|---|
| 版本号 / 代码 | **1.2 / 3** | `export_presets.cfg`（`version/name="1.2"`、`version/code=3`）；`tests/*` 有版本断言 |
| 开发分支 | `dev/1.2`（从 `dev/1.0` @ `1eee928` 拉出） | **已在远端**；HEAD 以 `git rev-parse dev/1.2` 为准 |
| CI 门禁 | `.github/workflows/godot-validation.yml` | Godot job **68 个测试脚本** + 5 项 Python 静态审计；角色专项 `hero-r9-gaps-tests.yml`（9 个套件，含 batch 25 的获取链路 / 战斗边界 / 平衡矩阵）；表现层另有 `presentation-1-2-check.yml`，美术落地 `art-land-1-2.yml`，音频专项 `audio-1-2-tests.yml`（4 个套件，含 jingle 回归）。仓库本地共 **83 个** GDScript 套件 |
| 状态 | **候选版本 待验收** | 自动化全绿；Android 真机验收、实机平衡（`BALANCE_VERIFIED=false`）、Release 签名未做 |
| 发布 | 未发布、未合 `main` | `android-release.yml` 缺 keystore Secrets 会直接失败（设计如此） |

> batch 25：新增 `tests/hero_acquisition_1_2.gd`、`tests/combat_boundary_1_2.gd`、`tests/balance_matrix_1_2.gd`，
> 并把「真实获取链路」写入正式验收标准；审计结论见 `docs/AUDIT_1_2_BATCH25.md`。
>
> 1.2 音频已收口：音效 / 循环底噪 / 逐挑战 BGM / 短乐句 jingle 全部入库并接线，说明见
> `docs/AUDIO_1_2_JINGLES.md`。1.2 未完成项与证据见 `docs/CHECKLIST_1_2_STATUS.md`、`docs/DEV_1_2_DELIVERY_REPORT.md`；
> 本文下面的「当前版本」一节描述的是**已发布的 1.1 基线**，不要拿它当 1.2 的口径。

## 当前版本

| 项 | 值 | 依据 |
|---|---|---|
| 版本号 | **1.1** | `export_presets.cfg` `version/name="1.1"` |
| 版本代码 | **2** | `export_presets.cfg` `version/code=2`（每次发布递增；1.0 为 code 1） |
| 项目名 | PixelSurvivor | `project.godot` `config/name` |
| Godot 引擎 | **4.7.2.stable** | CI `setup-godot@v2` 固定 4.7.2；本地复验同为 4.7.2 |
| 开发分支 | `dev/1.0` | 全部 1.1 改动与 CI 门禁所在分支 |
| 当前 HEAD | 以 `git rev-parse dev/1.0` 为准（本文档随版本更新，不写死会前进的 SHA） | 当前 1.1 Android 构建与 27 套件门禁验证的源码提交为 `b6f5240`；本次文档同步提交会继续推进 HEAD |
| CI 门禁 | `.github/workflows/godot-validation.yml` | Godot job 38 步骤（27 套件 + 主题审计探针 + 5 静态审计）；Android debug export job 14 步骤 |
| CI 结果 | [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) `success`：Godot 38/38、Android 14/14 | 2026-12-11；测试源码 commit `b6f5240` |
| Android 测试包 | [PixelSurvivor-1.1-Android-debug](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) | Debug APK，包名 `com.qingxu443.pixelsurvivor`，version 1.1/code 2；SHA-256 `7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`；artifact 保留至 2027-01-10 |

## 分支状态

| 分支 | 最新 commit | 说明 |
|---|---|---|
| `dev/1.0` | 当前 HEAD 以 `git rev-parse` 为准；测试源码 commit `b6f5240` | 开发主线，1.1 全部改动、27 套件 CI 与 Android debug 构建；未合并 `main` |
| `dev/1.2` | 以 `git rev-parse dev/1.2` 为准 | 1.2 全部改动（WP0–WP11 + 表现层批次）；**已在远端**，门禁为 68 个 Godot 脚本 + 5 项静态审计；未合 `main`，详见 `docs/DEV_1_2_DELIVERY_REPORT.md` |
| `main` | `57776f1` | 默认分支，停在 1.0 发布状态；**尚未同步 1.1**，与 `dev/1.0` 内容不同 |
| `ci-1.1-workflow` | `45a4a4e` | 原本地 CI 分支，2 个门禁提交已 cherry-pick 进 `dev/1.0` |

> `main` 与 `dev/1.0` 是**分叉**关系，不是简单落后：自 `643e415` 分开后，
> `dev/1.0` 独有 40 个提交、`main` 独有 15 个提交，diff 涉及 **318 个文件**；
> 直接合并会产生 8 个冲突文件（含 `.github/workflows/godot-validation.yml`、
> `main.gd`、`export_presets.cfg`），不可声称"内容一致"。
> 发布时须由 `dev/1.0` 显式同步到 `main`，本次尚未执行。

## 1.0 → 1.1 变更摘要

| 领域 | 1.1 变更 |
|---|---|
| 音频 | 统一音频管理（Music/SFX/UI 三总线、音量↔dB、静音记忆、节流、按 key 并发、优先级抢占、淡入淡出、异常值 sanitize、设置持久化）；新增独立 UI 音量；吸取经验音改为 100 ms 合成短音 |
| UI | Pixel UI Sci-Fi Free 暖金派生主题设为全局默认（`project_global.tres`，CJK 安全）；角色图鉴重做；卡高按换行自适应；`UI_VISUAL_SPEC.md` 固化规范 |
| 素材 | 17 音效 + 3 BGM + 7 UI 贴图接入、缺失静默降级；来源与授权入档；crisp 木纹包评估后不接入；113 引用零缺失的完整性审计 |
| 平衡 | 塞梅尔维斯两轮加强（叠层提速、每级收益、领域外清群、余血）；引力使控制转伤害 + 骑士/相位补强；难度倍率未动 |
| 角色动画 | 七角色各六帧动作表（待机/呼吸/攻击/技能/受击/行走），攻击与技能不再静态贴图 |
| 文本 | `data/skill_text.gd` 单一文案源，42 分支 × 0–9 级描述与实现对齐；彻查并修复 3 处"纸面升级" |
| CI | 引擎 4.4.1 → 4.7.2；27 个 Godot 套件 + 主题审计探针 + 5 静态审计；Android SDK/模板自动配置、debug APK 签名与 Manifest 校验；最新 #48709231668 两个 job 全绿 |
| 版本 | `version/name=1.1`、`version/code=2`；进度对照/README/测试报告/素材与状态文档同步到 12-11 事实 |

## 1.1 → 1.2 开发中（`dev/1.2`）

> **1.2 的 `version/*` 已冻结为 `1.2` / `code 3`，但它仍在开发分支上：未发布、未合 `main`。**
> `main` 停在 1.0 发布状态，1.1 也未回灌。完成定义与未交付项见
> [DEV_1_2_DELIVERY_REPORT.md](DEV_1_2_DELIVERY_REPORT.md)，当前状态见
> [CHECKLIST_1_2_STATUS.md](CHECKLIST_1_2_STATUS.md)。

| 领域 | 1.2 已交付（`dev/1.2`） |
|---|---|
| 数据契约 | `core/run_context.gd`、`core/reward_snapshot.gd`（`run_id + reward_id` 复合去重键）、`core/challenge_definition.gd`、`core/extraction_rules.gd` |
| 地图 | `systems/map_chunks.gd`（模块库 + 连接器）、`systems/map_generator.gd`（固定种子 + 生成后验证）、`systems/map_navigation.gd`（语义网格 BFS 可达性与动态障碍） |
| 撤离 | `systems/mission_graph.gd`（任务图 + 软锁保护）、`systems/extraction_flow.gd`（六阶段状态机 + HUD 数据 + 幂等结算）、`systems/encounter_director.gd`（精英原型 + Boss 弱点阶段） |
| 角色 | `core/hero_spec_1_2.gd`（佩施塔 6 分支/18 节点/12 互斥进化 + 唯一伙伴三形态；拉普兰德沿用项目无封顶成长 + 四刃集火）、`core/challenge_framework.gd`（通用解锁挑战框架） |
| 奖励与存档 | `systems/reward_ledger.gd`（藏品无上限 / 10 秒护盾兜底 / 承伤顺序守卫）、`core/save_migration_1_2.gd`（加法式迁移，可逆幂等） |
| 素材 | `core/extraction_feedback.gd` 事件映射（16 类事件 → 音效/图标/既有 VFX）；11 关独立战斗 BGM（逐挑战四元组）、12 条新角色音效、设施与敌人音效接入；BGM 五条为 Juhani Junkala《5 Action Chiptunes》CC0 原曲（batch 15 用无损源重母带，`tools/audio_1_2/import_bgm.py`，见 `docs/AUDIO_1_2_BGM_PACK.md`）；设施底噪/拉普兰德刃爆/收刃/挥砍为素材包采样（Kenney Impact、SpritePilot，`tools/audio_1_2/pack_sfx.py`，见 `docs/AUDIO_1_2_SFX_PACK.md`）；72 张自绘像素图（Boss / 六类设施四态 / 城区 / 22 图标）；循环底噪见 `docs/AUDIO_1_2_LOOP_AMBIENCE.md`；授权口径 4 处不一致已修正 |
| 测试 | **66 个 Godot 测试脚本** + 5 项 Python 静态审计（`gdscript_sanity` 覆盖 153 个文件）；1.2 新增套件全部进 CI 门禁 |

## 版本证据索引

| 结论 | 权威证据 |
|---|---|
| 自动化测试与断言数 | [TEST_REPORT.md](../TEST_REPORT.md)：本地与 CI 均运行 27 个 Godot 套件；本地 2535 断言；CI 另含主题探针与 5 项静态审计 |
| 完成判定逐项结论 | [FINAL_ACCEPTANCE.md](FINAL_ACCEPTANCE.md)：7 项验收条件逐项状态 |
| 源码级实现状态 | [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) |
| 1.1 对照清单执行 | [V1_1_PROGRESS-vs-PLAN.md](V1_1_PROGRESS-vs-PLAN.md) |
| 发布阻塞项 | [RELEASE_BLOCKERS.md](RELEASE_BLOCKERS.md) |
| Android 导出环境与实测缺口 | [ANDROID_EXPORT.md](ANDROID_EXPORT.md) |
| 实机验收清单（未执行） | [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md) |

## 口径约定

1. 版本号与 commit 以本文为准；引擎版本以 CI 配置与本地复验为准。
2. `source-recovered / statically audited / headless green` ≠ `Android-exported / real-device tested / release-ready`。
3. 本文随版本更新；改版本号须同步 `export_presets.cfg` 的 `version/*` 与本文表格。

## batch 26 音频修订（2026-12-13）

- 移除全模式常驻设施嗡鸣，取消挑战 BGM 移调，修掉共享音效流被置循环的串音。
- 五首 BGM 重新母带：2.4 kHz 架式 -6 dB、3.2 kHz 峰值 -4 dB、6.5 kHz 低通、RMS -19 dBFS。
- 新增 `tests/audio_spectrum_audit.py` 与 `Audio spectrum 1.2 gate` 工作流。
- Godot 套件仍为 83 个，本地 83/83 PASS；静态审计新增频谱一项。
