# 落地记录：BGM 回素材包（batch 15）

## 入库

| 项 | 值 |
| --- | --- |
| 分支 | `dev/1.2` |
| 工作流提交 | `fb3794d` `ci(1.2): point art-land to batch 15 bgm patch and bump trigger` |
| 代码提交 | `72f4583` `fix(1.2): restore pack chiptune bgm from cc0 source (batch 15)` |
| art-land-1-2 | run #31 **SUCCESS**（补丁 16 个 diff 头，含 4 条 OGG 二进制） |
| 主门禁 godot-validation | run #403 **SUCCESS**（`33c3c0d`，本记录提交触发） |

补丁 CDN：`https://aka.doubaocdn.com/s/MwA8mzGu3c`（8.8 MB，16 个文件）。
补丁不含 `.github/workflows/**`；workflow 只由有 workflow 权限的身份改 curl 地址与
commit message，`tools/art_1_2/trigger` 同提交 bump 一次以拉起 art-land。

## 这一批改了什么

1. `assets/audio/bgm/{title,combat,extraction,extraction_hold}.ogg` 换成
   Juhani Junkala《5 Action Chiptunes》（CC0）原曲的新母带；`ending.ogg` 未动。
2. 新增 `tools/audio_1_2/import_bgm.py`（母带+转码+谱学断言，`--src/--check/--sha`）。
3. `tools/audio_1_2/gen_bgm.py` 删除合成 BGM 整段，只保留 4 条自制短音效；
   再运行也不会覆盖真曲（打印「bgm 跳过」）。
4. `systems/run_audio_1_2.gd` 头部口径改为「五条全是 CC0 原曲」。
5. `tests/audio_1_2_regression.gd` 由「≥20 s」改为按原曲时长卡窗口
   （title 10.5-12.5 / combat 70-78 / extraction 69-77 / hold 78-86 / ending 42-47）。
6. 文档：新增 [AUDIO_1_2_BGM_PACK.md](AUDIO_1_2_BGM_PACK.md)，改
   `ASSET_SOURCES.md` / `ASSET_LICENSES.md` / `AUDIO_1_2_CHALLENGE_BGM.md` /
   `AUDIO_1_2_REMASTER.md`（标注 §2/§3 BGM 部分作废）/ `VERSION.md` /
   `CHECKLIST_1_2_STATUS.md` / `DEV_1_2_DELIVERY_REPORT.md` §28。

## 验证证据（云主机侧，均在本机真跑）

- `python3 tools/audio_1_2/import_bgm.py --check` → `BGM PACK CHECK PASS`
  （title 11.30 s/-18.0 dB/302 Hz/0.52；combat 74.25/-17.0/374/0.52；
  extraction 72.80/-17.0/426/0.47；extraction_hold 81.90/-18.0/481/0.48）
- `python3 tools/audio_1_2/tame_sfx.py --check` → `TAME SFX CHECK PASS: 6 files`
- Godot 4.7.2 本地全套 **69/69 PASS**（含新增时长窗口断言）
- `python3 -m` 语法检查全部 `tools/**/*.py` 通过

## 需要人来定的事

- 五首都是 chiptune 音色。母带已压 6 kHz 以上 4 dB、切 14 kHz 以上，
  但**「到底还吵不吵」只能人耳确认**（云主机无声卡）。若仍偏刺，下一步是把
  `SHELF_DB` 从 -4 调到 -6 并再降 1 dB RMS，属于参数调整，不动曲目。
- `title.ogg` 是原包 11.3 s 的标题循环，菜单里会听到循环点；要更长只能拼接原作。
- 若要求把 `world_facility_hum` / `lappland_burst` / `lappland_burst_end` / `swing`
  也换成素材包采样（目前是自制短音效），需要指定候选文件。
