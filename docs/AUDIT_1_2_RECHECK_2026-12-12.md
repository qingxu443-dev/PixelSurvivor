# 1.2 状态复核（2026-12-12）

本文是**基于实际代码与实跑结果**的复核记录，用来对照《PixelSurvivor 1.2 代码完善与美术落地阶段 AI 开发指令》与仓库里的既有文档。
凡与既有文档不一致处，以本文的实测结论为准，并列出差异。

## 1. 复核基线

| 项 | 值 |
| --- | --- |
| 仓库 / 分支 | `qingxu443-dev/PixelSurvivor` · `dev/1.2` |
| 指令里给的基准提交 | `96dd1ec` |
| 本次实际 HEAD | `1a5f7fd`（`96dd1ec` → `7aa9cdf` → `f76cb82` → `1a5f7fd`，共前进 3 个提交） |
| 引擎 | Godot `4.7.2.stable.official.ed1daf0bf`（Linux headless） |
| `main` | 未合并、未触碰 |

因为 HEAD 已经越过指令给的基准，**本次复核不假设「文档描述=代码现状」**，逐项对照了代码与测试。

## 2. 实测结果（真实执行）

导入：`Godot --headless --path . --import` exit 0。

测试口径：`.github/workflows/godot-validation.yml` 里实际列出的 **62 个 Godot 套件**逐个以 `--headless --path . --script res://tests/<suite>.gd` 运行，判定为「无 `FAILURE:` / `FAILED:` / `SCRIPT ERROR` / `Parse Error` 且退出码 0」。

- 61 套以 4 路并行跑完：60 套 PASS，1 套（`lappland_focus_regression`）FAIL；
- `lappland_focus_regression` 单独连跑两次：两次 `PASS (28 assertions)`。

因此本地证据是 **62/62 套单独可过**，但 `lappland_focus_regression` **在 4 路 CPU 争用下会假失败**。

失败形态：`main_attack()` 没有产出任何 `lappland_blade`、`lappland_skills()` 也没清理失效集火目标——等价于那一刻 `lappland_state` 还没就绪。测试骨架在 `start_new_run()` 之后只 `await process_frame` 一帧就开始断言，负载高时这一帧不足以让延迟初始化落地，属**测试自身的时序脆弱**，不是功能回归。

处理决定：**不改测试去换绿**。这条已作为已知问题记在第 5 节，建议后续给该套件加「等 `lappland_state` 就绪」的显式轮询（最多 N 帧）后再断言。

## 3. 指令条目 ↔ 实际状态

| 指令要求 | 实际状态 | 证据 |
| --- | --- | --- |
| 六类撤离设施 | **已完成并自动化验证** | `systems/facility_sites_1_2.gd`、`tests/facility_sites_1_2_regression.gd`（70 断言）、`Catalog.EXTRACTION_FACILITIES` 双向一致性回归；本地 PASS |
| 失控城区地图 | **代码完成，美术为程序化层，未实机验视** | `systems/city_route_1_2.gd`、`systems/map_layout_1_2.gd`（本次 HEAD 之前的 `7aa9cdf` 加的就是地图美术层与分区 HUD）；`city_route_1_2_regression`（709 断言）PASS |
| 佩施塔 / 拉普兰德 | **已完成并自动化验证（真机表现未验）** | `hero_spec_1_2` / `hero_pipeline_1_2` / `hero_balance_1_2` / `lappland_focus` 等套件；本次 `pipeline`、`balance` 均 PASS |
| 两项专属试炼 | **已完成并自动化验证** | `trial_unlocks_regression`、`trial_content_1_2_regression`、`challenge_briefing_regression` PASS；最新提交把两条试炼的专属强化改成**改机制**（守誓回响 / 群刃弹射），并有断言覆盖 |
| 两个 Boss（熔炉监管者 / 零号） | **代码完成（含轮廓绘制），美术未终稿** | `systems/boss_profiles_1_2.gd`、`boss_profile_1_2_regression` PASS；`draw_boss_silhouette()` 仍是程序化形状 |
| 敌人与战斗 | **已完成并自动化验证** | `enemy_roster_regression`、`encounter_director_regression`、`elite_affix_regression`、`threat_budget_regression` PASS |
| 数值基线 `1.2-baseline-r1` 不得擅改 | **未改动** | `data/numbers_1_2.gd`：`BALANCE_VERIFIED := false` 保持原样，未改任何数值 |
| 音频 | **已完成并自动化验证（真机混音未验）** | `audio_1_2` / `audio_manager` 套件 PASS |
| 自动化测试不得删测试换绿 | **遵守** | 本次没有修改任何测试文件 |
| 美术终稿（地图 / 角色 / Boss / 设施四态 / UI） | **未完成（仍为程序化绘制）** | 见第 4 节 |
| Android 真机验收、签名发布 | **外部阻塞** | 需真机与 keystore Secrets；按交接说明，真机不是本阶段必做项 |

## 4. 文档与代码的差异（以代码为准）

1. `docs/VERSION.md`、`docs/RELEASE_BLOCKERS.md` 写「27 套件」，实际 CI 编排与本地跑的是 **62 套**——这些文档停在 1.1 的口径上，没跟上 1.2 的扩量。
2. `docs/VERSION.md` 把 `dev/1.0` 写成「1.1 全部改动所在分支」，而 `dev/1.2` 一行写「尚未推送远端」；实际 `dev/1.2` 已在远端且 HEAD 为 `1a5f7fd`。
3. `docs/DEV_1_2_DELIVERY_REPORT.md` 首段与 `docs/CHECKLIST_1_2_STATUS.md` 的「51/51 步骤」是当时的本地口径，与当前 62 套不一致。
4. 指令给的基准 `96dd1ec` 已不是 HEAD；`96dd1ec` 之后还有地图美术层（`7aa9cdf`）与试炼机制强化（`f76cb82`）。

以上 4 条**没有改文档正文**，只在本文记录，避免在没得到确认前改动他人已交付的结论性文字。

## 5. 未完成 / 风险

1. **美术终稿缺口（最大）**：两 Boss、六类设施四态、失控城区地块与四张大图目前都是 `_draw` 程序化绘制，没有位图素材。要做「美术落地」必须引入可用的免费素材并登记来源与许可（`docs/ASSET_LICENSES.md` 已有登记规范），这需要时间与新素材，不是现有代码改几行能收口的。
2. **真机验收全部未做**：触控、遮挡、窄屏、长局性能、混音——按交接说明本阶段允许跳过。
3. **平衡未验证**：`BALANCE_VERIFIED=false` 是如实状态；自动化测不出击杀时长/撤离成功率。
4. **`lappland_focus_regression` 时序脆弱**（见第 2 节），建议加就绪轮询。
5. **Release 签名**：`android-release.yml` 缺 keystore Secrets 会直接失败（设计如此），未执行签名发布。

## 6. 结论

`dev/1.2` 在当前 HEAD 上**功能与自动化层面是可复现的**：62 套件单独全部可过，数值基线与平衡标记未被改动。
「1.2 完成」仍差三件事：**美术终稿落地、真机验收、真机平衡**——前两件按交接说明可延后，第三件需要人与设备。本复核**没有**把任何未做的事写成已做。
