# 版本说明

Last updated: 2026-12-11

本文是当前版本的**唯一权威版本信息源**：版本号、引擎版本、分支/commit、CI 门禁与验收结论都以这里为准。
其他文档引用版本信息时应指向本文，避免各处数字不一致。

## 当前版本

| 项 | 值 | 依据 |
|---|---|---|
| 版本号 | **1.1** | `export_presets.cfg` `version/name="1.1"` |
| 版本代码 | **2** | `export_presets.cfg` `version/code=2`（每次发布递增；1.0 为 code 1） |
| 项目名 | PixelSurvivor | `project.godot` `config/name` |
| Godot 引擎 | **4.7.2.stable** | CI `setup-godot@v2` 固定 4.7.2；本地复验同为 4.7.2 |
| 开发分支 | `dev/1.0` | 全部 1.1 改动与 CI 门禁所在分支 |
| 当前 HEAD | 以 `git rev-parse dev/1.0` 为准（本文档随版本更新，不写死会前进的 SHA） | 2026-12-11 本次文档更新时远程 `dev/1.0` 指向 `76128bb` |
| CI 门禁 | `.github/workflows/godot-validation.yml` | 28 步骤，17 套件 + 主题审计探针 + 5 静态审计 |
| CI 结果 | 门禁基线 [#325](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48704425032) `success`（28/28）；其后 [#326](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48705543027)、[#327](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48706264379) 均 `success` | GitHub Actions，以实时列表为准 |
| 完成状态 | **未正式完成**（见 [FINAL_ACCEPTANCE.md](FINAL_ACCEPTANCE.md)） | Android APK 未产出、真机运行未验收 |

## 分支状态

| 分支 | 最新 commit | 说明 |
|---|---|---|
| `dev/1.0` | `76128bb` | 开发主线，1.1 全部改动 + CI 门禁；CI 通过以此分支为准 |
| `main` | `57776f1` | 默认分支，停在 1.0 发布状态；**尚未同步 1.1**，与 `dev/1.0` 内容不同 |
| `ci-1.1-workflow` | `45a4a4e` | 原本地 CI 分支，2 个门禁提交已 cherry-pick 进 `dev/1.0` |

> `main` 与 `dev/1.0` 相差约 314 个文件（`dev/1.0` 领先 26 个提交），不可声称"内容一致"。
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
| CI | 引擎 4.4.1 → 4.7.2；资源路径触发；新增音频/平衡/主题审计门禁 + 5 静态审计；修复 Godot 首过导入误报（预热导入 + `ci_strict_grep.sh`）；远程 #325/#326/#327 全绿 |
| 版本 | `version/name=1.1`、`version/code=2`；进度对照/README/测试报告/素材与状态文档同步到 12-11 事实 |

## 版本证据索引

| 结论 | 权威证据 |
|---|---|
| 自动化测试与断言数 | [TEST_REPORT.md](../TEST_REPORT.md)：本地 27 套件 / 2535 断言；CI 覆盖 17 套件 + 探针 + 5 审计 |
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
