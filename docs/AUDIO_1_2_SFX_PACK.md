# 1.2 音效：最后四条自制品换成素材包采样（batch 16）

## 一句话结论

`world_facility_hum` / `lappland_burst` / `lappland_burst_end` / `swing` 这 4 条
此前是 `gen_bgm.py` 用代码合成的，现在全部换成素材包里的真实采样，只做工程处理
（裁剪 / 滤波 / 定值 RMS / 循环交叉淡化），**不再合成任何波形**。文件名不变，
`main.gd` 的 `SFX_PATHS`、`run_audio_1_2.gd` 的 `SFX_PATHS_1_2`、`entity_feedback.gd`
的策略表都不用改。

| 仓库文件 | 采样来源 | 处理 | 时长 | RMS | 谱质心 |
| --- | --- | --- | --- | --- | --- |
| `swing.ogg` | SpritePilot `combat/sword-swing` | 取 0.12–0.28 s 的挥击段，HP 45 / LP 6 k | 0.18 s | −18.6 dB | 728 Hz |
| `lappland_burst.ogg` | Kenney Impact `impactMining_000` | 截 0.55 s，HP 45 / LP 5.2 k | 0.56 s | −14.5 dB | 118 Hz |
| `lappland_burst_end.ogg` | Kenney Impact `impactMetal_medium_003` | 原长 0.26 s，HP 140 / LP 3.2 k | 0.27 s | −18.2 dB | 1148 Hz |
| `world_facility_hum.ogg` | SpritePilot `ambient/city-night` | 13.2 s 整段，HP 38 / LP 400，尾部 0.25 s 与头交叉淡化 | 12.97 s | −18.1 dB | 173 Hz |

## 为什么这么挑

- **挥砍**不能再选 Kenney `knifeSlice`（质心 3883 Hz）或旧索引里的 `swing`
  （5190 Hz）——那正是「一直在刺」的来源。SpritePilot 的 `sword-swing` 本身就是
  暗音色（质心 460 Hz），裁到能量最集中的 0.12–0.28 s 就得到一记干净的刃风。
- **刃爆**要「重而不尖」，`impactMining_000` 是 0.95 s 的低频镐击（质心 319 Hz），
  截 0.55 s 正好是拉普兰德爆发的时长，尾音自然衰减，不需要额外合成冲击层。
- **收刃**用 `impactMetal_medium_003` 的金属余鸣（0.26 s、质心 859 Hz），
  天然就是「刃收回鞘」的尾音；比拿亮刃声硬压下来更自然。
- **设施底噪**必须是长循环且没有明显事件：`city-night` 是 13.2 s 的夜晚城市环境，
  压到 400 Hz 以下后只剩低频运转感，比原来 8 s 的合成嗡鸣更像"设施在运转"；
  长度变了没有影响（`loop=true`，运行时按流长度循环，淡入淡出由
  `systems/loop_ambience_1_2.gd` 负责）。

## 素材许可

| 素材包 | 许可 | 署名 | 出处 |
| --- | --- | --- | --- |
| Kenney — Impact Sounds | CC0 1.0 | 无 | <https://kenney.nl/assets/impact-sounds> |
| SpritePilot — Sound Effects | CC0 1.0 | 无（建议留链接） | <https://spritepilot.com/free-game-assets/sound-effects> |

两份 `LICENSE.txt` 都在素材包目录里，原文分别是
"CC0 1.0 Universal (public domain dedication)"（SpritePilot）与 Kenney 标准 CC0 声明。
这两个包本来就在项目的素材库里，不是新引入的来源。

## 复现

```bash
python3 tools/audio_1_2/pack_sfx.py --src /path/to/audio_packs   # 重制
python3 tools/audio_1_2/pack_sfx.py --check                      # 时长/RMS/质心断言
python3 tools/audio_1_2/pack_sfx.py --sha                        # 打印仓库哈希
```

`--check` 的判定是每条的「时长窗口 + RMS ±2 dB + 质心上限」，
输出 `PACK SFX CHECK PASS` 才算过。`gen_bgm.py` 已整份删除——四个合成器
（hum / 刃爆 / 收刃 / 挥砍）全部没有调用方了，留着只会被误运行。

## 已知限制 / 待人耳确认

- 这四条现在都是**真实采样**，但它们仍然是「被处理过的素材」：滤波会削掉一部分
  质感，尤其挥砍的 0.18 s 比较短，手感是否够"利"要实机听。
- `city-night` 里偶尔能听到远处的城市事件（车流/人声），压到 −18 dB、400 Hz 以下
  后基本只剩低频，但**在极安静的环境里戴耳机可能仍能听出来**；若不能接受，
  换 `ambient/dungeon`（更纯的低频，但几乎无变化，容易显得死板）。
- 音效的整体混音（−9 dB 播放、8 个池位）没有动，本轮只换素材。
