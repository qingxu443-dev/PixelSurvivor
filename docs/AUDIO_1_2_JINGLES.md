# 1.2 短乐句（jingle）接入说明

> 批次：batch 10（WP11 第三批）。落地分支 `dev/1.2`。
> 素材：Kenney《Music Jingles》，**CC0 1.0**，经 Open Game SFX Index 索引收录（85 条）。
> 本轮取 **6 条**，补齐音频侧最后一项缺口：`music-jingles`。

## 为什么需要这一层

1.1 与 1.2 前两批只覆盖「短音效」与「循环底噪」，局终、升级、开箱、首领登场这些
**带情绪的节点**一直靠既有 0.1~0.5 秒音效硬顶，听起来是「响了一下」而不是「过了一个节点」。
双 Boss 与六类设施落地后，这类节点密度明显变高，靠音效叠已经分不出轻重。

短乐句（jingle）解决的就是「这是什么事」的辨识问题：0.5~1.8 秒，有起承转合，
但不至于压过 BGM 变成一段配乐。

## 六条选曲与触发点

| 键 | 触发点 | 选曲（包内原文件） | 时长 | 优先级 | 音量 |
|---|---|---|---|---|---|
| `jingle_victory` | 通关 / 撤离成功（`finish_run(true)`） | `jingles_NES00.ogg` | 1.76 s | 9 | −5 dB |
| `jingle_defeat` | 阵亡 / 撤离失败（`finish_run(false)`） | `jingles_SAX07.ogg` | 1.74 s | 9 | −6 dB |
| `jingle_boss_intro` | 首领起身（`spawn_boss()`） | `jingles_STEEL07.ogg` | 1.58 s | 8 | −5 dB |
| `jingle_unlock` | 节点解锁 / 藏品解锁（`crimson_unlock` 两处） | `jingles_PIZZI14.ogg` | 0.93 s | 6 | −7 dB |
| `jingle_levelup` | 升级三选一弹出（`level_up()`） | `jingles_PIZZI06.ogg`（batch 28 由 NES13 换入） | 0.70 s | 4 | −8 dB |
| `jingle_chest` | 开补给箱（`open_chest()`） | `jingles_NES16.ogg` | 0.54 s | 3 | −9 dB |

选曲口径：通关/升级/开箱走芯片音组（NES）保持像素底噪；首领登场走金属组（STEEL）
贴合熔炉/钢铁主题；解锁走拨弦组（PIZZI）把「好消息」和「战斗」区分开；失败走萨克斯
（SAX），音色与通关明确不同，避免结算时听成一件事。

> **听感未经人耳确认**：本轮只能按「组别语义 + 时长」挑，无法试听。若某条情绪不对，
> 只需改 `systems/jingle_1_2.gd` 的 `TABLE` 里那一条的 `file` / `length`，其余代码不用动
> （素材一律放在 `assets/audio/sfx/`，命名规则 `jingle_*.ogg`）。

## 实现结构

- **纯计算模块** `systems/jingle_1_2.gd`：选曲表、优先级、打断规则、BGM 压低量。
  不建节点、不播声音，可单测。
- **独立播放器** `main.gd` 的 `jingle_player`：走 **Music** 总线，因此跟音乐音量滑杆联动；
  不占 8 个一次性 SFX 池位（jingle 比打击音长一个数量级，塞进去会把打击音挤掉）。
- **打断规则**：正在响的低优先级被更高优先级直接抢（局终、首领登场不能被开箱挡住）；
  同级与更低一律让前一条放完。抢播是 `stop` + `play`，不会两根波形硬叠。
- **BGM 压低（ducking）**：jingle 在响时 BGM 从 −16 dB 压到 −25 dB，放完复原；
  暂停/死亡时不参与压低。
- **总开关**：沿用 `settings_sfx`。关掉音效总开关后 jingle 不播——它属于反馈音，不是配乐。

## 素材处理

- 源文件是 **44.1 kHz 立体声** OGG；统一转 **44.1 kHz 单声道 OGG（libvorbis -q:a 4）**，
  与 1.2 前两批口径一致（`docs/ASSET_SOURCES.md`）。
- 未裁剪、未变速、未混响；只做声道与码率归一。因此仓库哈希与上游不同，
  逐条哈希记录在 `docs/ASSET_LICENSES.md`「1.2 第三批」。
- 六个 `.ogg` + 六个 `.import` 与代码同批入库；`.import` 由 headless editor 生成，
  与仓库既有音频导入设置一致（不循环、不预加载）。

## 验证

- `tests/jingles_1_2_regression.gd`：74 条断言，覆盖表完整性、素材可加载、时长与表一致、
  优先级抢占、同级不打断、BGM 压低、六个触发点存在、关音效不播。本地 PASS。
- 全量 67 个 Godot 测试脚本 + 5 项 Python 审计通过（见 `docs/VERSION.md`）。
- `audio-1-2-tests.yml` 增加本套件步骤，CI 侧强制 `JINGLES 1.2 PASS`。

## 仍未覆盖

- **听感与混音**：六条 jingle 与 10 首 BGM 的相对音量、以及真机扬声器下的表现，仍归真机验收
  （与既有的「混音」未交付项合并）。
- 本轮没有再引入第 7 条以后的 jingle；85 条里剩下的 79 条不进发行包，也不归档进仓库。
