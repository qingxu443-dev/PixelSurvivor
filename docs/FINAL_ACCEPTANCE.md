# 最终验收记录

Last updated: 2026-12-11

本文按既定验收标准逐项判定 1.1 是否"正式完成"。判定基于可核实证据；
无证据一律记为未达成，不以 headless 通过代替真机通过。
版本信息以 [VERSION.md](VERSION.md) 为准，测试证据以 [TEST_REPORT.md](../TEST_REPORT.md) 为准。

## 验收标准与逐项判定

| # | 验收条件 | 正式完成要求 | 判定 | 证据 / 缺口 |
|---|---|---|---|---|
| 1 | 源码 | 1.1 预案要求全部实现 | ✅ 达成 | 音频统一/UI 暖金主题/素材接入/角色平衡/七角色动画/文本单一源与纸面升级修复均已落地；逐项见 [V1_1_PROGRESS-vs-PLAN.md](V1_1_PROGRESS-vs-PLAN.md)、[IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md)。导出预设与版本字段亦已就位。 |
| 2 | 自动化测试 | 关键测试全部通过 | ✅ 达成 | 本地 27 套件 / 2535 断言全过；远程 CI 门禁 28/28 步骤 success（[#325](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48704425032) / [#326](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48705543027) / [#327](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48706264379)）。覆盖 17 套件 + 主题审计探针 + 5 静态审计；明细见 [TEST_REPORT.md](../TEST_REPORT.md)。 |
| 3 | 文档 | 版本信息和证据一致 | ✅ 达成 | 本次同步后：`VERSION.md` 为唯一版本源，README / TEST_REPORT / V1_1_PROGRESS / IMPLEMENTATION_STATUS / RELEASE_BLOCKERS 的引擎版本统一为 4.7.2、HEAD 用 commit SHA、CI 结论指向 #325–#327。旧"4.4.1 / main 与 dev/1.0 一致 / CI 未全绿"等表述已全部纠正。 |
| 4 | Android 构建 | 成功生成 APK | ❌ **未达成** | 2026-12-11 用本地 4.7.2 复验导出：预设有效，但缺 4.7.2 导出模板（`android_debug.apk`/`android_release.apk`）、SDK `platform-tools`、`build-tools`，导出失败，`build/` 无 APK。无签名配置。见 [ANDROID_EXPORT.md](ANDROID_EXPORT.md)。 |
| 5 | 真机运行 | 安装、启动、操作正常 | ❌ **未达成** | 无 APK 产物、无设备；安装、启动、触控、音频、完整流程均未验收。清单模板见 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md)，尚未回填任何实机记录。 |
| 6 | 稳定性 | 长局运行无严重问题 | ⚠️ **部分达成** | headless 层：30/60 分钟无限局探针跑完游戏时钟并逐分钟采样，修复了 2 个真实问题（fx 超 48 上限、30 分钟未拾取宝箱累积 1557 个全量逐帧绘制），修复后 30 分钟运行落在所有上限内，见 [LONG_SESSION_BASELINE.md](LONG_SESSION_BASELINE.md)。但真机帧率、`_draw` 成本、热降频、15–30 分钟压力曲线手感未验证——不能判为完全达成。 |
| 7 | 回归测试 | 修复后再次通过 | ✅ **达成** | 每次修复后 CI 均重跑并全绿：门禁对齐后 #325 首绿、导入误报修复后 #326 复跑、严格错误过滤与文档更新后 #327 复跑，三次连续 `success`；本地对每次修复也重跑了对应回归（音频/平衡/主题/动画等）。

## 总判定

| 项 | 结果 |
|---|---|
| 达成 | 源码（1）、自动化测试（2）、文档一致性（3）、回归测试（7） |
| 部分达成 | 稳定性（6）：仅 headless 长局通过，真机未验 |
| 未达成 | Android 构建（4）、真机运行（5） |

**结论：1.1 尚未"正式完成"。**

7 项标准中 4 项达成、1 项部分达成、2 项未达成。阻塞项是第 4、5 项——
没有可安装 APK，也没有真机安装/启动/操作记录。按既定标准，这两项不满足即不得标记正式完成。
当前可准确描述为：**源码恢复完成、静态审计通过、headless 全绿、文档与证据一致，但未 Android 出包、未经真机验收、不可发布。**

## 解除阻塞的路径

要转为"正式完成"，需按 [RELEASE_BLOCKERS.md](RELEASE_BLOCKERS.md) 补齐：

1. 安装 Godot 4.7.2 Android 导出模板 + Android SDK `platform-tools` / `build-tools`（见 [ANDROID_EXPORT.md](ANDROID_EXPORT.md)）。
2. 配置签名（包名 `com.qingxu443.pixelsurvivor` 已定，密钥不进仓库）。
3. 成功导出可安装 APK（`build/PixelSurvivor.apk`），产出构建记录。
4. 在真机回填 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md)：安装、启动、触控、音频、安全区、后台恢复、长局帧率、完整流程。
5. 真机长局确认无严重问题后，重跑全套回归（对应第 7 项）并保持 CI 全绿。

## 与此前口径的关系

- 本文取代 `V1_1_PROGRESS-vs-PLAN.md` 末尾"完成判定"段的结论性表述（该段保留为对照过程记录，判定以本文为准）。
- "自动化测试本地全绿"与"CI 全绿"是第 2 项的两类证据，不互相替代；CI 覆盖范围见 [TEST_REPORT.md](../TEST_REPORT.md) 的"执行环境"。
