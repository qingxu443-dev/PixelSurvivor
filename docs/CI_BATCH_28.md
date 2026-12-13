# 1.2 batch 28 CI 记录（HUD 重排 / 触屏滚动 / 音频）

Last updated: 2026-12-13

## 门禁

| 工作流 | 触发 | 覆盖 |
| --- | --- | --- |
| `godot-validation.yml`（主门禁 62 步） | 任何 `*.gd` / `*.py` / `assets/**` / `docs/**` 变更 | 既有全套静态 + 运行时检查 |
| `batch28-ui-audio.yml`（新） | batch 28 的测试、`systems/hud_layout_1_2.gd`、`systems/touch_scroll_1_2.gd`、`systems/jingle_1_2.gd`、`main.gd`、`assets/audio/**`、`tools/audio_1_2/**` | `hud_layout_1_2` / `touch_scroll_1_2` / `ui_layout_1_2` / `jingles_1_2_regression` 四个套件 + `audio_spectrum_audit.py` |
| `batch27-events.yml` | 事件池与成就套件 | 维持不变 |

主门禁体量已经很大，batch 28 的四套件按 batch 27 的做法单独成门禁，不再往主门禁里加步骤。

## 本地结果（2026-12-13，Godot 4.7.2 headless）

| 套件 | 结果 |
| --- | --- |
| `tests/hud_layout_1_2.gd` | ALL PASS（60 断言） |
| `tests/touch_scroll_1_2.gd` | ALL PASS（9 断言） |
| `tests/ui_layout_1_2.gd` | ALL PASS（9 断言，真实 `main.tscn`） |
| `tests/jingles_1_2_regression.gd` | ALL PASS（74 断言） |
| `tests/audio_spectrum_audit.py` | AUDIO SPECTRUM AUDIT PASS |
| 全量 `tests/*.gd`（88 个） | 87 个输出 PASS；`semmelweis_simulation.gd` 只打印仿真表格并以 `SEM SIM DONE` 结束（无数值断言），单跑退出码 0，不计失败 |

> 说明：`semmelweis_simulation.gd` 是数据表生成器而不是断言套件，批处理脚本按“输出含 PASS”判定时会被记为未通过；实际行为正常，故未改动该套件。

## 门禁自身修过的两个坑

1. `jingles_1_2_regression.gd` 打印的是 `JINGLES 1.2 PASS: 74 assertions`，不含 `ALL PASS`，所以第一次跑门禁在升级音那步假红；改成匹配 `JINGLES 1.2 PASS`。
2. ubuntu 24.04 的 `pip install numpy` 需要 `--break-system-packages`，频谱审计还要 `ffmpeg`；补上安装步骤后门禁转绿。

## 门禁结论

| 工作流 | 结论 | 提交 |
| --- | --- | --- |
| `batch28-ui-audio.yml` | **success**（第 3 次运行） | `42b63b8` |
| `godot-validation.yml`（主门禁） | **success** | `6e84a89` |

## 落地

- 代码与文档：`70dfda0`（landing workflow 应用 `batch28` 补丁，34 个文件）
- 触发提交：`db4491d`（把 landing 工作流指向新补丁 URL）
