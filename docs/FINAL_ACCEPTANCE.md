# 最终验收记录

Last updated: 2026-12-11

本文按既定 7 项标准判断 PixelSurvivor 1.1 是否正式完成。只记录已核实的仓库、CI 与构建证据；headless/CI 成功不代替真实设备验收。

## 验收标准与逐项判定

| # | 验收条件 | 判定 | 证据 / 缺口 |
|---|---|---|---|
| 1 | 源码：1.1 预案要求全部实现 | ✅ 达成 | 音频统一、全局暖金 UI、素材与授权、角色平衡、七角色动画、42 条分支文案与纸面升级修复均已落地；见 [V1_1_PROGRESS-vs-PLAN.md](V1_1_PROGRESS-vs-PLAN.md) 与 [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md)。 |
| 2 | 自动化测试：关键测试全部通过 | ✅ 达成 | 本地 27 套件 / 2535 断言全过；远程 [CI #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 在测试源码 commit `b6f5240` 上运行 27 个 Godot 套件、主题审计探针和 5 项静态审计，Godot job 38/38 成功。 |
| 3 | 文档：版本信息和证据一致 | ✅ 达成 | 本次同步 README、TEST_REPORT、VERSION、IMPLEMENTATION_STATUS、RELEASE_BLOCKERS、Android 导出与验收文档；版本号 1.1/code 2、Godot 4.7.2、分支状态和最新 CI 证据统一。 |
| 4 | Android 构建：成功生成可安装 APK | ✅ 达成（debug） | CI Android job 14/14 成功；Godot 导出完成，`apksigner` 验证通过，`apkanalyzer` 核对包名 `com.qingxu443.pixelsurvivor`、version code 2、version name 1.1。Artifact：[下载 Android debug APK](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)。SHA-256：`7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`。此包由 CI 临时 debug keystore 签名，仅用于测试，不是长期 release 签名包。 |
| 5 | Android 真机运行：安装、启动、操作正常 | ❌ 未达成 | APK 已生成，但尚无真实设备安装、启动、触控、音频、安全区、后台恢复与完整流程记录；待回填 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md)。 |
| 6 | 稳定性：长局运行无严重问题 | ⚠️ 部分达成 | headless 30/60 分钟无限局探针通过并修复两处真实问题，见 [LONG_SESSION_BASELINE.md](LONG_SESSION_BASELINE.md)。真机帧率、绘制成本、热降频与 15–30 分钟压力曲线仍未验证。 |
| 7 | 回归测试：修复后再次通过 | ✅ 达成 | 新增 ETC2/ASTC 移动端纹理设置、修复技能预览百分号格式错误后，最新 #48709231668 全套 27 套件与 Android 构建均成功。 |

## 总判定

| 项 | 结果 |
|---|---|
| 达成 | 源码（1）、自动化测试（2）、文档一致性（3）、Android debug APK 构建（4）、回归测试（7） |
| 部分达成 | 稳定性（6）：headless 长局通过，真机性能未验 |
| 未达成 | Android 真机运行（5） |

**结论：PixelSurvivor 1.1 仍未正式完成，但已从“没有 Android 包”推进到“可下载、可安装的 Android debug APK，等待真机验收”。**

现在剩余的核心工作不是补 SDK 或导出模板，而是把 APK 安装到真实 Android 设备，完成触控、显示比例、安全区、音频、后台恢复、完整流程和至少 30 分钟长局测试。若测试发现问题，修复后再重跑 CI。

## 下一步

1. 从 [GitHub Actions #48709231668 的 Artifacts](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) 下载 `PixelSurvivor-1.1-Android-debug`，解压得到 APK 与 SHA-256 校验文件。
2. 在 Android 设备安装。若已有同包名但由不同签名密钥安装的版本，需先备份存档再卸载旧版；卸载会清除应用数据。
3. 按 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md) 回填设备型号、Android 版本、APK SHA-256，并逐项测试安装启动、触控、音频、安全区、后台恢复、完整流程和 30 分钟长局。
4. 若目标是公开发布或长期覆盖更新，再由项目所有者安全生成并备份正式 release keystore；CI 的临时 debug key 不能用于正式更新签名。
5. 修复实机发现的问题后，重新跑 27 套件 CI 与 Android 导出，保持所有 job 全绿。

## 口径

- “Android debug APK 构建成功”不等于“真实设备验收通过”。
- 临时 debug keystore 只为当前测试包签名；后续运行可能使用不同密钥，覆盖安装可能要求卸载旧包。
- 正式 release keystore 不得提交到 GitHub，也不要把私钥或密码发送到聊天窗口。
