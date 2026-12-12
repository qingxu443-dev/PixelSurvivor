# 旅伴绘制与交战音效降噪落地记录（batch 14）

| 项目 | 值 |
| --- | --- |
| 落地提交 | `afe1732` — fix(1.2): render peschta companion and tame combat sfx (batch 14) |
| 落地流水线 | `art-land-1-2` #30（SUCCESS，源提交 `56db1db`） |
| 补丁 | `https://aka.doubaocdn.com/s/9CGNRXxEtP`（batch14.patch，23 个 diff 头） |
| 本地验证 | 69/69 Godot 套件 PASS（含新增 `companion_render_1_2_regression` 16 断言）+ 5 项 Python 审计 PASS |
| 音效实测 | `tame_sfx.py --check` PASS：6 条全部 RMS ≤ -14 dB、质心 ≤ 2500 Hz（短瞬态 3200 Hz） |

## 入库文件

- `main.gd`：新增 `_draw_peschta_companion()`（三形态 + 生命弧 + 休眠态 + 虚牵牵引），在 `_draw()` 里于玩家之前调用；三形态按钮行上移 42 px 让开左栏状态文字。
- `assets/audio/sfx/{shot_mage,shot_smg,shot_rail,explode,level,pickup}.ogg`：降噪版；`swing.ogg`：合成暗扫频刃风。
- `assets/audio/_source/pre_tame/`：7 条原始文件只读归档（复现用）。
- `tools/audio_1_2/tame_sfx.py`：降噪脚本 + `--check` 阈值断言。
- `tests/companion_render_1_2_regression.gd`：绘制入口/三形态/休眠/位置更新/布局回归。
- 文档：`PESCHTA_COMPANION_RENDER.md`、`AUDIO_1_2_SFX_TAME.md`、`DEV_1_2_DELIVERY_REPORT.md` §27、`ASSET_LICENSES.md`、`CHECKLIST_1_2_STATUS.md`。

## 口径

旅伴绘制与音效电平都已入库并有自动化门禁，但**听感与手感必须实机确认**：
普攻音量是否还够“有反馈”、隐藏后旅伴在弹幕里的辨识度、休眠态可读性。
