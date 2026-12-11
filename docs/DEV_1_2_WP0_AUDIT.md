# PixelSurvivor 1.2 — WP0 仓库审计报告

> 状态：**Gate 0 交付物**。本报告为只读审计结论，不含任何游戏代码改动。
> 依据：《PixelSurvivor 1.2 版本更新预案｜异构战术与限时撤离》第 27、42.1、61 节实施卡。
> 文档性质：预案是「设计预案 / 待评审」，本文所有「已实现 / 未实现」均以仓库真实代码为准，不把预案当代码事实。

| 项目 | 值 |
|---|---|
| 审计日期 | 2026-12-11 |
| 仓库 | `qingxu443-dev/PixelSurvivor` |
| 开发分支 | `dev/1.2`（从 `dev/1.0` @ `1eee928` 拉出） |
| 基线 HEAD | `1eee928` |
| 引擎 | Godot `4.7.2.stable.official.ed1daf0bf`（与 CI `setup-godot@v2` 固定版本一致） |
| 工作区 | clean；`git status --short` 无输出 |
| 跟踪文件 | 505 |
| 基线回归 | 28/28 Godot 步骤通过；5/5 Python 静态审计通过（详见第 9 节） |

---

## 1. Git、分支与最新提交

- 本地 `dev/1.2` 已建立，HEAD 与 `dev/1.0` 同为 `1eee928`。
- 远端 `main` @ `57776f1` 与 `dev/1.0` **是分叉关系**：`dev/1.0` 独有 40 提交、`main` 独有 15 提交（均为 1.0 时代 `chore(1.0): sync main...`），合并冲突预览为 8 个文件：`.github/workflows/godot-validation.yml`、`README.md`、`TEST_REPORT.md`、`docs/ANDROID_EXPORT.md`、`docs/RELEASE_BLOCKERS.md`、`export_presets.cfg`、`main.gd`、`tests/probes/ui_shot.gd`。
- 远端分支：`main`、`dev/1.0`、`fix/hero-anim-ci-gate`；**1.2 开发分支此前不存在**。
- 最新 CI（对应 HEAD）为 success；历史 5 次 run 中有 2 次 failure（空白字符检查、Android 导出步骤），已修复，**不可写「连续全绿」**。
- `docs/VERSION.md:30` 仍写「约 314 个文件（dev/1.0 领先 26 个提交）」，实测 **318 文件 / 40 提交**，待修（登记为 WP0 遗留项，本阶段不改）。
- **远端推送受阻**：本地 `git push` 被沙箱策略拦截；GitHub 连接器 `create_branch` 返回 `403 Resource not accessible by integration`（App 无 contents:write）。本报告的提交为**本地提交**，需用户授权后再推远端。

## 2. 项目结构与入口

| 路径 | 职责 | 规模 |
|---|---|---|
| `main.tscn` | 唯一场景，仅一个 `Node2D` + `main.gd` | 6 行 |
| `main.gd` | 战斗、敌人、UI、绘制、结算、事件、设施、挑战调度全在一个 god object | **6270 行 / 197 函数** |
| `data.gd` | 角色表（7 名）、怪物表、通用强化、藏品（13 件） | 181 行 |
| `art.gd` | 角色/敌人像素贴图由字符网格程序化生成 | 546 行 |
| `core/mode_registry.gd` | 模式、挑战、地图、难度、评级条件的声明式配置 | 200 行 |
| `core/run_config.gd` | 单局配置 Dictionary 工厂 | 20 行 |
| `core/hero_unlocks.gd` | 角色解锁权限（塞梅尔维斯试炼豁免） | 41 行 |
| `data/challenge_skills.gd` | 挑战专属升级池 + `TUNING` | 232 行 |
| `data/content_catalog.gd` | 精英、Boss、事件、设施、组合进化目录 | 41 行 |
| `data/skill_text.gd` | 技能文案 | 357 行 |
| `systems/record_store.gd` | 战绩账本，schema v2，原子替换 + 备份 | — |
| `systems/save_manager.gd` | profile 读写、备份、恢复，schema v2 | — |
| `systems/audio_manager.gd` | Music/SFX/UI 三 bus、音量、节流、并发上限、优先级抢占、BGM 淡入淡出 | — |
| `systems/vfx_library.gd` | PVFX 素材库，把 `.tres` 摊平成纯数据供 `_draw` 使用 | — |
| `systems/dev_log.gd` | 调试构建 jsonl 诊断日志 | — |
| `challenges/` | 3 个运行器：`crimson_circulation_runner.gd`(568)、`flame_calamity_runner.gd`(458)、`flame_branch_runtime.gd`(309) | — |
| `addons/pixel_ui_scifi/` | 第三方主题 + 派生的暖金全局主题 | 193 文件 |
| `assets/` | audio 40 / ui 15 / vfx 76 | 131 文件 |
| `tests/` | 27 个 Godot 套件 + 5 个 Python 审计 + `ci_strict_grep.sh` + probes | 106 文件 |
| `tools/` | `pvfx_import.gd`、`pvfx_batch_import.gd` 等 | 4 文件 |

**依赖方向严格单向**：`main.gd → core/ data/ systems/ challenges/`，无反向引用、无循环依赖、无信号总线。所有画面在 `_draw` 中绘制，`fx` 数组负责特效生命周期（无节点池）。

`project.godot`：主场景 `res://main.tscn`，视口 **640×360**，拉伸 `canvas_items`/`expand`，手持方向 `4`（横屏），VRAM 压缩 ETC2/ASTC，默认纹理过滤 `0`（ nearest，像素风），全局主题 `res://addons/pixel_ui_scifi/themes/project_global.tres`。

## 3. 真实角色 / 模式 / 地图 / 挑战清单（不用预案示例名单）

- **7 名可玩角色**（稳定 ID 来自 `data.gd:CHARACTERS`）：`mage`、`sniper`、`engineer`、`warden`、`knight`、`phase`、`semmelweis`。每人 6 条专属分支 + 12 个进化候选，合计 **42 分支 / 84 进化**，由 `tests/content_audit.gd` 校验总数。
- **3 个模式**（`core/mode_registry.gd:MODES`）：`survival`（20 分钟终局）、`infinite`（每 5 分钟新阶段）、`challenge`（特殊规则独立结算）。注意：`infinite` 描述里出现「主动撤离」字样，但**未实现撤离流程**。
- **4 张地图**（`MAPS`）：`industrial`、`wastes`、`rift`、`crimson_clinic`。**只有 name/desc/rule/color 四条元数据**，没有 TileMap、没有模块库、没有生成器、没有导航网格；战场是常量 `MAP := Rect2(0,0,1600,1200)` 加程序化绘制。
- **6 个挑战**（`CHALLENGES`）：`breakout`、`trial`、`machine`、`phase_dodge`、`crimson_circulation`（塞梅尔维斯解锁试炼）、`flame_calamity`。
- **3 个难度**：`normal`/`hard`/`extreme`，倍率配置在 `DIFFICULTIES`。
- **13 件藏品**（`data.gd:RELICS`）：`pact`、`shell`、`phoenix`、`overclock`、`prism`、`lens`、`comet`、`anchor`、`redgiant`、`medbeacon`、`stasis`、`blackhole`、`satellite`。

## 4. 预案设计 → 现有代码映射（文件 / 类 / 函数 / 字段）

| 1.2 预案概念 | 现有实现位置 | 状态 |
|---|---|---|
| RunContext / 单局上下文 | `core/run_config.gd: create()` → `main.gd: run_config: Dictionary`；字段 `run_id, mode_id, map_id, difficulty_id, challenge_id, hero_id, seed, rules_version, started_at` | 部分：有基础字段，**无任务/撤离/奖励状态** |
| RewardSnapshot / 幂等结算 | `main.gd: finish_run()` / `_finalize_run()` / `run_result` / `pending_run_result`；`systems/record_store.gd` 的 `challenge_best` | 部分：有结算链路，**无 `run_id + reward_id` 复合去重键** |
| 模式框架与状态机 | `core/mode_registry.gd: MODES`；`main.gd: update_mode_rules()` / `start_new_run()` | 部分：3 模式静态配置，**撤离状态机不存在** |
| 地图模块 MapChunkDefinition | 无。`core/mode_registry.gd: MAPS` 仅元数据 | **未实现** |
| 地图生成器 / 固定种子 | `core/run_config.gd: seed` 存在但**无消费方**；`main.gd: MAP` 固定矩形 | **未实现** |
| 碰撞 / 导航 / 动态障碍 | `main.gd: separate_enemies()`、`MAP` 边界钳制、`update_map_hazards()`、`delayed_zones`、`facility_nodes` | 部分：圆碰撞 + 分离，**无导航网格、无 TileMapLayer、无模块语义五分类** |
| 任务 / 交互 / 软锁保护 | `main.gd: update_events()` / `update_facilities()` / `open_facility()` / `resolve_facility_action()` / `resolve_event()` / `facility_nodes` / `active_facility` / `nearby_facility` | 部分：有事件与设施交互，**无任务链、无备用目标、无软锁检测** |
| 撤离点 / 信标 / 守点 / 倒计时 HUD | 无 | **未实现** |
| 敌人 / 精英 / Boss | `main.gd: spawn()` / `spawn_enemy()` / `spawn_fixed_entity()` / `spawn_elite()` / `spawn_boss()` / `update_enemies()` / `_build_boss_attack_spec()`；`data/content_catalog.gd` | 已实现（可扩展） |
| 现有角色战术模块 | `main.gd: {hero}_skills()` 系列 + `attack()` 的 match；`data.gd: CHARACTERS[].exclusive/evolutions` | 已实现；1.2 的「战术模块」是**新一层**，需扩展而非替换 |
| 藏品 / 无上限 / 10 秒兜底护盾 | `main.gd: relics: Dictionary`（无上限）、`available_relic_pool()`、`award_chest_exhaustion_shield()` → `chest_shields.append(10.0)` | **已实现，已确认规则** |
| 承伤顺序 护盾 > 临时生命 > 生命 | `main.gd` 的 `hurt()` 循环（约 1155 行）：`chest_shields` → `temp_hearts` → `hp` | **已实现，已确认规则** |
| 角色解锁权限 | `core/hero_unlocks.gd: is_unlocked/can_use/has_successful_trial_record/grant_after_trial` | 部分：**硬编码单角色** `SEMMELWEIS_ID` + `TRIAL_CHALLENGE`，不通用 |
| 挑战框架（复用塞梅尔维斯） | `challenges/crimson_circulation_runner.gd`（`RefCounted` + `host` 窄接口）；`mode_registry.gd: CHALLENGES` | 部分：**是「一挑战一运行器」惯例，不是公共框架**，需按 99.18 抽取 |
| 存档 / 迁移 / 异常恢复 | `systems/save_manager.gd`（`user://profile.json`, schema v2, 3 备份）、`systems/record_store.gd`（`user://records.json`, schema v2, 原子替换） | 已实现；**新增字段需迁移与缺字段默认值** |
| 音频分类 / 并发 / 冷却 / 优先级 | `systems/audio_manager.gd`：3 bus、`MAX_CONCURRENT_PER_KEY = 3`、`set_throttle`、`can_play`、`preempt_candidate`、`fade_music`；`main.gd: SFX_PATHS` / `BGM_PATHS` / `_register_audio_throttles()` | **已实现，可直接复用** |
| VFX / 性能上限 | `systems/vfx_library.gd`、`main.gd: VFX_MAX_LIVE = 48`、`VFX_HIT_COOLDOWN = 0.06`、`VFX_VIEW_MARGIN = 420.0`；`cleanup()` 宝箱截 32 | **已实现，可直接复用** |
| UI 全局主题 / CJK 安全 | `addons/pixel_ui_scifi/themes/project_global.tres`；`tests/probes/theme_audit.gd` | 已实现；新角色中文界面须保持 CJK 安全 |
| Android 输入 / 安全区 / 触控布局 | `main.gd: touch_layout` / `layout_editor` / `_validate_touch_layout()` / `joystick_scale` / `joystick_offset` | 已实现（需真机复验） |
| CI 与测试入口 | `.github/workflows/godot-validation.yml`（Godot job + Android job）、`tests/ci_strict_grep.sh`、`tests/*.py` | 已实现；新 WP 需按现有格式加步骤 |

## 5. 已实现 / 部分实现 / 未实现 / 冲突

**已实现（可直接复用，勿重写）**：角色与进化数据、战斗与敌人/Boss、13 件藏品与已确认的三条规则、存档原子写入与备份、音频三 bus 与并发治理、VFX 池与绘制裁剪、暖金全局主题与 CJK 安全、触控布局编辑、现有 6 个挑战与 27 套件回归。

**部分实现（扩展优先）**：`run_config`（缺任务/撤离/奖励字段）、`mode_registry: MAPS`（仅元数据）、事件/设施（无任务链与软锁保护）、解锁权限（硬编码单角色）、挑战运行器（无公共框架）、`record_store`（无复合去重键）、评级与结算（撤离模式未接入）。

**未实现（1.2 主要工作量）**：撤离模式状态机与三段时间模型、任务系统与备用目标、撤离点/信标/守点 HUD、地图模块库与连接器、固定种子生成器与生成后验证、导航网格与动态障碍语义五分类、18 件新增藏品、两名新角色本体、两个专属解锁挑战、撤离结算与局外记录、Android 性能门槛实测。

**冲突（必须先记录，不得擅自重写）**：
1. 预案 43/44/54 节假设 `TileMapLayer` + 模块库 + 导航网格；仓库是单场景 `_draw` 程序化绘制 + `Rect2` 边界。**照搬预案架构会推翻现有渲染与 27 套件**。
2. 预案要求「先复用后新增」，但 `main.gd` 已是 6270 行 god object，`ARCHITECTURE.md` 明确写「不要按职责拆字段」「不要引入 ECS/信号总线」。1.2 新系统应放 `core/`、`systems/`、`challenges/`，只给 `main.gd` 留窄接口。
3. 预案 97.3/97.8 说「新角色暂不纳入」，第 98 节推翻；**用户已裁决两名新角色纳入 1.2**，以 98–103 节为准。
4. 预案 103.12《月下狩场》自带第三套 WP0–WP9；**用户已裁决统一按 97.2**，该编号不采用，内容重映射。
5. `docs/ASSET_LICENSES.md` / `ASSET_SOURCES.md` 四处授权口径不一致（详见第 6 节）。
6. `docs/VERSION.md:30` 的 318/40 口径过时。

## 6. 素材资产盘点与映射（用户要求「运用好已有资源包」）

6 个 zip 原件在 `.cache/library_zip_check/`，CRC 全通过，约 144 MB。**5 个已在 1.1 接入，利用率很低**，是 1.2 的首选资源；第 6 个 `crisp-pixel-free-theme` 评估后未采纳（暖木奇幻风与深灰冷黑 + 暖金科幻冲突，且 CC BY 4.0 需署名），按预案 35.2 / 42.2 不擅自引入。

| 包 | 可用 → 已接入 | 1.2 落点 | 接线点 |
|---|---|---|---|
| `open-game-sfx-index` | 1451 条音效 → 17 | 撤离倒计时、信标启动/受干扰、任务成败、精英/Boss 登场、地图警报（第 12 章 7 类）；佩施塔 9 类音频（98.17）；刃痕/猎印/群刃三阶段（103.10） | `main.gd: SFX_PATHS` + `systems/audio_manager.gd` |
| `5ActionChiptunesByJuhaniJunkala` | 5 首 → 3 | 探索/警戒/任务/撤离/成功/失败的音乐层次（第 25 章、72 节） | `BGM_PATHS` + `fade_music()` |
| `kenney_ui-pack` | 1315 文件 → 7 张 | 撤离 HUD、守点范围、结算页、危险预警图标 | 灰白底运行时染色 |
| `pixel-ui-scifi-free-1.0.2` | 68 文件，已派生 | 通用控件九宫格（**CC BY 4.0 必须署名**） | `project_global.tres` |
| `pvfx-foundry-thirteen-spritesheets` | 353 效果 → 19 | 撤离边界、设备五态、危险区预警、模块触发、Boss 弱点暴露；荆棘护环、红果幻象、爪痕残影、碎片聚合 | `systems/vfx_library.gd` + `tools/pvfx_import.gd` |

**边界**：98.17 / 100.1 明确禁止直接使用原作立绘、模型、服装细节、台词或提取素材，新角色美术必须原创。素材包只供**通用反馈层**，不能充当角色本体美术来源。新角色主题色（灰白/暗红/黑、冬日森林、月痕）与既有暖金科幻色板冲突，需 WP0 登记、WP11 前冻结适配方案，不得擅自改全局主题。

**待修 4 处授权口径**（WP0 登记，不先斩后奏）：① `ASSET_LICENSES.md` 把 Crisp 写成「免费版，允许使用与修改」，漏了 CC BY 4.0 署名义务；② `ASSET_SOURCES.md` 开头「全部 CC0、无需署名」在接入 CC BY 主题后已过时；③ `ASSET_LICENSES.md` 指向 `ASSET_SOURCES.md` 的特效章节实际不存在（在 `VFX_RESOURCE_SELECTION_AND_INTEGRATION.md`）；④ 两份文档授权表述不一致。

**每批接入硬规则**：记录来源/许可/作者/修改/实际使用文件到 `ASSET_LICENSES.md` + credits；统一像素密度、色板、导入设置、命名与稳定 ID 查重；每个新音效登记 bus 音量、并发上限、冷却、优先级；提供占位回退；跑 `tests/asset_integrity_audit.py`；按批次集成便于回滚。

## 7. 新角色挂接映射（不建第二套编号）

| 内容 | 正式 WP 挂接（按 97.2） |
|---|---|
| 佩施塔本体（98.20） | WP0 审计 → WP1 数据契约 → WP3/WP4 伙伴碰撞导航 → WP7 诱饵目标/Boss 抗性 → WP8 六分支十八节点十二进化 → WP9 奖励兼容 → WP10 存档隔离 → WP11 音画性能真机。**先伙伴实体与状态闭环，再分支与进化** |
| 《冬林归途》（99.18） | WP0–WP11 同上。WP0 优先审计 `crimson_circulation_runner.gd` 并抽公共框架，禁止复制新挑战框架；若现有实现有缺陷，先修公共框架并回归塞梅尔维斯 |
| 拉普兰德本体（101–102） | 预案**未给正式 WP 映射**，本报告按 98.20 同构补齐：WP0/WP1/WP3-WP4/WP7/WP8/WP9/WP10/WP11 |
| 《月下狩场》（103.12） | 其自带 WP0–WP9 **不采用**；9 项内容（入口权限门禁、状态机计时阶段、场地波次、强化分支六节点、敌人与 Boss、操作教学、幂等结算、UI/音频/特效整合、自动化与实机）重映射到 WP1/WP2/WP3/WP4/WP7/WP8/WP9/WP10/WP11 |

命名以第 100 节为准：佩施塔、拉普兰德；「绯枝」「弦月」「Lunara」禁止进入代码、UI、注释、测试报告。**稳定 ID、资源文件名、存档键、内部枚举不得凭中文名推测**，WP1 前按 `data.gd:CHARACTERS` 现有 snake_case 惯例冻结。

## 8. 技术风险与兼容性问题

| 级别 | 风险 | 影响 | 处置 |
|---|---|---|---|
| 高 | `main.gd` 6270 行 god object；测试通过 `game.set()/get()` 直接读写 143 个字段、直接调私有函数 | 重命名字段或私有函数会炸 27 套件；新系统塞进去会继续膨胀 | 新逻辑只进 `core/ systems/ challenges/`，`main.gd` 只加窄接口；**不按职责拆分既有字段** |
| 高 | 预案地图架构（TileMapLayer + 模块 + 导航网格）与现有 `_draw` + `Rect2` 不兼容 | 照搬会推翻渲染与全部回归 | WP2/WP3 采用「数据层模块定义 + 现有绘制层复用」的最小方案，先灰盒跑通 |
| 高 | 存档 schema v2；新增角色/模式/挑战字段 | 旧档缺字段可能导致无法读取 | WP10 补默认值与迁移，复用现有原子替换流程，不改 `record_store.gd` 原子写入 |
| 高 | 挑战框架不通用；`hero_unlocks.gd` 硬编码单角色 | 两名新角色 + 两个挑战会复制三套逻辑 | WP0/WP1 抽公共 `ChallengeDefinition` 与通用解锁表，回归塞梅尔维斯 |
| 中 | 音频并发与特效上限已有硬性值，新角色四刃/伙伴会放大并发 | 音效堆叠、粒子爆量、Android 掉帧 | 复用 `audio_manager` 节流与抢占、`VFX_MAX_LIVE`；新音效逐个登记并发与冷却 |
| 中 | 已确认规则（藏品无上限、10 秒护盾、承伤顺序、无永久战力成长） | 新藏品/新角色极易破坏 | 每次 WP 提交跑 `relic_inventory_regression` 等旧模式回归；禁止挑战强化写入永久档案 |
| 中 | 主题色与像素密度一致性、CJK 字体 | 新角色 UI 中文变方块、风格割裂 | 沿用 `project_global.tres`，`theme_audit` 校验 |
| 中 | 4 处授权口径不一致 + CC BY 署名义务 | 发布合规风险 | WP11 前统一，署名行进 credits |
| 中 | `main` 与 `dev/1.2` 分叉 8 个冲突文件；CI 非连续全绿 | 发布同步会撞冲突 | 发布决策由用户拍板；本报告不改 main |
| 中 | 远端写入权限不足（403） | WP 提交无法推远端 | 需用户授权 GitHub App `contents:write` 或提供推送通道 |
| 低 | `VERSION.md:30` 口径过时 | 版本文档失真 | WP0 遗留项，随首个 WP 一并修 |
| 待实测 | Android 性能门槛、≥30 分钟真机长局 | 第 6 项验收与 DEC-15 | 需用户真机；CI 绿 ≠ 真机通过，证据分别记录 |

## 9. 基线测试证据

执行方式：解析 `.github/workflows/godot-validation.yml` 中每个脚本步骤自身的 `grep -q` 标记 + `ci_strict_grep.sh` 附加模式判定，避免宽泛 ERROR/FAIL 字符串误判。

- **Godot 脚本步骤：28/28 通过**（27 套件 + `tests/probes/theme_audit.gd`），45.1s，0 引擎错误。
- **Python 静态审计 5/5 PASS**：`asset_integrity_audit.py` 15 checks、`gdscript_sanity.py` 71 files、`regression_audit.py` 150/150、`upgrade_audit.py` 42 exclusive branches、`source_audit.py`。
- 干净导入（第二次 editor import）0 引擎错误；首次 `.ctex` transient 报错属已知现象。
- 判定口径提醒：`resources still in use at exit` 是 CI 明确过滤的退出噪声；部分套件输出 `PASSED` 而非 `PASS`；`record_store_disk_regression` 的 PASS 行含 `replacement failure isolation`（故意模拟的失败场景）。

## 10. 按依赖关系排列的实际开发计划（97.2 正式编号）

| WP | 内容 | 前置 | 出口 |
|---|---|---|---|
| **WP0** | 仓库审计与基线确认（本报告） | 无 | 审计报告 + 映射表 + 基线证据 |
| **WP1** | 核心数据契约与运行上下文：扩展 `run_config`、新增 `RunContext`/`RewardSnapshot`/`ChallengeDefinition`、通用解锁表、`run_id + reward_id` 复合去重键 | WP0 | 状态转换与幂等自动化测试 |
| **WP2** | 地图模块库与连接器规则：数据层 `MapChunkDefinition`、五类语义、连接器合法性，复用现有绘制层 | WP1 | 固定种子模块组装测试 |
| **WP3** | 地图生成与生成后验证：固定种子 + 随机种子压力集、关键点可达/无重叠/无封闭撤离区 | WP2 | 批量种子测试报告 |
| **WP4** | 碰撞、导航与动态障碍：圆碰撞复用、导航可达性、动态障碍生命周期 | WP3 | 碰撞与导航回归 + 旧模式回归 |
| **WP5** | 任务、交互与软锁保护：主任务/备用目标、交互状态机、重复奖励防护 | WP4 | MIS-001~004 类用例 |
| **WP6** | 撤离流程、反馈与结算 UI：三段时间模型、信标/守点、HUD、结算页 | WP5 | 完整撤离循环可跑通 |
| **WP7** | 敌人、精英与 Boss：撤离专属敌人、临时诱饵目标接口、Boss 抗性与预警 | WP4 | 战斗与预警回归 |
| **WP8** | 现有角色专属战术模块 + 两名新角色本体：先伙伴/四刃实体闭环，再分支进化 | WP7 | 角色完成定义 + CR/UL 用例 |
| **WP9** | 藏品、奖励与结算：18 件新增藏品、奖励幂等、两个专属解锁挑战接入公共框架 | WP6/WP7/WP8 | 幂等与解锁回归 |
| **WP10** | 存档、设置与旧版本兼容：schema 迁移、暂停/后台策略、ChallengeRun 生命周期 | WP9 | 旧档迁移 + 崩溃恢复回归 |
| **WP11** | 音画、性能、打包与 Android 验收：按批次接入已有素材包、授权清单、性能、真机 | WP10 | CI + Android 实机双证据 |

并行边界：WP5/WP6 与 WP7/WP8/WP9 在 WP1 数据契约稳定后可并行设计，集成前必须做跨系统冲突测试；WP11 可提前准备美术规范与资源授权，但正式性能与发布验收必须在系统集成后执行。

**每个 WP 的交付格式**：在 `dev/1.2` 单独提交并推远端，报告 SHA、修改文件、行为变化、测试命令与结果、旧模式回归、遗留问题、回滚方式；提交前跑干净导入 + 对应 WP 测试 + 受影响旧模式回归 + `git diff` 审查。完成定义：真实接入主流程、异常路径有处理、测试通过、文档与实现一致。**CI 绿 ≠ Android 真机通过**。

## 11. DEC 决策建议（建议值，非冻结，需用户裁决）

WP0 不擅自拍板任何数值。进入 WP1 前需确认 DEC-01～15 中的 P0 四项：

1. 撤离三段时间模型（信标启动 / 守点 / 全局倒计时）及其与暂停、后台的关系；
2. 主任务与撤离点开放条件的分层关系（是否允许未完成主任务即撤离）；
3. 经济四类资源以第 88 节为唯一口径，与现有 `energy_fragments`、藏品、评级奖励的映射；
4. `run_id + reward_id` 复合去重键在 `record_store.gd` schema v2 下的存放位置与迁移方式。

其余数值（时长、信标秒数、18 件藏品分类、四刃系数等）一律标「初始占位值」，写入可调配置，不作为最终值。DEC-15 的 Android 性能阈值需真机实测后冻结。

## 12. 遗留问题与回滚

- 本报告为**本地提交**；远端推送需用户授权 GitHub App 写权限或提供推送通道。
- `VERSION.md:30`、`ASSET_LICENSES.md` / `ASSET_SOURCES.md` 四处口径、main 分叉同步策略、CI 历史 failure 记录，均为登记项，本阶段未改。
- 用户本人才能完成：≥30 分钟真机长局量化记录、真机手感/视觉确认、本地导出 APK（缺 Java 17 + Android SDK）、正式 release keystore 与签名。
- **回滚方式**：WP0 只新增 `docs/DEV_1_2_WP0_AUDIT.md`，回滚 `git revert <WP0-SHA>` 即可，对游戏行为零影响；后续每个 WP 独立提交，逐 WP 可回退。
