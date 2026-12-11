# 1.1 进度对照（依据《待完成事项与验收清单》）

对照来源：资料库《PixelSurvivor 1.1｜待完成事项与验收清单》（2026-12-11，对照基线 `b5bfa06`）。
状态口径：**已实现**=仓库代码/文档有证据；**已验收**=有自动化测试结果；
**实机通过**=有真实 Android 设备记录。未找到证据的一律记为待完成。

本轮从对照基线 `b5bfa06` 推进到测试源码提交 `b6f5240`（CI #48709231668：27 套件全绿，Android debug APK 已上传），逐节对照如下。
`b5bfa06` 是当初对照清单时的起点，不是当前 HEAD；当前 HEAD 见"分支状态"。

## 一、音频系统完善

| 清单项 | 状态 | 证据 |
|---|---|---|
| 设置页独立 UI 音量，形成 Music/SFX/UI 三项 | 已实现+已验收 | 设置页新增界面音量 ±10%，info 显示三项；`interactive_regression` |
| 按 key 分类的独立并发限制 | 已实现+已验收 | `set_concurrency_limit` / `can_acquire` / `note_started`；`sfx_concurrency_probe` |
| 音效优先级机制 | 已实现+已验收 | `SFX_PRIORITY` 表 + `preempt_candidate` 池满抢占；`audio_manager_regression` |
| 完善战斗事件节流 | 已实现+已验收 | shot/swing/heal/phase 节流；hurt/boss/level 不节流 |
| 三类音量保存/读取/默认值/异常值 | 已实现+已验收 | `sanitize_volume` 处理 NaN/±Inf/越界；往返测试；`audio_manager_regression` 74 断言 |
| 实际听感测试 | **未执行** | 沙箱无声卡，无法听音；自动化只覆盖逻辑，留待真机环境 |

## 二、UI 视觉统一

| 清单项 | 状态 | 证据 |
|---|---|---|
| 全局视觉规范（暗色科幻+暖金+少量青+红危险） | 已实现 | `docs/UI_VISUAL_SPEC.md` 固定配色/字号/控件/逐页规范 |
| 派生 Theme 设为全局默认、旧控件兼容 | 已实现+已验收 | `project_global.tres` 设为 `gui/theme/custom`，移除 ASCII 字体兼容中文；显式 override 优先，像素级对比差异 1–3%；`theme_audit` |
| 主菜单/模式/角色/HUD/升级/藏品/暂停设置结算统一 | 已实现（既有基础上核对） | 正式页本就统一暖金风；`ui_shot` 10 页截图、`ui_layout_regression` 58、`interactive_regression` |
| 项目专属视觉元素（立绘/HUD/品质框/挑战标识） | 已实现 | 七角色六帧动作表、`soft_disc()` 渐变、`card_style()` 品质框 |
| 长文本/滚动/返回/点击区/多分辨率 | 已实现+已验收 | 自动换行、细滚动条、固定返回入口、`ui_layout_regression` |

## 三、素材与资源整合

| 清单项 | 状态 | 证据 |
|---|---|---|
| 引入 Pixel UI Sci-Fi Free、暖金派生 Theme、Kenney UI、音效/BGM | 已实现 | 见 `docs/ASSET_LICENSES.md`、`docs/ASSET_SOURCES.md` |
| 来源与授权记录 | 已实现+已验收 | `ASSET_SOURCES.md` / `ASSET_LICENSES.md` 齐全 |
| 风格一致性（避免不匹配资源） | 已实现+已验收 | 资料库 crisp 木纹包评估后不接入、不入发行包；`asset_integrity_audit` 15 项 |
| 素材引用/缺失/导入/加载 | 已验收 | 113 个引用零缺失、导入无损无 mipmap、全局 Nearest；`runtime_smoke` |

## 四、自动化测试与 CI

| 清单项 | 状态 | 证据 |
|---|---|---|
| 修复 theme_showcase.gd 第87行尾随空格 | 已实现+已验收 | `git diff --check` 清洁；提交 `9b2233c` |
| 校准 TEST_REPORT 套件/断言数字 | 已实现 | 27 套件 2535 断言，无"21 个套件"旧数字；执行环境说明 |
| audio_manager / hero_balance / 主题审计纳入 CI 门禁 | 已实现+已验收 | 已扩展为全部 27 个 Godot 套件 + 主题探针 + 5 项静态审计；最新 [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) Godot job 38/38 成功 |
| CI workflow 覆盖脚本/场景/资源/文档路径 | 已实现+已生效 | paths 增补 assets/addons/systems/data/core/challenges/*.tres/*.png/*.ogg；远程 workflow 已按此触发 |
| CI 门禁实际全绿 | **已确认全绿** | [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) @ `b6f5240`，27 套件、主题探针与 5 静态审计全过；Godot job 38/38 |
| Godot 版本对齐 | 已实现+已生效 | CI 4.4.1→4.7.2（与本地一致），已在远程 workflow 生效 |

## 五、Android 适配与实机测试

| 清单项 | 状态 | 证据 |
|---|---|---|
| Android 导出配置 | 已实现 | `export_presets.cfg` 存在且有效；版本升到 1.1/code=2 |
| 生成可安装 APK | **已完成（debug）** | [Android debug artifact](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668/artifacts/16483599956) 已上传；签名、包名、version code/name 与 SHA-256 均核验，见 `ANDROID_EXPORT.md` |
| UI 多分辨率/触控/安全区/音频/帧率/长局实机 | **未执行** | 无设备；验收清单模板见 `docs/ANDROID_ACCEPTANCE.md` |
| 完整流程实机验收 | **未执行** | 同上 |

## 六、版本整理与交付

| 清单项 | 状态 | 证据 |
|---|---|---|
| 更新进度对照/README/测试报告/素材文档 | 本轮完成 | 本文 + `README.md` + `TEST_REPORT.md` + `ASSET_*` |
| 检查分支提交历史与工作区 | 本轮完成 | 见下"分支状态" |
| 生成 1.1 测试包并记录 commit | 本轮完成 | 见交付说明 |
| 最终完成标准（四项全满足） | **未满足** | 实机验收未完成，按清单不得标记 1.1 完成 |

## 与清单的主要区别 / 偏差

1. **阶段3未推倒重来**：正式 UI 本就已是暗色科幻+暖金风且经过图鉴重做，因此采用"设全局兜底主题 + 保留显式 override"的方式统一，而非整包替换样式（像素级对比差异 1–3%）。这样既不破坏已重做页面，又满足"设为全局默认"。
2. **crisp 木纹包只评估不引入**：清单要求"参考资料库资源包适当参与"，该包经评估与科幻风冲突，按"避免不匹配资源混入"原则只入档、不入发行包。
3. **CI 与 Android 构建门禁已落地**：此前仅本地运行的 10 个 Godot 套件已纳入 CI，修复首过导入误报与技能预览百分号格式错误；Android job 自动安装 4.7.2 模板、SDK、JDK 并产出已签名 debug APK。最新 [#48709231668](https://github.com/qingxu443-dev/PixelSurvivor/actions/runs/48709231668) 两个 job 全绿。
4. **Android 实机与听感无法在沙箱完成**：如实标记，不把 headless 通过当作实机通过。

## 分支状态

> 当前 commit 以 [VERSION.md](VERSION.md) / `git rev-parse` 为准；下表为 1.1 门禁基线时的快照。

| 分支 | 门禁基线提交 | 说明 |
|---|---|---|
| `dev/1.0` | 当前 HEAD 见 `VERSION.md`；本轮测试源码 `b6f5240` | 开发主线，27 套件 CI 与 Android debug APK 已验证；**未合并 main** |
| `ci-1.1-workflow` | `45a4a4e` | 原本地 CI 分支；其 2 个提交已 cherry-pick 进 `dev/1.0` 并推送，此分支不再承载待推内容 |
| `ci-pending` | `d48c237` | 历史遗留 CI 分支（远程不存在），本轮未使用 |
| `main` | `57776f1` | 停在 1.0 状态，未同步 1.1 |

## 完成判定

按清单"最终完成标准"，当前 **仍未满足**：源码、27 套件 CI、正式页面整合和 Android debug APK 构建已完成，但真实设备安装、完整流程与长局性能尚未验收。1.1 继续保持“待最终实机验收”，不能标记正式完成。

自动化与 Android 构建旧口径已由最新事实取代：全部 27 个 Godot 套件已进入远程 CI，Android debug APK 已生成；详见第四节、第五节与 [TEST_REPORT.md](../TEST_REPORT.md)。

> **权威判定**：正式完成与否以 [FINAL_ACCEPTANCE.md](FINAL_ACCEPTANCE.md) 的 7 项标准逐项结论为准
> （当前 5 项达成 / 1 项部分 / 1 项未达成，总体仍未正式完成）；版本信息以 [VERSION.md](VERSION.md) 为准。
> 本段为对照过程的背景记录，不再单独作为完成判定的结论。
