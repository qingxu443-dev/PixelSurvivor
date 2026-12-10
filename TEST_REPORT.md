# 测试报告

Last updated: 2026-12-11（1.0，dev/1.0）

## 怎么跑

```bash
# 静态审计
python3 tests/source_audit.py
python3 tests/regression_audit.py
python3 tests/gdscript_sanity.py

# 全部 21 个 Godot 套件
for t in tests/*.gd; do
  printf '%-40s ' "$(basename "$t" .gd)"
  godot --headless --path . --script "res://$t" 2>&1 | grep -E 'PASS|FAIL' | tail -1
done
```

`tests/probes/` 下是输出数据、不做断言的诊断脚本，不参与上面的循环。

## GDScript 套件

22 个套件，905 条断言。

| 套件 | 断言 | 覆盖 |
|---|---:|---|
| `vfx_sprites_regression` | 136 | 九个 PVFX 素材的摊平、帧时长与轴心换算、缺素材降级、并发上限、视野裁剪、跨局节流清零、真实命中/击杀路径 |
| `vfx_skills_regression` | 90 | 十一个第二批素材、七角色施法配置、朝向旋转、节流按角色独立、骑士挥砍、相位冲刺、血红之域、引力球爆点、火焰弹爆燃 |
| `ui_layout_regression` | 58 | 五张升级卡与七张角色卡的内容不溢出卡片、卡高随描述自适应、紧凑卡不变形、冲击波是描边环、`total` 补齐、法师爆炸同时有贴图与范围环 |
| `interactive_regression` | 129 | 真实 UI 按钮信号、导航、档案、滚动、触控移动与瞄准、战斗、升级、暂停、藏品箱、备份创建/列表/恢复、Boss 胜利、事件波次、设施奖励 |
| `semmelweis_regression` | 78 | 血液经济、献血底线、护盾不可代付、同目标血液窗、六分支里程碑、十二进化、领域脉冲与结算 |
| `crimson_circulation_regression` | 83 | 三节点建/修/损毁、污染轮换与清污、Boss 阶段与逆向施法、种子确定性、同帧仲裁 |
| `challenge_flow_regression` | 51 | 配置完整性、五档评级边界、快速重开、种子复现、跨模式泄漏、奖励幂等 |
| `challenge_content_regression` | 36 | 火焰六分支、相位九进化、两个挑战 Boss 的 spec、专属敌人、档案页、失败原因映射 |
| `challenge_matrix_regression` | 33 | 突围 119/120/121、试炼逐波数量、机械核心 9:00、两个新 Boss 的出现与锁血 |
| `flame_calamity_regression` | 31 | 可燃节点图、四态机、传播上限、三火种、Boss 减伤与锁血 |
| `crimson_full_flow_regression` | 31 | 猩红循环超时路径与结局判定 |
| `record_store_disk_regression` | 27 | 真实 `user://` 文件的迁移、旧字段保留、损坏与未来 schema 只读保护、替换失败注入 |
| `phase_dodge_regression` | 25 | 破绽槽、去重、窗口、六分支、暴露状态机 |
| `record_store_regression` | 21 | 账本写入、最佳成绩、最近十局、累计计数、奖励幂等 |
| `hero_unlock_regression` | 20 | 角色解锁策略、试炼豁免范围、越权拦截 |
| `save_migration_regression` | 17 | 档案增量迁移、未知字段保留、损坏只读 |
| `mode_regression` | 13 | 无限模式阶段推进、生存 20/30 分钟边界、突围触发、试炼波次、机械军团超时 |
| `semmelweis_art_regression` | 10 | 角色贴图尺寸与肖像帧 |
| `relic_inventory_regression` | 9 | 藏品库存无上限、消耗后再次获取、空池护盾兜底 |
| `semmelweis_unlock_flow_regression` | 7 | 锁定状态下被重定向到猩红循环、进入试炼不解锁 |
| `runtime_smoke` | — | 主场景启动、六角色与各模式开局 |
| `content_audit` | — | 引擎级数据表校验：7 角色 / 42 分支 / 84 进化 / 13 藏品 |

## 静态审计

| 脚本 | 结果 | 内容 |
|---|---|---|
| `source_audit.py` | PASS | 源码盘点与必需的角色/分支/强化计数 |
| `regression_audit.py` | 150/150 PASS | 源码级断言：模式、事件、设施、Boss、精英、纪录、存档、触控布局、UI 导航 |
| `gdscript_sanity.py` | PASS | 48 个 GDScript 文件的结构与词法启发式检查 |

## 这套测试没证明什么

**CI 通过 ≠ 真机通过。** 以下全部未验证：

1. **真机触控**：多点触控、双指同步、安全区、后台切回、多屏幕比例。
2. **长局性能**：30 与 60 分钟无限局已有 headless 探针，逐分钟记录容器数量、单步逻辑耗时与内存（见 `docs/LONG_SESSION_BASELINE.md`，两次真实问题就是它抓到的）。真机帧率、`_draw` 绘制成本与热降频仍未验证。
3. **平衡手感**：相位闪避、火焰灾厄、猩红循环三关的数值都是首轮基线，见 `docs/CRIMSON_BALANCE_BASELINE.md` 的实测数据。
4. **视觉**：猩红循环的节点、污染区、无脉之核全部是程序化绘制，没有在真机上看过。
5. **导出**：Android 导出预设已入库（`docs/ANDROID_EXPORT.md`），但模板、SDK 与签名未配置，还没有出过包。
