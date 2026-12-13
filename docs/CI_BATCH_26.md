# batch 26 收尾：CI 与构建记录

对应提交：`5128439`（文档统一 + 运行时审计 + 真机标准）。
本文记录该轮在远端跑出的门禁结论与 Android Debug APK 出处。

## 1. 本轮变更

| 类别 | 内容 |
|---|---|
| 代码清理 | 删除 batch 26 遗留的 `AMBIENT_PATHS` / `ambient_profile()` / `resolve_bgm()` 的 `ambient*` 字段 |
| 门禁修正 | `tests/audio_spectrum_audit.py` 的配置切片改到 `const BGM_KEYS`（原切片依赖已删除的 `AMBIENT_PATHS`） |
| 测试口径 | `tests/audio_1_2_regression.gd` 移除对已删配置的校验 |
| 文档 | `VERSION.md` 重写为唯一口径；CHECKLIST / DEV 报告 / README / TEST_REPORT 改为引用；新增运行时审计与 P21–P24 真机项 |

## 2. 本地证据（提交前）

| 项 | 结果 |
|---|---|
| Godot 全量 | 83/83 PASS |
| Python 审计 | source / regression 153/153 / gdscript_sanity 168 文件 / upgrade / asset_integrity 15 项 / audio_spectrum 全部 PASS |

## 3. 远端门禁

| 工作流 | 结论 |
|---|---|
| `PixelSurvivor Godot validation` | 见本提交触发的运行；同一次运行产出 `PixelSurvivor-1.2-Android-debug` |
| `Audio spectrum 1.2 gate` | 由 `tests/audio_spectrum_audit.py` 变更触发 |

> APK 必须从**本提交之后**的运行下载；更早的包仍带旧 BGM 与常驻底噪，不能用于音频验收。
