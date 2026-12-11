# PixelSurvivor 1.2 — 接手交接文档（Handoff）

> 本文档写给**接手本项目的下一个 AI / 开发者**。目标：不读历史对话、不看 191 页预案，  
> 也能在 10 分钟内搞清楚「做到哪了、怎么验证、红线是什么、下一步做什么」。
>
> 面向人类评审的完整交付报告见 `docs/DEV_1_2_DELIVERY_REPORT.md`；  
> ID 冻结与命名规范见 `docs/DEV_1_2_ID_FREEZE.md`；  
> 版本权威源 `docs/VERSION.md`。
>
> 最后更新：`dev/1.2` @ `6ad208e`（2026-12-11）

---

## 0. TL;DR（30 秒版）

- **分支**：`dev/1.2`（基线 `dev/1.0` @ `1eee928`）。**未经用户授权禁止合并 `main` 或任何发布分支。**
- **当前状态**：WP0–WP11 已交付，并追加 5 项（撤离接线 / 原创美术 / 关卡简报 / 战斗管线 / 第八九十章）。  
  本地全量回归 **48/48 PASS**、5 项静态审计全绿、远端 CI 全绿、APK 已由 CI 产出。
- **仍未完成（真正的 blocker）**：① 两名新角色的**原创美术**只是程序化占位，非成品；② **Android 真机安装与长局**未验证；③ **DEC-01～15 数值冻结**未做（大量数值是占位提案）。
- **明确跳过**：第七节「战术模块」（用户 2026-12 裁决暂不做）。

---

## 1. 环境与工具

| 项      | 值                                                                                                         |
| ------ | --------------------------------------------------------------------------------------------------------- |
| 引擎     | Godot 4.7.2（本机二进制：`C:/Users/26676/.workbuddy/binaries/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe`） |
| 仓库     | `qingxu443-dev/PixelSurvivor`；本地 `C:/Users/26676/WorkBuddy/spaces/2026_12_03_12-06-22/PixelSurvivor`      |
| 分支     | `dev/1.2`（CI 的 `on.push.branches` 已含 `dev/1.2`）                                                           |
| 语言     | GDScript（`project.godot` `config_version=5`，Godot 4.x）                                                    |
| Python | 静态审计脚本用 Python 3（`tests/*.py`），无第三方依赖                                                                     |

**跑单个回归测试：**

```bash
cd /c/Users/26676/WorkBuddy/spaces/2026_12_03_12-06-22/PixelSurvivor
GODOT="/c/Users/26676/.workbuddy/binaries/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path . --script res://tests/<name>.gd 2>&1 | grep -E "PASS|FAIL"
```

**跑全量回归（判定口径必须复用 CI 自身，见 §5）：**

```bash
PASS=0; FAIL=0
for t in tests/*_regression.gd tests/content_audit.gd tests/runtime_smoke.gd; do
  out=$(timeout 200 "$GODOT" --headless --path . --script "res://$t" 2>&1)
  if echo "$out" | grep -qE "PASS"; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); echo "FAIL: $t"; fi
done
echo "PASS=$PASS FAIL=$FAIL"
```

**跑 5 项静态审计：**

```bash
for py in regression_audit upgrade_audit asset_integrity_audit gdscript_sanity source_audit; do
  python "tests/$py.py" 2>&1 | tail -3
done
```

> 注意：`runtime_smoke.gd` / `interactive_regression.gd` 会实例化完整 `main.tscn`，  
> headless 下可能较慢（用 `timeout 200`）。若它们空输出并 `SIGTERM`，  
> 优先怀疑 `main.gd` 有语法/缩进错误（Godot 崩溃时不吐 stderr）——先用  
> `tests/gdscript_sanity.py` 定位，再逐段排查最近的编辑。

---

## 2. 代码地图（1.2 新增/改动）

### 2.1 1.2 新增的核心模块（`core/`）

| 文件                        | 职责                                           |
| ------------------------- | -------------------------------------------- |
| `run_context.gd`          | `RunContext`：一局的上下文数据契约                      |
| `reward_snapshot.gd`      | `RewardSnapshot`：复合去重键（幂等奖励）                 |
| `challenge_definition.gd` | `ChallengeDefinition` 数据契约                   |
| `challenge_framework.gd`  | 挑战框架（复用塞梅《猩红循环》，不复制新框架）                      |
| `challenge_briefing.gd`   | 关卡简报（暂停界面展示目标/失败/机制/引导）                      |
| `extraction_rules.gd`     | `ExtractionRules`：撤离模式的数值规则（**全占位值**）        |
| `extraction_feedback.gd`  | 16 类事件 → 文本标签 + 危险等级 + 音效映射                  |
| `hero_spec_1_2.gd`        | 佩施塔 + 拉普兰德独立规格层（**未进 `data.gd:CHARACTERS`**） |
| `hero_unlocks.gd`         | `TRIAL_CHALLENGES` 唯一映射表（试炼 → 角色解锁）          |
| `mode_registry.gd`        | 模式 + 挑战注册（挑战 8→11，含 3 撤离变体）                  |
| `save_migration_1_2.gd`   | `profile_1_2` 独立命名空间加法式存档迁移                  |

### 2.2 1.2 新增的系统模块（`systems/`）

| 文件                                                         | 职责                                      |
| ---------------------------------------------------------- | --------------------------------------- |
| `map_chunks.gd` / `map_generator.gd` / `map_navigation.gd` | 灰盒地图 + 确定性生成 + BFS 寻路                   |
| `mission_graph.gd`                                         | 主/支线/备用节点 + 依赖闭环 + 软锁备用路径               |
| `extraction_flow.gd`                                       | 六阶段撤离状态机（BEACON/HOLD/COUNTDOWN…）        |
| `encounter_director.gd`                                    | 确定性波次 + 三类精英 + Boss 弱点/狂暴               |
| `reward_ledger.gd`                                         | 复合键幂等 + 藏品无上限 + 10 秒护盾 + 承伤顺序           |
| `hero_balance_model.gd`                                    | 九角色 DPS 复算与平衡带                          |
| `lappland_blades.gd`                                       | 拉普兰德四浮游刃                                |
| `peschta_companion.gd`                                     | 佩施塔伙伴                                   |
| `relics_1_2.gd`                                            | **18 件新藏品纯数据规格层**（见 §4.1）               |
| `achievements_1_2.gd`                                      | **23 项成就**（8 基础 + 15 新），`evaluate()` 幂等 |
| `war_archive.gd`                                           | **局外战区档案**（`HISTORY_LIMIT=20` 淘汰最旧）     |

### 2.3 `main.gd`（改动最大，+1381 行）

1.2 所有效果的**执行入口**都接在 `main.gd` 的窄接口上（项目约定：逻辑进  
`core/`、`systems/`，`main.gd` 只加窄接口）。关键接入点：

|                                                                           |       |          |
| ------------------------------------------------------------------------- | ----- | -------- |
| `_grant_relic_1_2` / `_tick_relics_1_2` / \`\_relic_1_2_held              | value | used\` / |
| `available_relic_pool` / `_extraction_interact` / `_resolve_extraction` / |       |          |
| `_finalize_run` / `calculate_challenge_rating` / `_start_extraction_run`。 |       |          |

---

## 3. 四条硬红线（勿再推翻，已落文档）

1. **存档不能升主版本号**：`SaveManager.SCHEMA_VERSION` 固定 2，`load_profile()`  
   拒绝更高版本，`content_audit.gd` 断言为 2。→ 用 `profile_1_2` 独立命名空间加法式迁移。
2. **新角色不能进 `data.gd:CHARACTERS`**：被 `content_audit.gd`（7 角色/42 分支/84 进化）  
   与 `upgrade_audit.py`（42 分支实时读取）硬校验，且需原创美术。→ 先落 `hero_spec_1_2.gd`。
3. **两名角色成长结构不同，禁止互套**：佩施塔 6 分支×3 节点×2 互斥进化（18/12）；  
   拉普兰德按预案 101.9 无封顶成长（3 级进化、每 5 级觉醒）。禁止伪造固定 18 节点表。
4. **Boss 不因猎印改写仇恨或阶段脚本**（WP7 强制断言）。

---

## 4. 已确认的业务规则（勿改）

- 藏品**无持有上限**；无可选藏品时 10 秒护盾兜底。
- 承伤顺序：**护盾 > 临时生命 > 生命**。
- **不引入永久战力成长**。
- 稳定 ID 已冻结：`peschta` / `lappland` / `winter_return` / `moonhunt`。  
  禁用「绯枝」「弦月」「Lunara」等命名。
- 新角色美术必须**原创**：禁止使用原作立绘/模型/服装细节/台词/提取素材。

---

## 5. 测试与 CI（接手后先跑这个）

### 5.1 判定口径（重要，曾因此三次误判）

回归判定**必须**复用 `.github/workflows/godot-validation.yml` 里每个步骤自身的  
`grep -q` PASS 标记 + `tests/ci_strict_grep.sh` 严格规则，**不要**用宽泛的  
`ERROR` / `FAIL` 字符串自行判断。Godot 退出时的  
`resources still in use at exit` 是 CI 明确忽略的噪声。

### 5.2 当前基线

| 项             | 值                                                                                              |
| ------------- | ---------------------------------------------------------------------------------------------- |
| CI Godot 脚本步骤 | **50**                                                                                         |
| 本地全量回归        | **48/48 PASS**（46 个 `*_regression.gd` + content_audit + runtime_smoke）                         |
| 1.2 新增断言      | 1022（各套件之和）                                                                                    |
| Python 静态审计   | 5/5 PASS（regression / upgrade / asset_integrity / gdscript_sanity / source_audit）              |
| 1.2 新增回归测试    | `relics_1_2`（5 断言）/ `achievements_archive_1_2`（3）/ `extraction_variant`（2）/ `lappland_focus` 等 |

### 5.3 改动后必须同步的计数

新增/删除藏品、挑战、角色时，这些计数断言会**硬失败**，需同步改：

- `tests/content_audit.gd`（RELICS 31 / CHALLENGES 11 / 角色分支进化）
- `tests/source_audit.py`（RELICS 31）
- `tests/trial_unlocks_regression.gd`（CHALLENGES 11）
- `tests/upgrade_audit.py`（42 分支）
- `tests/interactive_regression.gd` / `relic_inventory_regression.gd`（全收集夹具需填 `relic_1_2_state`）

---

## 6. 未完成事项（接手后的工作清单，按优先级）

### P0 — 真正阻塞发布的

1. **DEC-01～15 数值冻结**：撤离三段时间模型、开放条件分层、经济四类资源口径、  
   复合去重键虽已实现，但**时长/数量/倍率全部是占位值**，需评审冻结。
   - 关键占位点：`core/extraction_rules.gd`（`beacon_seconds=8`、`hold_seconds=30`、  
     `countdown_seconds=90`）、18 件藏品数值、3 撤离变体评级阈值。
2. **Android 真机验收**：≥30 分钟长局量化、视觉/手感确认、APK 导出（本机缺 Java 17 + Android SDK）、  
   release keystore 签名。CI 已能产出 debug APK，但真机未装过。
3. **两名新角色成品美术**：当前是程序化占位形象，需替换为原创成品美术后，  
   才能过 `content_audit.gd` 的准入、并入 `data.gd:CHARACTERS`。

### P1 — 应在发布前完成

1. **游戏内 credits 页面**：Pixel UI Sci-Fi 是 CC BY 4.0，发布版必须有可见署名入口  
   （当前仓库无 credits 页面，文档已如实标注）。
2. **藏品「现机制映射」复核**：8 件撤离/深层藏品按「最贴近现有机制」落地（见下表），  
   数值是提案值。DEC 冻结后如需对齐预案原始机制（警报增援/封锁门/巡逻发现距离/撤离点失效），需重映射。
   | 藏品                    | 当前落地（现机制映射）                             |
   | --------------------- | --------------------------------------- |
   | 破拆工具 breach_tool      | 缩短信标启动 `beacon_seconds`（上限 35%）         |
   | 信号破解器 signal_cracker  | 缩短守点 `hold_seconds`（上限 30%）             |
   | 反侦察模块 anti_recon      | 降低 shooter 发现距离（上限 25%）                 |
   | 过载保险丝 overload_fuse   | 抵消一次环境/区域伤害（`_is_environmental_source`） |
   | 备用信标 backup_beacon    | 主任务未完成时强制启动一次信标                         |
   | 战场记录仪 battle_recorder | 成功撤离额外记一项支线                             |
   | 诱饵信号器 decoy_beacon    | 复用 `apply_guardian_taunt`（G 键/右下按钮）     |
   | 精英追踪器 elite_tracker   | HUD 方向提示（600px 视野，15s 冷却）               |
3. **拉普兰德触屏手动集火指派**：目前自动优先集火精英与 Boss，触屏点选手动指派未做。

### P2 — 增强项

1. 音频包剩余覆盖（`music-jingles` 85 条、部分 sci-fi 音效）；撤离 BGM 层次。
2. BGM 转码工具链（本机无 `ffmpeg`/`oggenc`，`5ActionChiptunes` 的 WAV 无法转 OGG）。
3. `main` 同步决策（`main` 与 `dev/1.0` 分叉：40/15 提交、8 冲突文件，需显式决策）。

---

## 7. 远端推送与凭据（安全红线）

- **推送方式**：本机代理拦截 git 协议端点（`github.com/<repo>.git/info/refs` → CONNECT 502），  
  但 `api.github.com` 可用。历史推送走 **GitHub REST Git Data API**（脚本 `.cache/upload_branch.py`，  
  凭据用 `GH_TOKEN` 环境变量传入，不落盘）。近期提交改用直接 `git push` 也成功——**以当场结果为准**，  
  若 `git push` 失败则回退到 REST API 脚本。
- **凭据红线**：
  - 交接文档第 2 节曾明文存一枚带 admin + workflow 权限的 Git PAT → **建议 revoke，勿使用**。
  - 用户 2026-12-11 对话中提供过一枚 fine-grained PAT → **视为已暴露，需用户自行 revoke 重签**。
  - 日常走已连接的 GitHub 连接器（认证身份为仓库所有者）。
- **CI 分支列表**：新增分支必须同步补进 workflow 的 `on.push.branches`，否则推了不跑门禁。

---

## 8. 如何验证自己没改坏（快速自检清单）

1. `python tests/gdscript_sanity.py` → 0 语法错误。
2. 全量回归 48/48 PASS。
3. 5 项静态审计全绿。
4. 若动了藏品/挑战/角色 → 同步 §5.3 的计数断言。
5. 若新增资源 → 同步 `docs/ASSET_LICENSES.md` / `ASSET_SOURCES.md` + 游戏 credits，  
   跑 `asset_integrity` 审计。
6. 提交前 `git status` 干净，提交信息写清「修改文件 / 测试命令与结果 / 遗留项 / 回滚方式」。

---

## 9. 关键文档索引

| 文档                                            | 内容                                   |
| --------------------------------------------- | ------------------------------------ |
| `docs/DEV_1_2_DELIVERY_REPORT.md`             | 完整交付报告（WP0–WP11 + 追加 5，含 SHA、证据、遗留项） |
| `docs/DEV_1_2_ID_FREEZE.md`                   | ID 冻结、命名规范、新角色准入条件                   |
| `docs/DEV_1_2_WP0_AUDIT.md`                   | WP0 仓库审计（结构/角色/挑战/存档/素材映射）           |
| `docs/ARCHITECTURE.md`                        | 架构约定（逻辑进 core/systems，main.gd 只加窄接口） |
| `docs/ASSET_LICENSES.md` / `ASSET_SOURCES.md` | 素材许可口径（含授权速查表）                       |
| `docs/VERSION.md`                             | 版本权威源                                |
| 预案全文（资料库）                                  | 191 页预案全文已上传资料库：`https://www.workbuddy.cn/space/d/ivia59mOHxiBlwdr7aJx3y`（节点 id `ivia59mOHxiBlwdr7aJx3y`）；本地副本 `.cache/pdf_read_12/plan.md`（361 KB，**不在 git 里**，需单独传递） |
| `.cache/library_zip_check/`                   | 6 个素材包原件（约 150 MB，**不在 git 里**，资料库个人空间为唯一原始来源；接手者一般无需下载，已接入素材均在仓库内，许可口径见 `docs/ASSET_LICENSES.md`）        |
