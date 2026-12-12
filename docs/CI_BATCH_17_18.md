# batch 17 / 18 / 19 CI 记录

- batch 17（R1–R6）：`53bad23`，art-land #33 SUCCESS，godot-validation SUCCESS。
- batch 18（R7–R8）：`0ade301`，art-land #34 SUCCESS。
- godot-validation #408 / #409 FAILURE，根因：`tests/regression_audit.py` 的「all heal callsites declare a source」条被 batch 17 新增的 `PeschtaCompanion.heal(...)` 调用踩中（`main.gd` 里没有第二个 source 字符串参数）。五项 python 审计里只有它 rc=1。
- 修复（batch 19）：`systems/peschta_companion.gd` 的 `heal` 改名为 `heal_companion`，`main.gd` 同步；`regression_audit` 恢复 153/153 PASS。落地提交 `4021b7e`。
- 注：art-bot 用 GITHUB_TOKEN 推的提交不会自动触发 workflow，所以本文件再次更新以对含 batch 19 的 HEAD 重跑 validation。
- 本地验证：Godot 4.7.2 headless 全量 71 套件 PASS（含 `hero_nodes_1_2`、`hero_redesign_1_2`），CI 同序 61 套件本地全 PASS。
