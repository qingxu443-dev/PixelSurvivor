# 1.2 表现层收尾批次（2026-12-12）

对应验收标准 §13 剩下的表现项。只改美术与表现，不动数值和判定；`BALANCE_VERIFIED` 仍为 false。

## 文件落点

| 项 | 文件 | 验证 |
|---|---|---|
| Boss 攻击分解 | `systems/boss_anim_1_2.gd`（windup → brace → release → idle），`main.gd:draw_boss_silhouette` 按姿态算位移/缩放/亮度，释放瞬间画扩散冲击环 | `tests/boss_anim_1_2_regression.gd` 26 断言 |
| 通关演示 | `main.gd`：`victory_time` 2 秒、帧 3 胜利姿态、7 颗上飘火星；阵亡优先 | `tests/presentation_1_2_regression.gd` |
| 六类设施状态图 | `tools/art_1_2/gen_art.py: facility_state()`，12 张 `facility_<kind>_active/_idle`；`systems/facility_sites_1_2.gd` 按状态选图，缺图退回单张 | `tests/art_1_2_regression.gd` 190 断言 |
| 城区体量 | `building_ruin_1/2`（56×56）、`machine_wreck`（56×36）；只在 `map_id == "city"` 铺 4 楼 + 2 残骸，并且过滤到墙体外的空地 | `tests/city_backdrop_1_2_regression.gd` 11 断言 |
| 战斗特效 | `sparks` / `blood` / `shock` 三种程序化 fx，接在命中、受击、通关三处 | `tests/presentation_1_2_regression.gd` |
| UI 图标 | 10 个 16×16 图标，注册进 `UI_TEXTURE_PATHS`；暂停、返回按钮已换自制图标 | 同上 |

美术包 22 → 47 张（均在 `assets/art_1_2/`，由生成器可重现，无第三方素材）。

## 本地验证

| 项 | 结果 |
|---|---|
| Godot 测试脚本 | 61 + 3 = 64 个，全过，无 `SCRIPT ERROR` |
| `tests/art_1_2_regression.gd` | ART 1.2 PASS: 190 断言 |
| `tests/boss_anim_1_2_regression.gd` | BOSS ANIM 1.2 PASS: 26 断言 |
| `tests/city_backdrop_1_2_regression.gd` | CITY BACKDROP 1.2 PASS: 11 断言 |
| `tests/presentation_1_2_regression.gd` | PRESENTATION 1.2 PASS: 31 断言 |
| `source_audit` / `regression_audit` / `gdscript_sanity` / `upgrade_audit` / `asset_integrity_audit` | 全部 PASS |
| 严格导入 / 开屏 grep | 通过（仅白名单行） |

## 仍未做

- Android 真机验收（拆包、帧率、触控热区、小屏可读性）；
- UI 图标只接了暂停/返回两个按钮，其余旧图标未全量替换；
- 技能特效仍是原有矢量层，未按新技能重做逐帧；
- Boss 普攻仍走 zone 预警，没有逐帧的挥击序列（靠姿态曲线表现节奇）。
