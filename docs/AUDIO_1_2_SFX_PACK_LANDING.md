# 落地记录：四条合成音效换素材包采样（batch 16）

## 入库

| 项 | 值 |
| --- | --- |
| 分支 | `dev/1.2` |
| 工作流提交 | `4189298` `ci(1.2): point art-land to batch 16 sfx patch and bump trigger` |
| 代码提交 | `a17e519` `fix(1.2): swap remaining synth sfx for pack samples (batch 16)` |
| art-land-1-2 | run #32 **SUCCESS**（补丁 16 个 diff 头，含 4 条 OGG 二进制 + 1 个删除 + 1 个新增） |
| 主门禁 godot-validation | run #405 **SUCCESS**（`bbb4c70`，本记录提交触发） |

补丁 CDN：`https://aka.doubaocdn.com/s/rgSiuVgOWa`（209 KB）。

## 这一批改了什么

1. `world_facility_hum.ogg` ← SpritePilot `ambient/city-night`（13.2 s 整段，HP38/LP400，
   尾部 0.25 s 交叉淡化 → 12.97 s 无缝循环）。
2. `lappland_burst.ogg` ← Kenney Impact `impactMining_000`（截 0.55 s，HP45/LP5.2k）。
3. `lappland_burst_end.ogg` ← Kenney Impact `impactMetal_medium_003`（LP3.2k，0.27 s）。
4. `swing.ogg` ← SpritePilot `combat/sword-swing`（取 0.12-0.28 s，HP45/LP6k）。
5. 新增 `tools/audio_1_2/pack_sfx.py`；**删除 `tools/audio_1_2/gen_bgm.py`**
   （四个合成器已无调用方）。仓库里不再有合成音频的生成代码。
6. `tests/audio_1_2_regression.gd` 增加四条时长窗口断言；文档同步
   （新增 [AUDIO_1_2_SFX_PACK.md](AUDIO_1_2_SFX_PACK.md)，改 ASSET_SOURCES /
   ASSET_LICENSES / AUDIO_1_2_SFX_TAME / AUDIO_1_2_BGM_PACK / VERSION /
   CHECKLIST / DEV 报告 §29）。

## 哈希（仓库内文件）

| 文件 | sha256（前 12） | 时长 | RMS | 谱质心 |
| --- | --- | --- | --- | --- |
| `lappland_burst.ogg` | `5e8b776e50c9` | 0.56 s | −14.5 dB | 118 Hz |
| `lappland_burst_end.ogg` | `72b6d61896ae` | 0.27 s | −18.2 dB | 1148 Hz |
| `swing.ogg` | `0933621bbaf9` | 0.18 s | −18.6 dB | 728 Hz |
| `world_facility_hum.ogg` | `45bf93c1dfca` | 12.97 s | −18.1 dB | 173 Hz |

## 验证证据（云主机侧，均真跑）

- `python3 tools/audio_1_2/pack_sfx.py --check` → `PACK SFX CHECK PASS`
- `python3 tools/audio_1_2/tame_sfx.py --check` → `TAME SFX CHECK PASS: 6 files`
- Godot 4.7.2 本地全套 69 套件 PASS（含新增时长窗口断言）

## 需要人来定的事

- 挥砍只有 0.18 s，滤波会削质感，够不够"利"要实机听。
- `city-night` 偶有远处城市事件（车流/人声），压到 −18 dB / 400 Hz 以下基本只剩低频，
  安静环境戴耳机可能还听得出；不能接受就换 SpritePilot `ambient/dungeon`（更纯但更死板）。
- 混音参数（−9 dB 播放、8 个池位）没动，本轮只换素材。
