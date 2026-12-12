# batch 17–23 CI 记录

- batch 17（R1–R6）：`53bad23`，art-land #33 SUCCESS，godot-validation SUCCESS。
- batch 18（R7–R8）：`0ade301`，art-land #34 SUCCESS。
- godot-validation #408 / #409 FAILURE，根因：`tests/regression_audit.py` 的「all heal callsites declare a source」条被 batch 17 新增的 `PeschtaCompanion.heal(...)` 踩中（`main.gd` 里没有第二个 source 字符串参数）。
- 修复（batch 19）：`heal` 改名 `heal_companion`，`4021b7e` 落地；回归审计 153/153 PASS；godot-validation #410 SUCCESS。
- 补齐（batch 20）：`assets/art_1_2/*.png` 的 66 个 `.import`、`lappland_burst[_end].ogg` 的 2 个 `.import`、以及 60 个脚本 `.uid` 均未入库，导致 `art_1_2_regression`、`audio_1_2_regression`、`presentation_1_2_regression` 在全新克隆上直接报资源缺失。补齐后本地 **75/75 套件 PASS**（首次全绿）。落地 `a11028f`。
- 注：art-bot 用 GITHUB_TOKEN 推的提交不会自动触发 workflow，所以本文件再次更新以对含 batch 20 的 HEAD 重跑 validation。
- batch 21（R9 收尾审计，纯文档）：`9322fb6`，art-land #40 SUCCESS；godot-validation #411 SUCCESS。
- batch 22（R9 五条缺口修复）：新增 `tests/peschta_r9_gaps_regression.gd`（30 断言），
  本地 76/76 套件 PASS + 5 项 Python 审计 rc=0。art-land **#41 SUCCESS**，落地 `2320b24`；
  新套件单独接在 `hero-r9-gaps-tests.yml`（新 workflow，避免继续撑大主 validation），
  本提交同时更新本记录以对含 batch 22 的 HEAD 重跑 `godot-validation`（art-bot 的提交不触发 workflow）。
- batch 23（规格剩余机制）：迷雾 15/5、召回减伤、守护冲击、反击/强化、动态权重、觉醒卡面；
  新增 `tests/peschta_batch23_regression.gd`（31 断言）。本地 77/77 套件 PASS、5 项 Python 审计 rc=0；
  art-land **#42 SUCCESS**，落地 `8dfe961`。`6cf066f` 把新套件接进 `hero-r9-gaps-tests.yml`：
  `hero-r9-gaps-tests` **#2 SUCCESS**（同机跑 batch 23 + batch 22 两套件），`godot-validation` **#413 SUCCESS**。
