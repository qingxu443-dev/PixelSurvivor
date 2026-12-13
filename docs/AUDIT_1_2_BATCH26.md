# PixelSurvivor 1.2 · batch 26 审计：全模式高频电子音

## 问题复述

batch 13/15/16 之后，素材层已经全部替换成 CC0 素材包（五首 Juhani Junkala 芯片曲 +
Kenney/SpritePilot 采样音效），但实机仍然反复报告“所有的模式都有高频电子音”。
本轮不再换素材，改为把“听到的声音”整条链路逐段测量。

## 测量结论：素材是干净的

对仓库全部 75 个 OGG 做解码 + FFT（22050 Hz 单声道、8192 窗）：

| 对象 | >8 kHz 能量 | 谱心 | 判断 |
| --- | --- | --- | --- |
| combat | 0.79% | 359 Hz | 无持续高频 |
| extraction | 1.07% | 420 Hz | 无持续高频 |
| extraction_hold | 1.13% | 468 Hz | 无持续高频 |
| title | 0.59% | 282 Hz | 无持续高频 |
| ending | 0.42% | 157 Hz | 无持续高频 |
| world_facility_hum | 0.00% | ≈70 Hz | 纯低频嗡鸣 |
| lappland_burst / burst_end | <0.05% | 107 / 1075 Hz | 短促 |

>8 kHz 占比最高的反而是两条一次性开门音效（`world_gate_open` 39.6%、`world_gate_close` 15.8%），
都是 0.3–0.6 s 的宽频冲击，不构成“持续电子音”。

所以问题不在文件，而在**播放链路**。

## 三个真实成因（均已在 batch 26 修掉）

| 编号 | 成因 | 影响面 | 修法 |
| --- | --- | --- | --- |
| B26-01 | `run_audio_director.gd` 在**所有模式**用 `_ambient` 常驻播放 `world_facility_hum`（-24 dB、Music 总线、按地图 pitch 0.84–1.12、循环） | 生存/无限/撤离/挑战，全部模式 | 删掉常驻底噪播放器及其调用；环境声只保留 `main.gd` 的 `LoopAmbience`（靠近设施才响、按距离衰减） |
| B26-02 | 挑战模式 `BGM_PROFILES` 对芯片曲做 ±1 半音移调（0.9439 / 1.0595），`_play_profile` 直接写 `pitch_scale` | 11 个挑战全部 | 11 条 profile 的 pitch 固定 1.0；`_play_profile` 的 clamp 收到 0.99–1.01，防止后续再加移调 |
| B26-03 | `main.gd::_setup_ambience()` 把 `sfx_streams` 里的**共享** AudioStream 直接 `set("loop", true)` | 同键的一次性音效（如 `foe_drone_approach`）若被池位复用会一直循环 | 先 `duplicate()` 再置 loop，不再污染共享资源 |

另外，BGM 母带从“6 kHz 架式 -4 dB / 14 kHz 低通”加强为
“2.4 kHz 架式 -6 dB / 3.2 kHz 峰值 -4 dB / 6.5 kHz 4 阶低通 / RMS -19 dBFS”，
芯片方波最刺的 2–6 kHz 泛音被压掉约一半，>8 kHz 直接归零。

## 修复后实测

| 曲目 | >8 kHz | 2–6.5 kHz | 谱心 | 立体声 RMS |
| --- | --- | --- | --- | --- |
| title | 0.00% | 0.92% | 145 Hz | -19.1 dB |
| combat | 0.00% | 1.32% | 174 Hz | -19.1 dB |
| extraction | 0.00% | 1.60% | 190 Hz | -19.1 dB |
| extraction_hold | 0.00% | 1.92% | 219 Hz | -19.1 dB |
| ending | 0.00% | 0.02% | 95 Hz | -19.1 dB |

## 门禁

- 新增 `tests/audio_spectrum_audit.py`（主门禁 `godot-validation.yml` 的审计步骤）：
  - BGM：>8 kHz < 0.10%、谱心 < 400 Hz、RMS -20..-14 dBFS；
  - 三条角色音效：>8 kHz < 20% 且时长 < 1.0 s；
  - 配置：11 条 profile 的 pitch 必须全为 1.0；导演源码不得出现 `_start_ambient` / `AmbientLoop`；
    `_setup_ambience` 必须先 `duplicate()`。
- `tests/audio_1_2_regression.gd` 的 pitch 断言由“±1 半音内”收紧为“必须等于 1.0”。
- 新增 `tools/audio_1_2/tame_bgm.py`（可复跑的就地重制，`--check` 只测不改），
  `tools/audio_1_2/import_bgm.py` 的母带常量同步为同一套参数，避免重新导入时退化。

## 验证结果

| 项 | 结果 |
| --- | --- |
| Godot 全量套件 | 83/83 PASS（`TOTAL pass=83 fail=0`） |
| `tests/audio_spectrum_audit.py` | AUDIO SPECTRUM AUDIT PASS |
| 五项 Python 审计 | source / regression 153/153 / gdscript_sanity 168 文件 / upgrade / asset_integrity 15 项，全部 PASS |

## 仍需真机确认

- 手机扬声器与耳机下的最终听感（云主机无法试听）；
- 若仍觉得“电子”，下一步只能换曲风（当前素材包只有芯片曲），需要用户提供或授权新素材；
- 旧 APK 仍带 batch 13 之前的合成曲，必须用本轮之后构建的包复测。
