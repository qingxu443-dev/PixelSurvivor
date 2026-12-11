# 最终验收记录

Last updated: 2026-12-11

本文按既定 7 项标准判断 PixelSurvivor 1.1 是否正式完成。只记录已核实的仓库、CI、构建与用户反馈证据；headless/CI 成功不代替真实设备验收。

## 验收标准与逐项判定

| # | 验收条件 | 判定 | 证据 / 缺口 |
|---|---|---|---|
| 1 | 源码：1.1 预案要求全部实现 | ✅ 达成 | 音频统一、全局暖金 UI、素材与授权、角色平衡、七角色动画、42 条分支文案与纸面升级修复均已落地；见 [V1_1_PROGRESS-vs-PLAN.md](V1_1_PROGRESS-vs-PLAN.md) 与 [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md)。 |
| 2 | 自动化测试：关键测试全部通过 | ✅ 达成 | 本地 27 套件 / 2535 断言全过；远程 [CI #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 在测试源码 commit `b6f5240` 上运行 27 个 Godot 套件、主题审计探针和 5 项静态审计，Godot job 38/38 成功。 |
| 3 | 文档：版本信息和证据一致 | ✅ 达成 | README、TEST_REPORT、VERSION、IMPLEMENTATION_STATUS、RELEASE_BLOCKERS、Android 导出与验收文档均已同步；版本号 1.1/code 2、Godot 4.7.2、分支状态和 CI 证据一致。 |
| 4 | Android 构建：成功生成可安装 APK | ✅ 达成（debug） | CI Android job 14/14 成功；Godot 导出完成，`apksigner` 验证通过，`apkanalyzer` 核对包名 `com.qingxu443.pixelsurvivor`、version code 2、version name 1.1。Artifact：[下载 Android debug APK](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)。SHA-256：`7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`。此包由 CI 临时 debug keystore 签名，仅用于测试，不是长期 release 签名包。 |
| 5 | Android 真机运行：安装、启动、操作正常 | ✅ 达成（用户反馈） | 用户于 2026-12-11 反馈已进行实机测试且“都很正常”。设备型号、Android 版本及逐项量化记录未提供，因此保留为用户反馈证据，不补造设备参数或性能数据。详见 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md)。 |
| 6 | 稳定性：长局运行无严重问题 | ⚠️ 部分达成 | headless 30/60 分钟无限局探针通过并修复两处真实问题，见 [LONG_SESSION_BASELINE.md](LONG_SESSION_BASELINE.md)。用户反馈实机测试整体正常，但未单独提供连续 30 分钟长局时长、帧率、内存或热降频数据；真机性能曲线仍未量化。 |
| 7 | 回归测试：修复后再次通过 | ✅ 达成 | 新增 ETC2/ASTC 移动端纹理设置、修复技能预览百分号格式错误后，完整 27 套件 CI 与 Android 构建均成功；最新验证见 [CI #48709895516](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709895516)。 |

## 总判定

| 项 | 结果 |
|---|---|
| 达成 | 源码（1）、自动化测试（2）、文档一致性（3）、Android debug APK 构建（4）、Android 真机基本验收（5）、回归测试（7） |
| 部分达成 | 稳定性（6）：headless 长局通过，实机反馈正常，但缺少可复核的长局性能数据 |

**结论：Android 真机安装、启动与基本操作验收已根据用户反馈通过。PixelSurvivor 1.1 的核心功能、自动化测试、Android debug 构建和基本实机验收均已达成；稳定性仍缺少量化的真机长局记录。若项目目标是内部测试/体验版，可视为候选完成；若要正式发布，仍需补齐长局性能记录并准备正式 release keystore。**

## 下一步

1. 如尚未单独完成，补做连续至少 30 分钟的真机长局，记录是否崩溃、持续掉帧、内存增长或异常发热。
2. 若目标是公开发布或长期覆盖更新，由项目所有者安全生成并备份正式 release keystore；CI 的临时 debug key 不能用于正式更新签名。
3. 不要把正式 keystore 私钥提交到 GitHub，也不要把私钥或密码发送到聊天窗口。

## 口径

- 用户反馈“实机测试都很正常”作为真机基本验收通过的证据。
- 未提供的设备型号、Android 版本、具体帧率与内存数据不作推断。
- “debug APK 构建成功”与“正式 release 签名包准备完成”是两件事。
