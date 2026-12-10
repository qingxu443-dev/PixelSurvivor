# 0.9 源码快照（历史存档）

> **当前权威源码是 `dev/1.0` 分支。** 本项目已进入 1.0，`artifacts/` 下的两个压缩包是 0.9 阶段的打包存档，内容停留在 2026-12-10 05:50，**不再随开发更新**。

这些文件保留下来只为一件事：在需要对照或回滚到 0.9 时，有一份带校验和的离线副本。

| 文件 | 说明 |
|---|---|
| `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz` | XZ 压缩的完整源码树 |
| `artifacts/PixelSurvivor_0.9_source_snapshot.tar.xz.sha256` | 上面的校验和 |
| `artifacts/PixelSurvivor_0.9_complete_source.zip` | 同一份源码的 ZIP |
| `artifacts/PixelSurvivor_0.9_complete_source.zip.sha256` | 上面的校验和 |

解包：

```bash
sha256sum -c PixelSurvivor_0.9_source_snapshot.tar.xz.sha256
tar -xJf PixelSurvivor_0.9_source_snapshot.tar.xz
```

## 为什么不再自动刷新

`.github/workflows/refresh-source-snapshot.yml` 只监听 `dev/0.9`。主线转到 `dev/1.0` 之后它就不会再触发，快照因此停在 0.9 的最后一个状态。

这份压缩包本身也是冗余的：git 仓库就是源码快照，压缩包只在需要脱网分发时才有意义。仓库体积的绝大部分来自这 63 次快照提交，是否清理见 `docs/1.0_IMPLEMENTATION_TRACKER.md` 的待办。

## 快照里有什么

- 基线：恢复后的 PixelSurvivor 0.8.1 工程 + 当时的 0.9 改动
- 静态检查：源码盘点、回归断言、GDScript 结构检查均通过
- 引擎测试：Godot 4.4.1 headless 导入 / 解析 / 主场景启动、内容审计、开局烟测、交互回归、模式推进回归

**这是源码存档，不是 Android 发布包。** 视觉 QA、真机触控、长局性能与平衡、Godot 次版本确认、导出与签名在当时都没有完成，现在也没有。
