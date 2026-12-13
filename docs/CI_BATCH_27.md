# CI 记录：batch 27（撤离事件池 / 局内地图 / 可访问性）

Last updated: 2026-12-13

本文件只记录 **batch 27 的 CI 事实**（run 号、结论、落地方式）。版本口径见 `docs/VERSION.md`，实现细节见 `docs/AUDIT_1_2_BATCH27.md`。

## 1. 落地方式（本轮特殊）

云主机与 Windows 本机**都没有 git 凭据**（`git push` 报 `could not read Username`），而 GitHub 插件的 `push_files` 需要内联完整文件内容，`main.gd` 541KB 无法内联。因此改为：

1. 本地 `git diff` 生成补丁（**排除 `.github/workflows/**`**，因为 `GITHUB_TOKEN` 没有 workflows 写权限）；
2. 补丁上传 CDN，由 `.github/workflows/batch27-land.yml` 在 runner 内 `git apply` 后用 `GITHUB_TOKEN` 提交到 `dev/1.2`；
3. 新增的门禁单独成 `.github/workflows/batch27-events.yml`，用 OAuth 身份推送（不经过 `GITHUB_TOKEN`）。

## 2. 运行记录

| 工作流 | run | 提交 | 结论 |
|---|---|---|---|
| `PixelSurvivor 1.2 batch27 landing` | [#49076357499](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/49076357499) | `4bf7b4c`（触发） | **success**，落地后 `dev/1.2` = `6a53964` |
| `PixelSurvivor 1.2 batch27 events gate` #1 | [#49076517338](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/49076517338) | `c4d5d44` | failure：门禁脚本里成就档案套件的通过标志写错（套件打印 `ACHIEVEMENT/ARCHIVE 1.2 REGRESSION PASS`，脚本找的是 `ALL PASS`） |
| `PixelSurvivor 1.2 batch27 events gate` #2 | [#49076718722](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/49076718722) | `bd314b6` | **success**：3 套件（撤离事件池 427 断言 / 事件场景接线 16 断言 / 成就档案回归）在远端代码上全过 |

第 1 次失败是**门禁脚本的字符串匹配问题**，不是代码问题；本地同一提交上三套件均 `ALL PASS`，已在 #2 用修正后的匹配复现绿。

## 3. 远端校验

- 代码落地提交 `6a53964`，文档落地提交 `5944979`（`git ls-remote` 读回 `dev/1.2`）；
- `raw.githubusercontent.com/.../systems/extraction_events_1_2.gd` 返回 200，首行 `extends RefCounted`；
- 远端 `main.gd` 中 `EXTRACTION_EVENTS` 出现 3 次（preload、调度器初始化、事件池分支）。

## 4. 门禁口径变化

- 主门禁 `godot-validation.yml` 保持 **62 个显式套件步骤**，不再逐批膨胀（它的体量已经到了每次改动都难推送的程度）；
- batch 27 的 3 个套件进独立门禁 `batch27-events.yml`，命中 `tests/extraction_events_*.gd`、`tests/achievements_archive_1_2_regression.gd`、`systems/**`、`data/**`、`main.gd` 或自身文件时触发；
- 本地仍以 `for f in tests/*.gd` 全量 85 套件为准（`TOTAL pass=85 fail=0`）。

## 5. 未在本文件覆盖的项

- Android debug APK：由主门禁的导出 job 产出，取最近一次全绿 run 的 `PixelSurvivor-1.2-Android-debug` artifact；
- 真机听感与触控：见 `docs/ANDROID_ACCEPTANCE_1_2_R9.md` §8；
- 实机平衡：`BALANCE_VERIFIED=false`，需要真机数据回填。

## 6. 主门禁重跑

主门禁 `godot-validation.yml`（62 个显式套件步骤 + 内容/主题/VFX 探针 + 5 项 Python 静态审计）由本文档的推送触发重跑，结论以 Actions 最新一次运行为准；本文不锁 run 号，避免与 `docs/VERSION.md` 的口径约定冲突。
