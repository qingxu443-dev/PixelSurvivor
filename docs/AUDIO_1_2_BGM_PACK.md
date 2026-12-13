# 1.2 BGM：回到素材包里的真曲（batch 15）

## 一句话结论

1.2 的五条 BGM 现在全部是素材包里的**真人作曲成品**，没有任何一条是代码合成的：

| 仓库文件 | 原曲 | 原包 | 时长 | 仓库 sha256（前 12） |
| --- | --- | --- | --- | --- |
| `title.ogg` | Title Screen | 5 Action Chiptunes | 11.30 s | `a68b325f65a5` |
| `combat.ogg` | Level 1 | 5 Action Chiptunes | 74.25 s | `61feaa066aea` |
| `extraction.ogg` | Level 2 | 5 Action Chiptunes | 72.80 s | `73283ba98014` |
| `extraction_hold.ogg` | Level 3 | 5 Action Chiptunes | 81.90 s | `4e7512ddd4a1` |
| `ending.ogg` | Ending | 5 Action Chiptunes | 44.65 s | 未改动（1.0 起就是原曲） |

来源：**Juhani Junkala《5 Action Chiptunes》**，CC0 1.0，作者是职业作曲家（古典作曲训练，
20 余年作曲/音效经验），授权原文「These music tracks have been released under CC0
creative commons license. You can do anything you want with these tunes.」

- 素材包页：<https://opengameart.org/content/5-chiptunes-action>
- 官方打包：<https://opengameart.org/sites/default/files/5%20Action%20Chiptunes%20By%20Juhani%20Junkala.zip>

## 为什么要换（batch 13 那版为什么作废）

1.0 起入仓的四条 BGM 是这批原曲的**坏转码**：谱质心 2.7–3.2 kHz、谱平坦度 0.45+，
  听起来是满频带嗡噪而不是乐句，实机反馈就是「高频很吵的机器电子音」。
2. batch 13 为救场，用 `gen_bgm.py` 加法合成了四条替代曲——技术上干净，但它是
   **代码合成的**，不符合「只用素材包 / 自制以外的真素材」的口径，本轮全部作废。
3. batch 15 直接回到原包重新取源，用无损 WAV 重新转码，问题从源头解决：
   真曲 + 正确的母带，不需要合成。

## 怎么做（可复现）

源 WAV 不进仓库（五首共约 48 MB），下载后放在任意目录，跑：

```bash
python3 tools/audio_1_2/import_bgm.py --src /path/to/juhani_wav_dir
python3 tools/audio_1_2/import_bgm.py --check     # 谱学断言
python3 tools/audio_1_2/import_bgm.py --sha       # 打印仓库 OGG 的 sha256
```

源 WAV 校验（44.1 kHz / 16 bit / 立体声，来自官方 zip）：

| 源文件 | 时长 | sha256（前 12） |
| --- | --- | --- |
| `… Title Screen.wav` | 11.29 s | `d1590ec1b4a9` |
| `… Level 1.wav` | 74.25 s | `6f79ae4c6f2b` |
| `… Level 2.wav` | 72.73 s | `c782eccc0634` |
| `… Level 3.wav` | 81.90 s | `c30ae8521119` |
| `… Ending.wav` | 44.65 s | `d5ec74e7f90f` |

母带链（只做工程处理，不生成任何音符）：

1. 解码 → 44.1 kHz 立体声浮点；
2. 掐掉首尾 −52 dBFS 以下的静音（保留 5 ms 余量）；
3. 循环接缝检测：只有换点跳变「远超常态步进」（> max(0.25, 6×中位步进)）才补 3 ms
   余弦过渡。实测只有 Level 2 触发（换点跳变 0.53，rms 0.38、常态步进 0.05）；
   其余四首原包自带无缝循环，不做任何淡入淡出；
4. `highpass 35 Hz` → `highshelf 6 kHz −4 dB` → `lowpass 14 kHz`：
   压掉芯片音色的高频毛刺（这是实机「吵」的主因），不动中低频旋律；
5. 去直流 → RMS 定值（combat/extraction −17 dBFS，title/extraction_hold −18 dBFS）→
   峰值 0.94 以上才软限幅，限幅后重新定 RMS，保证音量不被限幅带偏；
6. Ogg Vorbis `-q:a 5` 写回 `assets/audio/bgm/`。

## 校验口径（`--check`，本地与 CI 都可跑）

| 曲目 | 时长 | RMS | 谱平坦度 | 谱质心 | 自相关周期性 | 判定 |
| --- | --- | --- | --- | --- | --- | --- |
| title | 11.30 s | −18.0 dB | 0.443 | 302 Hz | 0.52 | PASS |
| combat | 74.25 s | −17.0 dB | 0.445 | 374 Hz | 0.52 | PASS |
| extraction | 72.80 s | −17.0 dB | 0.460 | 426 Hz | 0.47 | PASS |
| extraction_hold | 81.90 s | −18.0 dB | 0.467 | 481 Hz | 0.48 | PASS |

判定条件：时长 10–200 s、RMS −24…−12 dB、**谱质心 ≤ 1100 Hz**、自相关周期性 ≥ 0.40、
谱平坦度 ≤ 0.62。质心这一条是区分「坏转码嗡噪」（2.7–3.2 kHz）与「真的乐句」
（本包 300–480 Hz）的关键，和自相关一起看，噪声过不了。

`tests/audio_1_2_regression.gd` 另外按原曲时长卡窗口（title 10.5–12.5 s、
combat 70–78 s、extraction 69–77 s、extraction_hold 78–86 s、ending 42–47 s），
占位静音或再被换成合成短循环都会直接红。

## 逐挑战分配（11 个挑战共用 5 首）

`systems/run_audio_1_2.gd` 的 `BGM_PROFILES` 用「曲目 + 半音移调（±1）+ 起始段 + 循环段」
四元组区分挑战，四元组互不重复：

| 曲目 | 用在 |
| --- | --- |
| Level 1 → `combat.ogg` | 常规突破、试炼、机械推进、寒林低鸣 |
| Level 2 → `extraction.ogg` | 裂隙疾走、灼热灾厄、空手撤离、信号静默 |
| Level 3 → `extraction_hold.ogg` | 血色循环、月下猎杀、高危回收 |
| Title Screen → `title.ogg` | 主菜单与所有准备界面 |
| Ending → `ending.ogg` | 结算页 |

`title.ogg` 只有 11.3 s，是原包标题曲的循环长度；因为只出现在菜单，不参与战斗，
重复感可接受。要更长只能自己拼接，那属于修改原作，本轮不做。

## 已知限制 / 待人耳确认

- 五首都是芯片（chiptune）音色，本身带 8-bit 质感；母带已经把 6 kHz 以上压了 4 dB、
  14 kHz 以上切掉，但**听感最终必须在有声音的机器上确认**——这一步在云主机上做不了，
  已列入 `docs/AUDIO_1_2_CHALLENGE_BGM.md` 的待确认项。
- `ending.ogg` 沿用 1.0 的转码（未改动），如果人耳觉得它比其他四条偏亮，用同一脚本
  加一条 `ending` 目标重跑即可（脚本已把 Ending 的 sha 记在表里）。
- 音效侧的 4 条自制品已在 batch 16 换成素材包采样（Kenney Impact / SpritePilot），
  详见 [AUDIO_1_2_SFX_PACK.md](AUDIO_1_2_SFX_PACK.md)；仓库里已没有合成音频的生成器。

## batch 26：二次降噪母带（实机“高频电子音”返工）

上一版母带（6 kHz 架式 -4 dB / 14 kHz 低通）仍被实机判为高频电子音。重新拆解后定位到三点：

1. **素材不是坏转码**：五首 >8 kHz 能量本来就低于 1.2%，继续换文件没有意义；
2. **刺耳来自 2–6 kHz 的芯片方波泛音**，挑战模式再升半音（pitch 1.0595）会更尖；
3. **`run_audio_director.gd` 在所有模式常驻一条 -24 dB 的设施嗡鸣**，是唯一“每个模式都有”的持续音源。

处理（只削高频，不改旋律与长度）：

| 项 | batch 15 | batch 26 |
| --- | --- | --- |
| 2.4 kHz 架式 | 无 | -6 dB |
| 低通 | 14 kHz | 6.5 kHz（4 阶） |
| 3.2 kHz 峰值 EQ | 无 | -4 dB（Q 0.9） |
| 目标 RMS | -18/-17 dBFS | -19 dBFS |
| 挑战移调 | ±1 半音 | 固定 1.0 |

重制工具：`tools/audio_1_2/tame_bgm.py`（就地重写，`--check` 只测不改）。
实测（22050 Hz 单声道、8192 窗）：

| 曲目 | >8 kHz | 2–6.5 kHz | 谱心 | RMS |
| --- | --- | --- | --- | --- |
| title | 0.59% → 0.00% | 2.15% → 0.92% | 282 → 145 Hz | -16.2 dB |
| combat | 0.79% → 0.00% | 3.01% → 1.32% | 359 → 174 Hz | -16.2 dB |
| extraction | 1.07% → 0.00% | 3.59% → 1.60% | 420 → 190 Hz | -16.2 dB |
| extraction_hold | 1.13% → 0.00% | 4.20% → 1.92% | 468 → 219 Hz | -16.2 dB |
| ending | 0.42% → 0.00% | 0.05% → 0.02% | 157 → 95 Hz | -16.3 dB |

（表中的 RMS 是 22050 Hz 单声道下混后的读数；原始立体声 RMS 为 -19.1 dBFS。）

门禁：`tests/audio_spectrum_audit.py` 同时卡素材（>8 kHz < 0.10%、谱心 < 400 Hz）
和配置（11 个 profile 的 pitch 全为 1.0、导演里不得再有常驻底噪、
`_setup_ambience` 必须先 `duplicate()` 再置 loop）。
