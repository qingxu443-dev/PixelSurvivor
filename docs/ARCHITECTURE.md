# 架构说明

写给下一次要改这份代码的人（包括未来的自己和 AI 助手）。目标是让你在动手前知道东西在哪、能改什么、以及**哪些地方改了会赔本**。

## 模块地图

```
main.gd              主场景脚本。战斗、敌人、UI、绘制、结算全在这里
data.gd              角色表（7 名）、怪物、通用强化、藏品（13 件）
art.gd               像素贴图。角色 / 敌人 sprite 由字符网格生成
core/mode_registry.gd   模式、挑战、地图、难度、评级条件的声明式配置
core/run_config.gd      单局配置（run_id / seed / 角色 / 挑战）
core/hero_unlocks.gd    角色解锁权限（塞梅尔维斯的试炼豁免）
data/challenge_skills.gd  挑战专属升级池 + 数值调优常量 TUNING
data/content_catalog.gd   精英、Boss、事件、设施、组合进化的目录
systems/record_store.gd   战绩账本（JSON，schema v2，原子替换 + 备份）
systems/save_manager.gd   档案（profile）读写、备份、恢复
systems/dev_log.gd        调试构建下的 jsonl 诊断日志
systems/vfx_library.gd    PVFX 素材库：把 .tres 摊平成纯数据供 _draw 使用
challenges/               各挑战的局内运行器，持有 host 引用
assets/vfx/               PVFX Foundry 素材（strict/grid）+ 由 tools/pvfx_batch_import.gd 生成的 .tres
```

## 依赖方向

严格单向：`main.gd → core/ data/ systems/ challenges/`。

**反向引用为 0 处**，全仓库也没有循环依赖和死函数。改动时请保持这条。想验证：

```bash
grep -rn "main.gd\|preload.*main" core/ systems/ challenges/
# 期望只匹配到注释
```

这条约束的实际价值：存档、评级、配置都能脱离场景单独测试，19 个测试套件里有一半不启动游戏。

## 挑战运行器的模式（推荐继续沿用）

`challenges/*.gd` 是 `RefCounted`，由 `main.gd` 创建并持有，通过一个**窄接口**反向调用宿主：

| 运行器 | 摸宿主的成员数 |
|---|---|
| `flame_calamity_runner.gd` | 10 |
| `flame_branch_runtime.gd` | 14 |
| `crimson_circulation_runner.gd` | 约 12 |

接口只有这些类别：`enemies` `hit()` `hurt_player()` `spawn_fixed_entity()` `add_zone()` `say()` `fx` `time` `bp()` `lv()` `pos` `mode_id` `challenge_id` `hero`。

**新增挑战就按这个来**：声明式配置进 `mode_registry.gd`，局内状态机进 `challenges/`，不要往 `main.gd` 里再塞一个 `match challenge_id`。

## 加东西怎么加

**加挑战**：`mode_registry.gd` 的 `CHALLENGES` 加一项（身份、时限、角色、地图、HUD、`pool`、`rating`、`rewards`），升级池写 `challenge_skills.gd`，运行器写 `challenges/`。跑 `tests/challenge_flow_regression.gd`，它会检查配置完整性 —— 漏字段直接失败。

挑战池是**替换**角色表，不是追加。所以池里必须放角色的主攻分支（塞梅尔维斯的 `coagulation`），并用 `"focus"` 声明它，否则 `lv(主攻) == 0`，Boss 在时限内根本打不死。`docs/CRIMSON_BALANCE_BASELINE.md` 记录了这次事故的完整数据。

**加角色**：`data.gd` 的 `CHARACTERS` 加六条分支 + 十二个进化，`art.gd` 加一张字符网格贴图，`main.gd` 加一个 `xxx_skills(delta)` 并在 `attack()` 的 match 里挂上。`tests/content_audit.gd` 会验 7 角色 / 42 分支 / 84 进化的总数 —— 加角色时这几个数字要同步改。

**调数值**：挑战数值只改 `challenge_skills.gd` 的 `TUNING`，不要碰玩法循环。

## 已知问题（改之前先知道）

1. **`main.gd` 约 5,300 行、197 个函数、237 个模块级状态字段**，其中 194 个被引用 5 次以上。它是 god object。
2. **分节注释不可信**。标着 `# ==== 弹窗 ====` 的那一段实际有 1,700 多行，里面混着相位挑战玩法、事件设施、结算和升级卡片。找代码请用函数名搜，不要按注释定位。
3. **`choose()` 是 170 行的纯 if 链**，加一个菜单项就要改它。
4. **测试通过 `game.set()/get()` 直接读写 143 个字段**，还会 `game.call("_sem_spawn_rune")` 直接调私有函数。这意味着重命名字段或私有函数会炸掉测试。

## 不要做的事

**不要按职责把 237 个字段拆成多个类。** 这些字段互相引用极密（`skills` 被引用 139 次、`enemies` 82 次、`time` 72 次）。拆开的结果是一堆 getter 和传参，可读性反而下降。

**不要引入 ECS 或信号总线。** 当前是单场景、单脚本、零信号。这个规模下，直接调用比事件解耦更容易追踪。

**不要动 `record_store.gd` 的原子替换流程。** 临时文件 → 校验 → 重命名，每一步都有对应测试（含磁盘故障注入）。看起来啰嗦，但那几条路径都是真踩过的坑。

**不要给特效建节点池。** 所有画面都在 `_draw` 里画，`fx` 数组负责生命周期。精灵特效只是往这个数组里加 `{"type":"sprite"}`，绘制时按 `life/total` 算帧。加一层 `AnimatedSprite2D` 池会引入第二套"什么时候回收"的规则，而 `fx` 已经有一套了。同理，不要为了特效引入 `CanvasItem` 子节点。

**不要给飞行物贴素材图。** 弹体只有 3-9 像素，而 tracer 类素材 56-72 像素长，贴在弹体上会比开枪的角色还长。更麻烦的是它要逐帧跟随 `shots` 里的条目，等于给 `fx` 引入第二种生命周期，以及"弹体半路消失、特效跟着谁"的分支。现在用"枪口 + 命中"两端包住一次射击，读起来已经像一发子弹。

**不要把冲击波画成实心圆。** `fx` 里的 `ring` 曾经直接 `draw_circle`，颜色还完全不透明：血红之域每次脉冲会甩出一张 145–200 px 的纯红大盘，法师爆炸是一张 100 px 的橙盘，视野就是这么被糊住的。现在 `ring` 是"边扩边淡的描边环"，实心只留给需要看覆盖面的 `flash`，而且上限 45% 不透明度。要加冲击波就用 `ring`，不要自己 `draw_circle`。

**不要在 `_draw_vfx_sprite` 里设了变换不还原。** 带 `angle` 的条目会 `draw_set_transform`，画完必须复位成 `Vector2.ZERO, 0.0, Vector2.ONE`，否则同一帧后面所有绘制都会跟着偏。

**不要用椭圆素材做范围提示。** `telegraphs/aoe-circle-warn` 是 96×64，为斜视角地面投影而画；本作是正交俯视、按圆判定。玩家会照椭圆的边站，然后吃到判定内的伤害。范围提示要么用程序化的正圆（现有做法），要么等有正圆素材。

**不要把环形素材居中贴在角色身上。** 角色本身就带一圈 14 px 的队伍色 `draw_arc`，再叠一张 64×64 的火焰/魔法环，两张环会合成一个"护盾"，而它其实只是施法起手。所有 cast 素材都是环，换一张没用，要用位置解决：沿朝向推出去，推到圆环的最近边缘落在身体之外。

**不要在 `_draw` 里遍历无界容器。** 世界层每帧无条件画 `gems`、`hearts`、`chests`、`enemies`。这些容器一旦没有上限，绘制量就跟着游戏时长涨——30 分钟无限局曾攒下 1557 个没被拾取的精英宝箱，每个宝箱每帧两次 `draw_rect`。现在宝箱在 `cleanup()` 里截到最近 32 个，宝石/生命/宝箱在 `_draw` 里只画 460 px 内的。加新的世界层容器时，同时给它上限和距离裁剪。

## 判断标准

一个改动是否"架构上 OK"，看三点：

1. 有没有破坏单向依赖
2. 新逻辑是在 `challenges/` 或 `data/` 里，还是又往 `main.gd` 里加
3. 对应的行为有没有测试

三条都满足，随便改。
