# 1.2 R9 收尾审计｜R1–R8 复核、12 进化与觉醒实测（2026-12-13）

本文是 R0（`docs/AUDIT_1_2_R0_REFRESH.md`）之后的第一轮**收尾复核**，目的不是重复 R0 的历史结论，
而是在最新 HEAD 上重新判定「R1–R8 到底算不算落实」，并把两条一直没被单独验证过的内容拉出来实测：
佩施塔 12 个进化、拉普兰德「每 5 级觉醒」。

## 0. 审计基线

| 项 | 值 |
| --- | --- |
| 仓库 / 分支 | `qingxu443-dev/PixelSurvivor` · `dev/1.2` |
| HEAD | `fdf5b72`（docs: record batch 20 import sidecars, retrigger validation） |
| 包含批次 | batch 17（R1–R6）`53bad23` · batch 18（R7–R8）`0ade301` · batch 19（heal 审计修复）`4021b7e` · batch 20（`.import`/`.uid` 补齐）`a11028f` |
| 工作树 | 干净 |
| 引擎 | Godot `4.7.2.stable`（Linux headless，`/home/user/bin/Godot_v4.7.2-stable_linux.x86_64`） |
| 本地全量 | **75/75 套件 PASS**（`/tmp/full20.log`，首次全绿） |
| CI | `godot-validation` #411 SUCCESS（对含 batch 20 的 HEAD）；art-land #39 SUCCESS |
| 规格源 | Notion《PixelSurvivor 1.2｜佩施塔与拉普兰德全面重设计规格》（页面最后编辑 2026-12-12T15:25Z） |
| 本轮实跑探针 | `/tmp/r9_probe.gd`（未入库），输出见第 6 节 |

> 判定口径沿用 R0：**已落实**＝代码行为与规格一致且有运行时入口；**部分落实**＝有实现但口径/覆盖面不同；
> **未落实**＝运行时不存在，或只有数据、无消费者。

## 1. R1–R8 复核总表

| 包 | R0 时的状态 | HEAD 上的状态 | 判定 |
| --- | --- | --- | --- |
| R1 承伤原子化 | 未落实（P0） | 单一入口 `absorb_player_damage`，形态门控、15% 上限、整数额度、减伤差额回流 | **已落实** |
| R2 雪恨经济与形态闭环 | 未落实 | 6 秒自动轮转 + 共鸣 + 击杀/猎印击杀资源 + 猎杀攻速与追猎层 | **部分落实**（雪恨少两条来源） |
| R3 四刃独立时钟 | 未落实（P0） | `_lappland_blade_clock` 每刃独立出手，`attack_interval()` 真正被调用 | **已落实** |
| R4 刃痕 / 猎印 / 月痕 | 未落实 | 8 层上限（裂痕 +2）、换目标清零、50% 继承、4 次命中建印、+10% 与减速、月痕 +1/+3/+5、爆发冻结 | **已落实** |
| R5 升级候选 3+2 | 未落实（P1） | `offers.size() >= 3`，组合进化占第 3 槽 | **已落实** |
| R6 等级上限与觉醒 | 未落实 | 拉普兰德 999 级、`觉醒` 标签按 5 的倍数 | **部分落实**（见第 3 节：有数值效果，无独立表现） |
| R7 佩施塔 18 节点 + 12 进化 | 未落实 | 18 节点表/抽卡/封顶已落地；12 进化 **7 生效 / 4 部分 / 1 无效** | **部分落实**（见第 2 节） |
| R8 数值唯一源 | 未落实 | `main.gd` / `peschta_companion.gd` / `lappland_blades.gd` 均读 `HeroSpec` | **已落实** |

### 1.1 支撑证据（文件:行）

- R1：`main.gd:1618` 调用 `PeschtaCompanion.absorb_player_damage(...)`，此前没有第二条承伤路径；
  `systems/peschta_companion.gd:158` 内先判形态（非 `guard` 直接返回）、再按 `max_hp × 15%` 截断、再算 `dealt`。
- R2：`main.gd:2886` 6 秒计时；`main.gd:2954 _peschta_resonance()`；`systems/peschta_companion.gd:308/317` 攻速与追猎。
- R3：`main.gd:3171 _lappland_blade_clock()`；`main_attack` 里原四发齐射已删为 `pass`。
- R4：`systems/lappland_blades.gd:145 hit_streak_cap`、`:185 pending_streak`、`main.gd:2263/2497/3403` 猎印消费者。
- R5：`main.gd:7732`、`main.gd:7747`。
- R6：`_branch_level_cap()`（拉普兰德 999 / 佩施塔 3 / 其他 10）；`main.gd:7741` 觉醒标签。
- R7：`core/hero_spec_1_2.gd:72` 节点表、`:93` 上限、`:107 next_node`；`main.gd:7736` 取下一阶节点。
- R8：`grep -c "HeroSpec\." main.gd` = 9；`systems/*.gd` 里以 `const X := HeroSpec.BALANCE[...]` 形式取值。

### 1.2 R2 的两个缺口（R9 新发现）

规格 2.6 的雪恨来源表共 5 条，代码只接了 3 条：

| 来源（规格） | 代码 | 状态 |
| --- | --- | --- |
| 伙伴实际承接每 100 点伤害 +3 | `RESOURCE_PER_100_DAMAGE = 3`（`hero_spec:149`），`absorb_player_damage` 内结算 | ✅ |
| 伙伴击杀普通敌人 +2 | `main.gd:2867` | ✅ |
| 协同击杀猎印目标额外 +3 | `main.gd:2868-2870` | ✅ |
| 伙伴每 100 点**有效伤害** +2 | batch 22 已接：`main.gd` 伙伴命中后 `resource_from_companion_damage()`（`companion:256`，常量 `COMPANION_DAMAGE_RESOURCE = 2`），追加伤害不重复计入 | ✅（2026-12-13 修复） |
| 完整形态循环 +8 | batch 22 已改：`CYCLE_BASE_RESOURCE = 8` 每次完整循环必发，冬林终曲仍额外 +6/12/18（`companion:145`） | ✅（2026-12-13 修复） |

后果：不点冬林终曲时，雪恨只能靠「承伤 3/100 + 击杀 2」积累，召回 45 点要累计 1500 点承伤；
这与规格「循环也是主要来源」的设计意图不符。属于数值/经济缺口，不是崩溃级 bug。

## 2. 佩施塔 12 个进化：逐个实测

判定方法：读代码消费者 → 跑 `r9_probe` 验证纯函数行为 → 与 `data.gd` 文案和 Notion 规格双向对照。

| # | 进化 | 代码实际效果（证据） | 与自身文案 | 与 Notion 规格 | 判定 |
| --- | --- | --- | --- | --- | --- |
| 1 | `unbroken_vow` 不破之约 | 每次有效承伤叠 1 层（上限 3），每层伙伴受伤 −4%（`companion:178/236`） | 一致 | 规格是「承伤比例 +10pp + 反击得雪恨」 | 生效，口径偏差 |
| 2 | `last_companion` 最后的同行者 | 玩家 HP < 25% 时承伤比例 +20pp（`companion:204`） | 一致 | 规格是「伙伴一次性休眠时守护爆发 + 击退」 | 生效，口径偏差 |
| 3 | `red_fruit_lure` 红果诱饵 | batch 22 已实现：诱饵点留 2 秒红果幻象（`RED_FRUIT_SECONDS/RADIUS`），逐帧给半径内普通敌人 `taunt_pos/taunt_time` 把它们牵过去；首领与精英不吃（`main.gd` `_peschta_update_red_fruit`） | 一致 | 规格是「猎印目标死亡时 0.80×BP 小范围伤害」 | 生效（2026-12-13 修复） |
| 4 | `mistwood` 迷雾森林 | 诱饵**施放瞬间**给半径内普通敌人 2 秒 35% 减速，Boss 被跳过（`main.gd:3045-3047`） | 数值偏强（文案 15%/精英 5%）、时点不同（文案「诱饵结束时」） | 同上 | 部分 |
| 5 | `splintering_bough` 裂枝 | 每第 3 次伙伴攻击追加 60% 穿刺（`companion:356`、`main.gd:2878`） | 一致 | 规格是 35% 溅射 | 生效，口径偏差 |
| 6 | `pack_hunt` 群猎 | 命中猎印目标时向 120 px 内第二名敌人弹射 45%（`main.gd:2872`） | 一致 | 规格是「本体下一次攻击追加 0.50×BP」 | 生效，口径偏差 |
| 7 | `resentment_blade` 积怨成刃 | 雪恨 ≥ 50 时飞刃 `pierce = 2`（`companion:387`、`main.gd:3406`） | 一致 | 规格改为「单体 3.0×BP 反击」 | 生效，口径偏差 |
| 8 | `hundred_grudges` 百怨归林 | batch 22 改为自动：`peschta_skills()` 每帧检测 `grudge_ready()`，雪恨满 100 立刻消耗 30 打出 250% 范围；按钮保留为兜底（`main.gd` `peschta_skills` / `peschta_release_grudge`） | 一致 | 规格为「血色反击改环形连续攻击」 | 生效（2026-12-13 修复） |
| 9 | `enduring_shadow` 不灭的影子 | 休眠期雪恨恢复 ×1.5；召回额外 +10% 生命（受 85% 封顶）(`companion:288/349`) | 一致 | 规格另含「召回后短暂减伤」 | 部分（缺减伤） |
| 10 | `suffer_for_me` 替我受难 | 玩家 HP < 50% 时承伤比例 +15pp；batch 22 补上伙伴承伤 ×1.2（`damage_taken_multiplier`，两条承伤路径都生效） | 一致 | 规格是「达阈值触发反击并转雪恨」 | 生效（2026-12-13 修复） |
| 11 | `threefold_rotation` 三相轮转 | 完整一圈置位 `rotation_pending`，下一次猎杀伤害 ×2，只能消耗一次（`companion:142/406`，`main.gd:2860`） | 一致 | 规格是「6 秒三形态综合增益」 | 生效（batch 18 修好） |
| 12 | `winter_hunt` 冬日狩猎 | 雪恨 ≥ 60 主动释放终曲，按形态给盾/诱饵/范围荆棘（`main.gd:2990-3006`） | 一致 | 规格是「完整循环后强化猎杀 4 秒」 | 生效，口径偏差 |

**统计（batch 22 之后）：10 条按自身文案完整生效（1、2、3、5、6、7、8、10、11、12），
2 条部分（4 迷雾森林数值/时点、9 不灭的影子缺召回后减伤），0 条无效。**

结论：R7 批次里「12 个进化对齐」的说法只在「相对 `data.gd` 旧文案」这个意义上成立；
相对 Notion 规格，**没有一条**是按规格重写的。这一点此前文档写得含糊（`HERO_REDESIGN_R7_R8.md` 只说
「沿用之前实现」），本轮已在该文档补上更正。

## 3. 拉普兰德「每 5 级觉醒」到底有没有效果

**结论：有数值效果，没有独立机制与表现。判定为部分落实。**

- 实现位置：`main.gd:2079 bp(id) = power() × (1 + 0.12 × (n−1) + 0.2 × ⌊n/5⌋)`。
  每满 5 级，所有走 `bp()` 的技能额外跳一级 `+0.2 × power`。
- 拉普兰德的刃伤确实走这条链：`main.gd:3249` `blade_damage(lappland_state, bp("blades"), ...)`，
  爆发区域伤害 `main.gd:3253` 同样用 `bp("blades")`。
- 量化（以 `power()` 为 1）：4 级 `1.36`、5 级 `1.68`（+23.5%）；9 级 `2.16`、10 级 `2.48`（+14.8%）。
  觉醒是真实存在的阶跃，不是纯标签。
- 缺失：没有专属特效、没有额外进化槽、没有「觉醒词条」；卡片标签 `专属·觉醒`（`main.gd:7741`）
  只提示「这次升级跨过了 5 的倍数」，玩家看不到觉醒本身。
- 规格 3.7 的说法是「每 5 级触发觉醒成长，按项目通用觉醒逻辑结算」，因此当前实现**符合规格下限**，
  但不符合规格 4.7 的「卡面需说明本次提升内容」——觉醒增加的那 0.2 系数没有任何地方展示。

## 4. 其余仍未落实的规格条目（R9 清单）

以下不是 R1–R8 的工作包范围，但规格里有、代码里没有，收尾时应知情：

| 编号 | 条目 | 规格出处 | 现状 |
| --- | --- | --- | --- |
| R9-01 | 守誓「守护冲击」3.5 秒一次 + 守誓仇敌标记 | 2.4-A | 全仓库无实现 |
| R9-02 | 血色反击（消耗 30，2.0×BP 范围反击） | 2.6 | 无；只有进化版终曲/百怨 |
| R9-03 | 猎杀强化（消耗 25，4 秒攻速 +35%、伤害 +20%） | 2.6 | 无 |
| R9-04 | 18 节点为「每分支 3 个不同效果」 | 2.7 | 实现为 3 阶线性成长（同一效果按阶加码） |
| R9-05 | 节点文案「伙伴最大生命 +15%/阶」 | 2.7 / 节点表 | ✅ batch 22 已改口径：文案写明「+0.15/0.30/0.45×玩家生命（伙伴生命约 +8%/+17%/+25%）」，无名替身同步改为 +0.20/0.40/0.60×；公式未动，文案与实际一致，并有 `peschta_r9_gaps_regression` 锁定 |
| R9-06 | 拉普兰德「四刃共享统一攻击周期」 | 3.2 | 每刃独立 `timer`，初值同为 0 且同间隔重置，实战基本同步；目标缺失时单刃 0.2 秒重试会造成相位漂移（可接受，但需知晓） |
| R9-07 | 升级候选动态权重（100 基础 / +8 每级 / ×0.65 / ×1.20） | 4.3 | 未实现，仍是打乱顺序填充 |

## 5. 测试覆盖现状

- 角色专项：`hero_redesign_1_2_regression`(44)、`hero_nodes_1_2_regression`(29)、`lappland_focus_regression`(28)、`hero_spec_1_2_regression`(105)、`hero_pipeline_1_2_regression`(64)、`hero_balance_1_2_regression`(41)。
- batch 22 新增 `peschta_r9_gaps_regression`（30 条断言）：红果幻象真实牵引与过期、Boss 免疫、
  百怨自动爆发与阈值保留、`suffer_for_me` 受伤 ×1.2、两条雪恨来源、节点文案与公式一致。
- 仍未覆盖：觉醒卡面的系数说明（等 1.3 补表现后一起做）。
- 未做：数值实测（木桩/群怪/首领/长局）、Android 真机。

## 6. 本轮探针输出（可复现）

```
cap_points=1.62 max_hp=10.8
hit1 amount=1 -> moved=0 player=1 comp_hp=10.80
hit2 amount=1 -> moved=1 player=0 resource=0.03
hunt form amount=2 -> moved=0 comp_hp=10.80
red_fruit_lure lure_radius=120.0 mark_seconds=4.0      # 与未持有时完全一致
rotation cycles_done=true pending=true consume1=true consume2=false
blade timers=[0.0, 0.0, 0.0, 0.0]
interval=1.35
```

复现：

```
cd /home/user/ps
cp /tmp/r9_probe.gd tests/_r9_probe.gd
<godot> --headless --path . -s res://tests/_r9_probe.gd
rm -f tests/_r9_probe.gd
```

## 7. batch 22 修复记录（2026-12-13）

本轮只动「建议 1.2 内修掉的最小集合」五条，其余规格差距维持推 1.3：

| # | 问题 | 修法 | 代码位置 | 测试 |
| --- | --- | --- | --- | --- |
| 1 | `red_fruit_lure` 恒等表达式、无任何效果 | 诱饵点生成 2 秒红果幻象，逐帧给 150 px 内普通敌人 `taunt_time/taunt_pos`，首领/精英跳过；施放时打一圈红色 ring FX | `main.gd` `RED_FRUIT_SECONDS/RADIUS`、`_peschta_apply_lure`、`_peschta_update_red_fruit` | `peschta_r9_gaps_regression`（幻象生效/过期/Boss 免疫） |
| 2 | `hundred_grudges` 需手动按钮 | `peschta_skills()` 每帧检查 `grudge_ready()`，满 100 自动消耗 30 爆发；按钮保留兜底，低于 100 不消耗 | `main.gd` `peschta_skills` | 自动消耗 30 / 不重复触发 / 99 保留 |
| 3 | `suffer_for_me` 缺「伙伴受伤 +20%」 | 新增 `damage_taken_multiplier()`（1.2），在 `absorb_player_damage` 与 `damage_companion` 两条路径都乘上；玩家承担份额不变 | `systems/peschta_companion.gd` | ×1.2 与玩家份额不变 |
| 4 | 雪恨缺两条来源 | ① 伙伴每次命中按伤害 `×2/100` 加雪恨（`resource_from_companion_damage`，追加伤害不重复）；② 完整循环基础 +8（`CYCLE_BASE_RESOURCE`），冬林终曲 +6/12/18 叠加 | `main.gd` 伙伴命中点、`companion:145/256` | 250 伤害→5 点；首圈 8、二圈 16、冬林三阶 26 |
| 5 | 节点 HP 文案与实际公式不符 | 文案改为「+0.15/0.30/0.45×玩家生命（伙伴生命约 +8%/+17%/+25%）」、无名替身 +0.20/0.40/0.60×；冬林改为「完整循环 +8，节点额外 +6/12/18」；公式不动，避免收尾期改数值 | `core/hero_spec_1_2.gd` | 文案含真实系数 + 三阶相对生命落在 24%–26% |

验证：新增 `tests/peschta_r9_gaps_regression.gd`（30 条断言）本地通过；全量套件与本轮 CI 结果见
`docs/DEV_1_2_DELIVERY_REPORT.md` §33。

## 8. batch 23 修复记录（2026-12-13 续）

在 batch 22 之后，把规格里「不依赖真机、也不需要重跑数值校准」的机制补齐：

| # | 规格条目 | 修法 | 代码位置 | 测试 |
| --- | --- | --- | --- | --- |
| 1 | 2.7 迷雾林：普通 15% / 精英 5%，Boss 只吃标记 | 引猎时普通敌人 15%、精英 5% 减速 2 秒并带 `mist_time`；Boss 进猎印但不减速；伙伴索敌对迷雾目标 +60 分 | `main.gd` `_peschta_apply_lure` / `_peschta_companion_target`、`peschta_companion.gd` MIST_* | `peschta_batch23_regression` |
| 2 | 2.7 长存之影：召回后短暂减伤 | 召回时置 `recall_shield_time = 3s`，受伤 ×0.8；`tick_boosts` 到期清零 | `peschta_companion.gd` `recall` / `damage_taken_multiplier` | 3 秒窗口与到期 |
| 3 | 2.4-A 守护冲击 + 守誓仇敌 | 守誓形态 3.5 秒一次、100 px、0.70×BP；命中者挂 4 秒 `vow_enemy_time` 并有冲击环 | `main.gd` `_peschta_guard_shock`、`peschta_companion.gd` GUARD_SHOCK_* | 命中/半径/不逐帧 |
| 4 | 2.6 雪恨用途：血色反击 | 上下文按钮新增「反击 30」：消耗 30，2.0×BP，130 px 范围 | `main.gd` `peschta_release_counter`、`companion.try_blood_counter` | 扣 30 / 不足不扣 |
| 5 | 2.6 雪恨用途：猎杀强化 | 「强化 25」：消耗 25，伙伴 4 秒 +35% 攻速、+20% 伤害，攻速走同一 `attack_interval()` | `main.gd` `peschta_release_hunt_boost`、`companion.attack_interval/attack_damage` | 间隔 /1.35、伤害 ×1.2、到期恢复 |
| 6 | 4.3 升级动态权重 | 基础 100、已投入 +8/级（封顶 +32）、最近 2 次出现 ×0.65、连续 3 次缺席 ×1.20、地板 20；`draft_history` 每级记录，重开清空 | `main.gd` `_branch_weight` / `_weighted_branch_order` / `_note_draft_offers` | 权重四则运算与 focus 优先 |
| 7 | 3.7 每 5 级觉醒表现 | 觉醒卡面追加「该分支伤害系数 +0.2×BP」，只对拉普兰德生效，其他角色保持原标签 | `main.gd` `_awakening_note` | 文案存在性 |
| 8 | 数据口径 | `data.gd` 迷雾林、不灭的影子文案改成与实现一致 | `data.gd:190/193` | 资产/文本审计 |

仍然留给 1.3（需要重跑数值校准或重做成长结构，不在收尾期动）：

- 18 个普通节点仍按「同分支 3 阶加码」实现，未拆成 18 个独立效果（VG-2 白枝反击、VG-3 誓约屏障、LP-2/3、TH-2/3、BE-1/2/3、NV-1/2/3、WF-1/2/3 的独立机制）。
- 6 条佩施塔进化的语义重写（规格版 unbroken_vow / last_companion / red_fruit_lure 伤害版 / splintering_bough 溅射 / pack_hunt 追加本体攻击 / resentment_blade 单体反击 / hundred_grudges 环形 / suffer_for_me 阈值反击 / threefold_rotation 6 秒增益 / winter_hunt 多目标追击）。
- 拉普兰德 12 条进化的逐条效果核对（ID 与文案已在 `data.gd`，本轮未逐条举证）。
- 数值探针与 Android 真机。

## 9. 结论与建议

1. batch 22 之后：R1、R3、R4、R5、R8 已落实；R2 的雪恨来源已补齐（循环 +8、伙伴有效伤害 +2）；
   R7 的 12 进化从 7/4/1 变为 10 条按文案生效 / 2 条部分（`mistwood` 数值时点、`enduring_shadow` 缺召回减伤）；
   R6 觉醒仍是数值阶跃、无独立表现，按「部分落实」表述。
2. **对外口径**：12 个进化 ID 全部可抽取，10 条按自身文案完整生效，2 条部分生效，无无效项；
   与 Notion 规格的语义差异（6 条重写、18 节点独立效果）仍在 1.3 范围。
3. ~~建议在 1.2 内修掉的最小集合~~ → **已在 batch 22 修完**（见 §7）：
   - ✅ `red_fruit_lure` 补真实诱饵（2 秒幻象牵引）；
   - ✅ `hundred_grudges` 改为「雪恨满 100 自动触发」；
   - ✅ `suffer_for_me` 补「伙伴受伤 +20%」；
   - ✅ 雪恨补「伙伴每 100 有效伤害 +2」与「基础循环 +8」；
   - ✅ 节点文案 HP 百分比改为「+0.15×玩家生命」口径。
4. 与规格的完整对齐（18 个独立节点、6 条进化语义重写、动态权重、守护冲击、血色反击、猎杀强化）
   建议整体推到 1.3，避免在收尾期改动核心战斗公式。


## batch 24 复核（18 节点 / 进化语义 / 拉普兰德 12 进化 / 平衡探针）

- **佩施塔 18 节点**：`core/hero_spec_1_2.gd` 的 `PESCHTA_NODE_TABLE` 已拆为 18 个独立 `effects`，
  `systems/peschta_companion.gd` 按节点 ID 驱动承伤、反击、屏障、猎印、雪恨、召回、形态计时；
  `tests/peschta_batch24_regression.gd` 42 断言覆盖逐节点效果与真实场景回调。
- **进化语义对齐规格**：10 条佩施塔进化按 2.7 节重写，`data.gd` 文案与实现同源；不屈誓约、
  红果诱饵、裂枝、群猎、积怨成刃、百怨归林、替我受苦、三相轮转、冬日狩猎、最后的同行者均在
  `main.gd` 有调用点，不再是死进化。
- **拉普兰德 12 进化**：月下连斩改为 6 层触发 + 每刃 2 秒冷却 + 0.35×BP；破碎临界 1.5 秒冷却 +
  0.75×BP；星之追猎 2 秒后清零；残月冷却 ×1.2；永猎额外 +4 秒；星群扩散为额外第五枚幻刃且
  伤害 35%；血色回响、静默领域、月蚀反噬（封顶 3.0×BP）、群刃终幕、无尽追逐全部接入命中/击杀/
  爆发结束路径。`tests/lappland_batch24_regression.gd` 29 断言逐条核验。
- **数值平衡**：`tests/balance_probe_1_2.gd` 输出两名英雄对两名 Boss 的理论 TTK（76.4/92.8 s 与
  69.4/84.4 s），落在 40–240 秒窗口。属静态数学验证，`BALANCE_VERIFIED` 仍为 `false`，真机数据
  待用户侧按 Android 清单记录，见 `docs/BALANCE_1_2_PROBE.md`。
- 本轮全量：80/80 GDScript 套件 PASS，5 项 Python 审计 rc=0。
