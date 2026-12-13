# PixelSurvivor 1.2 收尾总清单 · 逐项执行状态

对照文档：《PixelSurvivor 1.2 版本收尾总清单｜未完成事项、角色强化与最终验收》
本文件状态基准：`dev/1.2`（版本与门禁口径统一以 `docs/VERSION.md` 为准，本文不再单独记测试数量）。
状态用词沿用该文档 §0：**已有代码 / 已接入但待验证 / 待补完 / 待实测待平衡 / 自动化通过 / Android 真机通过 / 已发布**。

> 结论先说：**本轮把能在代码与自动化层面收口的项全部做完了**（P0-02、P1-02、P2-02，以及 P1-01 的代码侧表现、P2-04 的构建链路）。剩下没有一项是「写代码就能过」的：真机验收（P0-01、P0-03/04/05 的真机部分、P1-03/P1-04 的画面确认）、实机平衡（§5）、签名发布（需要你的 keystore）。因此版本状态仍是 **「候选版本待验收」**，不是「1.2 已完成」。

## A. P0（不完成不能收尾）

| 项 | 状态 | 证据 | 还缺什么 |
| --- | --- | --- | --- |
| P0-01 Android 真机完整验收 | **待真机** | 自动化：本地 83 套件全绿；`Godot validation` #427 SUCCESS（含 Debug APK 导出）、`Audio spectrum 1.2 gate` #2 SUCCESS（均在 `2e000b8`） | 真机安装、冷启动全流程、双角色操作、两张撤离图、30 分钟长局、触控/遮挡/窄屏；音频按 P21–P24 逐项记录 |
| P0-02 数值基线冻结 | **自动化通过**（平衡未测） | `data/numbers_1_2.gd`（36 条）、`docs/NUMBERS_1_2_BASELINE.md`、`tests/numbers_baseline_1_2_regression.gd`（214 断言）；8 个模块 `PLACEHOLDER=false` + `FREEZE_TAG` | 实机平衡数据（`BALANCE_VERIFIED=false`），击杀时长/撤离成功率/资源净收益 |
| P0-03 佩施塔实战验收与平衡 | **自动化通过**（真机待验，batch 14 补上旅伴世界内绘制） | 三形态主动切换、召回/终曲/百怨按钮、休眠 15 s 兜底、音效事件、`hero_spec_1_2` / `hero_pipeline_1_2` / `trial_*` 回归 | 真机：镜头缩放/特效密集下伙伴可见性；三档构筑（裸装/标准/高协同）对照数据 |
| P0-04 拉普兰德实战验收与平衡 | **自动化通过**（真机待验） | 四刃常驻相位、手动集火（触屏 + F）、目标失效回退、主动群刃 + 就绪/禁用 HUD、`lappland_focus_regression` | 真机：四刃辨识度、集火点选精度、`shot_mage` 与刃痕命中音叠音确认；三档 DPS 记录 |
| P0-05 两项专属试炼 | **自动化通过**（真机待验） | `trial_unlocks_regression`、`trial_content_1_2_regression`、`challenge_briefing_regression`；首通只解锁一次、退出/失败不污染；两条试炼各有一个**改机制**的专属强化（佩施塔「猎手刻印」= 切形态触发守誓回响；拉普兰德「猎迹直觉」= 群刃命中弹射 40%），不再全是属性加成 | 真机完整通关《冬林归途》《月下狩场》，验证计时/节点/腐化/守卫/Boss 阶段 |

## B. P1（影响内容质量）

| 项 | 状态 | 本轮做了什么 | 还缺什么 |
| --- | --- | --- | --- |
| P1-01 两名撤离 Boss 表现 | **美术终稿已入（batch 11）** | `draw_boss_silhouette()` + 两张 384×384 逐帧帧表（4×4，96×96 每格：idle/windup/brace/release/phase/expose），取帧由 `systems/boss_sheet_1_2.gd` 的 `frame_for()` 决定，动作角度与 `boss_anim_1_2.gd` 同源；见 `docs/ART_1_2_BATCH11.md` | 真机弹幕遮挡可读性、击杀时长实测（`BALANCE_VERIFIED=false`） |
| P1-02 六类撤离设施 | **自动化通过** | 新增 `systems/facility_sites_1_2.gd`：六个实体独立落位（布局房间优先、避墙、补位不重叠）、各自外观（立柱/阀门/塔/终端/区域/撤离圈）、引导进度环、状态机（待激活→引导→完成/失败）、失败条件（受击中断；警报塔拉响）、重复触发保护、区域进出音效、Run 结束清理；`main.gd` 接线效果（充能 −20%、热区、停止增援、情报+扫描、干扰减速、倒计时 +30 s）；`tests/facility_sites_1_2_regression.gd`（70 断言） | 真机触控命中与遮挡、设施美术终稿 |
| P1-03 失控城区路线与主题 | **自动化通过（美术待真机）** | `systems/city_route_1_2.gd`：每间房给出角色（入口/设施房/通道/十字路口/精英 /首领/撤离）与风险 1~3、中文提示语；最深的两个可走房间定为首领/精英竞技场（落点为空地，不在墙里）；记录出生→终端→撤离台两跳路线与每段穿过的分区、可达性；HUD 常驻当前区域 + 换区 3.2 s 风险提示，高风险区额外警告；首领在撤离模式里落到竞技场。`tests/city_route_1_2_regression.gd`（709 断言，6 组地图×种子） | 玩家体感（区域色调/提示是否干扰视野）、真机对比度检查 |
| P1-04 撤离地图与关键美术 | **关键贴图已终稿（batch 11）** | 主题色地面/墙体/破损变体/道具/设施四态均为位图（`assets/art_1_2`）；本批补 `wall_cap_industrial/city`（64×12，墙顶面）与 `evac_pad`（128×128，撤离台地标），见 `docs/ART_1_2_BATCH11.md` | 真机分辨率与对比度验收 |

## C. P2（发布前完善）

| 项 | 状态 | 证据 | 还缺什么 |
| --- | --- | --- | --- |
| P2-01 音频补齐 | **自动化通过**（batch 15 换回素材包原曲） | 11 挑战逐关 BGM（曲目+移调+起始段+循环段）、7 图环境底噪、循环底噪（无人机/设施，batch 9）、12 个新角色音效键、设施 12 条音效接入真实交互事件、6 条短乐句 jingle（升级/开箱/解锁/首领/通关/失败，batch 10）、并发/节流/优先级；BGM 五条为 Juhani Junkala CC0 原曲（batch 15 用无损源重母带，`import_bgm.py --check` PASS，见 `AUDIO_1_2_BGM_PACK.md`），设施底噪/拉普兰德刃爆/收刃/挥砍改为素材包采样（batch 16，`pack_sfx.py --check` PASS）；`audio_1_2_regression` + `audio_manager_regression` + `loop_ambience_1_2_regression` + `jingles_1_2_regression` | 真机混音、chiptune 是否还偏吵（6 kHz 以上已压 4 dB，需人耳定）、jingle 情绪是否贴切、title 11.3 s 循环点、暂停/恢复听感 |
| P2-02 Credits 与素材署名 | **自动化通过（页面）** | `main.gd show_credits()` 改为**可滚动逐项清单**：每组列「名称 / 作者 / 来源 URL / 许可 / 修改 / 使用位置」，覆盖 Pixel UI Sci-Fi（CC BY 4.0 保留署名）、Kenney、Open Game SFX、Juhani Junkala、PVFX；入口在设置页 | 真机窄屏滚动与字号确认；新增素材时同步 `docs/ASSET_LICENSES.md` |
| P2-03 旧模式回归 | **自动化通过** | 常规/无限/挑战/撤离 + 角色解锁、升级池、藏品、永久记录、存档迁移、暂停重开；`mode_regression`、`record_store*`、`relic_inventory_regression`、`save_migration*`、`hero_unlock_regression` | 真机跑一遍旧模式（回归只能证明逻辑，不证明手感） |
| P2-04 正式发布准备 | **构建链路已就绪 / 未执行签名发布** | 新增 `Android Release` 导出预设（version 1.2 / code 3，`build/PixelSurvivor-release.apk`）；`export_presets.cfg` 与 Debug 断言同步到 1.2/3；新增 `.github/workflows/android-release.yml`（**缺 Secrets 直接失败**，不产出未签名包；apksigner 校验 + 包名/版本断言 + SHA256）；`dev/1.2` 与 `main` 保持分离，不自动合并 | 提供 keystore 四个 Secrets 后实跑一次；干净环境安装 Release 包验证覆盖/卸载；发布冻结记录与回滚方案 |

## D. 角色规格细分（§3 / §4）

### 佩施塔（§3）

| 条款 | 状态 | 落点 |
| --- | --- | --- |
| 3.2 三形态主动切换、HUD 高亮、切换不重置生命/雪恨 | 自动化通过 | `peschta_companion.gd` + `main.gd` 形态按钮；`hero_spec_1_2_regression` |
| 3.3 伙伴实体生命周期、跟随、休眠/召回、自动兜底 | 自动化通过（真机待验） | 休眠 15 s 自动召回；召回按钮与代价显示 |
| 3.4 雪恨来源/上限/释放、终曲条件、休眠暂停增长 | 自动化通过 | 雪恨资源与终曲/百怨事件；`hero_pipeline_1_2_regression` |
| 3.5 六分支 × 10 级与进化行为差异 | 自动化通过（平衡待测） | 分支数据 + 升级卡差异；`upgrade_live_regression`、`skill_text_regression` |
| 3.6 UI 与视听反馈 | 部分 | 形态按钮用图标+文字+颜色三重区分；伙伴轮廓独立绘制；**高密度特效下的可读性需真机确认** |
| 3.7 专项测试 | 自动化通过（真机项待验） | 快速连点防重入、切换时受击/休眠、召回中断清理 |

### 拉普兰德（§4）

| 条款 | 状态 | 落点 |
| --- | --- | --- |
| 4.2 四刃常驻、独立出击/命中/回收、层级不遮挡 | 自动化通过（真机待验） | `lappland_blades.gd` 相位与索引复用，不每帧建节点 |
| 4.3 主动群刃：充能进度、就绪高亮、释放禁用、结束重置 | 自动化通过 | 按钮三态（百分比/就绪/剩余秒），重复点击被 `burst_time` 拦住 |
| 4.4 手动集火：标记、切换、取消、失效回退、优先级 | 自动化通过 | 触屏点选 + 键盘 F；`lappland_focus_regression` |
| 4.5 刃痕/猎印/月痕职责与六分支 | 自动化通过（平衡待测） | 分支数据 + 行为差异（追击/连击/标记/群刃/幻刃） |
| 4.6 UI 与视听 | 部分 | HUD 状态与音效已接；**四刃在密集弹幕中的辨识度需真机** |
| 4.7 专项测试 | 自动化通过（真机项待验） | 刃数守恒、目标死亡回退、暂停/死亡/重开清理 |

## E. §5 平衡测试标准

| 场景 | 状态 | 说明 |
| --- | --- | --- |
| 裸装/低成长、标准成长、高协同构筑 | **待实测待平衡** | 需要真机长局与固定种子；自动化只能测逻辑，测不出「打起来是否合理」 |
| 普通敌群 / 精英战 / Boss 单体 / 高密度 / 专属试炼 | **待实测待平衡** | 报告需记录：存活时间、总伤害、承伤、击杀时间、FPS、对象数 |

## F. §6 回归矩阵

| 矩阵 | 状态 |
| --- | --- |
| 6.1 角色专项（切形态/跟随/承伤/雪恨/四刃/集火/群刃/分支） | 自动化通过（对应 8 条测试进 CI） |
| 6.2 撤离专项（Run 初始化、地图生成、任务、六设施、Boss、结算、变体隔离、清理、种子复现） | 自动化通过（本轮新增设施运行时回归） |
| 6.3 全局回归（生存/无限/旧角色/藏品/护盾顺序/存档迁移/永久解锁/UI 清理） | 自动化通过 |

## G. §9 最终验收门槛

未全部满足 → 版本状态 = **「候选版本待验收」**。
已满足：P0-02、音频与 Credits 接线、旧模式回归、Actions 全量通过。
未满足：Android 真机（P0-01 等）、实机平衡（§5）、Release 签名安装、`dev/1.2 → main` 合并策略决策。

## 附录 A · Android 真机验收记录表（复制到发布记录里填）

| 字段 | 填写 |
| --- | --- |
| 设备型号 / Android 版本 | 待填 |
| 屏幕分辨率 / 刷新率 | 待填 |
| APK 文件 + SHA-256 | 待填（`build/PixelSurvivor-release.apk`） |
| Git commit | 待填 |
| 冷启动 → 主菜单 | 待填 |
| 角色选择/解锁 | 待填 |
| 地图选择 → 开局 | 待填 |
| 局内 HUD / 暂停 / 升级 | 待填 |
| 设施交互（六类逐一） | 待填 |
| 撤离成功 / 失败 / 死亡结算 | 待填 |
| 切后台 / 锁屏 / 断线恢复 | 待填 |
| 30 分钟长局（FPS / 内存 / 发热 / 音频中断） | 待填 |
| 结论（通过 / 不通过 + 问题单） | 待填 |

## 提交与 CI

- 分支：`dev/1.2`；本轮提交与 CI 结论以仓库 `ci-status` 分支的 `status.txt` 为准（`sha=` / `conclusion=`）。
- 新增测试已进 `godot-validation.yml`：`facility_sites_1_2`、`numbers_baseline_1_2`、`city_route_1_2`（全量步骤 59 → 62）。

## batch 24 状态更新（2026-12-13）

| 项目 | 状态 | 证据 | 剩余 |
| --- | --- | --- | --- |
| 佩施塔 18 个节点拆独立效果 | **完成** | `core/hero_spec_1_2.gd` 18 条 `effects`；`tests/peschta_batch24_regression.gd` 42 断言 | 无 |
| 佩施塔进化语义对齐 Notion | **完成** | 10 条进化实现 + `data.gd` 文案；`peschta_r9_gaps_regression` 73 断言 | 无 |
| 拉普兰德 12 进化逐条核验 | **完成** | `systems/lappland_blades.gd` + `main.gd` 全接入；`tests/lappland_batch24_regression.gd` 29 断言 | 无 |
| 数值平衡验证 | **静态探针通过，实机待测** | `tests/balance_probe_1_2.gd` 8 断言；TTK 76.4/92.8/69.4/84.4 s；`docs/BALANCE_1_2_PROBE.md` | Android 真机长局数据，`BALANCE_VERIFIED` 保持 false |

## batch 25 状态更新（2026-12-13）

| 项目 | 状态 | 证据 | 剩余 |
| --- | --- | --- | --- |
| 真实获取链路（24 条进化） | **自动化通过** | `tests/hero_acquisition_1_2.gd` 144 断言：真实 `level_up()`/`choose()` 走通 12 个分支，12 条进化都出现在候选；单局 6 条（每分支二选一） | 真机按 P16 复核 |
| 拉普兰德进化局内同步缺陷 | **已修复** | `LapplandBlades.sync()` + `lappland_skills()` 每帧同步；修复前「卡面能选、实战不生效」 | 无 |
| 战斗边界（冷却/上限/目标/死亡） | **自动化通过** | `tests/combat_boundary_1_2.gd` 158 断言：同帧重复触发、承伤 15% 上限、反噬 3.0×BP、集火失效回退、溢出伤害只按剩余生命、Boss 击杀只记一次 | 真机按 P17 复核 |
| 撤离结算不受新机制影响 | **自动化通过** | 同套件内真实撤离流程：奖励恰好 1 条，重复 resolve 不二次领奖，战斗伤害不刷携带资源 | 真机按 P18 复核 |
| 存档（进化/解锁/挑战进度） | **自动化通过** | `SaveManager.save_profile()` → `load_profile()` 往返；`codex.skills`、角色解锁、挑战评级保留 | 真机按 P19 复核 |
| 平衡矩阵与生存对比 | **模型通过，实机待测** | `tests/balance_matrix_1_2.gd` 60 断言；三档 DPS/TTK、承伤矩阵、生存池；详见 `docs/AUDIT_1_2_BATCH25.md` §5 | 真机 P20；`BALANCE_VERIFIED` 仍 false |
| 极端构筑挑战性 | **预警** | 佩施塔极端成长对两 Boss 理论 20.5 s / 18.7 s，进入 15–22 秒预警带；未擅自改数值 | 拿真机数据后再决定调 Boss 生命或收敛倍率 |

### 正式验收标准增补（batch 24/25 纳入）

以下条目自此属于 1.2 验收的一部分，不是可选项：

1. 每个进化必须能通过真实升级候选获得；只靠代码构造状态不算通过。
2. 单局每分支只能二选一；另一条不得再出现。
3. 拉普兰德进化选中后当帧进入战斗状态（`lappland_state["evolutions"]`）。
4. 冷却在暂停/恢复、切后台后不得重置或加速。
5. 同一帧重复触发同类效果不得二次结算。
6. 溢出伤害只按剩余生命计入统计；尸体不再吃伤害。
7. 撤离奖励在同一 run 内只能领取一次；战斗行为不得增加携带资源。
8. 满构筑 Boss 击杀时间低于 22 秒必须回报，作为调参依据。

## batch 26：音频刺耳返工（2026-12-13）

| 项 | 状态 | 证据 |
| --- | --- | --- |
| 全模式常驻设施嗡鸣（B26-01） | 已修 | `systems/run_audio_director.gd` 删除 `_ambient` 与 `_start_ambient`；环境声只留 `main.gd::LoopAmbience`（按距离） |
| 挑战 BGM 升调（B26-02） | 已修 | 11 条 `BGM_PROFILES` 的 pitch 固定 1.0；`_play_profile` clamp 0.99–1.01 |
| 共享音效流被置循环（B26-03） | 已修 | `_setup_ambience()` 先 `duplicate()` 再 `loop=true` |
| BGM 母带降高频 | 已完成 | `tools/audio_1_2/tame_bgm.py`；五首 >8 kHz 全部归零、2–6.5 kHz 约减半 |
| 频谱门禁 | 已加 | `tests/audio_spectrum_audit.py` + `.github/workflows/audio-spectrum-1-2.yml` |
| 真机听感确认 | 待用户 | 必须用本轮之后构建的 APK；旧包仍带 batch 13 前的合成曲 |
