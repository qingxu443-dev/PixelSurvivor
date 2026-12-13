# batch 26 收尾：运行时审计与文档统一

审计对象：`dev/1.2` @ `2e000b8`（batch 26 音频修复落地后）。
目的：确认 batch 25/26 之后没有留下“改了一半”的运行时问题，并把 1.2 的版本口径收成一套。

## 1. 代码侧审计结论

| # | 检查 | 做法 | 结论 |
|---|---|---|---|
| A26-01 | 删除常驻底噪后的残留引用 | 全仓 `grep _ambient / _start_ambient / _stop_ambient / AmbientLoop / _sync_pause`（排除审计脚本） | 零命中 |
| A26-02 | 失效的底噪配置 | `run_audio_1_2.gd` 的 `AMBIENT_PATHS`、`ambient_profile()`、`resolve_bgm()` 里的 `ambient*` 字段已无调用方 | **已删除**（含 7 张地图表与默认回退），避免后续误接 |
| A26-03 | 共享音效流被置循环 | `main.gd::_setup_ambience()` | 已改为先 `duplicate()` 再 `loop=true`；`audio_spectrum_audit.py` 静态卡住这一行 |
| A26-04 | 挑战 BGM 移调 | 11 条 `BGM_PROFILES` | pitch 全为 1.0；`_play_profile` clamp 0.99–1.01 |
| A26-05 | 频谱门禁自身 | 删除 `AMBIENT_PATHS` 后，审计脚本仍按该字符串切片 | **发现并修复**：切到 `const BGM_KEYS`；否则 CI 会 `ValueError` 直接红 |
| A26-06 | 测试口径同步 | `tests/audio_1_2_regression.gd` 仍校验环保噪文件存在 | 改为注释说明（hum 时长窗由 `sfx_len` 继续守着） |

其余运行时面（冷却、索敌、死亡判定、撤离幂等、存档往返）由 batch 25 的三套件覆盖，本轮全量复跑未见回归。

## 2. 本地验证

| 项 | 结果 |
|---|---|
| Godot 全量套件 | **83/83 PASS** |
| `source_audit` | PASS |
| `regression_audit` | 153/153 PASS |
| `gdscript_sanity` | PASS（168 文件） |
| `upgrade_audit` | PASS |
| `asset_integrity_audit` | 15 项 PASS |
| `audio_spectrum_audit` | PASS（五首 BGM >8 kHz 全 0.00%，谱心 95–219 Hz） |

## 3. 文档统一

此前 1.2 的门禁数字散落在 VERSION / CHECKLIST / DEV 报告 / 音频文档里，同时存在
“68 脚本 + 5 审计”“83 套件”“51/51”“66 个”等不同说法。本轮收敛为：

- `docs/VERSION.md` 重写为**唯一口径**：版本 1.2/code 3、`dev/1.2`、本地 83 套件、
  主门禁 62 套件 + 5 项静态审计、专项门禁逐项列表、最新 CI 结论、验收状态与阻塞项；
  1.1 降为“已发布基线（历史）”。
- `docs/CHECKLIST_1_2_STATUS.md`：P0-01 的自动化证据改为 #427 / 频谱门禁 #2，不再写旧 run 号。
- `docs/DEV_1_2_DELIVERY_REPORT.md`：顶部加“口径更新”，明确本文数字为批次快照，版本数字只看 VERSION。
- `README.md` / `TEST_REPORT.md`：顶部各加一行指引，声明自身是 1.1 基线。
- `docs/ANDROID_ACCEPTANCE_1_2_R9.md`：构建信息改为 batch 26 的 #427；新增 P21–P24。

## 4. 真机验收新增项（摘要）

| 组 | 覆盖 |
|---|---|
| P21 音频（8 项） | 主菜单/生存/撤离/11 挑战逐关/拉普兰德技能/切后台/开关/扬声器与耳机；明确“高频电子音”的判定口径 |
| P22 新角色音效（5 项） | 佩施塔形态切换、诱饵印记、终局遗恨召回、拉普兰德集火觉醒、新敌人与 Boss |
| P23 召唤物显示回归（3 项） | 独立渲染、三形态外观、高密度同屏 |
| P24 音频并发与性能（3 项） | 同帧大量音效、30 分钟长局、低电量降频 |

## 5. 仍未完成（不写代码能解决）

Android 真机安装与逐项记录、实机平衡（`BALANCE_VERIFIED=false`）、Release 签名 Secrets。
