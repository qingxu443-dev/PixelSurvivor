# 1.2 技能施法逐帧特效（batch 7）

对应「技能特效仍是原有矢量层，未按新技能重做逐帧」这条欠账。只改表现，不动数值与判定；
`BALANCE_VERIFIED` 仍为 false。

## 做法

新增 `systems/skill_fx_1_2.gd`（纯静态，可在 headless 直接断言）：

- 一次施法固定三格：**收束 → 爆发 → 消散**，`frame_of(k)` 把 `life/total` 切成格号，格内不再插值；
- 九个技能族各自一套形状与主题色：

| kind | 形状 | 用在 |
|---|---|---|
| `rune` | 菱形符文 | 法师「日冕」 |
| `slash` | 扇形刀光 | 骑士「突进斩」 |
| `sight` | 准星 | 狙击「布雷」 |
| `gear` | 齿轮 | 工程师「守卫机偶」 |
| `well` | 向内收束箭头 | 守望「引力井」 |
| `blade` | 三/六刃放射 | 拉普兰德「群刃解放」 |
| `blood` | 血环十字 | 塞梅尔维斯「血红之域」 |
| `rift` | 折线裂隙 | 相位「裂隙」 |
| `thorn` | 荆棘星 | 佩施塔形态切换 |

接线：`main.gd` 新增 `skill_fx(kind, at, radius, total)`，在上述八个施法点与形态切换处调用，
条目 `type=cast`，绘制入口 `_draw_fx_cast()` 按 `shape` 分派；未知技能族回退成圆环，不会报错。

## 验证

| 项 | 结果 |
|---|---|
| Godot 测试脚本 | 65 个（新增 1 个），全过，无 `SCRIPT ERROR` |
| `tests/skill_fx_1_2_regression.gd` | SKILL FX 1.2 PASS: 51 断言 |
| `source_audit` / `regression_audit`(153) / `gdscript_sanity`(151) / `upgrade_audit` / `asset_integrity_audit`(15) | 全部 PASS |
| 虚拟显示实拍 | 五族同屏三格对比截图，确认格与格之间形状/尺寸/透明度突变，不是平滑放大 |

## 仍未做

- Android 真机验收（拆包、帧率、触控热区、小屏可读性）：只能实机做；
- 施法特效目前绑定在“技能触发点”，战斗里同屏多个技能时上限由 `VFX_MAX_LIVE` 统一截断，未做优先级。
