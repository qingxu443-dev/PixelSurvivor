# Android 导出与 CI 构建

Last updated: 2026-12-11

## 当前配置

| 项 | 值 |
|---|---|
| Godot | 4.7.2.stable（必须与导出模板完全匹配） |
| Android 预设 | `Android` |
| 包名 | `com.qingxu443.pixelsurvivor` |
| 版本 | `1.1` / version code `2` |
| 架构 | ARM64（`arm64-v8a`） |
| 导出路径 | 本地 `build/PixelSurvivor.apk`；CI `build/PixelSurvivor-debug.apk` |
| 屏幕方向 | sensor landscape |
| 预设签名 | 开启；调试构建使用临时 debug keystore |

项目已启用 `rendering/textures/vram_compression/import_etc2_astc=true`，这是 Android 导出要求的 ETC2/ASTC 移动端纹理导入设置。开启后 Godot 会重新导入移动端纹理变体，CI 的首次导入会因此耗时更长。

## CI Android 构建

`.github/workflows/godot-validation.yml` 在 Godot 自动化测试通过后执行独立的 `android-debug-export` job：

1. 安装 Godot 4.7.2、Temurin JDK 17 和 Android SDK（platform-tools、Build Tools 36.1.0、Android 36）。
2. 下载官方 Godot 4.7.2 export templates TPZ，并校验 SHA-256；缓存解压后的 Android 模板，后续运行复用缓存。
3. 只在 CI runner 临时生成 Android debug keystore，密码仅存在于该 job 进程环境，不写入仓库。
4. 导入项目并执行 `godot --headless --export-debug Android`。
5. 使用 `apksigner` 验证 APK 签名，使用 `apkanalyzer` 检查包名、version code 和 version name，并生成 SHA-256。
6. 上传 Actions artifact：`PixelSurvivor-1.1-Android-debug`，保留 30 天。

官方模板下载：
[Godot 4.7.2 stable export templates](https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)

预期模板 SHA-256：
`f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011`

**最新构建已成功：** [GitHub Actions #48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 在测试源码 commit `b6f5240` 上 Godot job 38/38、Android job 14/14 均成功。APK artifact：[PixelSurvivor-1.1-Android-debug](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)，SHA-256：`7ae61dff068f12ea5d8273b4d7d7d9006bfeeccb360424caf2aa7eee88a750b7`，保留至 2027-01-10。

## 调试包与正式发布包的区别

- CI 生成的是可安装的 **debug APK**，由临时 debug keystore 签名，目的在于设备安装、功能和性能验收。
- 临时 debug keystore 每次运行可能不同。它不能作为正式更新签名身份，也不能保证覆盖安装已有的同包名版本。
- 正式发布必须由项目所有者生成并妥善备份 release keystore，再通过 GitHub Actions Secrets 或本地安全环境注入。密钥文件、密码、含密码的导出预设都不得提交到 Git。
- 当前没有项目长期 release keystore，因此本次 CI 不会生成 release APK/AAB，也不会声称已经具备商店发布条件。

## 本地导出环境

需要：
- Godot 4.7.2 对应的 Android export templates；
- Android SDK，至少包含 `platform-tools` 和 `build-tools`；
- JDK 17；
- Android debug keystore（本地测试可用默认调试密钥）。

Godot Editor Settings 中设置：
- Export → Android → Android SDK Path；
- Export → Android → Java SDK Path；
- Export → Android → Debug Keystore。

安装模板目录（Linux）：
`~/.local/share/godot/export_templates/4.7.2.stable/`

命令行调试导出：
```bash
mkdir -p build
godot --headless --path . --export-debug Android build/PixelSurvivor-debug.apk
```

导出后验证：
```bash
$ANDROID_HOME/build-tools/36.1.0/apksigner verify --verbose build/PixelSurvivor-debug.apk
apkanalyzer manifest application-id build/PixelSurvivor-debug.apk
apkanalyzer manifest version-code build/PixelSurvivor-debug.apk
apkanalyzer manifest version-name build/PixelSurvivor-debug.apk
sha256sum build/PixelSurvivor-debug.apk
```

## 正式签名密钥

正式发布前由项目所有者在可信设备上生成 release keystore。密钥和密码不得发给聊天窗口、不得写入仓库、不得放进普通 CI 日志。建议通过仓库 Secrets 注入到受保护的 release workflow，并单独备份 keystore 与恢复说明。

## 真机验收前仍需完成

APK artifact 已生成。下载并安装到 Android 设备。debug 包若与设备上同包名但不同签名密钥的版本冲突，需要先备份存档再卸载旧版本；卸载会清除该应用本地数据。

实机项目与记录模板见 [ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md)。CI 出包不能代替设备安装、触控、音频、安全区和长局测试。
