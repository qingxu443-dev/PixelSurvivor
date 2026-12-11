# Android 导出

`export_presets.cfg` 已经在仓库里，预设名 `Android`。它把"能预设的都预设好"，剩下的两件（导出模板、签名密钥）必须在有 Android SDK 的机器上做，且密钥不能进仓库。

## 仓库里已经定下的

| 项 | 值 | 理由 |
|---|---|---|
| `package/unique_name` | `com.qingxu443.pixelsurvivor` | 上架后不能改，改了就变成另一个应用 |
| `version/name` / `version/code` | `1.0` / `1` | `code` 每次发布必须递增 |
| `architectures/arm64-v8a` | 开启 | 只留 64 位；`armeabi-v7a` 关掉可以把包体减半 |
| `permissions/vibrate` | 开启 | `hurt_player()` 里有 `Input.vibrate_handheld(45)`，不给权限就是静默失败 |
| `screen/immersive_mode` | 开启 | 全屏，和 `_safe_area_rect()` 的刘海/手势区避让配套 |
| `gradle_build/use_gradle_build` | 关闭 | 先用预编译模板出包；要加插件时才需要 Gradle |
| 导出路径 | `build/PixelSurvivor.apk` | `build/` 在 `.gitignore` 里 |

屏幕方向不在这里，来自 `project.godot` 的 `display/window/handheld/orientation=4`（sensor landscape）。

图标字段留空，导出会用 Godot 默认图标。上架前要补 192×192 的主图标和 432×432 的自适应前景/背景，否则商店页面会显示引擎图标。

## 已验证到哪一步

在没有模板和 SDK 的环境里执行：

```bash
godot --headless --path . --export-debug Android /tmp/pv_test.apk
```

Godot 读到了预设 `Android` 并开始导出，随后只报三件事：`android_debug.apk` / `android_release.apk` 模板不存在、`platform-tools` 缺失、`build-tools` 缺失。也就是说预设本身语法与键名是有效的，缺的是环境。**这不等于导出成功，也不等于装到手机能跑。**

### 1.1 复验（2026-12-11）

用本地 **Godot 4.7.2.stable** 重跑同一命令，预设被正常读取、资源扫描完成，最终报四个缺口后退出，`build/` 无 APK 产物：

```
No export template found at .../export_templates/4.7.2.stable/android_debug.apk
No export template found at .../export_templates/4.7.2.stable/android_release.apk
Invalid Android SDK path in Editor Settings. Missing 'platform-tools' directory!
Invalid Android SDK path in Editor Settings. Missing 'build-tools' directory!
ERROR: Project export for preset "Android" failed.
```

结论与之前一致：**预设有效，环境缺三样（4.7.2 导出模板、SDK platform-tools、SDK build-tools）；沙箱内无法产出 APK，Android 实机验收仍未完成。** 版本预设已随 1.1 升到 `version/name=1.1` / `version/code=2`。

## 补环境

1. **导出模板。** 编辑器里 `Editor → Manage Export Templates → Download and Install`，版本必须与你用来导出的 Godot 完全一致（本仓库 CI 与本地自 1.1 起统一为 4.7.2）。装完确认目录存在：
   `~/.local/share/godot/export_templates/<version>/android_debug.apk`、`android_release.apk`。
   1.1 起本地与 CI 统一为 **Godot 4.7.2**，模板目录须为
   `~/.local/share/godot/export_templates/4.7.2.stable/`。

2. **Android SDK。** 需要 `platform-tools`（adb）与 `build-tools`（apksigner）。在 `Editor → Editor Settings → Export → Android` 里填 SDK 路径。Android Studio 的默认位置即可。

3. **JDK 17。** Gradle 构建才需要；预编译模板导出不需要。

## 签名（不进仓库）

```bash
keytool -genkeypair -v \
  -keystore ~/keystores/pixelsurvivor-release.jks \
  -alias pixelsurvivor \
  -keyalg RSA -keysize 2048 -validity 10000
```

在 `Editor → Project → Export → Android → Keystore` 里填路径、别名和密码，只保存在本机编辑器设置里。`export_presets.cfg` 的 `keystore/*` 字段保持空，`package/signed=true` 让 Godot 用上面配的密钥签名。

**不要**把 `.jks`、密码或包含密码的 `export_presets.cfg` 提交上来。丢了 keystore 就无法给已安装的应用发更新，只能换包名重新上架。

## 出包

```bash
mkdir -p build
godot --headless --path . --export-release Android build/PixelSurvivor.apk
```

`--export-debug` 出的是调试包，会带 `debug` 标记、允许调试器接入，不要分发。

APK 换成 AAB（Google Play 要求）：

```bash
godot --headless --path . --export-release Android build/PixelSurvivor.aab
```

## 装到手机后必须看的

这些是 headless 测不到、也只能在真机上确认的：

- **安全区。** 刘海屏、挖孔屏、手势条下，顶部血条和暂停按钮是否被遮。`_safe_area_rect()` 只在 `DisplayServer.get_display_safe_area()` 返回有效值时才收缩，模拟器上经常返回全屏。
- **竖屏/横屏切换。** 预设是 sensor landscape，但用户可能锁竖屏；确认旋转后布局不炸。
- **后台与恢复。** 切后台再回来，`_process` 是否继续推进时间、音效是否恢复、是否丢存档。局内进度本来就不存盘，但 `profile.json` 的写入不能被中断。
- **触控。** 虚拟摇杆、自动瞄准、暂停、设施按钮的命中区是否与视觉一致（`interactive_regression` 只验了矩形不重叠，没验手指宽度）。
- **存储失败。** 存储写满或只读时，档案保存失败应降级为只读提示，而不是崩溃。
- **长局。** 连续 30 分钟后 `MEMORY_STATIC` 与实际帧率，对照 [LONG_SESSION_BASELINE.md](LONG_SESSION_BASELINE.md) 的 PC 数据。
- **振动。** 受击时是否真的震；没开权限的话是静默的。
