# 1.2 batch 28 审计：HUD 重排、触屏滚动与音频二次降噪

Last updated: 2026-12-13

## 0. 触发问题（用户实机截图 + 反馈）

1. 撤离局右上角「守点中 · 不得离开撤离区」面板、击败/碎片计数、暂停与关闭按钮压在一起；
2. 设置界面在触屏上滑不动；
3. 升级音效难听；
4. 高频电子音仍然太多，建议复用已有素材包。

## 1. 根因

| 问题 | 根因 |
| --- | --- |
| 右上角压字 | 目标面板 `Rect2(width-232, 10, 226, 86)` 和计数面板 `Rect2(width-118, 10, 112, 30)` 都从右边缘往左摆，必然重叠；暂停按钮按 `touch_layout` 的 0.92 横向比例定位，正好落在目标面板上 |
| 中间文字压列 | 模式名 / 事件名 / Boss 血条用固定宽度 200–320 居中，640 逻辑宽时会伸到右侧列里 |
| 结算页被裁 | `info` 是裸 Label，直接放进居中面板；20 行统计把面板撑到 486 px，360 高屏幕上下都被切掉，且没有滚动 |
| 设置滑不动 | Godot `ScrollContainer` 只处理滚轮与滚动条，触摸拖动默认不滚动 |
| 升级音刺耳 | `jingle_levelup` 用 8-bit 芯片音 `NES13`（方波，听感尖锐），并叠加 `level.ogg` |
| 高频电子音 | 最刺耳的不是 BGM，而是反复触发的世界/设施音：`world_gate_open` >8 kHz 占比 **31.09%**、谱心 6321 Hz；`fac_power_on` 17.46%；`world_gate_close` 8.97%；`foe_bomber_arm` 8.88%；`fac_alarm_trigger` 谱心 5328 Hz |

## 2. 修改

1. **布局纯函数** `systems/hud_layout_1_2.gd`：右上角一列（计数行 → 目标面板），按钮固定列左侧；`center_span()` 给出左栏与按钮之间的中间带；全部矩形可单测。
2. **HUD 重排** `main.gd`：计数行与目标面板同列同宽（226）；模式名/事件名/Boss 血条/区域横幅改用 `center_span`；左栏面板高度按生命/护盾/临时生命/血液行数自适应；计时面板也进中间带。
3. **按钮避让** `apply_touch_layout()`：暂停按钮若与 HUD 列相交就贴到列左侧，地图按钮排在暂停下方并再检查一次目标面板；用户自定义的纵向位置保留。
4. **正文可滚动**：`info` 外套 `info_scroll`（纵向 AUTO + 触屏拖动），`_fit_info_scroll()` 把高度限制在 `屏高 − 214`，短文本按内容高。
5. **触屏拖动** `systems/touch_scroll_1_2.gd`：`InputEventScreenDrag` 按相对位移 1:1 映射（内容跟手），`InputEventPanGesture` ×24；只连 `gui_input`，不吞点击。
6. **升级音**：`jingle_levelup` 换成同一 Kenney 素材包的 `jingles_PIZZI06`（谱心 680 → 287 Hz，1.07 s → 0.70 s）；表、授权表、jingle 文档同步。
7. **二次降噪**：`tools/audio_1_2/tame_sfx.py` 新增 11 条世界/设施音，滤波与增益分两步（先滤波量 RMS 再补增益，避免低通后掉到 −31 dB）；`tests/audio_spectrum_audit.py` 新增 17 文件的高频/谱心门禁。

## 3. 证据（本地真跑）

| 套件 | 结果 |
| --- | --- |
| `tests/hud_layout_1_2.gd` | 60 断言：6 种屏宽下计数/目标/暂停/地图互不相交，列宽收敛，贴边不算重叠 |
| `tests/touch_scroll_1_2.gd` | 9 断言：纵向 1:1、反向拖动、顶部夹紧、横向、禁用轴、PanGesture、无关事件 |
| `tests/ui_layout_1_2.gd` | 9 断言：真实 `main.tscn` 下长文本被限制在 146 px 内、可滚动、短文本不占空白、整页 ≤ 358 px |
| `tests/audio_spectrum_audit.py` | PASS：BGM、3 条挑战音效、17 条降噪音效全部达标（`world_gate_open` 高频占比 0.01%） |
| `tests/jingles_1_2_regression.gd` | 74 断言 PASS（含新时长 0.70 s） |
| 全量 `tests/*.gd` | 见本地 `TOTAL pass=/fail=` 输出与 CI 记录 |

## 4. 已知限制

1. HUD 观感仍需真机确认：16:9 与 20:9、刘海/手势条安全区下，右上角列与暂停按钮的实际间距。
2. 触屏拖动只覆盖 `ScrollContainer`；摇杆、瞄准与地图浮层是自绘输入，不在此列。
3. 降噪是「滤波 + 削峰 + 定值 RMS」，会让这些音效比原来闷一点；如果听感过闷，优先回调 `lowpass` 而不是撤销门禁。
4. 升级音同时还有 `level.ogg`（已降噪，谱心 2263 Hz），若实机仍嫌亮，下一步直接换掉 `level.ogg`。
