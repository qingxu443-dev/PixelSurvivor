# batch 24 CI 记录

- art-land #43：SUCCESS，落地 `8866fb7 feat(1.2): peschta 18 nodes and lappland evolutions (batch 24)`。
- art-land #46：SUCCESS，落地 `b4db15f test(1.2): make red fruit lure assertion deterministic`。
- 本地全量：80/80 GDScript 套件 PASS；5 项 Python 审计 rc=0。
- `hero-r9-gaps-tests` 已接入 `peschta_batch24_regression`、`lappland_batch24_regression`、`balance_probe_1_2`。
- R9 红果诱引断言在 CI 上曾因开局波次敌人抢占「最近目标」而红；已改为清空波次、直接写入伙伴节点，并只要求附近某只存活敌人接到猎印。
- 平衡口径：静态探针通过，`BALANCE_VERIFIED` 仍为 `false`，真机数据待补。
