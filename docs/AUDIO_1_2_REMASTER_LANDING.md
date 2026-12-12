# 音频重制落地记录（batch 13）

| 项目 | 值 |
| --- | --- |
| 落地提交 | `9245465` — fix(1.2): replace noisy bgm and harsh lappland sfx (batch 13) |
| 落地流水线 | `art-land-1-2` #29（SUCCESS，源提交 `733bb9d`） |
| 补丁 | `https://aka.doubaocdn.com/s/Htp6uPexBv`（batch13.patch，18 个 diff 头） |
| 本地验证 | 68/68 Godot 套件 PASS + 5 项 Python 审计 PASS（重跑于落地前） |
| 音频实测 | 替换后 BGM 谱平坦度 0.002–0.004、谱质心 91–616 Hz；`loudnorm` -14.7 至 -16.1 LUFS；峰电平 0.40–0.48 |

## 入库文件

- `assets/audio/bgm/{combat,extraction,extraction_hold,title}.ogg`（自制替换，哈希见 `AUDIO_1_2_REMASTER.md`）
- `assets/audio/sfx/world_facility_hum.ogg`（自制低频嗡鸣）
- `assets/audio/sfx/lappland_burst.ogg`、`lappland_burst_end.ogg`（新增自制）
- `tools/audio_1_2/gen_bgm.py`（可复现生成器）
- `systems/run_audio_1_2.gd`（刃爆音路径 + 移调收敛 ±1 半音）、`systems/run_audio_director.gd`（环境底噪 -24 dB）
- `tests/audio_1_2_regression.gd`（+3 守门断言）
- 文档：`AUDIO_1_2_REMASTER.md`、`AUDIO_1_2_CHALLENGE_BGM.md`、`ASSET_LICENSES.md`、`ASSET_SOURCES.md`、`CHECKLIST_1_2_STATUS.md`、`VERSION.md`、`DEV_1_2_DELIVERY_REPORT.md` §26

## 口径

频谱与响度只是代理指标，真机首发没听过的不得声称「听感已验收」。
仍需实机确认：手机扬声器响度、循环点听感、暂停/恢复连续性、拉普兰德刃爆是否还需再压低。
