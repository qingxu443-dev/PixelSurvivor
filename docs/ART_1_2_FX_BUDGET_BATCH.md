# 1.2 同屏特效优先级与合并（batch 8）

收 batch 7 结尾那条欠账：「同屏多个技能时上限由 `VFX_MAX_LIVE` 统一截断，未做优先级」。
高难度后期十来个技能同时结算时，原来会无条件砍掉**最早**的条目，被砍的往往正是正在读的
技能本体或 Boss 预警，留下的反而是火花、血点这类噪声。本批只改表现层的取舍顺序与合并规则，
不动任何数值、判定与技能逻辑；`BALANCE_VERIFIED` 仍为 false。

## 做法

### 1. 技能族带优先级

`systems/skill_fx_1_2.gd` 的 `KINDS` 每项加 `prio`，新增 `priority(kind)`：

| prio | 技能族 | 理由 |
|---|---|---|
| 3 | `blood` 血红之域、`blade` 群刃解放、`rift` 相位裂隙 | 招牌技能，读条长、信息量大，丢了玩家会以为技能没放出来 |
| 2 | `rune` / `slash` / `sight` / `gear` / `well` / `thorn` | 常规技能 |
| 1 | 未登记技能，以及火花、血点、冲击波等非施法特效 | 纯噪声 |

### 2. 同族合并

`skill_fx()` 先做合并判定：**同 kind + 位置相距 ≤ `MERGE_DISTANCE`(40px) + 剩余寿命仍高于
`MERGE_WINDOW`(0.55) 的总时长**（即还在「收束格」）时，不新建条目，而是把现有那条的位置、
寿命、半径刷回满值。多目标技能一次结算只留一张同形符文，不再叠四五张。

### 3. 施法特效单独限额

`MAX_LIVE = 6`：施法条目满额时，先淘汰「优先级最低、剩余寿命最短」的那条，再插入新的。
招牌技能在满额时仍能入列，被挤掉的是常规技能。

### 4. 全局预算按优先级淘汰

原来 `cleanup()` 里 `fx = fx.slice(fx.size() - VFX_MAX_LIVE)` 是「留下最新的 48 条」；
现在抽成 `trim_fx_budget()`，按 **prio 升序 → 剩余寿命升序** 淘汰，`VFX_MAX_LIVE`(48) 不变。
`cleanup()` 只调这一行，行为对未标 prio 的旧条目等价于「先砍寿命最短的」。

## 验证

| 项 | 结果 |
|---|---|
| `tests/skill_fx_1_2_regression.gd` | SKILL FX 1.2 PASS: 65 断言（batch 7 的 51 + 本批 14） |
| 本批新增断言 | 优先级表 / 未登记回退 1 / 条目带 prio / 同位置同族合并 / 不同位置不合并 / 九族全打不超 `MAX_LIVE` / 满额时招牌仍入列且挤掉常规 / `trim_fx_budget` 砍到 48 且保住招牌、只砍火花 |
| Godot 测试脚本 | 65 个全过，无 `SCRIPT ERROR` / `Parse Error` |
| Python 审计 | `source_audit` PASS、`regression_audit` 153/153、`gdscript_sanity` 151 文件 PASS、`upgrade_audit` 54 支 PASS、`asset_integrity_audit` 15 项 PASS |
| 虚拟显示实拍 | 九族同时打一遍（960×540），实际只画 6 条，画面仍可读：刀刃/荆棘/准星互不糊死 |

## 仍未做

- Android 真机验收（拆包、帧率、触控热区、小屏可读性）：只能实机做，本批未涉及；
- 九角色 × 3 战术模块：按用户要求本版不做。
