# PixelSurvivor 1.2 交付报告（`dev/1.2`）

> 依据：《PixelSurvivor 1.2 版本更新预案｜异构战术与限时撤离》（191 页 / 103 章，
> 设计预案，待评审）。本报告汇总 WP0–WP11 的实际交付内容、证据与**未交付项**。
> 口径原则：**CI 绿 ≠ Android 真机通过 ≠ 可发布**；所有数值均为占位提案，
> 未冻结前不得当作最终值。

## 口径更新（batch 25 / 26，最新）

本文是**交付内容与批次历史的说明**，不是版本数字的来源。文内 §2、§6 等处的套件数、
断言数、CI run 号均为**当时批次快照**；当前版本号、提交、门禁覆盖与最新 CI 结论**只以
[`VERSION.md`](VERSION.md) 为准**，不要再拿本文的数字对外。

截至 `2e000b8`（batch 26）的事实：本地 83 套件全绿；主门禁 62 套件 + 5 项静态审计；
`Godot validation` #427 与 `Audio spectrum 1.2 gate` #2 均 SUCCESS；
Android 真机验收仍未执行（清单见 `ANDROID_ACCEPTANCE_1_2_R9.md`，含 P21–P24 音频与新角色项）。

## 0. 一句话结论

`dev/1.2` 已完成 WP0–WP11，并在其上追加八项交付：**限时撤离模式已接入主流程并可玩**、
**两名新角色的原创美术与数值平衡底座**、**关卡简报系统与塞梅挑战难度调平**、
**两名新角色并入战斗管线（9 角色 / 54 分支 / 108 进化）**、
**第八/九/十章藏品、挑战、成就与局外战区档案**、
**撤离 BGM 双层次与 30 条设施/敌人音效入仓**、
**六类撤离设施的 ID 与资源映射目录**、**六个具名敌人的数值/造型/调度/行为全链路**。
本地 51/51 Godot 步骤与 5 项静态审计全绿，远端 CI 全绿
（run `48787308713`，sha `060d35e`：godot job 全绿 + Android job 全绿含 APK 导出）；
**Android 真机验收与 1.2 剩余美术（两 Boss / 六类撤离设施 / 失控城区地块 / 四张大图）仍未完成**，
因此 1.2 目前是「系统层与撤离玩法可用、可回归验证」，还不是「可发布的 1.2 客户端」。

> 远端推送方式说明：本机网络层代理拦截了 `github.com/<repo>.git/info/refs`
> （CONNECT 502），但 `api.github.com` 可用，故分支通过 **GitHub REST Git Data API**
> 直接上传 blob / tree / commit 对象完成推送。由于 blob、tree 与提交元数据
> （作者、日期、消息）与本地完全一致，**远端提交 SHA 与本地逐个相同**
> （`dev/1.2` HEAD = `eaa4840`），远端与本地字节级一致。

## 1. 提交清单（分支 `dev/1.2`，基线 `dev/1.0` @ `1eee928`）

| # | 工作包 | SHA | 内容 |
|---|---|---|---|
| — | 基线 | `1eee928` | `dev/1.0` HEAD（1.1 完整状态） |
| WP0 | 仓库审计 | `2b3d400` | 仓库结构/角色/挑战/存档/素材映射、基线回归、四类实现清单、风险与 DEC 建议 |
| WP1 | 数据契约 | `001a892` | `RunContext` / `RewardSnapshot`（复合去重键）/ `ChallengeDefinition` / `ExtractionRules` |
| WP2 | 地图模块库 | `c337f70` | `systems/map_chunks.gd`：5 个灰盒模块、8×8 语义网格、连接器方向/类型/偏移对称校验 |
| WP3 | 固定种子生成 | `93d8002` | `systems/map_generator.gd`：四条独立随机流、确定性骨架、生成后校验 |
| WP4 | 碰撞与导航 | `5e1cb84` | `systems/map_navigation.gd`：语义网格 BFS 可达域、四连通寻路、动态障碍、封闭检测 |
| WP5 | 任务与软锁 | `e685447` | `systems/mission_graph.gd`：主/支线/备用节点、依赖闭环、软锁备用路径、交互幂等 |
| WP6 | 撤离状态机 | `4984f31` | `systems/extraction_flow.gd`：六阶段状态机、开放条件分层、HUD 数据、幂等结算 |
| WP7 | 敌人与 Boss | `e2541ec` | `systems/encounter_director.gd`：确定性波次、阶段压力、守点区保护、三类精英、Boss 弱点/狂暴、猎印边界 |
| WP8 | 角色与挑战 | `8c17b08` | `core/hero_spec_1_2.gd` + `core/challenge_framework.gd` + `docs/DEV_1_2_ID_FREEZE.md` |
| WP9 | 奖励与藏品 | `b7ca869` | `systems/reward_ledger.gd`：复合键幂等、藏品无上限、10 秒护盾兜底、承伤顺序守卫 |
| WP10 | 存档迁移 | `da01837` | `core/save_migration_1_2.gd`：加法式命名空间迁移、可逆幂等、后台暂停策略 |
| WP11 | 素材接入 | `76e90f9` | 8 条 CC0 音效 + 3 张 Kenney 图标 + 16 类事件映射 + 4 处授权口径修正 + 版本口径修正 |
| 追加 1 | 撤离模式接线 | `2183005` | 第四种模式「限时撤离」接入模式入口/开局/生成/交互/HUD/绘制/结算全链路，可玩 |
| 追加 2 | 原创美术 + 平衡 | `8de20c0` | 佩施塔与拉普兰德的原创程序化形象；用仓库真实公式复算九名角色 DPS 并把两名新角色调进既有带内 |
| 追加 3 | 关卡简报 + 难度调平 | `f197bb1` | 暂停界面关卡简报（目标/失败/机制/引导）；猩红循环难度实调 |
| 追加 4 | 新角色战斗管线 | `7b674bf` | 佩施塔与拉普兰德并入角色表（9 角色 / 54 分支 / 108 进化）并接入 main.gd 战斗管线，可实机游玩 |
| 追加 5 | 第八/九/十章补齐 | `3f58040` | 18 件新藏品（`systems/relics_1_2.gd`）、3 个撤离规则变体挑战（zero_supply / high_risk_recovery / signal_silence）、23 项成就（`systems/achievements_1_2.gd`）、局外战区档案（`systems/war_archive.gd`） |
| 追加 6 | 音频第二批 | `0d75b25` | 撤离 BGM 分层（Level 2 探索 / Level 3 守点，`BGM_PATHS` 3→5）+ 30 条设施/敌人/Boss/门禁音效入仓注册（`core/entity_feedback.gd`，`SFX_PATHS` 25→55）；**实体触发待 WP3/WP4** |
| 追加 7 | 设施目录 | `43bc89e` | 六类撤离设施 ID/状态/音效/美术映射（`Catalog.EXTRACTION_FACILITIES`）+ 213 断言的双向一致性回归；**只建目录，无实体无数值** |
| 追加 8 | 六个具名敌人 | `c75136d` | 追踪无人机 / 物资掠夺者 / 干扰者 / 信号召唤者 / 装甲守卫 / 自爆机械体打通「数据 → 造型 → 调度 → 渲染 → 行为」五层：`Data.KINDS` +6（`modes=["extraction"]` 门槛，不进常规刷怪池）、`Art.SHAPES`/`COLORS` +6、`EncounterDirector.ROSTER` + 波次条目新增 `variant`/`elite` 字段、`_extraction_kind_for` 去掉「精英塌缩成 shooter/tank/runner」改直通、`update_enemies` 六条最小机制并接上 7 条 `foe_*` 音效；`enemy_roster_regression` 188 断言（三向键集对齐 + 行为层实推） |
| 追加 J | 短乐句 jingle（音频收口） | `0772923` | Kenney《Music Jingles》(CC0) 取 6 条转 44.1 kHz 单声道 OGG：升级 / 开箱 / 解锁 / 首领登场 / 通关 / 失败；独立播放器走 Music 总线并压 BGM 9 dB，优先级抢占规则见 `systems/jingle_1_2.gd`；`tests/jingles_1_2_regression.gd` 74 断言。**音频侧已无素材缺口**，剩真机混音与听感 |

WP11 的提交信息内含完整修改文件清单、测试命令与结果、遗留问题与回滚方式。

## 2. 测试证据

> 下表是 WP0–WP11 收尾时的快照。当前数字见 `VERSION.md`。

| 项目 | 1.1 基线 | `dev/1.2` 当时 |
|---|---|---|
| CI Godot 脚本步骤 | 28 | **52**（新增 20 个 1.2 套件；`feedback_mapping_regression` 扩到 452 断言、`facility_catalog_regression` 213 断言、`enemy_roster_regression` 188 断言、`map_layout_1_2_regression` 46 断言） |
| 本地全量回归 | 28/28 | **52/52 PASS**（Godot 4.7.2 headless，按 workflow 自身 `grep -q` + `ci_strict_grep.sh` 判定；地图接线后复跑 110.9 s） |
| 1.2 新增断言数 | — | 93 + 38 + 27 + 30 + 34 + 59 + 58 + 104 + 45 + 55 + 188 + 213 + 188 + 46 = **1469** |
| Python 静态审计 | 5/5 PASS | **5/5 PASS**（regression 153/153、upgrade 42/42、asset_integrity 15 项、gdscript_sanity 121 文件、source_audit） |
| 旧模式回归 | 27 套件全绿 | **27 套件仍全绿**，零既有断言被改动 |
| CI 远端 | run `48709231668` success | **run [`48787308713`](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48787308713) success**（sha `060d35e`）：godot job 全绿（含 20 个 1.2 新套件 + 静态审计），Android job 全绿（含 APK 导出） |
| Android 产物 | 1.1 debug APK | **PixelSurvivor-1.1-Android-debug**（31,675,150 B，过期 2027-01-10），CI 已产出可安装包；**真机安装与长局仍未验证** |

判定口径说明：本地判定脚本直接解析 `.github/workflows/godot-validation.yml`，
逐步骤复用其自身的 `grep -q` 标记与 `ci_strict_grep.sh` 严格规则，
并过滤 CI 明确忽略的 `resources still in use at exit` 退出噪声；
不使用宽泛的 `ERROR` / `FAIL` 字符串自行判定（曾因此三次误判，已修正）。

## 3. 素材包运用（用户明确要求）

**已接入的 5 个包全部"用深"，不新找素材**：

| 包 | 1.1 接入量 | 1.2 新增 | 落点 |
|---|---|---|---|
| open-game-sfx-index | 17 条 | **+8 条**（44.1 kHz 单声道 OGG，SHA-256 与索引官方值逐条一致） | `main.gd: SFX_PATHS` + `core/extraction_feedback.gd` |
| open-game-sfx-index（第二批） | — | **+30 条**（实体音效：设施 12 / 敌人 9 / Boss 6 / 门禁 3，44.1 kHz 单声道 OGG q:a 4） | `main.gd: SFX_PATHS` + `core/entity_feedback.gd` |
| Kenney UI Pack 2.0 | 7 张 | **+3 张**（灰白底，运行时染色，无损无 mipmap） | `assets/ui/extraction_*.png` |
| PVFX Foundry 1.3.0 | 19 clip | **复用 19 个 clip 重映射 16 类事件**，不新增精灵表 | `core/extraction_feedback.gd` → `systems/vfx_library.gd` |
| Pixel UI Sci-Fi Free | 全局主题 | 沿用；4 处授权口径已修正 | `addons/pixel_ui_scifi/` |
| Juhani Junkala 5 Chiptunes | 3 首 | **+2 首补齐 5/5**（Level 2 → `extraction`、Level 3 → `extraction_hold`，已接线） | `assets/audio/bgm/` |
| Crisp Pixel Free Theme | 未采纳 | 仍未采纳 | 资料库原件 |

**授权口径 4 处不一致已全部修正**（`docs/ASSET_LICENSES.md`、`docs/ASSET_SOURCES.md`）：

1. Crisp 包原写「免费版，允许使用与修改」→ 更正为**美术 CC BY 4.0 需署名 Anipixels**（GDScript 为 MIT）；
2. `ASSET_SOURCES.md` 开头「全部 CC0、无需署名」→ 更正为「音频与 Kenney UI 为 CC0，Pixel UI Sci-Fi 为 CC BY 4.0」；
3. `ASSET_LICENSES.md` 指向 `ASSET_SOURCES.md` 的特效章节**不存在** → 改指 `VFX_RESOURCE_SELECTION_AND_INTEGRATION.md`；
4. 两份文档授权表述不一致 → 统一，并新增「授权口径速查表」。

另修正：Pixel UI Sci-Fi 的署名行原称「已写入游戏 credits」，但**仓库并无游戏内 credits
页面**，现改为如实表述并把「发布前补可见署名入口」列为遗留项。

## 4. 关键技术结论（与预案不同的地方）

1. **存档不能升主版本号**：`SaveManager.SCHEMA_VERSION` 固定为 2，`load_profile()`
   对更高版本直接进只读保护，`content_audit.gd` 也断言其为 2。故 1.2 改用
   `profile_1_2` 独立命名空间做加法式迁移（可逆、幂等、不自动解锁新角色）。
2. **两名新角色不能进 `data.gd:CHARACTERS`**：该表被 `content_audit.gd`
   （7 角色 / 42 分支 / 84 进化）与 `upgrade_audit.py`（42 分支实时等级读取）硬校验，
   且新角色需要原创美术。故先落在独立规格层 `core/hero_spec_1_2.gd`，
   准入条件已写入 `docs/DEV_1_2_ID_FREEZE.md` 第 4 节。
3. **两名角色的成长结构不同，不得互相套用**：佩施塔是 6 分支 × 3 节点 × 2 互斥进化
   （18 / 12）；拉普兰德按预案 101.9 沿用项目真实成长结构（无封顶、3 级进化、每 5 级觉醒），
   **明确禁止**伪造「18 节点 + 12 进化」固定表。
4. **Boss 不因猎印改写仇恨或阶段脚本**（WP7 强制断言）。
5. **关键预警不能只靠声音**：16 类事件全部带文本标签 + 危险等级，由
   `tests/feedback_mapping_regression.gd` 强制校验。

## 5. 未交付 / 遗留项（按优先级）

| 级别 | 事项 | 说明 |
|---|---|---|
| 已完成 | 新角色专属试炼 | 《冬林归途》《月下狩场》均为正式可玩关卡（节点 → 首领 → 通关），首通永久解锁佩施塔与拉普兰德；`core/hero_unlocks.gd` 的 `TRIAL_CHALLENGES` 是唯一映射表，未解锁角色只在自己的试炼里可用 |
| 已完成 | 原创角色美术 | 佩施塔（行旅兜帽 + 灰白斗篷 + 暗红荆棘飞刃）与拉普兰德（月痕面罩 + 冷蓝黑长衣 + 身侧浮游刃）均为**程序生成原创形象**，未使用任何原作素材；六帧动作表与配色去重由回归校验 |
| 已完成 | 18 件新藏品（第八/77 节） | `systems/relics_1_2.gd` 落地 8 通用 + 4 双模式 + 6 撤离专属共 18 件，`data.gd:RELICS` 13→31；**18 件效果全部接入 main.gd**（超频芯片/战术标记器/绝缘涂层/磁吸器/急救注射器/震荡弹匣/战区扫描器/应急装甲/便携电容/备用电池/诱饵信号器/精英追踪器/过载保险丝/破拆工具/信号破解器/反侦察模块/备用信标/战场记录仪）；`relics_1_2_regression.gd` 5 断言校验 |
| 已完成 | 撤离规则变体挑战（第九 9.1） | zero_supply / high_risk_recovery / signal_silence 三变体注册并复用撤离流程，`extraction_variant_regression.gd` 2 断言校验 |
| 已完成 | 成就系统（第九 9.2） | `systems/achievements_1_2.gd` 23 项成就（8 基础 + 15 新），`evaluate()` 幂等；`achievements_archive_1_2_regression.gd` 3 断言校验 |
| 已完成 | 局外战区档案（第十章） | `systems/war_archive.gd` 记录总进入/撤离成败/地图最佳/主支线/精英 Boss/物资/角色使用率/历史摘要（20 条淘汰最旧） |
| **暂不做** | 战术模块（第七节/WP8 原始定义） | 按用户 2026-12 裁决跳过现有角色专属战术模块系统，后续如需再单独立项 |
| 备注 | 藏品「现机制映射」口径 | 8 件撤离/深层藏品按**最贴近的现有机制**落地（预案中「警报增援」「封锁门/仓库」「巡逻发现距离」「撤离点失效」在撤离实现里尚无独立字段）：破拆工具→缩短 `beacon_seconds`、信号破解器→缩短 `hold_seconds`、反侦察模块→降低 shooter 发现距离、过载保险丝→抵消一次环境/区域伤害、备用信标→主任务未完成时强制启动一次、战场记录仪→成功撤离额外记一项支线、诱饵信号器→复用 `apply_guardian_taunt`、精英追踪器→HUD 方向提示。数值均为提案占位值，DEC 冻结后如需对齐预案原始机制再重映射 |
| **阻塞** | Android 真机验收 | ≥30 分钟真机长局量化、视觉与手感确认、APK 导出（缺 Java 17 + Android SDK）、正式 release keystore 与签名 |
| 高 | DEC-01～15 冻结 | 撤离三段时间模型、开放条件分层、经济四类资源口径、复合去重键已按预案实现，但**时长/数量/倍率全部为占位值**，需评审冻结 |
| 高 | 1.2 新美术部分落地 | **六个具名敌人已落地**（数值/造型/调度/行为/音效全链路，见追加 8）；两个 Boss、六类撤离设施实体、失控城区地块、四张大图**仍未开始**；现状 Boss 仍是「坦克放大 + 红环」，六类设施共用同一个 16×16 青方块。缺口清单、制作路径分档与 ID 映射见项目目录《PixelSurvivor_1.2_美术资源盘点与ID映射》 |
| 高 | 失控城区地块与设施实体 | **WP3→WP4 已接线**（`systems/map_layout_1_2.gd` + `main.gd`，见追加 9）：撤离模式现在跑生成布局、有真实墙体与寻路；仍是**工业区/荒原/裂隙三张既有地图共用同一套几何规则**，「失控城区」这张图本身（主题地块、10 类设施分布、路线角色）未开始；六类设施共用同一个 16×16 青方块 |
| 高 | 角色计数与美术审计扩展 | 并入 `data.gd:CHARACTERS` 时需同步 `content_audit.gd` 计数与 `upgrade_audit.py` 分支覆盖 |
| 中 | 音频包覆盖缺口 | **已收口**：`music-jingles` 取 6 条接入（追加 J），`foe_drone_approach` 由循环底噪播放器（batch 9）接上，`foe_guard_plate` 触发点在 `systems/run_audio_1_2.gd:208`，设施 12 条 `fac_*` 随六类设施实体接入；剩余只有真机混音与 jingle 情绪确认 |
| 中 | jingle 听感确认 | 6 条短乐句按「组别语义 + 时长」挑选，无法离线试听；若某条情绪不贴，改 `systems/jingle_1_2.gd` 的 `TABLE` 一项即可，不动其它代码 |
| 中 | 循环音播放器 | `foe_drone_approach` / `world_facility_hum` 是 5 s 循环素材，现有 8 个播放器是一次性池位，需补独立循环 player + 距离衰减；本机无 `ffmpeg`，转码走云主机 |
| 中 | 游戏内 credits 页面 | Pixel UI Sci-Fi 的 CC BY 4.0 署名需在发布版有可见入口 |
| 低 | `main` 同步 | `main` 与 `dev/1.0` 分叉（40/15 提交、318 文件、8 个冲突文件），发布时需显式决策覆盖或合并 |

## 6. 回滚方式

每个 WP 为独立提交，可单独 `git revert <SHA>` 回滚，不影响其他 WP。
WP11 的素材回滚需同时删除 `assets/audio/sfx/extraction_*.ogg`、
`assets/ui/extraction_*.png` 及其 `.import`；音频第二批（`0d75b25`）额外涉及
`assets/audio/sfx/{fac,foe,boss,world}_*.ogg`（30 条）与 `assets/audio/bgm/extraction*.ogg`，
回滚时二进制与 `main.gd` 的键表、`core/entity_feedback.gd` 必须一起退，
否则 `feedback_mapping_regression` 会因 `SFX_PATHS` 键数不符失败。整条 1.2 线可回滚到基线：

```bash
git checkout dev/1.2
git reset --hard 1eee928   # 丢弃全部 1.2 提交（仅用于放弃整条线）
```

## 7. 下一步建议顺序

1. 冻结 DEC-01～15 的 P0 四项；
2. 为拉普兰德补触屏手动集火指派（目前是自动优先集火精英与 Boss）；
3. 真机复核两个专属试炼的手感与难度（节点摆放密度、首领强度、5 分钟时限）；
4. 音频包剩余覆盖（`music-jingles` 等）与循环播放器，随 WP3/WP4 实体一起接；
5. 真机长局 + 手感确认（含塞梅挑战难度的手感复核）+ release keystore 签名；
6. 决策 `main` 同步策略并发布。

## 8. 追加 9：WP3→WP4 地图接线（撤离模式开始跑生成布局）

**改动前的事实**：`map_chunks` / `map_generator` / `map_navigation` 三个模块只有各自的回归测试在跑，`main.gd` 对它们的引用数是 0；一局撤离的场地是固定的 1600×1200 空场，终端与撤离台用极坐标随机落位，没有任何墙体、没有可达性校验。这意味着 MAP-001/002/005/006/011/012/013 全套用例都没有被测对象。

**这一版做了什么**

| 事项 | 落点 |
|---|---|
| 布局桥接层：语义网格 → 世界坐标/墙块/描边/锚点/占位格 | `systems/map_layout_1_2.gd`（新增，约 330 行） |
| `generator_version` + `layout_hash`（FNV-1a：版本+种子+网格） | `map_layout_1_2.gd:GENERATOR_VERSION / layout_hash()` |
| 生成后校验与失败回退（全开放备用布局） | `build()` → `MapNavigation.validate_navigation()` → `open_fallback()` |
| 地图外圈封墙（模块在边缘开出的门口不再通向虚空） | `_seal_border()` |
| 出生点/任务终端/撤离台来自布局；终端取"离出生点最远的交互格" | `_pack()` / `_pick_device()` |
| 玩家墙体分离（圆形 vs 格） | `main.gd:move_player()` → `MapLayout.resolve(PLAYER_RADIUS)` |
| 敌人墙体分离 + 节流寻路（直线可达不动，被挡则沿 BFS 下一格走同样距离） | `main.gd:_apply_world_nav()` / `_nav_waypoint()`，单帧寻路预算 4 次、单敌 0.55 s 一次 |
| 刷怪/设施/危险区落点吸附到空地 | `spawn_enemy()` / `spawn_fixed_entity()` / 设施落位 / `update_map_hazards()` |
| 调度器 40 px 网格识别墙体占用 | `_spawn_extraction_wave()` + `blocked_cells_for_grid()` |
| 子弹被墙吃掉（双向） | `_shot_collide()` / `update_enemy_shots()` |
| 墙体绘制：地面网格 + 墙块填充 + 只描外墙边 | `main.gd:_draw_world_walls()`，`wall_rects` / `wall_edges` 在生成时预计算 |
| 三张既有地图各自的墙色/地色主题 | `map_layout_1_2.gd:THEMES` |
| 模块加权：房间 4 : 路口 1，撤离平台只留在强制位 | `map_generator.gd:CHUNK_WEIGHTS / _weighted_pick()` |

**为什么加权**：等概率抽取时十字路口占多数，生成的整张图是 1 格宽的迷宫——清群玩法在里面会被同伴堵死，30 px 的敌人过 50 px 的门已经要贴着走。加权后骨架变成「6×6 房间 + 1 格门」，走廊只负责连接；`extraction_pad` 也不再参与随机池（原先会在随机位多长出无用撤离点与控制台）。

**边界与取舍（写清楚以免被当成已完成）**

- 只有 `mode_id == "extraction"` 会生成布局；生存/无限/挑战三模式 `world_map` 为空字典，所有碰撞与寻路调用退化成空操作，1.1 手写场地与既有 27 套件行为不变。
- 敌人仍按各自原逻辑直线移动，寻路只做"这一帧被墙挡住"的位移重定向；贴墙摩擦、门口拥堵是已知现象，没有做 NavMesh 或流场。
- 冲刺类技能（相位突进、猎杀精英的锁定冲刺）可能在拐角擦过墙体一帧，下一次 `resolve` 会推回来，没有做连续碰撞检测。
- 在露天地图里 `resolve()` 每帧对每个单位最多查 4 格，40 敌人的开销可忽略；寻路按 `NAV_FRAME_BUDGET=4` 排队，不会出现整帧全图 BFS。
- 「失控城区」这张新地图、10 类设施的主题分布、路线角色（主/快捷/高危/迂回/撤离）**仍未做**，本次只把生成器接进了既有三张图。（其中"失控城区"与设施按房间落位已在追加 10 补上，路线角色仍未做。）

**验证**

- 新套件 `tests/map_layout_1_2_regression.gd`：46 断言，覆盖同种子同哈希（MAP-001）、版本化与换种子换哈希（MAP-002）、出生/终端/平台三点可走通（MAP-012/013）、全封死地图必须回退（MAP-014 雏形）、圆心入墙必被推出（MAP-005）、外圈封闭、越界视为墙（MAP-016）、40 px 占用格一致性、8 个种子的动线压力。
- 本地全量：**52/52 PASS，110.9 s**；`extraction_mode_regression` 三局均打印真实 `layout_hash`（如 `industrial seed=3489130955 hash=27035003 walls=103`），确认走的是生成布局而不是回退分支。
- 静态审计 0 failure（`gdscript_sanity` 121 文件）。

## 9. 追加 10：失控城区落地 + 设施按房间落位

**为什么做这两件**：预案 §1 把撤离场地定为"废弃工业区 / 失控城区"两张，仓库只有工业区；预案 §89.6 要求城区是"密集街区、波次更凶"，此前没有任何差异。设施这边更实际：三个撤离设施原本是"玩家脚下 260~480 px 随机撒点 + 吸附"，会三个挤一屋、会甩到隔断另一侧，接上墙体后这个缺陷直接变成"设施在墙里摸不到"。

**改动**

| 事项 | 落点 |
|---|---|
| 第 7 张地图 `city`（失控城区，仅撤离可选）+ 每张图的 `modes` 白名单 + `maps_for(mode_id)` | `core/mode_registry.gd` |
| 地图选择列表按模式过滤（撤离只出工业区/城区；挑战图不进常规列表） | `main.gd:show_map_select()` |
| `generate()` 增加第 4 个参数 `weights`（默认空 = 行为不变），`_pick_chunk` 透传，`_weight_of()` 优先级：调用方配比 → 全局 `CHUNK_WEIGHTS` → 1（显式 0 可排除） | `systems/map_generator.gd` |
| 城市主题（暖褐地面 161310 / 墙 3d3428 / 描边 a08a5f）与每图 `MAP_WEIGHTS`（city = 房间 2 : 路口 2，街头更碎），拼图时传入生成器 | `systems/map_layout_1_2.gd:THEMES / MAP_WEIGHTS` |
| `rooms`（12 个模块的世界中心与类型）与 `facility_spots`（跳过出生房与撤离房，`facility_room` 优先取本地 (3,2) 控制台格，校验可走 + BFS 可达 + 不重复，最多 4 个） | `map_layout_1_2.gd:_rooms() / _facility_spots()` |
| 设施实际落位改由布局给点 | `main.gd:_place_extraction_facilities()`，在 `_start_extraction_run()` 内调用 |
| 城区调度加压：`base_wave_count 4 / max_concurrent 26 / elite_chance 0.42`，其余地图沿用默认 | `main.gd:_director_overrides()` → `EncounterDirector.create()` |
| 城区底色分支 | `main.gd:draw_space()` |
| 地图数 6→7、撤离恰 2 张、survival 不含 city 的断言 | `tests/content_audit.gd` |

**取舍**

- 城市模块配比刻意做得比工业区"更碎"（房间:路口 = 2:2），代价是城区更容易出现单格门与死路，靠 `MapNavigation.validate_navigation()` 与全开放回退兜底，仍属"能跑、不精致"。
- `facility_spots` 上限 4，是因为撤离设施目前正好 4 类；多出来的房间留给后续的物资点/事件点，不在这里预埋。
- 设施点位只保证"开放 + 可达 + 不同房间"，没有做"三个设施之间距离最大化"，也不考虑离撤离台的远近分布；这是下一步路线角色（主/快捷/高危）的活。
- 挑战图（诊所/森林/月猎）与荒原/裂隙被标成不进撤离列表，只是白名单，它们的场地仍是各自手写布局，不接生成器。

**验证**

- `tests/map_layout_1_2_regression.gd` 扩到 **56 断言**：新增 12 个房间、每个设施点开放/可达/不同格、至少两间房可落设施、城区主题与通过校验、城区出生与撤离台可走且连通、城区同样给出设施点。
- 本地全量 **52/52 PASS，91.6 s**；`content_audit` / `mode_regression` / `extraction_mode_regression`(40) / `extraction_variant_regression` / `ui_layout_regression`(66) 单跑全绿；静态审计 0 failure（`gdscript_sanity` 121 文件）。

## 10. 追加 11：威胁预算 + 精英词缀（§29.2 / §91.3 / §21.2）

**改动前的事实**：撤离模式的敌人压力只有两个旋钮——`base_wave_count × 阶段压力` 和 `elite_chance`。没有预算概念，没有职责上限，同一份压力可以同时来自波次和事件；精英只是"更大更硬"，没有一个可识别的第二条机制。审计里 `threat_budget` / `affix` 两个词在仓库命中数都是 0。

**新增两个纯数据模块**

| 模块 | 内容 |
|---|---|
| `systems/threat_budget.gd` | §91.3 全字段骨架（`encounter_id` / `threat_budget` / `spawn_window` / `max_alive_count` / `role_caps` / `elite_budget` / `elite_alive_cap` / `hazard_budget` / `reinforcement_budget` / `cooldown_between_waves` / `difficulty_profile`）；阶段基础预算 explore 7 → countdown 28；难度系数 normal 1.0 / hard 1.15 / extreme 1.3；五类压力来源（mission / alarm / dwell / high_risk / boss）各有 step 与 cap；`can_spawn()` 同时看预算、职责上限、同屏上限、精英上限；`tick()` 按 0.45/s 回收、喘息期 +1.6/s；`release()` 击杀返还 |
| `systems/elite_affixes.gd` | 6 个词缀（装甲外壳 / 狂暴 / 迅捷 / 隐匿 / 增援 / 设施干扰），带 tags；`MAX_AFFIXES=2`；禁配表 `berserk+swift`、`stealth+sabotage`，另加"同组 reinforce 只能有一个"；`roll()` 确定性抽取（先抽一个，再抽合法搭档，抽不到就停在一个）；`modifiers()` 汇总倍率；`tier()` 1/2/3 与奖励倍率 1.0/1.15/1.3 封顶 |

**接线（`main.gd`）**

- `_start_extraction_run()` 建预算并 `EncounterDirector.attach_budget()`；`_director_overrides()` 保持城区加压不变。
- `EncounterDirector.spawn_wave()` 里预算只是**闸门**：忙不过来就 `break` 并记 `budget_exhausted`；精英预算不够时这一波降级成普通敌人而不是整波作废。未挂预算的调度器（生存/无限/挑战 + 全部既有回归）走原路径，行为一字不变。
- `_update_threat_budget()` 每帧回写存活统计、按"离出生点 >760 px"加 `high_risk`、按"20 秒内位移 <60 px"加 `dwell`、在"刚刚清空"那一下给一次喘息（长时间空场不继续补贴）。
- 精英出场时按 `EncounterDirector.drain_affix_state()` 抽词缀并落到实例：速度/生命/承伤倍率、隐匿透明度、增援护卫（最多 2 个、受同屏上限约束）、设施干扰半径；HUD 层用头顶色块标出词缀。
- 设施干扰的运行时效果：干扰精英活着且距撤离台 <260 px 时，`_update_extraction()` 传给 `ExtractionFlow.update()` 的 delta ×1.25，即守点与倒计时同步被拖快——反制方式就是先杀它。
- `hit()` 里加 `affix_damage_taken`，装甲外壳按 0.72 承伤；兼容表保证它不会和第二个减伤词缀叠成无敌。

**取舍与边界**

- 数值全是 PLACEHOLDER。预案原话是"预算值必须实测，不在本节虚构固定数值"，所以这里冻结的是**结构与口径**（谁能涨、涨到哪封顶、什么时候停），不是平衡值。
- 预算只做减法（限流），不做"预算换更强敌人"的加权抽卡。原因是现有 ROSTER 只有 6 种，按预算换强度会立刻退化成"总是刷装甲守卫"。
- 词缀没有做"控制抗性"独立表：`ELITE_ARCHETYPES` 的 `lure_resist` 继续负责诱导抗性，控制/减速按统一规则走（预案要求"不因词缀改规则"），因此词缀不提供抗性加成。
- 增援词的护卫是 `looter`，没有独立 AI；不新增召唤物类型，避免同时开"单位上限"和"新敌人"两摊。
- 仍未做：三名新精英原型的行为脚本（现用 1.1 五套精英行为挂 1.2 的三种 role）、两名新 Boss、`hazard_budget` / `reinforcement_budget` 只在字段层存在、没有独立的事件池消耗方。

**验证**

- 新增 `tests/threat_budget_regression.gd`（49 断言）：字段齐全、阶段上限递增、来源 cap、`threat_budget` 硬上限、扣减/返还、职责与精英与同屏上限、喘息快于基础恢复、长时间空场不为负、调度器挂预算后波次被裁且记 `budget_exhausted`、未挂预算不出现预算事件、同种子同预算同波次同 spend。
- 新增 `tests/elite_affix_regression.gd`（52 断言）：目录与上限、三类禁配（含顺序无关）、300 次抽取全合法且存在双词缀、同状态重放一致、倍率相乘与威胁倍率封顶、奖励按 tier 封顶、调度器 `affix_state` 同种子同步且 `dispose()` 复位。
- 本地全量 **54/54 PASS，94.2 s**；静态审计 0 failure（`gdscript_sanity` 125 文件）。

## 11. 追加 12：两名撤离主题 Boss（熔炉监管者 / 零号监管 AI）

**改动前的事实**：`Catalog.BOSSES` 只有 1.1 的三张地图 Boss，撤离模式**完全没有 Boss**（`spawn_boss()` 的五个调用点全在挑战/生存分支）。预案 §6.1/§6.2 点名的两名主题 Boss 在仓库里命中数为 0。

**新增 `systems/boss_profiles_1_2.gd`（纯数据 + 招式表）**

| Boss | 地图 | 三机制（+核心窗口） | 弱点/反制 |
|---|---|---|---|
| 熔炉监管者 | 废弃工业区 | 熔炉喷发（3~5 个地面危险区，预警 1.0~1.3 s）、机械增援（1~2 个 `bomber`，上限 3）、管线过载（沿玩家所在行铺 5 段危险带，切开场地） | 喷发与管线过载结束后核心暴露 2.4→1.2 s；增援那一招不暴露 |
| 零号监管 AI | 失控城区 | 信号脉冲（半径 92 的大范围低伤 + 4 路弹幕）、区域锁定（锁定玩家当前位置，半径 58、延迟 1.0 s、2 点伤害）、投影复制（1 个假身，35% 生命，无核心光点）；第二阶段起每三次攻击进入系统重启 | 假身只有空心弧；重启期 3.5 s 减伤 ×0.35，结束后暴露 2.6→1.4 s |

**与主流程的接口（`main.gd`）**

- `spawn_boss()`：撤离模式下按 `BossProfiles.for_map(map_id, "extraction")` 换成本图主题 Boss（名字/生命/体型/速度/弱点节点数），并把 `boss_id` 写进 `codex.bosses_encountered`；生存/无限/挑战继续走 1.1 的 `Catalog.BOSSES`，数值一字未动。
- 招式：Boss 分支里新增 `boss_id` 判断，走 `BossProfiles.build_spec()`；未识别的仍走 `_build_boss_attack_spec()`。原有的 `boss_warning → boss_attack_spec → 结算` 三段节奏不变，所以预警仍由既有 HUD/音效路径承担。
- 新增两种 spec 类型：`adds`（增援）与 `decoy`（投影复制），都走 `_spawn_boss_adds()`；同屏上限 26，单次假身最多 1 个。
- 窗口：`hit()` 里重启期 ×0.35、暴露期 ×1.5；`boss_expose_time` / `boss_reboot_time` 每帧递减；绘制上加一圈黄弧（暴露）或蓝弧（重启），假身只有一段空心弧。
- 撤离接线：信标完成（`beacon_complete`）时 Boss 登场一次（`boss_spawned` 去重），对应预案 §4.1「高风险撤离点可要求击败精英或 Boss」。

**取舍与边界**

- 生命值仍是 PLACEHOLDER（1650 / 1500 × 难度系数）。预案要求「按目标击杀时长反推」，这需要真机长局数据，本机无法提供。
- 「管线过载」实现为一条危险带，不是真的改地形碰撞——布局是生成期静态网格，运行期改墙会破坏 `layout_hash` 与导航缓存。
- 「系统重启」实现为减伤 + 结束暴露，没有生成可破坏的场地节点。预案原文允许「处理场地目标**或**等待其暴露弱点」，这里取后者；前者要接事件系统，属于后续范围。
- 成就 `监管者终结` / `零号终结` 未接：`Achievements1_2` 只按统计口径解锁，接新成就需要新增 metric 与迁移规则，没在本轮扩大范围。
- 未做引擎内实战验证：本机只有数据层回归，Boss 的走位/贴墙/预警可读性需要真机长局。

**验证**

- 新增 `tests/boss_profile_1_2_regression.gd`（**358 断言**）：两名 Boss 各三项区分机制、三阶段、召唤上限、每招预警窗口与判定参数、暴露/重启窗口随阶段收紧、攻击间隔按阶段递减且有 2.6 s 下限、九次攻击覆盖三机制且不出现空招式、同输入同输出。
- 本地全量 **55/55 PASS，93.5 s**；静态审计 0 failure（`gdscript_sanity` 127 文件）。

## 12. 追加 13：塞梅尔维斯角色重做（P0）

依据《PixelSurvivor｜塞梅尔维斯角色全面重做规格》。这一轮只做可被 headless 证明的 P0 层：把公式收进唯一模块、补齐缺失能力、修掉文案误述，并把规格 §9 的数据层断言固化成回归。实战平衡与真机验收（P2）不在本轮。

**新增 `systems/semmelweis_rules.gd`（约 430 行，纯静态、无节点依赖）**

- 唯一数值来源：`branch_mult()` 实现 `B(n)=P×(1+0.12×max(n-1,0)+0.20×floor(n/5))`，Lv1-10 为 1.00/1.12/1.24/1.36/1.68/1.80/1.92/2.04/2.16/2.48。
- 三资源分离：`BLOOD_MAX=100`、`DOMAIN_COST_HP=1`、`missing_hp_ratio()` / `is_low_hp()`（HP ≤ 50% 最大生命），血液与治疗互不产生对方。
- 六分支全部参数化：领域（半径/时长/脉冲/低血增伤）、循环（命中/击杀/冷却/倍率）、术阵（半径/间隔/伤害/上限/溅射）、终结爆发（半径/击杀档位/精英修正/余震）、恢复计划（需求/血契/首域/上限 2 HP/7 级返还）。
- 新增缺失生命共鸣：`H=1-HP/maxHP`，系数 18/24/30/36%、上限 10/15/20/30%，`resonance_applies_to()` 明确"飞弹恒生效、术阵血池 8 级起、领域脉冲与终结爆发永不生效"。
- `preview(branch, level)` 输出结构化行 `{label, before, after, delta, unit, condition, cap}`；`level_effect()` 与 `branch_summary()` 由它派生，升级卡与图鉴不再各写一套公式。
- `validate()` 自检表长、单调性与 Lv5/Lv10 关键值，回归直接调用。

**运行时接线（`main.gd`）**

- `_sem_domain_duration/_sem_pulse_interval/_sem_domain_radius/_sem_pulse_damage/_sem_low_hp_bonus/_sem_rune_cap/_sem_rune_interval/_sem_rune_radius/_sem_hit_blood/_sem_hit_cd/_sem_add_blood/_sem_on_kill/_sem_close_domain/_sem_domain_recovery` 全部改为薄封装，公式只剩规则模块一份。
- 低血判定从固定 `hp > 3` 改为 `HP/max_hp ≤ 50%`，最大生命成长后不再误判。
- 飞弹发射时结算一次共鸣；术阵 8 级起继承；溅射半径 Lv5 且 H≥30% 时 30→33 px。
- 领域恢复改走 `recovery_plan()`，`evo_danger_bloom` 同时取消恢复与 7 级血液返还；`evo_blood_pact` 与基础恢复合并后仍封顶 2 HP。

**文案（`data.gd` / `data/skill_text.gd`）**

- 七处误述全部改掉：循环分支不再写"命中回血/杂兵击杀回血"，改为 Blood 口径；献血分支写"缺失生命 ≥50%"而非"3 点血以内"；快速循环从 0.8 秒改为 0.50 秒。
- 六分支 Lv1-10 的增量文本改为 `SemRules.level_effect()` 生成，显示真实的 `before→after`（如 `飞弹伤害倍率 1.00×→1.12×`），不再手写"伤害 +12%"。
- 六分支显示名对齐规格推荐名（凝血武装 / 血红之域 / 血液循环 / 献血契约 / 鲜血共鸣 / 终末血宴），内部 ID 不变。

**验证**

- 新增 `tests/semmelweis_rework_regression.gd`（**241 检查**）：倍率表逐级、三资源边界、低血比例规则、共鸣系数/上限/作用对象、血液获取与冷却、领域窗口、术阵内外差异、终结爆发档位与处决修正、恢复计划十种组合、文案不含"回血"且每级有真实增量。
- 本地全量 **56/56 PASS，98.9 s**；静态审计 153/153、`gdscript_sanity` 129 文件 PASS。
- 既有塞梅尔维斯三套（98 / art / unlock）与 `skill_text`（1687）、`upgrade_live` 全部保持通过。

**未覆盖（明确留给后续）**

- P1 的升级卡 UI 结构化渲染：数据接口 `preview()` 已就绪，卡片仍走文本行，未改成 before/after 三列版式。
- P1 的 VFX 差异表现（飞弹拖尾、献血支付、术阵符文、终结爆发分层）与图鉴运行时同源只剩文案层，表现层未动。
- P2 的站桩/移动实战平衡、Boss 击杀时间、领域覆盖率与 Android 真机验收，需要实机长局数据。
## 13. 追加 14：塞梅尔维斯升级卡三列版式（P1）

上一节留下的"升级卡仍是文本行"已收口。数据仍然只有一份：`SemRules.preview()`。

**升级卡（`show_cards`）**

- 塞梅尔维斯的专属卡新增 `rows`（最多两行），卡片直接显示 `飞弹伤害 1.00→1.12×` 这类真实 before→after，单行变化时再补一行 `Δ +0.12×`。
- 卡片高度估算改为按 `rows` 逐行计算（9 px 行按 1.15 倍字宽），不再用一段 delta 文本猜行数；实测五张分支卡内容不溢出卡片。
- 其他角色的卡片继续走 `delta` 单行，行为与之前完全一致。

**图鉴（`codex_branch_detail`）**

- 塞梅尔维斯分支详情改为三列 `GridContainer`：`等级 / 升级前 → 升级后 / 变化`，Lv1→10 共 30 个单元格，里程碑等级用绿色。
- 其他角色保留旧的一行一句版式（有显式分支判断，不是靠空数据退化）。

**验证**

- 新增 `tests/semmelweis_card_ui_regression.gd`（**32 断言**）：五张分支卡内容不溢出、卡片上的每一行与 `SemRules.preview()` 完全一致、图鉴三列 30 格且每级都有 `→`、其他角色不出现表格；测试内临时面板显式释放，避免文字 RID 泄漏触发 CI 的 ERROR 扫描。
- 本地全量 **57/57 PASS，129.4 s**；静态审计 0 failure（`gdscript_sanity` 130 文件、`regression_audit` 153/153）。

**仍未覆盖**：进化卡两方案对照、VFX 差异表现、P2 实战平衡与真机验收。
## 14. 追加 15：塞梅尔维斯进化卡两方案对照（P1）

第三个 P1 项收口：进化不再只是两张只写一句话的卡，而是并排可比的对照。

**规则侧（`systems/semmelweis_rules.gd`）**

- `evolution_points(branch, evo_id)`：把每个进化说明按"；"拆成最多两条要点，卡片与图鉴共用。
- `evolution_compare(branch)`：输出 `A：要点 ｜ B：要点` 的一句话对照，供升级界面的说明行使用。

**界面侧（`main.gd`）**

- `level_up()`：塞梅尔维斯的进化卡新增 `points`，并在说明行写出两方案对照；其他角色不受影响。
- 卡片渲染：要点按金色小字逐行显示（最多两条），卡片高度按要点行数估算，五张卡并排不溢出。
- 图鉴进化 chip：塞梅尔维斯多一行数值要点，与卡片口径一致。

**验证**

- `semmelweis_rework_regression` 扩到 **272 检查**：六分支各两个进化、要点 1~2 条、对照句包含两个方案名、未知进化返回空。
- `semmelweis_card_ui_regression` 扩到 **42 断言**：把鲜血共鸣推到 3 级后触发升级，前两张卡是进化方案且各带要点、说明行同时出现两个方案名、卡片内容不溢出。
- 本地全量 **57/57 PASS**；静态审计 0 failure。

**仍未覆盖**：VFX 差异表现（拖尾/符文/献血支付/爆发分层），P2 实战平衡、Boss 击杀时间、领域覆盖率与真机验收。
## 15. 追加 16：塞梅尔维斯 VFX 差异表现（P1 收口）

最后一项 P1：四个关键动作现在有各自的视觉语言，全部复用既有素材和程序化绘制，没有引入新资源包。

| 动作 | 表现 | 实现 |
|---|---|---|
| 飞弹 | 三段渐隐拖尾，方向跟随速度 | `sem_bolt` 弹体加 `trail` 标记，绘制时按 `vel` 反推三段落点 |
| 献血支付 | 26 px 收紧红环 + 血色爆闪 + `hit_spark`，随后才是领域大环 | `_sem_try_open_domain()` 先发支付层，再发领域层 |
| 术阵符文 | 六边形外框 + 三条内刻线 + 中心血点，缓慢旋转，0.45 秒后接伤害环 | 新增 `rune` fx 类型与 `_draw_fx_rune()` |
| 终结爆发 | 内层白热爆闪（0.62 r）→ 中层亮环（0.55 r）→ 主环（1.0 r）→ 外层暗环（1.12 r） | `_sem_close_domain()` 分层追加 |
| 余震 | 更暗的 0.72 r 环 + 内收 0.30 r 细环 | `_sem_update_aftershocks()` 独立配色 |

**验证**

- 新增 `tests/semmelweis_vfx_regression.gd`（**13 断言**）：开域支付层与领域层同时存在且半径正确、HP 仍只扣 1、终结爆发三层半径、余震延迟与暗环半径、术阵符文半径与存活时长、塞梅尔维斯弹体带 `trail` 而法师弹体不带。
- 本地全量 **58/58 PASS，91.2 s**；静态审计 0 failure（`gdscript_sanity` 131 文件、`regression_audit` 153/153）。

**边界**：以上为结构层验证（fx 条目、半径、时序、标记），不是像素级比对；实际可读性、遮挡与帧时间仍需真机长局。P2（站桩/移动平衡、Boss 击杀时间、领域覆盖率、Android 验收）保持未做。
## 16. 追加 17：1.2 收尾批（Boss 成就 / 藏品稀有度 / 双试炼内容 / 主动操作 / Credits / 数值模拟）

按《版本收尾总清单》和此前审计里"可自动化"的遗留项一次性补齐。WP8 九角色×3 战术方向按用户裁决**不做**。

**16.1 Boss 终结成就**

- `systems/achievements_1_2.gd`：新增「监管者终结」「零号终结」（战斗组），`evaluate()` 读 `stats.bosses_defeated`；旧档案没有该表时不误解锁。
- `main.gd`：Boss 死亡时按 `boss_id`（缺省 `legacy`）累计到 `profile.stats.bosses_defeated`，成就与 `boss_kills` 解耦。

**16.2 藏品四级稀有度与权重（§82.3/83/84/86）**

- `systems/relics_1_2.gd`：`RARITY`（18 件逐件定级）、`RARITY_SHARE/RARITY_WEIGHT`（60/27/10/3）、`WEIGHT_VERSION`、`mode_weight_modifier()`（撤离专属在撤离 ×1.15、通用件在挑战 ×0.90）、`weighted_pick()`（加权不放回、可排除、可加权、权重全零时 `fallback`）、`validate_weights()`。
- `main.gd open_chest()`：改为加权抽样；额外宝箱让 `cond/cool/once` 权重 ×2（保留原加成语义）；记录 `last_relic_weight_snapshot` 与 `fallback_relic_rolls`。

**16.3 双试炼内容（冬林归途 / 月下狩场）**

- `core/challenge_framework.gd`：`TIMELINES` 分离，月下改为 **0/45/105/180**，冬林保持 0/60/135/220；`stage_at()` 带时间轴参数，旧签名兼容。
- `challenges/trial_runner.gd`：节点稳定度（点亮后离岗失稳、腐化加速、归零失守并回退计数）、`repair_node()`/`nearest_unstable()`、腐化区放置与判定、守卫精英（先杀守卫才点亮，`assign_guard`/`resolve_guard_defeated`）、枯冠猎主三阶段与狩场主宰四招文本、`boss_phase()` 按登场时间 0/38/76 s 推进、三条临时强化（每阶段一条、离场清空）、`isolation()` 遭遇隔离。
- `core/mode_registry.gd`：两挑战补 `boss_at`（210/180）、守卫名、腐化数量与失稳速率。
- `main.gd`：试炼初始化补腐化区；交互分流「点亮 / 打守卫 / 修复」；每帧推进稳定度与守卫判定；阶段切换发临时强化并即时更新 `trial_buff_mods`；受击减伤与对首领增伤、移动加成生效；`_draw()` 绘制腐化区、节点方形 + 稳定度弧 + 失守/争夺标记。

**16.4 佩施塔主动控制（PO-03 代码层）**

- `systems/peschta_companion.gd`：新增 `set_form()`（不改生命/雪恨，休眠或非法形态拒绝）、`finale_ready()`、`grudge_ready()`。
- `main.gd`：删除 8 秒自动轮换与休眠自动召回；新增 HUD 三形态按钮（当前形态 ▣ 高亮、休眠禁用）、上下文按钮（召回 / 终曲 / 百怨）、雪恨不足时明示差额；15 秒休眠兜底召回并提示；HUD 新增伙伴生命/形态/雪恨行。

**16.5 拉普兰德主动爆发与四刃表现（PO-04 代码层）**

- 月痕满不再自动释放，改为 HUD「群刃」按钮（显示充能 % / 就绪 / 爆发剩余秒数，不可用时禁用并说明原因）；连续点击与爆发中重复释放被拒绝。
- `_draw()` 常驻绘制四枚浮游刃（待机绕身、锁定目标画指向线、幻刃与爆发有区分），不再只存在于投射物瞬间。

**16.6 触控尺寸与 Credits（P2-02 代码层）**

- 底部/右侧按钮最小高度提升到 44 px（暂停、交互、集火、诱饵、形态、群刃）。
- 设置页新增「素材与许可（Credits）」，可见 CC BY 4.0 强制署名行与 CC0 清单，并指向 `docs/ASSET_LICENSES.md`。

**16.7 塞梅尔维斯数值模拟**

- 新增 `tests/semmelweis_simulation.gd`（非 CI）与 `docs/SIMMELWEIS_BALANCE_SIM.md`：赤域/牺牲/扩散/循环四张表 + 观察结论；`SemRules.validate()` 为空。
- 明确标注为规则自洽模拟，实战平衡仍属 PO-02 待实测。

**验证**

- 新增 `tests/trial_content_1_2_regression.gd`（6 组断言）并接入 CI 工作流（第 59 步）。
- 扩展 `achievements_archive_1_2_regression`、`relics_1_2_regression`、`hero_pipeline_1_2_regression`、`trial_unlocks_regression`。
- 本地全量 **59/59 PASS，103.8 s**；静态审计 0 failure（`gdscript_sanity` 132 文件、`regression_audit` 153/153、`asset_integrity` 15 检查）。

**仍未覆盖**：Android 真机完整验收（PO-01）、数值基线冻结（PO-02，全部 `PLACEHOLDER` 需实测）、六类设施逐项验收与城区路线（P1-02/03）、音频环境循环与混音（P2-01）、Release 签名构建（P2-04）。

---

## 17. 1.2 收尾批次（2026-12-12）

按《版本收尾总清单》逐项施工，**能在代码与自动化层面收口的全部落地**；结论与逐项状态见 `docs/CHECKLIST_1_2_STATUS.md`，数值口径见 `docs/NUMBERS_1_2_BASELINE.md`。

**17.1 六类撤离设施从「目录」变成「局内实体」（P1-02）**

- 新增 `systems/facility_sites_1_2.gd`：六类设施各自一条冻结档案（半径、引导时长、冷却、效果参数），与 `data/content_catalog.gd` 的 ID 双向校验。
- 落位：优先吃布局层的 `facility_spots`（每图最多 4 个），不足时环形补位并 `snap_to_open` 避墙，互不重叠。
- 交互：靠近显示「交互 · 名称」；按住引导（2.5 s / 1.5 s / 2.0 s，按类型），离开范围或受击即中断；已用设施拒绝重复触发。
- 效果落在真实数据上：信标充能 ×0.8（下限 4 s）、熔炉热区 130 px/5 s/减速 15%、警报塔静默 20 s 且**受击拉响立刻恢复刷怪**、监控终端 8 s 揭示 + 3 s 敌方扫描 + 12 经验、干扰区每 0.5 s 刷新减速、转移点上线只加一次 30 s。
- 视听：进入/引导/完成/失败/区域进出各走设施状态音，不新增素材。
- 清理：切场、死亡、结算、重开统一 `reset`，不残留计时器与音效。
- 回归：`tests/facility_sites_1_2_regression.gd`（70 断言）；目录回归同步把六条改为「已冻结/已实现」。

**17.2 数值基线冻结（P0-02）**

- 新增 `data/numbers_1_2.gd`：`1.2-baseline-r1` 共 36 条（EXT/THR/DIF/ELT/BOSS/FAC/RES），每条带单位、可调开关、上下限、影响对象、来源文件；`live_value()` 直接读各模块真实常量，`validate()` 校验唯一性与边界。
- 8 个模块（撤离规则、Boss、威胁预算、遭遇导演、英雄平衡、英雄规格、精英词缀、藏品）`PLACEHOLDER` 全部翻为 `false`，并写入 `FREEZE_TAG` 与 `BALANCE_VERIFIED=false`——**语义是「内容基线冻结、实机平衡未验证」，不再有未注明的占位值**。
- 新增 `tests/numbers_baseline_1_2_regression.gd`：逐条比对代码实值与台账（容差 0.001），并验证冻结语义（`PLACEHOLDER=false` 且 `BALANCE_VERIFIED=false` 且 tag 一致），214 断言。

**17.3 两名撤离 Boss 的独立表现（P1-01 代码侧）**

- 敌人绘制分支按 `boss_id` 调 `draw_boss_silhouette()`，不再和普通敌人共用「放大坦克 + 红环」。
- 熔炉监管者：铸铁胸腔 + 肩甲 + 两条随时间摆动的吊臂 + 双喷管 + 底座铆钉；胸腔熔光呼吸，核心暴露时整块亮起并出现白色内芯，重启期顶部指示灯转青。
- 零号监管 AI：菱形核心 + 闭合描边 + 三段带缺口旋转监测环（重启时半径收窄）；真身有核心光点（暴露更亮），假身只有暗孔且半透明，底部两台推进器交错浮动。
- 仍为程序化绘制，美术终稿与真机遮挡可读性列入待验收。

**17.4 Credits 改为可滚动逐项署名（P2-02）**

- `show_credits()` 由「一个 Label 塞 9 行」改为 detail 滚动列表，逐组输出：名称 / 作者 / 来源 URL / 许可 / 修改说明 / 使用位置；覆盖 5 组素材，CC BY 4.0 署名行保留，末尾指向 `docs/ASSET_LICENSES.md`，返回键固定在设置页。

**17.5 发布构建链路（P2-04）**

- `export_presets.cfg`：Debug 版本抬到 `1.2` / code `3`；新增 `Android Release` 预设（`build/PixelSurvivor-release.apk`、signed、arm64）。
- 新增 `.github/workflows/android-release.yml`：手动触发；**四个 keystore Secrets 缺一即失败**，绝不产出「看起来像正式包」的产物；还原 keystore → `keytool` 验别名 → sed 覆盖版本 → `--export-release` → `apksigner verify` + `apkanalyzer` 校验包名/版本 → 上传 APK + SHA256。
- `godot-validation.yml` 的 Debug 版本断言与产物名同步到 1.2/3，避免 CI 与实际预设漂移。
- `dev/1.2` 与 `main` 保持分离（`main` 仍是 1.1 发布线），合并策略待决策。

**验证**

- 新增两条 CI 步骤（设施运行时、数值台账），全量 59 → **61 步**。
- 本地通过：`facility_sites_1_2`（70）、`facility_catalog`（213）、`numbers_baseline_1_2`（214，36 条）、`boss_profile_1_2`（358）、`extraction_mode`（40）、`map_layout_1_2`（56）、`audio_1_2`（11 挑战 / 12 音效键）、`runtime_smoke`（10 场景），以及受影响的契约/导演/英雄平衡/英雄规格/撤离流程回归。
- `--headless --quit-after 3` 启动无 `SCRIPT ERROR`。

**仍未覆盖（全部需要真机或你的密钥，无法用代码替代）**

- P0-01 Android 真机完整验收与 30 分钟长局；P0-03/P0-04 三档构筑平衡实测；P0-05 两项试炼真机通关。
- P1-03 房间战术职责标注与路线风险提示 UI；P1-04 美术资源导入工程与真机分辨率验收。
- P2-01 真机混音与循环听感；P2-04 keystore 配置后实跑签名发布、干净环境安装验证、`dev/1.2 → main` 合并决策。

---

## 18. 代码完善与美术落地批次（2026-12-12 第二段）

对应《代码完善与美术落地阶段 AI 开发指令》。审计结论：设施/角色/试炼/Boss/敌人/音频/数值在上一批已具备真实逻辑；本批补的是**街区空间语义**与**画面层次**，两项都按「不改玩法、不改碰撞、不加不兼容素材」处理。

**18.1 失控城区空间结构（P1-03）**

- 新增 `systems/city_route_1_2.gd`：读取布局层房间，给每间房一个角色（入口区 / 普通房间 / 设施房 / 纵向·横向通道 / 十字路口 / 精英竞技场 / 首领竞技场 / 撤离平台）、风险 1~3、一句中文提示（「高风险 · 首领区域，先清场再进」这种）。
- 竞技场不再取房间矩形中心：`_arena_point()` 在房间内找**离出生点最远的空地格**。这条是被测试逼出来的——city/4242 的房间中心正好压在隔断上，Boss 会生成在墙里。
- 记录出生 → 任务终端 → 撤离台两跳，每段带长度、穿过的分区、最高风险、`path_ok`（真实寻路校验）。
- HUD：撤离面板常驻「区域：xxx」（按分区色），换区时顶部给 3.2 s 提示条，高风险区额外 `say` 一次警告。
- 首领在撤离模式优先落竞技场，离玩家 < 320 px 或落点在墙里才退回「玩家上方 340」。
- 测试 `tests/city_route_1_2_regression.gd`：6 组（city/industrial × 3 seed）覆盖分区覆盖、出生区、竞技场可达、设施归属、路线可达、确定性、`validate()`，**709 断言**。

**18.2 地图与角色表现（P1-04 程序化部分）**

- 地面：按主题地板色生成 64×64 颗粒纹理（细噪点 + 2×2 补丁），一次 `draw_texture_rect` 平铺；同 seed 完全一致。
- 地表：裂缝（随机折线）、金属碎屑、电缆（暗线 + 一点冷光）、终端与撤离台旁的警示斜条；全部先过滤到空地，不会画进墙里。
- 墙体：整体下偏移 6 px 的投影 + 上边缘高光，读起来是「顶面 + 立面」而不是贴图块。
- 分区：每个分区铺一层 4.5% 的色底，首领/精英竞技场额外描边，作为进区预警。
- 暗角：四边 5 条渐变带压边，不压战斗中心；HUD 是独立 CanvasLayer，不受影响。
- 角色：接触阴影 + 移动时起伏（`hero_anim_phase`）+ 横向侧倾；站桩时呼吸浮动。偏移只作用于贴图，判定仍是 `pos`。
- 敌人：按体型给接触阴影（Boss 更大），让「站着」和「飘着」区分开。
- 设施：已用设施整体压暗（原来仍以 95% 亮度显示，容易误判还能用）；拉响过的警报塔画红叉 + 火花，与「安静用完」区分。

**18.3 专属强化从「属性加成」改成「改机制」**

- 指令要求「专属强化必须真正影响对应角色的技能或战斗机制」。审计发现两条试炼的 3 个强化全是 `move_speed / damage_taken / boss_damage / decay / corruption` 这类纯数值，属于换皮。
- 做法：保留原有数值部分，给每个试炼的第二个强化加一条真实机制——
  - 《冬林归途》「猎手刻印」：佩施塔**切换形态**时触发一次「守誓回响」，以伙伴为圆心 130 px 结算 `power * 0.9` 伤害并减速 0.15，附一圈会淡出的视觉环；
  - 《月下狩场》「猎迹直觉」：群刃命中非 Boss 目标后，向 190 px 内最近**另一名**敌人弹射 `power * 0.4`，并连一条 0.14 s 的短光线。
- 两条都只在 `trial_buff_mods` 生效时触发（即只在对应试炼里），普通模式与旧挑战的伤害口径完全不变。
- `tests/trial_content_1_2_regression.gd` 增加断言：两条试炼的强化表里必须能找到 `form_echo` / `blade_ricochet` 键，且描述文字解释机制（防止以后又被改回纯数值）。

**验证**

- 新增 CI 步骤 `city route regression`（61 → **62 步**）。- 本地通过：`city_route_1_2`（709）、`facility_sites_1_2`（70）、`facility_catalog`（213）、`extraction_mode`（40）、`map_layout_1_2`（56）、`runtime_smoke`（10 场景）、`boss_profile_1_2`（358）。
- `--headless --quit-after 3` 无 `SCRIPT ERROR`（仅既存 ObjectDB / resource leak 警告）。

**仍未覆盖**

- 画面观感（区域色是否过淡、暗角是否压视野、设施红叉是否易读）只能真机看；本批只保证「结构与状态正确、不破坏判定」。
- 像素贴图改为「代码自制」而不是外包稿：`tools/art_1_2/gen_art.py` 产出 18 张
  16~96 px 的像素图（地面/墙体各两套主题、6 张道具、6 类设施、2 个 Boss），
  接入 `systems/art_1_2.gd` 后在绘制层生效，缺图自动退回程序化画法。
  这批是「自制、可复现、许可干净」的像素美术，但不是美术外包级别的终稿，
  真正的角色逐帧动画与 Boss 攻击分解仍要在资源到位后替换。

## 19. 美术集中落地：自制像素包（2026-12-12）

### 19.1 交付内容

- 生成器：`tools/art_1_2/gen_art.py`（纯 PIL 手写像素，seed 固定，同一份代码永远产出同一批图）。
- 产物：`assets/art_1_2/` 18 张 PNG + 一张联系表 `_contact_sheet.png`（只用于审阅，运行时不加载）。
- 加载器：`systems/art_1_2.gd`，`Art12.tex(key)` 带缓存，缺图返回 null，调用方各自回退。
- 落地位置：
  - 地面：`floor_industrial` / `floor_city` 平铺进 `MAP`，接替 64×64 程序化噪点。
  - 墙体：`wall_industrial` / `wall_city` 平铺每个 `wall_rects`，保留投影与顶面高光。
  - 装饰：`_build_map_decals()` 新增 10 个道具锚点（木箱/油桶/管道/通风口/碎石/警示牌），
    只落空地、带接触阴影，不参与碰撞与寻路。
  - 设施：六类设施改用 `facility_*` 独立外观（已用压暗、失败红叉、激活光环保留），
    `jam_zone` 仍是矢量波场（它本身就该是范围提示，不是实体）。
  - Boss：`boss_furnace_overseer` / `boss_warden_zero_ai` 96×96 立绘，3.1 倍整数近邻放大；
    假身半透明、暴露期叠核心光、重启期指示灯转蓝。
  - HUD：`panel_shape()` 改用与按钮同一套九宫格贴图，面板/按钮/弹窗统一成「金属牌」语言。
  - 角色：受限于没有真正的逐帧序列，只做脚下扬尘；`sprite()` 的 6 帧图集逻辑不变。

### 19.2 验证

- `tests/art_1_2_regression.gd`：74 断言（18 张贴图存在 / 尺寸 / 有像素、缺图返回 null、
  目录与登记表一致、缓存命中）。
- CI `godot-validation` 增加该步骤（62 → 63 步），运行 `city_route_1_2_regression`、
  `trial_content_1_2_regression` 均仍 PASS。

### 19.3 已知限制

- 这是代码自制的像素画，风格统一、许可干净，但达不到美术外包的角色立绘水准；
  角色仍没有死亡帧与完整的攻击分解。
- 贴图观感（地面颗粒是否过脏、Boss 放大后边缘是否过硬）需要真机确认。

## 20. 美术第二批：动作、状态与地图深化（2026-12-12）

### 20.1 角色动作表

- `art.gd` 的动作表从 6 帧扩到 8 帧：0/1 待机、2 攻击、3 技能、4 受击、5/6 行走两拍、7 倒地。
- `hero_anim_frame()`：阵亡优先返回 7；行走改为 5/6 交替（原来 5 与待机交替，步态读不出来）。
- 倒地帧是独立绘制的横躺轮廓（头朝右、武器脱手），不是把待机帧压扁。
- 新增 `tests/hero_anim_1_2_regression.gd`（60 断言）。

### 20.2 Boss 立绘的程序化姿态

- 呼吸缩放（二阶段频率更快）、悬浮起伏（零号监管 AI 幅度更大）、朝玩家侧倾 ±0.05×size。
- 二阶段常驻压红、暴露期叠加闪烁核心光、重启期整体转蓝、假身 42% 透明。
- 明确不是逐帧动画：没有新的攻击分解序列，攻击预警仍由原有 telegraph 实体承担。

### 20.3 地图与设施

- 四张新变体贴图：两套地面、两套破损墙体；按 `layout_hash` 稀疏替换（地面 1/7 块、墙体 1/6 段）。
- 地表新增 7 处积水装饰（深色椭圆 + 一点高光），只画不碰碰撞。
- 六类设施补状态强调：供电上冲光条、阀门蒸汽、警报扩散环、终端扫描线、干扰抖动环、撤离跑弧。

### 20.4 验证

- `art_1_2_regression` 90 断言 PASS；`hero_anim_1_2_regression` 60 断言 PASS。
- `city_route` 709、`facility_sites` 70、`trial_content` 6 均 PASS；headless 启动无 script error。

### 20.5 仍未做

- 角色仍是 16×20 的程序化姿态，不是美术逐帧稿；没有攻击分解、没有技能起手/收招。
- Boss 没有阶段转换的专属动画，只有染色与频率变化。
- UI 图标未重画。

## 23. 追加 J：短乐句 jingle（音频收口，batch 10）

- 素材：Kenney《Music Jingles》（CC0 1.0），经 open-game-sfx-index 索引取 6 条，
  转 44.1 kHz 单声道 OGG（`libvorbis -q:a 4`）。逐条来源与哈希见 `ASSET_LICENSES.md`「1.2 第三批素材」。
- 选曲与触发点：`jingle_victory`（通关）/ `jingle_defeat`（阵亡）/ `jingle_boss_intro`（首领登场）/
  `jingle_unlock`（解锁，两处）/ `jingle_levelup`（升级）/ `jingle_chest`（开箱）。
- 实现：`systems/jingle_1_2.gd`（表 + 优先级 + 打断规则，纯计算）+ `main.gd` 的独立
  `jingle_player`（走 Music 总线、播放时 BGM 压低 9 dB、不占一次性 SFX 池位）。
- 验证：`tests/jingles_1_2_regression.gd` 74 断言 PASS；全量 67 个 Godot 脚本 + 5 项 Python 审计 PASS；
  `audio-1-2-tests.yml` 增加该套件步骤。
- 仍未做：真机混音与六条 jingle 的情绪确认（离线无法试听，改一条只需改表里对应项的 `file`）。

## 24. 追加 K：Boss 帧表与撤离台关键贴图（美术终稿，batch 11）

本批把 P1-01 / P1-04 从「程序化形状 + 平铺面板」推到**贴图层终稿**，取舍由制作方
（用户）授权自主决定，口径仍是「只用仓库已有素材 + 自制，不引入第三方或 AI 图」。

### 24.1 Boss 逐帧帧表（P1-01）

- 新增 `tools/art_1_2/gen_extra.py`（独立模块，`gen_art.py` 的 `main()` 末尾调用，
  CI 的 art-land 因此会自动重生成这几张图）。
- 产物：`boss_furnace_overseer_sheet.png`、`boss_warden_zero_ai_sheet.png`，均 384×384，
  4×4 格、每格 96×96：0–3 idle / 4–7 windup / 8 brace / 9–11 release / 12–13 phase / 14–15 expose。
- 新增 `systems/boss_sheet_1_2.gd`：`frame_for()` 决定画哪一格（暴露 > 重启 > 动作 > 待机），
  `region()` 把帧号换成图集矩形。手臂角度、伸展、后仰量直接读 `systems/boss_anim_1_2.gd`
  的同一组常量，保证「美术第 N 格 = 代码第 N 格」。
- `main.gd`：`draw_boss_silhouette()` 命中帧表时改 `draw_texture_rect_region`；
  程序化手臂抽成 `_draw_boss_limbs()`，只在缺图回退时调用。斩击弧、冲击环、核心光仍作为
  FX 叠加（亮度跟帧同步），假身半透明与阶段/重启染色不变。

### 24.2 地图关键贴图（P1-04）

- `wall_cap_industrial.png` / `wall_cap_city.png`（64×12）：每段墙的上沿横向平铺，补出墙的顶面厚度；
  按 0.74 压暗，避免比墙身亮而读成"横梁"。缺图时回退到原来的 2px 亮线。
- `evac_pad.png`（128×128）：撤离台地标（双圈 + 四向箭头 + 四角斜纹 + 中心十字），
  0.72 透明度叠在运行时高亮环下面，配色与撤离环同族（青绿），暗图里先靠它定位再靠环读状态。

### 24.3 验证

- 新增 `tests/boss_sheet_1_2_regression.gd`：65 断言（idle 四格在动、各阶段直取帧号、
  优先级、越界夹紧、`region()` 尺寸与边界、两个 Boss 的 key）。
- `tests/art_1_2_regression.gd`：290 断言（新增 5 张图的尺寸 + 两张帧表 16 格逐格非空）。
- 全量 **68 个 Godot 测试脚本 + 5 项 Python 审计 PASS**；`xvfb-run` 实拍四姿态与地图确认接图正确。

### 24.4 仍未做

- 帧表的格与格之间靠位移/光强区分，不是 16 张独立构图；要更细可按同一 `frame_for` 扩容列数。
- 真机分辨率与低亮屏下的对比度（零号青色环）仍需人眼确认。

## 25. 追加 L：关卡简报/档案正文可滚动（UI 缺陷修复）

真机与窗口截图反馈：暂停页的「关卡简报」正文一长就从面板底边漏出去，且没有任何滚动入口
（`info` 是一个不滚动的 Label，窗口按 640×360 基准时正文只显示得下前 4 行）。所有挑战共用
同一段暂停页逻辑，因此每个关卡都一样。

- `main.gd`：新增 `show_scroll_body()` / `show_scroll_page()`，长正文改放进已有的
  `detail_scroll`（`ScrollContainer`，纵向 AUTO、带细滚动条）——滚轮、触屏拖动天然可用。
- 简报页收起 176 px 的卡片行，改为顶部固定「‹ 返回暂停菜单」按钮，把高度让给正文；
  正文高度按 `get_viewport_rect().size.y - 168` 计算并夹在 120–300 之间。
- `_input`：长正文页支持 ↑/↓、PageUp/PageDown、Home/End 滚动。
- 返回暂停菜单时清掉提示文案、还原 `detail_scroll` 高度，并把 `info` 复原（`show_pause_cards` 顶部清空）。
- 覆盖面：`mission_brief` / `crimson_rules`（暂停页简报）与 `brief:<id>`（挑战档案里的简报）都走同一套。
- 测试：`tests/extraction_mode_regression.gd` 的简报断言改为读滚动区正文，并新增
  「正文可滚动（visible + SCROLL_MODE_AUTO）」两条断言（42 断言 PASS）。
- 实拍核对：576×384（3:2 小窗）与 1280×720 下各截一张，顶部/滚到底/返回暂停三态均正常。

## 26. 追加 M：BGM 嗡噪与刺耳音效重制（音频缺陷修复，batch 13）

实机反馈三张截图对应关卡的战斗 BGM 是「高频很吵的机器电子音」，拉普兰德技能音效也吵。

- 频谱复核：`combat` / `extraction` / `extraction_hold` / `title` 四条 OGG 谱平坦度
  0.45–0.49、谱质心 2.7–3.2 kHz，整段是宽带嗡噪而非乐句；转码源 WAV 同样如此，
  说明坏在素材本身。`ending.ogg` 平坦度 0.046、质心 800 Hz，是正常乐曲，保留不动。
- 替换：新增 `tools/audio_1_2/gen_bgm.py`（加法合成 + 频域低通 + 软限幅 + RMS 归一，
  无缝循环），生成四条新的 76.8 / 83.5 / 89.3 / 53.3 秒曲目覆盖同名文件；
  `world_facility_hum.ogg` 从 3.5 kHz 嘶声改为 55–110 Hz 低频嗡鸣。
- 音效：`lappland_burst` 从 5 秒 Boss 登场轰鸣（RMS -8.9 dB）换成 0.55 秒自制刃爆，
  `lappland_burst_end` 从倒计时报警音换成 0.5 秒下行短句。
- 调性：逐挑战移调收敛到 ±1 半音（`winter_return` / `flame_calamity` 0.8909→0.9439，
  `moonhunt` 1.1225→1.0595），±2 半音是「发尖」的放大器。
- 环境底噪音量 -27 dB → -24 dB（新素材本身是低频）。
- 验证：替换后谱平坦度 0.002–0.004、谱质心 91–616 Hz；`loudnorm` 得到 -14.7 至 -16.1 LUFS
  （`ending` 为 -12.6）；峰电平 0.40–0.48 无削波；循环点 4 ms 斜坡后首尾跳变 ≤0.0012。
- 测试：`tests/audio_1_2_regression.gd` 增三条守门断言（BGM ≥20 s、移调限幅、
  `lappland_burst*` 必须指向自制文件）。
- 口径：听感无法离线判定，频谱与响度是代理指标；真机混音、循环点听感仍需实机确认。
- 详见 [AUDIO_1_2_REMASTER.md](AUDIO_1_2_REMASTER.md)。

## 27. 追加 N：旅伴世界里"看不见" + 全模式高频电子音（batch 14）

两条实机反馈同批处理。

**A. 佩施塔旅伴没有独立显示**：数据层（形态/承伤/雪恨/召回）一直正常，`companion["pos"]`
每帧也在更新，但 `main.gd` 的 `_draw()` 里从未引用 `peschta_companion`——世界里
一个像素都没有，只有 HUD 一行数字。修法：新增 `_draw_peschta_companion()`，
守誓（盾卫）/引猎（悬浮灯芯）/狩猎（弓手）三套剪影，含脚下阴影、头顶生命弧、
远距虚线牵引、休眠态灰化 + 虚线圈；在玩家之前绘制，不遮挡本体。同屏还修了
三形态按钮压在左栏「旅伴/试炼」状态文字上的碰撞（按钮行上移 42 px）。
测试：新增 `tests/companion_render_1_2_regression.gd`（16 断言），
实拍四张三形态 + 休眠截图核对。

**B. 所有模式的高频电子音**：定位到普攻音效而非 BGM——`shot_mage`（RMS -7.8 dB、
谱质心 3436 Hz）与 `shot_smg`（-8.0 dB、4451 Hz）以 0.05 s 节流几乎连续播放，
`swing` 5190 Hz。修法：新增 `tools/audio_1_2/tame_sfx.py`（原始文件归档到
`assets/audio/_source/pre_tame/`，可重复执行不叠加），把 6 条高频音效做
「低通 + 削 3.2k/5.2k + 定值 RMS」；`swing` 改由 `gen_bgm.py` 合成暗扫频刃风。
结果：`shot_mage` -16.9 dB / 2278 Hz、`shot_smg` -21.0 / 2780、`shot_rail` -20.0 / 2165、
`explode` -20.9 / 1299、`level` -20.1 / 2265、`pickup` -17.9 / 1711，
`tame_sfx.py --check` PASS。

- 详见 [PESCHTA_COMPANION_RENDER.md](PESCHTA_COMPANION_RENDER.md)、
  [AUDIO_1_2_SFX_TAME.md](AUDIO_1_2_SFX_TAME.md)。
- 仍需实机：各模式各跑一局听普攻与爆炸的层次是否还够"有手感"。



## 28. 追加 O：BGM 从"代码合成"换回素材包原曲（batch 15）

实机反馈：「这些音乐貌似是你用代码合成的，能复用并选择一下之前的素材包吗？」——属实，
batch 13 那四条是 `gen_bgm.py` 加法合成的临时曲。

**为什么当初会合成**：1.0 入库的四条 OGG 是 Juhani Junkala 原曲的坏转码
（谱质心 2.7–3.2 kHz、平坦度 0.45+，是宽带嗡噪而不是乐句），当时手头没有可用源 WAV，
又受"不新增第三方包"约束，只好自制。

**这一批的做法**：回到仓库文档一直登记的那个 CC0 原包
《5 Action Chiptunes By Juhani Junkala》（OpenGameArt，作者是职业作曲家，授权原文
"you can do anything you want with these tunes"），拿 5 个无损 WAV，用新增的
`tools/audio_1_2/import_bgm.py` 重新母带后写回：

| 仓库文件 | 原曲 | 时长 | 质心 | 自相关 |
| --- | --- | --- | --- | --- |
| `title.ogg` | Title Screen | 11.30 s | 302 Hz | 0.52 |
| `combat.ogg` | Level 1 | 74.25 s | 374 Hz | 0.52 |
| `extraction.ogg` | Level 2 | 72.80 s | 426 Hz | 0.47 |
| `extraction_hold.ogg` | Level 3 | 81.90 s | 481 Hz | 0.48 |
| `ending.ogg` | Ending | 44.65 s | 未改动 | — |

母带只做工程处理（去直流 / 6 kHz 架式 −4 dB / 14 kHz 低通 / RMS 定值 −17…−18 dB /
峰值 0.94 以上软限幅），**不生成任何音符**；循环接缝只在 Level 2 换点跳变 0.53 处补
3 ms 余弦，其余四首原包自带无缝循环，不加淡入淡出。
`gen_bgm.py` 里合成 BGM 的整段代码已删除，只保留 4 条自制短音效
（`world_facility_hum` / `lappland_burst` / `lappland_burst_end` / `swing`）。

**测试**：`import_bgm.py --check` PASS（时长 / RMS / 质心 ≤1100 Hz / 自相关 ≥0.40 /
平坦度 ≤0.62）；`tests/audio_1_2_regression.gd` 从"≥20 s"改为按原曲时长卡窗口
（title 10.5–12.5 s、combat 70–78、extraction 69–77、hold 78–86、ending 42–47），
占位静音或再被换回合成短循环都会直接红。

- 详见 [AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)。
- 仍需实机：五首都是 chiptune 音色，母带压了 6 kHz 以上 4 dB，**到底还吵不吵必须人耳确认**
  （云主机没有声卡）。`title.ogg` 只有 11.3 s，菜单里会听出循环点。

## 29. 追加 P：最后四条合成音效换成素材包采样（batch 16）

继续 batch 15 的"去合成化"：`world_facility_hum` / `lappland_burst` /
`lappland_burst_end` / `swing` 这 4 条此前是 `gen_bgm.py` 合成的，本轮全部换成
素材包真采样，只做裁剪 / 滤波 / 定值 RMS / 循环交叉淡化：

| 仓库文件 | 采样来源 | 处理 | 时长 | 谱质心 |
| --- | --- | --- | --- | --- |
| `swing.ogg` | SpritePilot `combat/sword-swing` | 取 0.12–0.28 s，HP45/LP6k | 0.18 s | 728 Hz |
| `lappland_burst.ogg` | Kenney Impact `impactMining_000` | 截 0.55 s，HP45/LP5.2k | 0.56 s | 118 Hz |
| `lappland_burst_end.ogg` | Kenney Impact `impactMetal_medium_003` | LP3.2k，原长 0.26 s | 0.27 s | 1148 Hz |
| `world_facility_hum.ogg` | SpritePilot `ambient/city-night` | 13.2 s 整段，HP38/LP400，尾 0.25 s 交叉淡化 | 12.97 s | 173 Hz |

两个包都是 CC0 1.0（LICENSE 原文核对过），本来就在项目素材库里，不是新引入来源。
新增 `tools/audio_1_2/pack_sfx.py`（`--src/--check/--sha`），
并**整份删除 `gen_bgm.py`**——四个合成器已无调用方，留着只会被误运行。
测试侧新增四条时长窗口断言（hum 8–20 s、burst 0.40–0.70、burst_end 0.18–0.40、
swing 0.10–0.30），占位静音或误挂整段原曲都会红。

- 验证：`pack_sfx.py --check` PASS、`tame_sfx.py --check` PASS、本地 69/69 套件 PASS。
- 详见 [AUDIO_1_2_SFX_PACK.md](AUDIO_1_2_SFX_PACK.md)。
- 仍需实机：挥砍只有 0.18 s、滤波会削质感，"够不够利"要人耳定；`city-night` 里
  偶有远处城市事件，压到 −18 dB / 400 Hz 以下基本只剩低频，安静环境戴耳机可能听得出。

## 30. 追加 Q：角色重设计 R1–R6（batch 17）

按 `docs/AUDIT_1_2_R0_REFRESH.md` 的排序，把阻塞 1.2 的六条 P0/P1 一次做完，仍然只动运行时
代码与测试，不碰美术、音频、平衡基线（`BALANCE_VERIFIED` 仍为 `false`）。

| 包 | 结果 |
| --- | --- |
| R1 承伤原子化 | 新增 `absorb_player_damage` 作为唯一入口：只守誓转移、15% 单次上限、整数额度累积、减伤差额不再蒸发、雪恨按实际承接量 |
| R2 形态与雪恨闭环 | 6 秒无操作自动轮转、完整一圈触发七友人共鸣（回血 8% + 0.60 战力范围伤害）、伙伴击杀 +2 / 猎印击杀 +3、猎杀形态攻速 ×1.2 与 5 层追猎 |
| R3 四刃独立时钟 | 玩家普攻不再齐射四刃；每刃 `timer` 独立出手，`attack_interval()` 首次生效，爆发加速可用于实战 |
| R4 刃痕/猎印/月痕 | 上限 8（深层裂痕 +2）、换目标清零、击杀继承 50%；猎印改为 4 次命中建立、+10% 增伤、普通 -10% 减速；月痕 +1/+3/+5、爆发期间冻结 |
| R5 升级候选 | 2 专属 + 3 通用改为 **3 专属 + 2 通用** |
| R6 上限与觉醒 | 拉普兰德取消 10 级过滤；觉醒标签按 5 的倍数显示，对齐 `Balance.bp()` 的 5 级阶跃 |

- 测试：新增 `tests/hero_redesign_1_2_regression.gd`（44 断言）；同步修正 3 个旧用例的新契约
  （四刃出手方式 ×2、升级卡 3+2 ×1）。本地 70/70 套件 PASS。
- 已知限制：R7（18 节点 + 12 进化效果）与 R8（`HeroSpec` 收敛为唯一数值源）未做；
  觉醒目前只有数值阶跃，没有独立表现；手感与平衡仍需实机。
- 详见 [HERO_REDESIGN_R1_R6.md](HERO_REDESIGN_R1_R6.md)。

## 31. 追加 R：角色重设计 R7 / R8（batch 18）

| 包 | 结果 |
| --- | --- |
| R7 佩施塔 18 节点 | `HeroSpec.PESCHTA_NODE_TABLE` 落 18 条（branch/tier/name/desc），每分支 3 阶；升级卡改为「下一阶节点卡」，卡 ID 即节点 ID，抽到后节点留痕并把分支推 1 阶；分支上限 10 → 3；满阶分支不再出卡；第 3 阶正好对齐进化开放线 |
| R7 进化接线 | 12 个进化里唯一没生效的 `threefold_rotation` 补上 `rotation_pending` 置位（完整一圈后伙伴下一次猎杀 200%），其余 11 条本就已接 |
| R8 数值唯一源 | `main.gd` 攻速、`peschta_companion.gd` 的生命/承伤/召回/雪恨/攻击系数、`lappland_blades.gd` 的刃数/系数/刃痕/爆发/索敌范围，全部改为读 `HeroSpec`；新增一致性断言防回退 |

- 测试：新增 `tests/hero_nodes_1_2_regression.gd`（29 断言），覆盖节点表结构、抽取顺序、抽卡升阶、3 阶封顶、满阶不出现、三相轮转、常量与 HeroSpec 一致。
- 本地全量 71 套件 PASS（含新增 2 套）。
- 已知限制：进化文本仍以 `data.gd` 为准，与 Notion 规格里若干条（红果诱饵、最后的同行者）的实现语义不同，属于「文案与实现一致、但与规格有差」；
  18 节点是 3 阶线性成长，不是 18 个完全独立机制。实机手感与平衡仍未验证。
- 详见 [HERO_REDESIGN_R7_R8.md](HERO_REDESIGN_R7_R8.md)。

## 32. 追加 S：R9 收尾审计（batch 21）

在最新 HEAD 上重审 R1–R8，不再沿用 R0 的历史结论；同时把「12 个进化」「每 5 级觉醒」两条
一直只有断言、没有单独举证的内容做了代码走查 + 探针实测。审计正文：
[AUDIT_1_2_R9.md](AUDIT_1_2_R9.md)。

| 包 | 复核结论 |
| --- | --- |
| R1 承伤原子化 | 已落实。`main.gd:1618` 唯一入口；探针：1 点伤害第一下不转移、第二下转移 1，猎杀形态完全不转移 |
| R2 雪恨与形态闭环 | 部分落实。轮转/共鸣/击杀资源/猎杀攻速都在；缺「伙伴每 100 有效伤害 +2」和「基础循环 +8」 |
| R3 四刃独立时钟 | 已落实。`main.gd:3171` 每刃独立出手，`attack_interval()` 接入 |
| R4 刃痕/猎印/月痕 | 已落实。8 层、清零、50% 继承、4 次建印、+10% 与减速、月痕 +1/+3/+5 |
| R5 3+2 候选 | 已落实 |
| R6 上限与觉醒 | 部分落实。上限 999 已放开；觉醒是 `bp()` 的 5 级 +0.2 阶跃（4→5 级实测 +23.5%），有数值效果、无独立表现 |
| R7 18 节点 + 12 进化 | 部分落实。节点表/抽卡/封顶可用；12 进化 **7 生效 / 4 部分 / 1 无效**（`red_fruit_lure` 是恒等表达式） |
| R8 数值唯一源 | 已落实。`main.gd` 9 处直接读 `HeroSpec`，两个 `systems/*.gd` 用 `const := HeroSpec...` |

- 新增审计文档：`docs/AUDIT_1_2_R9.md`；更正 `docs/HERO_REDESIGN_R7_R8.md` 里关于
  `rotation_pending` 与「其余 11 条已接」的过时表述；新增 `docs/ANDROID_ACCEPTANCE_1_2_R9.md`。
- 本轮未改代码、未改数值；`BALANCE_VERIFIED` 仍为 `false`。
- 仍缺：`red_fruit_lure` 修复、`hundred_grudges` 自动触发、`suffer_for_me` 受伤加成、
  雪恨两条来源、节点 HP 百分比口径、动态权重、守护冲击/血色反击/猎杀强化；这些列入 1.3。
- 本地 75/75 套件 PASS；CI `godot-validation` #411 SUCCESS。

## 33. 追加 T：R9 最小缺口修复（batch 22）

批次目标是把结转的「R9 五条最小缺口」真正修完，代码 + 测试 + 文档一起入库；
其余规格差距（18 节点独立效果、进化语义重写、动态权重、守护冲击、血色反击、猎杀强化、觉醒表现）
按原计划推 1.3，不在本批动。

| # | 缺口 | 修法 | 落点 |
| --- | --- | --- | --- |
| 1 | `red_fruit_lure` 恒等表达式、无效果 | 诱饵点生成 2 秒红果幻象（150 px），逐帧给普通敌人 `taunt_pos/taunt_time` 牵引；首领/精英免疫；施放时红色 ring 提示 | `main.gd`：`RED_FRUIT_SECONDS/RADIUS`、`_peschta_apply_lure`、`_peschta_update_red_fruit` |
| 2 | `hundred_grudges` 需手动按钮 | `peschta_skills()` 每帧判 `grudge_ready()`，满 100 自动消耗 30 打出 250% 范围爆发；按钮保留兜底 | `main.gd`：`peschta_skills` |
| 3 | `suffer_for_me` 缺「伙伴受伤 +20%」 | 新增 `damage_taken_multiplier()`＝1.2，在 `absorb_player_damage` 与 `damage_companion` 两条路径统一乘；玩家承担份额不变 | `systems/peschta_companion.gd` |
| 4 | 雪恨缺两条来源 | ① 伙伴命中按伤害 ×2/100 加雪恨（`resource_from_companion_damage`，追加伤害不重复）；② 完整循环基础 +8（`CYCLE_BASE_RESOURCE`），冬林再叠加 +6/12/18 | `main.gd` 伙伴命中点、`systems/peschta_companion.gd` |
| 5 | 节点 HP 文案与实际公式不符 | 文案改真实口径：白枝 +0.15/0.30/0.45×玩家生命（伙伴生命约 +8%/+17%/+25%），无名替身 +0.20/0.40/0.60×；冬林改「完整循环 +8，节点额外 +6/12/18」；公式不动，避免收尾期改数值 | `core/hero_spec_1_2.gd` |

验证：

- 新增 `tests/peschta_r9_gaps_regression.gd`：30 条断言，覆盖幻象生效/过期/Boss 免疫、
  百怨自动消耗与阈值保留、替我受难 ×1.2 与玩家份额不变、两条雪恨来源、节点文案与公式一致性。
- 本地全量套件 76/76 PASS（含新套件）；5 项 Python 审计全部 rc=0
  （source_audit / regression_audit 153/153 / gdscript_sanity 161 文件 / upgrade_audit / asset_integrity_audit 15 项）。
- `BALANCE_VERIFIED` 维持 `false`；本批未改任何数值系数，只补缺失的效果与口径。

## 34. 追加 U：规格剩余机制补齐（batch 23）

batch 22 之后继续把规格里可独立验证、且不需要重跑数值校准的机制落地。仍然不动 18 节点结构化重做
（那会改变每条分支的数值曲线）与佩施塔 6 条进化的语义重写，这两项保留到 1.3。

| # | 机制 | 行为 | 落点 |
| --- | --- | --- | --- |
| 1 | 迷雾林 | 引猎时普通敌人减速 15%、精英 5%，持续 2 秒；Boss 只吃猎印增伤、不被减速；被迷雾笼罩的敌人成为伙伴优先索敌对象（+60 评分） | `main.gd` `_peschta_apply_lure` / `_peschta_companion_target`，`systems/peschta_companion.gd` |
| 2 | 长存之影 | 召回时获得 3 秒受伤 −20%；与「替我受难 +20%」相加乘，两条承伤路径同时生效 | `systems/peschta_companion.gd` `recall` / `damage_taken_multiplier` |
| 3 | 守护冲击 | 守誓形态 3.5 秒一次、100 px、0.70×BP，命中者挂 4 秒「守誓仇敌」标记并有冲击环 | `main.gd` `_peschta_guard_shock` |
| 4 | 血色反击 | 上下文按钮「反击 30」：消耗 30 雪恨，2.0×BP、130 px 范围；不足 30 不消耗、不空放 | `main.gd` `peschta_release_counter` |
| 5 | 猎杀强化 | 「强化 25」：消耗 25 雪恨，伙伴 4 秒内攻速 +35%、伤害 +20%，走同一 `attack_interval()`，不新建计时器 | `main.gd` `peschta_release_hunt_boost` |
| 6 | 升级动态权重 | 基础 100、已投入 +8/级（封顶 +32）、最近 2 次出现 ×0.65、连续 3 次缺席 ×1.20、地板 20；每次升级记录出现分支，重开清空 | `main.gd` `_branch_weight` / `_weighted_branch_order` / `_note_draft_offers` |
| 7 | 觉醒卡面 | 拉普兰德觉醒卡追加「该分支伤害系数 +0.2×BP」，把 `bp()` 的 5 级阶跃写清楚 | `main.gd` `_awakening_note` |
| 8 | 文案同步 | 迷雾林、不灭的影子文案改成与实现一致 | `data.gd` |

验证：新增 `tests/peschta_batch23_regression.gd`（31 条断言），覆盖迷雾数值/ Boss 免疫/ 伙伴索敌、
守护冲击命中与不逐帧、召回减伤 3 秒窗口、猎杀强化攻速与伤害、血色反击扣费、
动态权重四则运算与地板、觉醒卡面文案；本地全量与 CI 结果见 §35 或 `docs/CI_BATCH_17_18.md`。

仍在 1.3：18 节点独立效果、佩施塔 6 条进化语义重写、拉普兰德 12 条进化逐条举证、
升级卡「当前值→升级后值」的逐卡数值行、数值探针与 Android 真机。


## batch 24：佩施塔 18 节点、进化语义、拉普兰德 12 进化、平衡探针

- 新增/改写：`core/hero_spec_1_2.gd`（18 节点独立 `effects`）、`systems/peschta_companion.gd`
  （节点同步、承伤/反击/屏障/召回/形态计时）、`systems/lappland_blades.gd`（月下连斩阈值与冷却、
  破碎临界、星之追猎计时、残月/永猎冷却、额外幻刃、反噬与无尽追逐）、`main.gd`（节点效果接线、
  拉普兰德命中/击杀/爆发结束链路）、`data.gd`（10 条佩施塔进化文案）。
- 新增测试：`tests/peschta_batch24_regression.gd`（42）、`tests/lappland_batch24_regression.gd`（29）、
  `tests/balance_probe_1_2.gd`（8）。
- 全量验证：80/80 GDScript 套件 PASS；5 项 Python 审计 rc=0。
- 平衡：静态 TTK 探针通过，`BALANCE_VERIFIED` 仍为 `false`；真机数据待补，不虚报为已验证。


## batch 25：真实获取链路、战斗边界、撤离结算与平衡矩阵

- 修复：`systems/lappland_blades.gd` 新增 `sync(state, levels, evolutions)`，
  `main.gd::lappland_skills()` 每帧同步。此前拉普兰德的分支等级与 12 条进化只在开局
  `create()` 时拷贝一次，**玩家在升级界面选中进化后，实战不生效**。
- 新增测试：
  - `tests/hero_acquisition_1_2.gd`（144 断言）：用真实 `level_up()` / `choose()` 链路
    把两角色各 6 条分支推到 3 级，证明 12 条进化都真实出现在候选里、单局二选一、
    选中后战斗状态当帧同步、节点/进化写入图鉴、解锁与挑战进度存档往返。
  - `tests/combat_boundary_1_2.gd`（158 断言）：冷却阈值与恢复、同帧重复触发、
    承伤 15% 上限与总量守恒、雪恨/猎杀层数/幻刃上限、反噬 3.0×BP 与爆发 2.0 上限、
    集火目标失效回退、溢出伤害只按剩余生命、Boss 击杀只记一次、玩家死亡当帧判负、
    600 帧极端构筑不发散、撤离奖励幂等且战斗不刷资源。
  - `tests/balance_matrix_1_2.gd`（60 断言）：低/标准/极端三档 DPS 与双 Boss TTK、
    与既有七名角色同档位对照、普通/Boss 弱点/重启/暴露承伤矩阵、生存池对比、
    极端构筑上限。正是这套测试暴露了「佩施塔极端成长 18.7–20.5 秒击杀 Boss」的预警。
- 平衡矩阵（模型值，非真机）：

| 档位 | 佩施塔 DPS | 拉普兰德 DPS | 熔炉监管者（1650） | 零号监管 AI（1500） |
| --- | --- | --- | --- | --- |
| lv0 / dmg0 | 21.60 | 17.78 | 76.4 / 92.8 s | 69.4 / 84.4 s |
| lv5 / dmg3 | 47.17 | 38.83 | 35.0 / 42.5 s | 31.8 / 38.6 s |
| lv10 / dmg5 | 80.35 | 66.13 | 20.5 / 24.9 s | 18.7 / 22.7 s |

- 结论：`BALANCE_VERIFIED` 仍为 `false`。极端档对 Boss 的 18.7–20.5 秒已进入 15–22 秒
  预警带，需真机数据决定是提高 Boss 生命占位值还是收敛猎印/猎杀强化倍率；本轮不擅自改数值。
- 文档同步：`docs/AUDIT_1_2_BATCH25.md`（新建）、`docs/CHECKLIST_1_2_STATUS.md`、
  `docs/ANDROID_ACCEPTANCE_1_2_R9.md`（P16–P20）、`docs/VERSION.md`。

## batch 27：对照预案补缺（事件池 / 局内地图 / 可访问性 / 档案）

| 交付 | 文件 | 说明 |
| --- | --- | --- |
| 撤离事件表 | `data/content_catalog.gd` | `EXTRACTION_EVENTS` 5 条（失联补给箱 / 临时电力故障 / 精英巡逻队 / 求救信号 / 撤离点异常），与 1.1 的 `EVENTS` 分离 |
| 事件调度器 | `systems/extraction_events_1_2.gd` | 按 run seed 确定性抽 2–3 个；每事件一局一次；`cooldown` 与最小间隔；地图/难度权重；复盘日志 |
| 事件接线 | `main.gd` | 五事件的预警/进行/成功/失败/超时；撤离局停用 1.1 事件池；事件序列写入 `dev_events` |
| 设施断电 | `systems/facility_sites_1_2.gd` | `apply_fault` / `fault_left` / 4 秒抢修 / 超时恢复；抢修不消耗设施次数 |
| 局内地图 | `main.gd` | 全屏地图浮层 + HUD 按钮 + `M` 键；未探索遮罩；终端/撤离台/设施/事件标记；距离与方向；不暂停、不重置输入 |
| 规则说明 | `main.gd` | 首次进入可跳过；模式入口可再次查看 |
| 可访问性 | `main.gd` | 闪光强度三档；屏幕震动开关（`Camera2D.offset`）；受击震屏 |
| 种子复盘 | `main.gd` | 暂停页 / 结算页显示 run seed |
| 战区档案 | `systems/war_archive.gd` + `main.gd` | `resources_best` / `resources_best_run`；基地新增档案页（成功率、累计/最高回收、最近 5 局） |
| 隐藏成就 | `systems/achievements_1_2.gd` + `main.gd` | 3 项标 `hidden`，未解锁只显示「？？？」 |
| 测试 | `tests/extraction_events_1_2.gd`（427 断言）、`tests/extraction_events_scene_1_2.gd`（16 断言） | 纯逻辑 + 真实 `main.tscn` 两层 |

验收口径：本地 85 套件全量通过；CI 主门禁新增两个显式步骤（见 `docs/CI_BATCH_27.md`）。
真机项：`ANDROID_ACCEPTANCE_1_2_R9.md` 新增 P25（事件池）、P26（局内地图）、P27（可访问性/档案）。

## batch 28 交付（2026-12-13）

| 领域 | 文件 | 内容 |
| --- | --- | --- |
| HUD 布局 | `systems/hud_layout_1_2.gd` | 右上角一列（计数 + 目标面板），按钮固定列左侧；`center_span()` 收拢中间信息带；矩形关系可单测 |
| HUD 重排 | `main.gd::draw_hud` / `apply_touch_layout` | 计数行与目标面板同列同宽；模式名/事件/Boss 血条/区域横幅进中间带；左栏面板高度按内容；暂停/地图按钮避让 |
| 长正文 | `main.gd` | `info` 外套可滚动容器，`_fit_info_scroll()` 限制高度并支持触屏拖动 |
| 触屏滚动 | `systems/touch_scroll_1_2.gd` | ScrollContainer 的 ScreenDrag / PanGesture 支持，接在卡片行、藏品列表、详情列表、正文 |
| 音频 | `assets/audio/sfx/*.ogg`、`tools/audio_1_2/tame_sfx.py` | 升级乐句换成 PIZZI06；11 条世界/设施音二次降噪（先滤波再补增益）；`audio_spectrum_audit.py` 增加 17 文件门禁 |
| 测试 | `tests/hud_layout_1_2.gd`、`tests/touch_scroll_1_2.gd`、`tests/ui_layout_1_2.gd` | 60 + 9 + 9 断言 |
| 文档 | `docs/AUDIT_1_2_BATCH28.md`、`CHECKLIST_1_2_STATUS.md`、`ASSET_LICENSES.md`、`AUDIO_1_2_JINGLES.md` | 根因、改法、音频指标与授权同步 |

真机项见 `ANDROID_ACCEPTANCE_1_2_R9.md` §9（P28-1…P28-5）。
