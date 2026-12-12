# 1.2 自制像素美术包

`assets/art_1_2/` 里的 18 张贴图全部由 `gen_art.py` 生成：纯 PIL 逐像素写 RGBA，
不拉网图、不调 AI，seed 固定，同一份代码永远产出同一批字节。

## 怎么用

```bash
python3 -m pip install pillow
python3 tools/art_1_2/gen_art.py   # 重写 assets/art_1_2/*.png 和 _contact_sheet.png
```

运行时通过 `systems/art_1_2.gd` 的 `Art12.tex(key)` 取图，带缓存；拿不到就返回 null，
`main.gd`（地面/墙体/道具/Boss/HUD 面板）与 `facility_sites_1_2.gd`（六类设施）全部有
程序化画法兵底，美术包丢了只会退回到旧画面，不会崩。

## 清单

| 类别 | 文件 | 尺寸 | 用途 |
|---|---|---|---|
| 地面 | `floor_industrial` / `floor_city` | 64×64 | 平铺整张 `MAP` |
| 墙体 | `wall_industrial` / `wall_city` | 32×32 | 平铺每个墙矩形 |
| 道具 | `prop_crate/barrel/pipe/vent/rubble/sign` | 14~24 px | 道具房堆物，10 个锚点 |
| 设施 | `facility_*`（6 类） | 32×40 | 独立外观 + 压暗/红叉状态 |
| Boss | `boss_furnace_overseer` / `boss_warden_zero_ai` | 96×96 | 3.1 倍整数近邻放大 |

`_contact_sheet.png` 只用于审阅，运行时不加载（`Art12.keys()` 会过滤下划线开头的文件）。

## 约束

- 改图先改生成器，不要手改 PNG，否则下次生成会覆盖。
- 新图进来要同步登记到 `tests/art_1_2_regression.gd` 的 `EXPECTED`，否则测试会报「目录里的图都登记过」。
- 未占用任何第三方素材，许可说明见 `docs/ASSET_LICENSES.md`。
