# PixelSurvivor

> **1.2 开发状态以 [`docs/VERSION.md`](docs/VERSION.md) 为准**。本文其余数字是 1.1 发布基线，不代表 `dev/1.2`。

Godot 4 横屏移动端生存 roguelite。仓库包含完整工程源码、静态审计、自动化回归和版本设计文档。

## 分支说明

| 分支 | 用途 |
|---|---|
| `main` | 默认分支，停在 1.0 发布状态（`57776f1`）。**当前与 `dev/1.0` 内容不同**，尚未同步 1.1 改动。 |
| `dev/1.0` | **开发主线**，1.1 全部改动与 CI 门禁都在这里。发布判定以此分支的 CI 记录为准；当前 commit 见 [docs/VERSION.md](docs/VERSION.md)。 |

> 新贡献请从 `dev/1.0` 切分支。`main` 只在正式发布时由 `dev/1.0` 同步，目前**尚未同步**，不要直接在 `main` 上改代码。
>
> `dev/0.9` 已删除；0.9 的源码存档保留在 `artifacts/`，说明见 [SOURCE_SNAPSHOT.md](SOURCE_SNAPSHOT.md)。

## 版本与验收

当前 **1.1**（`version/code=2`，Godot **4.7.2**），开发主线 `dev/1.0`。版本信息（版本号、引擎、当前 commit、分支状态）的唯一权威源是 [docs/VERSION.md](docs/VERSION.md)。

**1.1 尚未正式完成**：7 项验收标准中，源码、自动化测试、文档一致性、Android debug APK 构建、回归测试 5 项达成；稳定性部分达成（仅 headless 长局）；真实设备运行 1 项未达成。最新 CI [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 的 27 个 Godot 套件与 Android 构建均成功；[APK artifact](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) 已可下载。尚需真实 Android 设备安装、触控、音频、安全区和长局验收。逐项证据见 [docs/FINAL_ACCEPTANCE.md](docs/FINAL_ACCEPTANCE.md)。

## 项目结构

```
main.gd / main.tscn        游戏流程、战斗模拟、UI 与场景入口
data.gd                    角色 / 技能 / 藏品 / 敌人数据表
data/                      挑战专属技能池、内容目录
core/                      模式注册表、单局配置、角色解锁策略
challenges/                挑战关卡运行器（火场、相位闪避、猩红循环等独立逻辑）
systems/                   存档、备份、纪录、调试日志、统一音频管理（audio_manager.gd）
addons/pixel_ui_scifi/     Pixel UI Sci-Fi Free 暖金派生主题（全局默认）
tests/                     Godot 回归套件 + Python 静态审计
docs/                      设计文档、实施追踪、发布阻塞项、架构说明、UI 视觉规范
artifacts/                 0.9 历史源码快照（只读，1.0 不再生成新归档）
```

## 本地运行

1. 安装 Godot 4.7.x（CI 与本地均已对齐到 4.7.2；旧 4.4 可能缺少部分 API）。
2. 导入本目录，打开 `project.godot`。
3. 运行主场景。

## 验证

静态审计：

```bash
python3 tests/source_audit.py
python3 tests/regression_audit.py
python3 tests/gdscript_sanity.py
python3 tests/upgrade_audit.py
python3 tests/asset_integrity_audit.py
```

Godot 回归（需要引擎可执行文件在 PATH）：

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/content_audit.gd
godot --headless --path . --script res://tests/runtime_smoke.gd
godot --headless --path . --script res://tests/mode_regression.gd
godot --headless --path . --script res://tests/record_store_regression.gd
godot --headless --path . --script res://tests/relic_inventory_regression.gd
godot --headless --path . --script res://tests/interactive_regression.gd
godot --headless --path . --script res://tests/flame_calamity_regression.gd
godot --headless --path . --script res://tests/phase_dodge_regression.gd
godot --headless --path . --script res://tests/challenge_content_regression.gd
godot --headless --path . --script res://tests/challenge_matrix_regression.gd
godot --headless --path . --script res://tests/challenge_flow_regression.gd
godot --headless --path . --script res://tests/record_store_disk_regression.gd
godot --headless --path . --script res://tests/save_migration_regression.gd
godot --headless --path . --script res://tests/semmelweis_regression.gd
godot --headless --path . --script res://tests/semmelweis_art_regression.gd
godot --headless --path . --script res://tests/semmelweis_unlock_flow_regression.gd
godot --headless --path . --script res://tests/hero_unlock_regression.gd
godot --headless --path . --script res://tests/crimson_circulation_regression.gd
godot --headless --path . --script res://tests/crimson_full_flow_regression.gd
godot --headless --path . --script res://tests/vfx_sprites_regression.gd
godot --headless --path . --script res://tests/vfx_skills_regression.gd
```

全部 27 个套件跑一遍（2535 条断言）：

```bash
for t in tests/*.gd; do
  printf '%-40s ' "$(basename "$t" .gd)"
  godot --headless --path . --script "res://$t" 2>&1 | grep -E 'PASS|FAIL' | tail -1
done
```

CI 在 `Godot 4.7.2` 上执行门禁检查（配置见 `.github/workflows/godot-validation.yml`，监听 `dev/0.9` / `dev/1.0`）。当前远程 CI 运行 [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668)：27 个 Godot 套件 + 主题审计探针 + 5 项静态审计全部通过（Godot job 38/38）；Android debug export job 14/14 成功，已上传 [可安装测试 APK](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956)。**CI 通过不等于真机通过**：触控、多屏比例、音频、长局帧率仍需实机验证，见 [docs/ANDROID_ACCEPTANCE.md](docs/ANDROID_ACCEPTANCE.md) 与 [docs/RELEASE_BLOCKERS.md](docs/RELEASE_BLOCKERS.md)。

> CI 监听 `dev/0.9` / `dev/1.0`，不监听 `main`。`main` 仍停在 1.0 状态（`57776f1`），与 `dev/1.0` 内容不同；发布判定以 `dev/1.0` 的 CI 记录为准。分支与 commit 权威信息见 [docs/VERSION.md](docs/VERSION.md)。

## 挑战模式

六关全部开放：

| 挑战 | 角色限制 | 目标 |
|---|---|---|
| 限时突围 | 自由 | 10 分钟内击杀 120 人并击败悬赏 Boss |
| 精英试炼 | 自由 | 五波精英攻势后击败最终 Boss |
| 机械军团 | 工程师 | 无法普攻，靠召唤物在 12 分钟内击败机械核心 |
| 极限闪避 | 相位行者 | 穿梭积累破绽值换取输出窗口 |
| 猩红循环 | 塞梅尔维斯 | 5 分钟内重建三处循环节点并击败无脉之核 |
| 火焰灾厄 | 爆炎术师 | 摧毁三处火种并击败烬灾之心 |

后三关是角色专属关，规则与数值见 `docs/1.0_IMPLEMENTATION_TRACKER.md` 与设计档。挑战专属强化池放在 `data/challenge_skills.gd`，关卡逻辑放在 `challenges/`，两者都不改写角色全局数据。

《猩红循环》同时是塞梅尔维斯的解锁关：首次通关永久解锁该角色，解锁前她不能用于其他模式。策略实现在 `core/hero_unlocks.gd`。

## 文档

见 [docs/README.md](docs/README.md)。改代码前建议先看 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) —— 里面写了模块边界、扩展点，以及哪些地方不要重构。
