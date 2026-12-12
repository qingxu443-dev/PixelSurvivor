# 1.2 音频：逐挑战战斗 BGM 与新角色音效

本文件记录 1.2 的音频实现口径。所有素材均为仓库已有 CC0 文件或自制短音效，未新增素材包。

> **batch 15 变更（2026-12-12，现行口径）**：五条 BGM 全部回到素材包原曲 ——
> Juhani Junkala《5 Action Chiptunes》（CC0 1.0）：`title`←Title Screen、
> `combat`←Level 1、`extraction`←Level 2、`extraction_hold`←Level 3、`ending`←Ending。
> batch 13 用 `gen_bgm.py` 合成的四条曲目**已作废**（它是代码合成，不符合「用素材包」的口径），
> 合成 BGM 段也已从脚本里删除。母带链、源哈希与谱学断言见
> [AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)。

## 1. 为什么用“同源变形”而不是 11 首新曲

曲目共 5 条，全部为 Juhani Junkala CC0 原曲（batch 15 起）：

| 键 | 文件 | 用途 |
| --- | --- | --- |
| `combat` | `assets/audio/bgm/combat.ogg` | 常规战斗与多数挑战 |
| `extraction` | `assets/audio/bgm/extraction.ogg` | 撤离与高速挑战 |
| `extraction_hold` | `assets/audio/bgm/extraction_hold.ogg` | 高压/守点挑战 |
| `title` | `assets/audio/bgm/title.ogg` | 主菜单（原曲 Title Screen，11.3 s 循环） |
| `ending` | `assets/audio/bgm/ending.ogg` | 结算（原曲 Ending，未改动） |

用户要求“只用已有资源包”，同时“每个挑战关卡不同战斗音乐”。5 首源曲无法一对一覆盖 11 个挑战，因此每个挑战使用四元组区分：

- **曲目**（3 选 1）
- **调性**（半音级移调，收敛到 0.9439 / 1.0 / 1.0595，即 ±1 半音）
- **起始段**（从曲子哪个位置开始）
- **循环段**（loop_offset 回到哪个位置）

四元组两两不同，并由 `tests/audio_1_2_regression.gd` 守住；新增挑战若没配档案会直接失败。

## 2. 逐挑战映射

| 挑战 | 曲目 | 调性 | 起始/循环 | 听感目标 |
| --- | --- | --- | --- | --- |
| `breakout` 限时突围 | combat | 1.0000 | 0% / 0% | 正面冲锋 |
| `trial` 精英试炼 | combat | 0.9439 | 18% / 18% | 压迫围攻 |
| `machine` 机械军团 | combat | 1.0595 | 33% / 33% | 机械推进 |
| `phase_dodge` 极限闪避 | extraction | 1.0595 | 12% / 12% | 裂隙疾走 |
| `crimson_circulation` 猩红循环 | extraction_hold | 0.9439 | 22% / 22% | 血色循环 |
| `winter_return` 冬林归途 | combat | 0.9439 | 46% / 46% | 寒林低鸣 |
| `moonhunt` 月下狩场 | extraction_hold | 1.0595 | 30% / 30% | 月下猎杀 |
| `flame_calamity` 火焰灾厄 | extraction | 0.9439 | 40% / 40% | 灼热灾厄 |
| `zero_supply` 零物资撤离 | extraction | 1.0000 | 5% / 5% | 空手撤离 |
| `high_risk_recovery` 高危回收 | extraction_hold | 1.0595 | 50% / 50% | 高危回收 |
| `signal_silence` 信号静默 | extraction | 0.9439 | 62% / 62% | 信号静默 |

常规生存/无限/普通撤离保持 1.1 原曲，不重新装载。

## 3. 环境底噪

每张地图一条 `world_facility_hum.ogg` 循环，音量 -24 dB，按地图移调（batch 13 起该素材
是 55–110 Hz 的低频嗡鸣，不再是 3.5 kHz 嘶声）：

| 地图 | 移调 |
| --- | --- |
| industrial | 1.00 |
| city | 0.96 |
| wastes | 0.88 |
| rift | 1.08 |
| crimson_clinic | 0.92 |
| winter_forest | 0.84 |
| moon_hunt | 1.12 |

暂停时 `stream_paused = true`，恢复时继续；回主菜单/结算时停止。

## 4. 新角色音效

所有键都映射到仓库既有 OGG（open-game-sfx-index / Kenney，CC0 1.0）：

| 键 | 文件 | 触发 |
| --- | --- | --- |
| `peschta_form_shift` | `world_gate_close.ogg` | 佩施塔三形态切换 |
| `peschta_lure` | `extraction_beacon_start.ogg` | 引猎诱饵释放 |
| `peschta_mark` | `extraction_signal_ready.ogg` | 猎印数量增加 |
| `peschta_finale` | `boss_warden_phase.ogg` | 冬日终曲 |
| `peschta_grudge` | `boss_overseer_phase.ogg` | 百怨归林 |
| `peschta_down` | `extraction_fail.ogg` | 旅伴倒下进休眠 |
| `peschta_recall` | `extraction_success.ogg` | 召回成功 |
| `lappland_blade_hit` | `hit.ogg` | 四刃刃痕增长（命中） |
| `lappland_burst` | `lappland_burst.ogg`（自制） | 群刃解放开始 |
| `lappland_burst_end` | `lappland_burst_end.ogg`（自制） | 群刃解放结束 |
| `lappland_phantom` | `phase.ogg` | 幻刃出现 |
| `lappland_focus` | `ui_confirm.ogg` | 手动集火目标切换 |

优先级、节流与并发上限见 `systems/run_audio_1_2.gd` 的 `SFX_POLICY`；命中类 70 ms 节流，演出类不节流。

## 5. 实现位置

- `systems/run_audio_1_2.gd`：纯数据与策略（曲目档案、音效路径、事件映射、优先级/节流/并发）。
- `systems/run_audio_director.gd`：autoload，负责替换挑战 BGM、环境循环、事件消费与刃痕/猎印观察。
- `project.godot`：注册 `RunAudioDirector` autoload。
- `tests/audio_1_2_regression.gd`：11 挑战覆盖、四元组唯一、素材存在、事件映射、autoload 接线。
- `.github/workflows/audio-1-2-tests.yml`：独立音频回归，任何音频文件改动都会跑。

## 6. 已知边界

- 逐挑战差异来自同一批源曲的段落/调性变化，不是 11 首独立作曲；这是“只用已有资源包”约束下的取舍。
- 真机混音（手机扬声器/耳机）仍需实机验收；代码层只保证映射、启停、并发与音量分类。
- 未新增任何 CC BY 素材，现有 Credits 中的 CC BY 4.0 署名行保持不变。
- 拉普兰德普攻沿用 `HERO_SHOT_SFX` 的 `shot_mage`，刃痕命中音另叠一层；两者是否需要在真机上压低旧音，留待听感确认。
- batch 13 把 `lappland_burst` 从 5 秒 Boss 登场轰鸣换成 0.55 秒自制刃爆（原音效 RMS -8.9 dB，
  反复触发即为「很吵」的主因之一）。

## 7. 验证记录

- 导入：`AUDIO 1.2 REGRESSION PASS: 11 challenges, 12 sfx keys`；`AUDIO MANAGER REGRESSION PASS (74 assertions)`。
- 覆盖提交：`d7fa37c`（含刃击/猎印观察器）。日志见分支 `audio-test-report` 的 `audio_test_report.txt`。
- 全量 59 步验证由 `PixelSurvivor Godot validation` 负责；每次 push 的结论会被 `.github/workflows/ci-verdict.yml` 写入 `ci-status` 分支的 `status.txt`，无需登录 Actions 页面。
- 仍需实机：音量平衡、循环点是否有爆音、暂停/恢复是否干净。
