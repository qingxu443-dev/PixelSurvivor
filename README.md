# PixelSurvivor 0.9 — 重建开发版

Godot 4 mobile roguelite survival game.

## 0.9 源码恢复快照

完整恢复工程已入库：[`artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz`](artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz)

- 格式：XZ 压缩 TAR
- SHA-256：`1a5393659183d653fae75b28700376ee740c20f33258569e3319ea92949d586c`
- 内容：完整 Godot 工程源码、存档/纪录系统、0.9 内容目录、测试脚本和审计文档。
- 解压：`tar -xJf PixelSurvivor_0.9_source_snapshot.tar.xz`

这是可恢复源码快照，不是 Android 发布包。Godot 引擎解析、主场景运行、Android 导出和真机测试仍需实际引擎环境完成。

## 当前分支

- `main`：稳定基线与已验收成果。
- `dev/0.9`：0.9 开发分支。
- 每个后续功能模块应直接修改并提交对应源码文件，不以压缩包或进度文档替代源码提交。
- 最终只生成一个完整交付 ZIP，不频繁生成中间包。

## 0.9 验证边界

静态审计包括内容库存、回归断言和 GDScript 词法/缩进检查。静态检查不等同于 Godot 引擎解析或实际运行。
