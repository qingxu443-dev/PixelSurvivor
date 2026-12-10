# 文档索引

按用途分四组。带 **权威** 标记的文档是实现与验收的唯一依据，其余为背景资料。

## 权威

| 文档 | 内容 |
|---|---|
| [1.0_IMPLEMENTATION_TRACKER.md](1.0_IMPLEMENTATION_TRACKER.md) | **当前实施状态**。已完成项、未完成项、P0/P1/P2 清单。改动前先看这里。 |
| [RELEASE_BLOCKERS.md](RELEASE_BLOCKERS.md) | 发布阻塞项。CI 绿不等于可发布。 |

## 状态与审计

| 文档 | 内容 |
|---|---|
| [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) | 0.9 实现状态快照 |
| [RECOVERY_STATUS.md](RECOVERY_STATUS.md) | 源码恢复过程与可声称/不可声称的边界 |
| [REBUILD_NOTES.md](REBUILD_NOTES.md) | 重建记录 |
| [RELIC_INVENTORY_CORRECTION_AUDIT.md](RELIC_INVENTORY_CORRECTION_AUDIT.md) | 遗物库存上限修正审计 |
| [0.9_PHASE_A_AUDIT.md](0.9_PHASE_A_AUDIT.md) | 0.9 阶段 A 审计 |
| [0.9_TEST_MATRIX.md](0.9_TEST_MATRIX.md) | 0.9 测试矩阵 |
| [TEST_REPORT.md](TEST_REPORT.md) | 测试报告 |

## 约定

1. **不写"已实现"除非有测试或代码证据。** 设计稿存在 ≠ 功能存在。
2. **CI 通过 ≠ 真机通过。** 涉及触屏、帧率、内存的结论必须标注实测状态。
3. **挑战专属内容不进全局表。** 新增挑战强化写 `data/challenge_skills.gd`，逻辑写 `challenges/`，不得改写 `Data.CHARACTERS`。
4. 数值调整只改 `challenge_skills.gd` 里的 TUNING 常量，不改玩法循环。
