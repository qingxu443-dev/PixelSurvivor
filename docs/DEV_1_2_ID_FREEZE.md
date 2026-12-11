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

**当前状态（2026-12-11 更新）**：两名角色**已经并入** `data.gd:CHARACTERS`，
并完成了 `main.gd` 的战斗管线接入：

- 角色数 7 → **9**，专属分支 42 → **54**，进化候选 84 → **108**；
- 原创美术已完成（`art.gd` 程序化生成，非外部素材），六帧动作表与配色去重有回归校验；
- 12 条新分支全部有实时等级读取并真正改变战斗数值（`upgrade_audit.py` 覆盖）；
- `main.gd` 已接入普攻、主动技能、承伤转移、命中钩子与 HUD；
- 数量断言同步更新：`content_audit.gd` / `source_audit.py` / `skill_text_regression.gd`
  / `ui_layout_regression.gd` / `semmelweis_regression.gd`。

**专属试炼已实装**：《冬林归途》（winter_return，佩施塔，三处枯枝节点 → 枯冠猎主）
与《月下狩场》（moonhunt，拉普兰德，四处猎场信标 → 狩场主宰）都是正式可玩关卡，
首通永久解锁对应角色；`core/hero_unlocks.gd` 的 `TRIAL_CHALLENGES` 是唯一映射表，
未解锁角色只在自己的试炼里可用。仍未闭合的准入条件：

1. ✅ 原创立绘与六帧动作表完成，通过风格与像素密度审查；
2. ✅ `content_audit.gd` 的计数断言按新总数更新；
3. ✅ `upgrade_audit.py` 的实时等级读取检查扩展到 54 条分支；
4. ✅ `main.gd` 接入普攻、专属分支、进化、主动技能与 HUD，27 套件旧模式回归全绿；
5. ⬜ Android 真机验证四刃、伙伴 AI 与粒子/音效并发不超性能阈值；
6. ✅ 专属试炼实装，解锁规则已切回「完成专属试炼才解锁」。

## 5. 数值状态

本文件只冻结**标识符**。角色数值、挑战时长、阶段边界、敌人压力、奖励倍率
一律为 `PLACEHOLDER=true` 的初始占位提案，**不是最终数值**，需 DEC 冻结与实机
验证后才能定稿。
