# 测试报告

> 本报告是 1.1 基线记录（27 套件）。1.2 的套件数、门禁覆盖与最新 CI 结论见 [`docs/VERSION.md`](docs/VERSION.md)。

Last updated: 2026-12-11（1.1，Godot 4.7.2；测试源码 commit `b6f5240`；CI [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 全部成功）

## 执行环境

**两套口径，务必区分**：

- **本地全量**：Godot 4.7.2（`godot --headless --path . --script`）对 `tests/*.gd` 全跑，**27 个套件、2535 条断言**全部通过；5 项静态审计（source / regression / gdscript / upgrade / asset_integrity）全部通过。这是本报告断言数字的唯一来源。
- **CI 实际覆盖**：workflow `.github/workflows/godot-validation.yml`（Godot 4.7.2）现已在远程运行**全部 27 个 Godot 套件 + `theme_audit` 探针 + 5 项静态审计**。此前仅本地运行的 10 个套件已全部纳入 CI。Godot job 为 38/38 步骤成功；另有独立 Android 构建 job。
- **CI 结果**：GitHub Actions [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 在测试源码 commit `b6f5240` 上两个 job 均 `success`：Godot 38/38 步骤、Android 构建 14/14 步骤。27 个 Godot 套件、主题探针和 5 项静态审计通过；Android debug APK 已签名验证并上传为 artifact。

不把「headless 通过」表述为「Android 真机通过」；真机项见"这套测试没证明什么"。

## 怎么跑

```bash
# 静态审计
python3 tests/source_audit.py
python3 tests/regression_audit.py
python3 tests/gdscript_sanity.py

# 全部 27 个 Godot 套件
for t in tests/*.gd; do
  printf '%-40s ' "$(basename "$t" .gd)"
  godot --headless --path . --script "res://$t" 2>&1 | grep -E 'PASS|FAIL' | tail -1
done
```

`tests/probes/` 下是输出数据、不做断言的诊断脚本，不参与上面的循环。

## GDScript 套件

27 个套件，2535 条断言。

| 套件 | 断言 | 覆盖 |
|---|---:|---|
| `vfx_sprites_regression` | 136 | 九个 PVFX 素材的摊平、帧时长与轴心换算、缺素材降级、并发上限、视野裁剪、跨局节流清零、真实命中/击杀路径 |
| `vfx_skills_regression` | 90 | 十一个第二批素材、七角色施法配置、朝向旋转、节流按角色独立、骑士挥砍、相位冲刺、血红之域、引力球爆点、火焰弹爆燃 |
| `hero_anim_regression` | 205 | 七个角色的六帧动作表：尺寸 96×20、无空白帧、攻击/技能/受击/行走与待机差异 ≥18 px、剪影互不相同、帧选择优先级（受击>技能>攻击>移动>待机）、计时器会衰减、敌人不受影响 |
| `audio_manager_regression` | 74 | 统一音频管理：音量↔dB、静音、三总线独立音量、节流、按 key 并发、优先级抢占、淡入淡出、场景状态、设置持久化、异常值处理、缺失降级 |
| `hero_balance_regression` | 13 | 引力使控制特化（chill 加伤 / 引力井牵引 / 压缩爆发 / 引力弹减速）+ 骑士 / 相位补强倍率 + 难度未动 |
| `skill_text_regression` | 1311 | 42 条分支 × 0–9 级的升级文案：无空串、3/5/10 级必有节点、无"提升/增加"空话、上限与实现一致（炮台 6 / 电塔 4 / 斩击 85 px / 爆炸 59 px / 天火 1.45 s / 领域 11.5 s）、摘要 ≤48 字 |
| `upgrade_live_regression` | 7 | 修复三处"纸面升级"：`drain` Lv6+ 回血阈值继续下降、`parry` Lv4+ 架势冷却继续下降、`afterimage` Lv3+ 残影飞刃伤害继续增长 |
| `ui_layout_regression` | 58 | 五张升级卡与七张角色卡的内容不溢出卡片、卡高随描述自适应、紧凑卡不变形、冲击波是描边环、`total` 补齐、法师爆炸同时有贴图与范围环 |
| `interactive_regression` | 129 | 真实 UI 按钮信号、导航、档案、滚动、触控移动与瞄准、战斗、升级、暂停、藏品箱、备份创建/列表/恢复、Boss 胜利、事件波次、设施奖励 |
| `semmelweis_regression` | 98 | 血液经济（叠层提速 / 每级 5% 收益 / 领域关闭余血）、献血底线、护盾不可代付、同目标血液窗、领域外血溅与术阵、穿透里程碑、六分支里程碑、十二进化、领域脉冲与结算、挑战关清空余血 |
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
| `gdscript_sanity.py` | PASS | 71 个 GDScript 文件的结构与词法启发式检查 |
| `upgrade_audit.py` | PASS | 42 条专属分支全部有真实 `lv()` / `bp()` 等级读取，杜绝纸面升级 |
| `asset_integrity_audit.py` | PASS | 15 项：113 个资源引用零缺失、导入无损无 mipmap、Nearest 过滤、署名许可齐全、素材数量、全局主题 CJK 安全与配置 |

## 这套测试没证明什么

**CI 通过 ≠ 真机通过。** 以下全部未验证：

1. **真机触控**：多点触控、双指同步、安全区、后台切回、多屏幕比例。
2. **长局性能**：30 与 60 分钟无限局已有 headless 探针，逐分钟记录容器数量、单步逻辑耗时与内存（见 `docs/LONG_SESSION_BASELINE.md`，两次真实问题就是它抓到的）。真机帧率、`_draw` 绘制成本与热降频仍未验证。
3. **平衡手感**：相位闪避、火焰灾厄、猩红循环三关的数值都是首轮基线，见 `docs/CRIMSON_BALANCE_BASELINE.md` 的实测数据。
4. **视觉**：猩红循环的节点、污染区、无脉之核全部是程序化绘制，没有在真机上看过。
5. **导出**：CI 已自动安装 Godot 4.7.2 模板、Android SDK 与 JDK 17，成功生成并验证 Android debug APK；真实设备安装与运行仍未验证。

## 本轮收尾（2026-12-11）

六项收尾改动的验收口径，逐条对应：

| 需求 | 改了什么 | 怎么验的 |
|---|---|---|
| 技能文本与实际数值对齐 | 新增 `data/skill_text.gd` 作为唯一文案源（`delta/summary` + 与 `main.gd` 同源的半径/间隔镜像函数）；`data.gd` 的 42 条分支描述与 84 条进化文本改写为可核对的机制；修正 6 处进化文本与实现不符（加特林 0.32 s、重斩 +50%、狂热 −20% 间隔、虚空穿透、碾碎 +60%、巨化双倍） | `skill_text_regression` 1311 条断言；`content_audit` / `regression_audit` 复核数据表 |
| 纸面升级彻查 | 静态审计 42 条分支全部有真实 `lv()` / `bp()` 读取；修掉 3 处阈值封顶后的空级：骑士 `drain` 24→22 杀（每级 −2）、`parry` 6→3 秒（每级 −0.5）、相位 `afterimage` Lv3+ 残影飞刃每级 +8% 伤害；`data.gd` 与 `SkillText` 同步 | `upgrade_audit.py` 42/42 通过；`upgrade_live_regression` 7 条断言验证高等级实际数值继续变化 |
| 塞梅尔维斯加强 | 第一轮只调 5 个数值：飞弹 0.85→0.92、领域 8.0→8.5 s、脉冲 0.40→0.44、收束 2.0→2.15、低血 +10%/+6%；第二轮针对"叠层慢 / 升级无感 / 真空期弱"再改：命中与杂兵击杀 2→3、单敌 CD 0.8→0.60 s（6/9 级 0.52/0.46）、`circulation` 每级 +5% 血液、领域关闭留 20~32 血（挑战关例外）、飞弹 0.92→1.00 且穿透 2（3 级 3）、命中血溅 35%、领域外术阵（上限 8 / 间隔 ×1.6 / 伤害 55%）、`sacrifice` 每级 +2% 低血伤害且回血阈值 12→7、`red_domain` 半径节点 5%→8%；`data.gd` 与 `SkillText` 文案全部同步 | `semmelweis_regression` 98 条断言（含血溅、领域外术阵、余血、挑战关例外）；`skill_text_regression` 1311 条；`crimson_balance_probe` 凝血 5 的 Boss 余量 1%→15% |
| 大面积纯色特效 | 新增 `soft_disc()`：128×128 径向渐变贴图 + modulate 染色，替换血池（0.28）、引爆区（0.35）、火海（0.18）、燃烧节点、余烬、危险区、事件标记、领域底色、星云与爆闪的实心圆；星云由 4 层叠加（中心 ~40%）改为单次衰减；背景星球补受光面 | `vfx_skills_regression` / `vfx_sprites_regression` 全绿；`tests/probes/vfx_disc_audit.gd` 出图肉眼确认无环带、无硬边 |
| 术士在《烈焰灾厄》过弱 | 挑战池加回 `bullet` 分支及两个进化并设 `focus`（根因：池替换角色表后 `lv("bullet")` 恒为 0，普攻永远 1 发）；法师扇形 0.18→0.10 rad；弹道改为 4 px 子步命中，修掉"一帧位移大于目标半径导致穿过"；`enemy_burn_normal` 0.015→0.017 补偿槽位竞争 | `flame_calamity_regression` 全绿；`tests/probes/flame_mage_clear.gd`：裸装 8/24，弹幕 3/5/7 分别 9.55 / 7.45 / 6.05 s 清完 24 个木桩（修复前弹幕 3 为 0/24） |
| 四个素材包 | 音效 17 个、BGM 3 首、UI 贴图 7 张接入，缺失时静默降级；来源与许可见 `docs/ASSET_SOURCES.md`；木纹主题评估后不接入（配色冲突，理由写在文档里） | `runtime_smoke`、`interactive_regression` 在无声卡环境下不报错 |
| 吸取经验音效 | 原 `pickup.ogg` 为 0.55 s 素材音，拾取密集时听感发闷且拖尾；改为代码合成的 100 ms 单声道 OGG：C6 基音 + 两个泛音 + 2 ms 起音噪声脉冲，指数衰减 20 ms，末端 12 ms 淡出；`SFX_PATHS` 键名不变，无需改调用点 | `runtime_smoke` 在无声卡环境加载通过；波形/频谱核对图 `pickup_waveform.png` |
| 统一音频管理（1.1 预案 3.2） | 新增 `systems/audio_manager.gd`：Music / SFX / UI 三总线独立音量与静音、音量↔dB、BGM 淡入淡出、暂停/恢复/重开/返回菜单状态、设置写入 profile 持久化；`main.gd` 委托 `sfx()` / `play_bgm()` 到管理器并保留原接口；总开关改为记忆音量不再丢失用户设定。**清单阶段2补齐**：设置页新增界面音量 ±10% 形成 Music/SFX/UI 三项独立调节；按 `key` 分类的并发上限（`set_concurrency_limit`，UI 音不限）；音效优先级表 + 池满时高优先级抢占最弱音（`preempt_candidate`）；扩充战斗事件节流（shot/swing/heal/phase）并让 hurt/boss/level 不节流；音量异常值（NaN/±Inf/越界）统一 sanitize 到默认值 | `audio_manager_regression` 74 条；`sfx_concurrency_probe` 验证按 key 并发与抢占；`runtime_smoke` 10 场景无报错 |
| 偏弱角色加强（1.1） | 引力使把控制兑现成伤害：chill 减速加伤 8%→14%/级、引力井牵引 35→58、引力弹减速 0.35→0.42、引力波追加"压缩爆发"闭环；骑士剑气 1.2→1.5、斩击 2.0→2.2；相位飞刃 0.8→0.92；难度倍率未动，仍中等偏上、困难/极限保留 | `hero_balance_regression` 13 条；`hero_dps_probe` / `hero_strength_probe` / `warden_control_probe` 量化前后；`skill_text_regression` 1311 条同步文案 |
| Pixel UI Sci-Fi Free 主题（1.1 预案 11） | 归档 CC BY 4.0 原包与许可；派生暖金主题 `pixel_survivor_gold.tres`（青→暖金逐色重染，九宫格与字体保留）；制作主菜单 / 战斗 HUD / 升级选择三张隔离样板页，**未覆盖正式 UI**；署名写入 `docs/ASSET_LICENSES.md` 与代码注释 | `theme_audit` 校验暖金调色板 / 九宫格 / 字体 / 无资源错误；`theme_showcase` 输出三张样板图 `ui_sample_*.png` |
| 阶段3：全局暖金主题接入 | 派生 `project_global.tres`（保留暖金九宫格/颜色、移除 ASCII 像素字体以兼容中文），设为 `project.godot` 的全局默认 Theme；既有显式 override 优先，像素级对比正式页差异仅 1–3%；建立 `docs/UI_VISUAL_SPEC.md` 固化配色/字号/控件/逐页规范 | `theme_audit` 校验暖金+CJK安全+配置指向；`ui_layout_regression` 58 条；`interactive_regression` 全页面；`ui_shot` 10 页截图逐页核对 |
| 阶段4：素材与授权核查 | 参考资料库 crisp 木纹包评估后不接入（木色奇幻与科幻风冲突，理由入档、不进发行包）；113 个资源引用零缺失；导入无损无 mipmap、全局 Nearest；更新 `ASSET_LICENSES` 接入状态与 crisp 未采纳记录 | `asset_integrity_audit` 15 项全过；`docs/UI_VISUAL_SPEC.md` / `docs/ASSET_LICENSES.md` |
| UI 视觉重做 | 角色图鉴重做：像素立绘页头、序号 + 名称 + 10 级刻度尺的分支行、展开后的机制说明 / 两个进化方向 / 每级实际变化（数据取 `SkillText`）；按钮统一 Kenney 九宫格并染色；返回按钮带箭头；标题分隔线；细滚动条；修好"设置页返回按钮沿用上一页文案与动作"的导航 bug；升级卡高度按实际换行重算，增量行不再被裁 | `ui_layout_regression` 58 条、`interactive_regression` 129 条；`tests/probes/ui_shot.gd` 输出 10 张界面图逐页核对 |

## CI 门禁覆盖（godot-validation.yml）

workflow 在 push 到 `dev/0.9` / `dev/1.0` 且命中 gd/py/tscn/tres/import/png/ogg/wav、`project.godot`、`assets/`、`addons/`、`systems/`、`data/`、`core/`、`challenges/`、`docs/` 等路径时触发（也支持 `workflow_dispatch` 手动触发）。门禁顺序：

1. `git diff --check`：拦截尾随空格（已修复 `theme_showcase.gd` 第 87 行）。
2. Godot 4.7.2 导入解析 + 主场景启动。因全新 checkout 首次 headless 导入会输出 109 条 `.ctex` 瞬态 ERROR（仓库跟踪 `.import` 但不跟踪 `.godot/imported/*.ctex` 缓存），先做一次**预热导入**生成缓存，再做严格导入；失败判定统一走 `tests/ci_strict_grep.sh`，过滤 Godot 退出期已知无害噪音（`N resources still in use at exit`），保留对真实 `SCRIPT ERROR` / `ERROR` 的拦截。
3. 内容审计、运行时冒烟、交互回归、模式回归、存档/纪录迁移、五类挑战、音效降级等既有套件。
4. **新增**：`audio_manager_regression`（音频三总线/节流/按 key 并发/优先级/淡入淡出/异常值/持久化）、`hero_balance_regression`（引力使控制链与补强倍率）、`tests/probes/theme_audit.gd`（暖金配色/九宫格/全局主题 CJK 安全/配置指向）。
5. 静态审计：`source_audit.py`、`regression_audit.py`、`gdscript_sanity.py`、`upgrade_audit.py`、`asset_integrity_audit.py`。

**CI 覆盖 = 27 个 Godot 套件 + 主题审计探针 + 5 项静态审计**；Godot job 38/38 步骤成功，独立 Android debug export job 14/14 步骤成功。

**最新运行结果**：[GitHub Actions #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 于 2026-12-11 在测试源码 commit `b6f5240` 上全部成功：Godot job 38/38、Android job 14/14。27 个 Godot 套件、主题探针和 5 项静态审计全绿；Android debug APK 签名验证通过，包名/版本字段核验通过，SHA-256 为 `7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`。可从 [Android debug artifact](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) 下载（保留至 2027-01-10）。此前 #325/#326/#327 是早期 17 套件门禁基线，已由本次完整门禁覆盖取代。工作分支仍为 `dev/1.0`，未执行跨分支合并。

## 1.1 测试包

| 项 | 值 |
|---|---|
| 源码包 | `PixelSurvivor_1.1_checklist.zip`（交付时按最新 `dev/1.0` HEAD 打包） |
| 对应 commit | 打包时的 `dev/1.0` HEAD（见交付说明中标注的确切 SHA） |
| 文件数 | 551 |
| 生成命令 | `git archive --format=zip --prefix=PixelSurvivor-1.1/ -o <out> HEAD` |

注意：该包是**早期打包时刻的源码快照**，不是当前 1.1 最新构建，包内 workflow 仍为 Godot 4.4.1，也不含后续 CI 门禁。当前远程 `dev/1.0` 已统一 Godot 4.7.2、接入全部 27 个 Godot 套件，并通过 Android debug APK 构建。当前可安装测试包请使用本报告上方记录的 [最新 Android artifact](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)；不要把旧源码快照当作当前 APK。

## 最终验收映射（按 7 项标准）

逐项判定以 [docs/FINAL_ACCEPTANCE.md](docs/FINAL_ACCEPTANCE.md) 为准，版本信息以 [docs/VERSION.md](docs/VERSION.md) 为准。本报告只给出与测试证据相关的映射：

| 验收条件 | 本报告提供的证据 | 判定 |
|---|---|---|
| 自动化测试：关键测试全部通过 | 本地与远程 CI 均运行 27 个 Godot 套件；本地 2535 断言全过；CI 另含主题探针与 5 项静态审计，最新 [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 两个 job 全部成功 | 达成 |
| 回归测试：修复后再次通过 | 每次修复（尾随空格、首过导入误报、严格错误过滤）后均重跑并全绿；#325→#326→#327 为连续三次修复后验证 | 达成 |
| 稳定性：长局运行无严重问题 | headless 30/60 分钟探针（见 `LONG_SESSION_BASELINE.md`），抓到并修复两处真实问题后各容器不越界；真机帧率/热降频无法测 | 部分：headless 达成，真机未验 |
| 源码 / 文档 / Android 构建 / 真机运行 | 非测试证据，见 [FINAL_ACCEPTANCE.md](docs/FINAL_ACCEPTANCE.md) | 见该文件 |

**总体判定：未正式完成** —— Android debug APK 已生成并签名验证，但尚未安装到真实设备，触控、音频、安全区和长局性能仍未验收；不能把 CI 出包等同于真机通过。
