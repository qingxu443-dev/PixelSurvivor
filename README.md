# PixelSurvivor

Godot 4 横屏移动端生存 roguelite。仓库包含完整工程源码、静态审计、自动化回归和版本设计文档。

## 分支说明

| 分支 | 用途 |
|---|---|
| `dev/1.0` | **开发主线**。1.0 挑战模式全部实现与测试都在这里。 |
| `dev/0.9` | 0.9 源码快照，只读。保留用于对照与回滚。 |
| `main` | 门面分支，只放 README 与 CI 说明。默认分支暂未切换。 |

> 新贡献请从 `dev/1.0` 切分支，不要基于 `main`。`main` 不含工程源码是有意为之，避免两处源码分叉。

## 项目结构

```
main.gd / main.tscn        游戏流程、战斗模拟、UI 与场景入口
data.gd                    角色 / 技能 / 藏品 / 敌人数据表
data/                      挑战专属技能池、内容目录
core/                      模式注册表、单局配置
challenges/                挑战关卡运行器（火场、相位闪避等独立逻辑）
systems/                   存档、备份、纪录
tests/                     Godot 回归套件 + Python 静态审计
docs/                      设计文档、实施追踪、发布阻塞项
artifacts/                 0.9 历史源码快照（只读，1.0 不再生成新归档）
```

## 本地运行

1. 安装 Godot 4.4.x（工程按 4.4 配置，4.7 亦可运行）。
2. 导入本目录，打开 `project.godot`。
3. 运行主场景。

## 验证

静态审计：

```bash
python3 tests/source_audit.py
python3 tests/regression_audit.py
python3 tests/gdscript_sanity.py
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
```

CI 在 `Godot 4.4.1` 上执行同一组检查。**CI 通过不等于真机通过**：Android 触屏、多屏比例、长局帧率仍需实机验证，见 [docs/RELEASE_BLOCKERS.md](docs/RELEASE_BLOCKERS.md)。

## 挑战模式

五关全部开放：限时突围、精英试炼、机械军团、极限闪避、火焰灾厄。

后两关是角色专属关，规则与数值见 `docs/1.0_IMPLEMENTATION_TRACKER.md` 与设计档。挑战专属强化池放在 `data/challenge_skills.gd`，关卡逻辑放在 `challenges/`，两者都不改写角色全局数据。

## 文档

见 [docs/README.md](docs/README.md)。
