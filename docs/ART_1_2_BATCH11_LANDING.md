# batch 11 落地记录

Last updated: 2026-12-12

- 落地提交：`99877b8`（`art(1.2): boss frame sheets + wall caps + evac pad (batch 11)`），
  由 `art-land-1-2.yml` 第 25 次运行生成：curl 取补丁 → `git apply` → 重跑
  `tools/art_1_2/gen_art.py`（内含 `gen_extra.generate_extra()`）→ 提交 PNG。
- 收尾提交：`7d20318`（`art(1.2): keep boss arms inside frame cells (batch 11b)`），
  把熔炉帧表的手臂长度收进 96×96 格内（之前挥击帧会顶到格子边界，游戏里看着像断臂）。
- 产物哈希与本地逐文件一致：帧表 `1fcfd3e5…`（熔炉，11b 前）/ `729e4ea8…`（熔炉，11b 后）/ `50ba5aa7…`（零号）、
  墙顶盖 `6c363c59…`（工业）/ `77a8adc0…`（城区）、撤离台 `1eaf52b0…`。
- 本文件仅用于把主门禁（`godot-validation.yml`）拉起：art-land 的推送用的是 GITHUB_TOKEN，
  不会连带触发其他 workflow，需要再由拥有 workflow 权限的身份推一次 `docs/**`。
- 内容规格见 [ART_1_2_BATCH11.md](ART_1_2_BATCH11.md)。
