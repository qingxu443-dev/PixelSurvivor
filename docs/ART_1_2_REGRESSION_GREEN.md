# 1.2 主回归转绿记录

- 触发点：主回归在 `58e4fe5` 为 failure，定位到 3 个测试（后扩大到 5 个）。
- 修复提交：`2edadcb`（art landing 流水线代提交），补丁源 `https://aka.doubaocdn.com/s/LVh1ni6A8S`。
- 本地口径：`.github/workflows/godot-validation.yml` 的 61 个脚本逐个跑，61/61 全过，无 `SCRIPT ERROR`。

## 失败原因与修法

| 测试 | 原因 | 修法 |
|---|---|---|
| `hero_anim_regression` | 写死 96 px / 6 帧 | 改 128 px / 8 帧；004 条对 7 号阵亡帧改判「宽度 ≥10 且落在下半区」 |
| `hero_art_1_2_regression` | 同上 | 128 / eight，帧循环 6 → 8 |
| `semmelweis_art_regression` | 同上 | 128，帧循环 7；新增两拍行走差异、阵亡帧像素 ≥60 且顶边 ≥8 |
| `content_audit` | 同上 | 128，空帧下限只查 0~6 帧 |
| `semmelweis_card_ui_regression` | `start_new_run()` 用存档「上次挑战」回填 `mode_id`，生存局被改成挑战局，`active_skill_data()` 返回深红循环池（无 `spreading`），进化对照卡不出现 | start 之后重新钉死 `mode_id` / `challenge_id` |

## 产品侧同步改动

塞梅尔维斯的手绘动作表从 6 帧扩到 8 帧（`art.gd:_build_semmelweis_sheet()`）：
5/6 是左右腿互换的两拍行走，7 是新增阵亡帧（`_paint_semmelweis_down()`）。
此前 `hero_anim_frame()` 阵亡返回 7，在 6 帧表上等于越界取图，倒地的塞梅尔维斯会被画成空白。

以上仅到「自动化通过」层级，Android 真机验收仍未做。
