# 1.2 循环底噪：无人机接近与设施运转（batch 9）

收的是 `docs/DEV_1_2_DELIVERY_REPORT.md` §5「中 · 循环音播放器」那条欠账：
`foe_drone_approach`、`world_facility_hum` 两条 5 秒循环素材早在音频第二批就入了仓、
`core/entity_feedback.gd` 里也标着 `loop=true`，但 1.1 的 8 个音效池位全是「一次性」播放器
（起播 → 播完归还），没有循环、没有距离衰减、没有离场淡出，所以这两条一直没启用。

## 做法

### 1. 纯计算模块 `systems/loop_ambience_1_2.gd`

一个声道一张表 `VOICES`，只描述「怎么响」，不碰播放器：

| 声道 | 素材 | 内圈满增益 | 外圈静音 | 音量区间 | 用途 |
|---|---|---|---|---|---|
| `drone` | `foe_drone_approach` | 120 px | 520 px | −30 ~ −13 dB | 追踪无人机接近 |
| `hum` | `world_facility_hum` | 110 px | 280 px | −34 ~ −15 dB | 设施运转 |

对外只有几个纯函数：`gain_at()`（距离→0..1，内圈满、外圈零、中间线性）、
`gain_to_db()`、`nearest()`（支持 `Vector2` 与 `{pos:...}` 两种声源）、
`target_gain()`、`approach()`（按 `FADE_TIME=0.35 s` 线性淡变）、`is_audible()`。
刷新节流 `TICK=0.10`（10 Hz）：每帧重算没有意义，10 Hz 已经跟手。

### 2. `main.gd` 接线

- `_setup_ambience()`：给每个声道建**独立** `AudioStreamPlayer`（不占那 8 个池位），
  取 `sfx_streams` 里已加载的流并置 `loop=true`，走 SFX 总线；素材缺失就跳过，不报错。
- `_ambience_points(voice)`：当前该有几处噪声源。
  `drone` 只收**撤离模式**里 `kind=="tracking_drone"` 且 `hp>0` 的敌人（预案把这条挂在撤离敌人链上，
  其他模式保持原样）；`hum` 收状态不是 `idle/silent/offline/lost/left` 的设施。
- `_update_ambience(delta)`：每 `TICK` 算一次目标增益 → `approach()` 推进 → 写 `volume_db`，
  低于 `SILENT` 就 `stop()`，避免空转播放器。
- 静音条件：`paused / choosing / dead / hp<=0 / settings_sfx=false` 一律目标 0，
  **走淡出**（0.35 s）不硬切——这条是 `entity_feedback` 原文的要求。

### 3. CI 门禁

新套件进了 `audio-1-2-tests.yml`（`Run loop ambience regression` 步骤，先 `grep "LOOP AMBIENCE 1.2 PASS"`
再用 `ci_strict_grep.sh` 卡 `LOOP AMBIENCE 1.2 FAILURE:`），并把 `systems/loop_ambience_1_2.gd`
与测试文件加入该 workflow 的 `paths` 触发条件；主门禁 `godot-validation.yml` 仍跑全量 66 脚本（含本套件）。

## 验证

| 项 | 结果 |
|---|---|
| `tests/loop_ambience_1_2_regression.gd` | LOOP AMBIENCE 1.2 PASS: **44 断言** |
| 覆盖 | 声道表与素材键 / 内圈满-外圈零-中间线性 / 越近越响 / 分贝单调且零增益落到 floor / 字典声源能被挑中 / 空列表与全超距都静音 / 淡变一步走满与半程约半 / 主场景建出两条循环播放器且流 `loop==true` / 撤离模式收活无人机、漏掉死无人机、非撤离模式不启用 / 12 拍淡入后确实在播 / 暂停与关音效后淡到无声并停播放器 / 待激活设施不发声、运转设施发声 |
| Godot 测试脚本 | **66 个全过**，无 `SCRIPT ERROR` / `Parse Error` |
| Python 审计 | `source_audit` PASS、`regression_audit` 153/153、`gdscript_sanity` 153 文件 PASS、`upgrade_audit` 54 支 PASS、`asset_integrity_audit` 15 项 PASS |
| GitHub Actions | `Audio 1.2 regression` 跑通三个套件（含本套件）；主门禁等本次文档推送触发后的结论 |

## 顺带修的口径

`docs/VERSION.md` 此前停在 1.1 口径（写着 `dev/1.2`「尚未推送远端」、门禁「27 套件」）。
本批新增「当前开发版本（1.2）」一节：版本 1.2/code 3、分支已在远端、门禁 66 脚本 + 5 项静态审计、
状态「候选版本 待验收」；并把 `1.1 → 1.2` 那段过时的「未改 `export_presets.cfg`」「39 步」一起勘误。
1.1 那节保留为**已发布基线**并注明不要当 1.2 口径用。

## 仍未做

- `music-jingles`（85 条）：素材**不在仓库里**，`assets/audio/sfx` 下没有对应文件，
  接不了引用；要接得先把素材转码入仓并登记许可。
- Android 真机混音确认（循环点爆音、淡出是否听得出台阶、底噪与 BGM 抢频段）：只能真机做。
