# Android 实机验收清单（1.1）

状态：**可安装 debug APK 已生成；真实设备验收尚未执行。**

最新 CI：[GitHub Actions #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668)，Godot job 38/38、Android debug export job 14/14 全部成功。

APK artifact：[PixelSurvivor-1.1-Android-debug](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)（保留至 2027-01-10）。

已核验：
- [x] Godot 4.7.2 Android export templates、Android SDK 与 JDK 17 配置成功
- [x] APK 导出成功
- [x] `apksigner` 签名验证通过（v2/v3）
- [x] `apkanalyzer` 核验包名、version code 和 version name

设备侧待执行：
- [ ] 下载 artifact 并解压 APK 与 SHA-256 校验文件
- [ ] 本地重新计算 SHA-256，与下表核对
- [ ] 在 Android 设备安装并冷启动
- [ ] 回填设备信息与下方验收项

## 构建产物信息

| 项 | 值 |
|---|---|
| 包名 | `com.qingxu443.pixelsurvivor` |
| 测试版本 | 1.1 |
| version/code | 2 |
| Godot | 4.7.2.stable |
| 测试源码 commit | `b6f5240` |
| APK SHA-256 | `7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7` |
| 签名 | CI 临时 debug keystore（不是正式 release key） |
| Artifact | [下载 Android debug APK](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) |

## 设备与测试记录（待回填）

| 项 | 值 |
|---|---|
| 设备型号 | ____ |
| Android 版本 | ____ |
| 屏幕尺寸/比例 | ____ |
| 测试日期 | ____ |
| 测试人 | ____ |

## 验收项

| # | 项目 | 步骤 | 通过标准 | 结果 |
|---|---|---|---|---|
| 1 | 安装启动 | 安装 APK，冷启动 | 正常安装、启动到主菜单，无崩溃/白屏 | ☐ |
| 2 | 屏幕比例 | 常见比例 + 刘海/挖孔 | 血条、暂停按钮不被安全区遮挡 | ☐ |
| 3 | 横竖屏 | 旋转设备 | 布局稳定，sensor landscape 生效 | ☐ |
| 4 | 触控区 | 摇杆、瞄准、暂停、设施按钮 | 命中区与视觉一致，手指可点，无重叠误触 | ☐ |
| 5 | 滚动与返回 | 图鉴长列表、设置页 | 滚动顺滑，每个子页返回入口可用 | ☐ |
| 6 | 音频延迟/平衡 | 攻击、受击、技能、升级、菜单、BGM | 三音量独立生效，无明显轰鸣/丢音/突变 | ☐ |
| 7 | 后台恢复 | 切后台再回来 | 时间、音频和 profile 存档行为正确 | ☐ |
| 8 | 帧率/卡顿 | 战斗中观察 | 无持续掉帧，特效密集时仍可操作 | ☐ |
| 9 | 长局稳定性 | 连续 30 分钟 | 无内存持续增长、崩溃、异常退出 | ☐ |
| 10 | 完整流程 | 启动→模式→角色→战斗→升级→暂停→结算 | 全流程可走通，状态正确 | ☐ |
| 11 | 振动 | 受击 | 有权限时实际振动，无权限时静默降级 | ☐ |
| 12 | 存储失败 | 写满/只读存储 | 档案保存失败降级为只读提示，不崩溃 | ☐ |

## 问题与复测记录

| 编号 | 描述 | 复现步骤 | 严重度 | 修复 commit | 复测结果 |
|---|---|---|---|---|---|
| — | — | — | — | — | — |

## 注意事项与完成判定

CI 每次构建使用临时 debug keystore。若设备已安装同包名但由不同密钥签名的旧版本，Android 可能拒绝覆盖安装；卸载旧版前先备份存档，卸载会清除应用数据。

本清单未回填完成前，不能声称通过 Android 真机验收。debug APK 仅供测试，不是正式 release 签名包。1.1 正式完成仍要求真实设备完整流程、长局性能与稳定性验收通过。
