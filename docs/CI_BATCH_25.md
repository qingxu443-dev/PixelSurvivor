# batch 25 CI 记录

Last updated: 2026-12-13

## 提交

| 提交 | 内容 |
| --- | --- |
| `4f94765` | `feat(1.2): batch 25 acquisition, combat boundary and balance audits`（patch 落地：代码 + 3 套测试 + 5 份文档 + uid） |
| `b9f48b7` | 专项 workflow 增加三套测试、`art-land` 补丁入口 |
| `388a76f` | 触发 batch 25 CI（`tests/balance_matrix_1_2.gd` 注释） |

## 工作流

| 工作流 | 运行 | 结论 | 说明 |
| --- | --- | --- | --- |
| `PixelSurvivor Godot validation` | run `49067188334` | **SUCCESS** | 提交 `388a76f`；由 `ci-verdict` 写入 `ci-status` 分支 `status.txt` |
| `PixelSurvivor 1.2 Peschta spec gaps`（`hero-r9-gaps-tests`） | #20 / run `49067188279` | **SUCCESS** | 9 个套件，含 batch 25 的获取链路、战斗边界、平衡矩阵 |

`ci-status/status.txt`：

```
sha=388a76f4fc71368321665f06a4a18e8c647a1464
godot_validation_status=completed
godot_validation_conclusion=success
recorded_at=2026-12-13T04:35:31Z
```

## 本地复验（同一 HEAD）

- GDScript 全量：**83/83 PASS**。
- Python 静态审计：`source_audit` rc=0、`regression_audit` 153/153、`gdscript_sanity` PASS（168 文件）、
  `upgrade_audit` rc=0、`asset_integrity_audit` 15 checks。
- 新套件单独运行：`hero_acquisition_1_2` 144 断言、`combat_boundary_1_2` 158 断言、
  `balance_matrix_1_2` 60 断言，均 PASS。

## 说明

- `hero-r9-gaps-tests` 由 `b9f48b7`（workflow 文件变更）先触发过一次，当时新测试尚未落地，属预期失败；
  以 `388a76f` 的 #20 为准。
- `art-land-1-2` 的提交由 bot 完成，不触发其它 workflow；因此额外推了 `388a76f` 拉起门禁。
