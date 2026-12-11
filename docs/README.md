# 文档索引

按用途分四组。带 **权威** 标记的文档是实现与验收的唯一依据，其余为背景资料。

## 权威

| 文档 | 内容 |
|---|---|
| [VERSION.md](VERSION.md) | **版本说明（唯一版本信息源）**。版本号/code、引擎、分支/commit、CI 与 1.0→1.1 变更摘要。 |
| [FINAL_ACCEPTANCE.md](FINAL_ACCEPTANCE.md) | **最终验收记录**。按 7 项标准逐项判定是否正式完成，含总体结论与解除阻塞路径。 |
| [RELEASE_BLOCKERS.md](RELEASE_BLOCKERS.md) | 发布阻塞项。CI 绿不等于可发布。 |
| [V1_1_PROGRESS-vs-PLAN.md](V1_1_PROGRESS-vs-PLAN.md) | 1.1 进度对照。逐节对照《待完成事项与验收清单》的执行状态与证据（判定以 FINAL_ACCEPTANCE 为准）。 |
| [1.0_IMPLEMENTATION_TRACKER.md](1.0_IMPLEMENTATION_TRACKER.md) | 1.0 实施追踪。已完成项、未完成项、P0/P1/P2 清单。 |
| [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md) | Android 实机验收清单模板（未执行，供有设备环境回填）。 |
| [CRIMSON_CIRCULATION_SPEC.md](CRIMSON_CIRCULATION_SPEC.md) | 猩红循环关卡规格（塞梅尔维斯解锁试炼） |
| [CRIMSON_BALANCE_BASELINE.md](CRIMSON_BALANCE_BASELINE.md) | 猩红循环实测数值：跑图成本、污染伤害、Boss 击杀耗时与窗口余量 |

## 结构与状态

| 文档 | 内容 |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | 模块职责、依赖方向、扩展点，以及哪些地方**不要**重构 |
| [UI_VISUAL_SPEC.md](UI_VISUAL_SPEC.md) | 1.1 视觉规范：配色/字号/控件/逐页状态/主题接入方式 |
| [ASSET_LICENSES.md](ASSET_LICENSES.md) | 第三方资源授权清单（来源、许可、署名、修改说明） |
| [ANDROID_EXPORT.md](ANDROID_EXPORT.md) | Android 导出预设、模板/SDK/签名要求与实测缺口 |
| [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) | 源码级实现状态，按系统分类 |
| [VFX_RESOURCE_SELECTION_AND_INTEGRATION.md](VFX_RESOURCE_SELECTION_AND_INTEGRATION.md) | 表现层特效选型与接入规格（纯表现，不改战斗数值；二进制素材尚未导入） |

## 测试

| 文档 | 内容 |
|---|---|
| [../TEST_REPORT.md](../TEST_REPORT.md) | 当前测试套件清单与运行方式（仓库根目录） |

## 历史存档

`docs/archive/` 下是恢复期与 0.9 阶段的记录，**不作为当前依据**，仅供追溯。

| 文档 | 内容 |
|---|---|
| [0.9_PHASE_A_AUDIT.md](archive/0.9_PHASE_A_AUDIT.md) | 0.9 阶段 A 基线审计 |
| [0.9_TEST_MATRIX.md](archive/0.9_TEST_MATRIX.md) | 0.9 测试矩阵 |
| [RECOVERY_STATUS.md](archive/RECOVERY_STATUS.md) | 源码恢复过程与可声称边界 |
| [REBUILD_NOTES.md](archive/REBUILD_NOTES.md) | 重建记录 |
| [RELIC_INVENTORY_CORRECTION_AUDIT.md](archive/RELIC_INVENTORY_CORRECTION_AUDIT.md) | 遗物库存上限修正审计 |

## 约定

1. **不写"已实现"除非有测试或代码证据。** 设计稿存在 ≠ 功能存在。
2. **CI 通过 ≠ 真机通过。** 涉及触屏、帧率、内存的结论必须标注实测状态。
3. **挑战专属内容不进全局表。** 新增挑战强化写 `data/challenge_skills.gd`，逻辑写 `challenges/`，不得改写 `Data.CHARACTERS`。
4. 数值调整只改 `challenge_skills.gd` 里的 TUNING 常量，不改玩法循环。
