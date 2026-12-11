# PixelSurvivor 1.2 稳定 ID 冻结记录

> 依据：WP0 仓库审计（`docs/DEV_1_2_WP0_AUDIT.md`）+ 预案第 100.1 节。
> 状态：**冻结**（WP8 起生效）。本表是稳定 ID、存档键与资源命名的唯一权威源，
> 后续 WP 不得另起一套，也不得凭中文显示名临时改写。

## 1. 冻结依据

WP0 审计确认仓库现有命名规范：

| 类别 | 现有实例 | 规范 |
|---|---|---|
| 角色 ID | `mage`、`sniper`、`engineer`、`warden`、`knight`、`phase`、`semmelweis` | 全小写、snake_case、短标识；允许专有名词式 slug |
| 挑战 ID | `breakout`、`trial`、`machine`、`phase_dodge`、`crimson_circulation`、`flame_calamity` | 全小写、snake_case、语义短名 |
| 分支 / 进化 ID | `vow_guard_01`、`evo_cluster`、`phase_guard_prism_barrier` | 全小写、snake_case、带分支前缀 |
| 奖励 ID | `hero_unlock:semmelweis`、`challenge_archive_breakout` | 冒号或下划线分层 |

## 2. 冻结结果

| 用途 | 冻结 ID | 显示名 | 说明 |
|---|---|---|---|
| 角色 1 | `peschta` | 佩施塔 | 第 98 节伙伴形态 / 雪恨机制 |
| 角色 1 专属解锁挑战 | `winter_return` | 冬林归途 | 第 99 节 |
| 角色 1 解锁奖励 | `hero_unlock:peschta` | — | 沿用 `hero_unlock:` 前缀 |
| 角色 2 | `lappland` | 拉普兰德 | 第 101–102 节四浮游刃 / 月痕 |
| 角色 2 专属解锁挑战 | `moonhunt` | 月下狩场 | 第 103 节 |
| 角色 2 解锁奖励 | `hero_unlock:lappland` | — | 沿用 `hero_unlock:` 前缀 |

派生资源命名规则：角色立绘 / 动画 `hero_<hero_id>_*`；专属 VFX `vfx_<hero_id>_*`；
专属音效 `sfx_<hero_id>_*`；存档键 `unlocks.heroes[]` 内直接存 hero_id，
不另建 `unlocks.heroes_1_2` 之类的平行字段。

## 3. 明令禁用

预案第 100.1 节：`绯枝`、`弦月`、`Lunara` 属历史草案名，**禁止进入代码、注释、
UI 文案、测试报告与资源文件名**。`tests/hero_spec_1_2_regression.gd` 会扫描规格表
并断言这三个字符串不出现。

## 4. 与 1.1 数据层的关系（重要）

`data.gd:CHARACTERS` 的 7 角色 / 42 分支 / 84 进化、`MODES` 的 3 模式、
`CHALLENGES` 的 6 挑战由 `tests/content_audit.gd` 与 `tests/upgrade_audit.py`
硬编码校验，且新角色需要**原创美术**（预案 98.17 / 100.1）。WP8 因此把两名角色
放在独立规格层 `core/hero_spec_1_2.gd`，**没有**塞进 1.1 的角色表，也没有改动
`main.gd` 的角色选择流程。

并入主数据表的准入条件（留给后续集成 WP，非本次已交付内容）：

1. 原创立绘、待机/移动/攻击/受击/形态切换动画完成，且通过风格与像素密度审查；
2. `content_audit.gd` 的计数断言按新总数更新，并补齐对应美术资源引用检查；
3. `upgrade_audit.py` 的 42 分支实时等级读取检查扩展到新分支；
4. `main.gd` 接入普攻、专属分支、进化、主动技能与 HUD，且 27 套件旧模式回归全绿；
5. Android 真机验证四刃、伙伴 AI 与粒子/音效并发不超性能阈值。

## 5. 数值状态

本文件只冻结**标识符**。角色数值、挑战时长、阶段边界、敌人压力、奖励倍率
一律为 `PLACEHOLDER=true` 的初始占位提案，**不是最终数值**，需 DEC 冻结与实机
验证后才能定稿。
