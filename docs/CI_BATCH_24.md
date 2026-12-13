# batch 24 CI 记录

- art-land #43：SUCCESS，落地 `8866fb7`（18 节点与拉普兰德 12 进化）。
- art-land #46：SUCCESS，落地 `b4db15f`（红果诱引断言去随机）。
- art-land #48：SUCCESS，落地 `7a25b50`（内联带红果诱引节点的伙伴，彻底去掉开局创建顺序依赖）。
- 本地全量：80/80 GDScript 套件 PASS；5 项 Python 审计 rc=0。
- `hero-r9-gaps-tests` 已接入 `peschta_batch24_regression`、`lappland_batch24_regression`、`balance_probe_1_2`。
- 平衡口径：静态探针通过，`BALANCE_VERIFIED` 仍为 `false`，真机数据待补。
