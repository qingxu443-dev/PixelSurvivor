# 1.2 音频重制：BGM 嗡噪与刺耳音效（batch 13）

> **⚠ 已被 batch 15 取代（BGM 部分）**：本文 §2/§3 记录的「用 `gen_bgm.py` 合成四条 BGM」
> 是 batch 13 的临时方案，**已作废并从发行包移除**。现行五条 BGM 全部是
> Juhani Junkala《5 Action Chiptunes》（CC0）原曲，见
> [AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)。
> 本文仍然有效的部分是：§1 诊断结论（旧 OGG 是坏转码）、以及音效侧
> `world_facility_hum` / `lappland_burst*` / `swing` 的处理。

实机反馈：「三张图对应关卡的 BGM 是很吵的机器电子音」「拉普兰德的技能音效也很吵」。
本文记录诊断、替换方案、生成方式与验证口径。

## 1. 诊断结论

对 `assets/audio/bgm/` 五条曲目做频谱复核（22050 Hz 单声道解码、2048 窗、中位数统计）：

| 文件 | 时长 | RMS | 谱质心 | 谱平坦度 | 判定 |
| --- | --- | --- | --- | --- | --- |
| `combat.ogg` | 74.2 s | -8.6 dB | 2914 Hz | 0.455 | 满频带嗡噪，非乐句 |
| `extraction.ogg` | 72.8 s | -8.6 dB | 3091 Hz | 0.488 | 同上 |
| `extraction_hold.ogg` | 81.9 s | -9.1 dB | 3149 Hz | 0.483 | 同上 |
| `title.ogg` | 11.3 s | -9.4 dB | 2715 Hz | 0.454 | 同上 |
| `ending.ogg` | 44.7 s | -12.4 dB | 800 Hz | 0.046 | 正常乐曲，保留 |

- 谱平坦度 0.45+ 等于白噪（纯音/乐句通常在 0.01–0.1），谱质心 2.7–3.2 kHz 且能量铺到
  16 kHz 以上，是「机器电子音很吵」的直接来源；`ending.ogg` 的频谱是清晰的水平谐波线，
  同一套解码口径下正常，说明播放链路没问题。
- 时间轴上没有乐句轮廓：整段是幅度被快速调制的宽带梳状能量，听感即持续嗡鸣。
- 追到转码源 `/home/user/audio_conv/bgm_level2.wav`、`bgm_level3.wav` 同样平坦度
  0.461 / 0.470——坏在素材本身，不是 Godot 播放端，也无法靠调音量修好。
- 原始 Juhani Junkala 包在本机已不存在（`find` 无命中），按既有约束（不新增第三方素材包）
  不再回捞，改为自制替换。

另外测到两处刺耳：

| 文件 | RMS | 谱质心 | 问题 |
| --- | --- | --- | --- |
| `world_facility_hum.ogg`（旧） | -14.9 dB | 3499 Hz | 环境底噪是嘶声，每张图全程铺一层 |
| `boss_overseer_enter.ogg`（旧 `lappland_burst`） | -8.9 dB | 1336 Hz | 5 秒 Boss 登场轰鸣，被当作刃爆音效反复触发 |

## 2. 替换方案

- 新增 `tools/audio_1_2/gen_bgm.py`：加法合成（限带，不产生混叠高频）+ 频域低通 +
  tanh 软限幅 + RMS 归一，生成可无缝循环的自制曲目。
- 直接覆盖同名文件，`main.gd` 的 `BGM_PATHS`、`run_audio_1_2.gd` 的 `BGM_PROFILES`
  结构不变，逐挑战四元组继续生效。

| 文件 | 内容 | 时长 | 生成参数 |
| --- | --- | --- | --- |
| `combat.ogg` | A 小调 100 BPM，32 小节，脉冲主音 + 三角贝斯 + 长音铺底 + 轻弱拍 | 76.8 s | `root=57, seed=11` |
| `extraction.ogg` | D 小调 92 BPM，32 小节，铺底更重、主音更靠后 | 83.5 s | `root=50, seed=13` |
| `extraction_hold.ogg` | E 小调 86 BPM，32 小节，最暗、最慢 | 89.3 s | `root=52, seed=17` |
| `title.ogg` | F# 小调 72 BPM，16 小节，无打击、纯铺底 | 53.3 s | `root=54, seed=19` |
| `world_facility_hum.ogg` | 55/82.5/110 Hz 低频嗡鸣 + 220 Hz 低通风声，8 s 循环 | 8.0 s | 重制（原为嘶声） |
| `lappland_burst.ogg` | 刃爆：下扫软噪声 + 55–120 Hz 冲击，0.55 s | 0.6 s | 新增自制 |
| `lappland_burst_end.ogg` | 收刃：640→300 Hz 下行三角波短句，0.5 s | 0.5 s | 新增自制 |

`ending.ogg` 不动（本来就是正常乐曲）。

## 3. 配套代码改动

- `systems/run_audio_1_2.gd`
  - `lappland_burst` → `lappland_burst.ogg`、`lappland_burst_end` → `lappland_burst_end.ogg`，
    不再挂 5 秒 Boss 登场轰鸣与倒计时报警音。
  - 移调收敛到 ±1 半音：`winter_return` 0.8909→0.9439、`flame_calamity` 0.8909→0.9439、
    `moonhunt` 1.1225→1.0595。±2 半音会把芯片音色推到尖刺区，这是「发尖」的放大器。
  - 11 个挑战的四元组仍两两不同（测试守住）。
- `systems/run_audio_director.gd`：环境底噪音量 -27 dB → -24 dB（新素材本身是低频，需要
  一点存在感才听得出地图差异，同时不会盖住主旋律）。

## 4. 验证记录

- 频谱复核（同一口径，替换后）：

| 文件 | RMS | 谱质心 | 谱平坦度 |
| --- | --- | --- | --- |
| `combat.ogg` | -17.0 dB | 616 Hz | 0.004 |
| `extraction.ogg` | -17.0 dB | 459 Hz | 0.003 |
| `extraction_hold.ogg` | -18.0 dB | 470 Hz | 0.004 |
| `title.ogg` | -18.0 dB | 565 Hz | 0.004 |
| `world_facility_hum.ogg` | -18.0 dB | 91 Hz | 0.002 |

- 响度（`loudnorm` 分析）：`combat` -14.7 LUFS、`extraction` -15.2、`extraction_hold` -16.1、
  `title` -15.7；`ending.ogg` 为 -12.6，替换曲整体低 2–3 dB，属于「背景位」。
- 峰电平 0.40–0.48，无削波；循环点做了 4 ms 斜坡，首尾采样跳变 0.0002–0.0012（旧素材为
  整段噪声重启，跳变不可测）。
- `tests/audio_1_2_regression.gd` 新增三条守门断言：BGM 时长 ≥ 20 s（防再放进占位短音）、
  移调必须在 0.9439–1.0595、`lappland_burst*` 必须指向自制文件。
- 本地全量套件复核见 `docs/CHECKLIST_1_2_STATUS.md` 与 CI 结论。

## 5. 仍需人耳确认的边界

- 自制曲是「柔和芯片风 + 慢速铺底」，风格比原计划的重节奏更保守；若希望战斗更燃，
  可调 `gen_bgm.py` 里的 `bpm`、`lead`、`hat` 增益后重生成，代码无需改动。
- 逐挑战差异仍来自「曲目 + 调性 + 起止段」四元组，不是 11 首独立作曲。
- 手机扬声器上的实际响度、以及暂停/恢复的听感连续性，仍需实机验收。
