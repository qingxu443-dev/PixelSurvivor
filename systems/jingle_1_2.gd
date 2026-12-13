extends RefCounted

## 1.2 WP11 第三批 — 短乐句（music-jingles）选曲、优先级与打断规则。
##
## 素材：Kenney《Music Jingles》（CC0 1.0，85 条），经 open-game-sfx-index 索引收录。
## 本轮取 6 条，按「事件语义 + 时长」挑选，统一转码为 44.1 kHz 单声道 OGG（libvorbis -q:a 4），
## 与 docs/ASSET_SOURCES.md 记录的既有转码口径一致。来源、许可与 SHA-256 见 docs/ASSET_LICENSES.md「1.2 第三批」。
##
## 为什么不塞进 8 个一次性池位：jingle 长 0.5~1.8 秒，抢池位会把打击音挤掉；
## 而且它要压 BGM（ducking），需要独立播放器。本文件只做纯计算，不建节点、不播声音。
##
## 优先级口径（越大越硬）：
##   9 = 局终（通关/失败）：一局只有一次，必须完整响完；
##   8 = 首领登场：压过升级/开箱的余音；
##   6 = 解锁：稀有正向反馈；
##   4 = 升级；
##   3 = 开箱。
## 低优先级正在响时，高优先级立刻可以抢（局终、首领登场不能被前一条挡掉）；
## 同优先级与更低优先级不打断正在响的那条——避免连升级/连开箱叠成一团。
## 注意：高优先级抢播不受冷却限制，但抢播会先 stop 再 play，不会两根波形硬叠。
##
## 状态（2026-12-12）：已入库并接线（升级 / 开箱 / 解锁 ×2 / 首领登场 / 局终），
## 由 godot-validation 与 audio-1-2-tests 两个工作流共同覆盖；混音与听感归真机验收。

const SCHEMA_VERSION := 1
const BUS := "MUSIC"
## jingle 播放时 BGM 压低多少 dB。伴奏仍在，只是退到背景。
const DUCK_DB := -9.0

const TABLE := {
	"jingle_victory": {
		"file": "res://assets/audio/sfx/jingle_victory.ogg",
		"source": "music-jingles/jingles_NES00.ogg",
		"cue": "run_cleared", "priority": 9, "length": 1.76,
		"volume_db": -5.0,
		"desc": "通关 / 撤离成功的收尾乐句（本条最长，配合结算演出）",
	},
	"jingle_defeat": {
		"file": "res://assets/audio/sfx/jingle_defeat.ogg",
		"source": "music-jingles/jingles_SAX07.ogg",
		"cue": "run_failed", "priority": 9, "length": 1.74,
		"volume_db": -6.0,
		"desc": "阵亡 / 撤离失败的收尾乐句（音色与通关区分开，避免听成同一件事）",
	},
	"jingle_boss_intro": {
		"file": "res://assets/audio/sfx/jingle_boss_intro.ogg",
		"source": "music-jingles/jingles_STEEL07.ogg",
		"cue": "boss_spawn", "priority": 8, "length": 1.58,
		"volume_db": -5.0,
		"desc": "首领起身的登场乐句（金属组，和钢铁/熔炉主题同调）",
	},
	"jingle_unlock": {
		"file": "res://assets/audio/sfx/jingle_unlock.ogg",
		"source": "music-jingles/jingles_PIZZI14.ogg",
		"cue": "unlock", "priority": 6, "length": 0.93,
		"volume_db": -7.0,
		"desc": "解锁 / 节点点亮（拨弦组，明亮、不做成战斗音）",
	},
	"jingle_levelup": {
		"file": "res://assets/audio/sfx/jingle_levelup.ogg",
		"source": "music-jingles/jingles_PIZZI06.ogg",
		"cue": "level_up", "priority": 4, "length": 0.70,
		"volume_db": -8.0,
		"desc": "升级提示（batch 28 由 NES13 芯片音换成拨弦短句：同一条素材包里谱心 680→287 Hz，实机反馈『刺耳』消失）",
	},
	"jingle_chest": {
		"file": "res://assets/audio/sfx/jingle_chest.ogg",
		"source": "music-jingles/jingles_NES16.ogg",
		"cue": "chest_open", "priority": 3, "length": 0.54,
		"volume_db": -9.0,
		"desc": "开补给箱（最短的一条，只是「打开了」的一下提示）",
	},
}


static func keys() -> Array:
	var out: Array = TABLE.keys()
	out.sort()
	return out


static func has(id: String) -> bool:
	return TABLE.has(id)


static func entry(id: String) -> Dictionary:
	return TABLE.get(id, {})


static func priority(id: String) -> int:
	return int((TABLE.get(id, {}) as Dictionary).get("priority", 0))


static func length(id: String) -> float:
	return float((TABLE.get(id, {}) as Dictionary).get("length", 0.0))


static func volume_db(id: String) -> float:
	return float((TABLE.get(id, {}) as Dictionary).get("volume_db", -6.0))


## 该不该播：current 为正在播的 id（空串=空闲），elapsed 为它已播多久。
static func should_play(current: String, elapsed: float, incoming: String) -> bool:
	if not TABLE.has(incoming):
		return false
	if current == "":
		return true
	if not TABLE.has(current):
		return true
	if elapsed >= length(current) + 0.02:
		return true  # 实际上已经结束，只是播放器还没回位
	# 只有更硬的才能抢；同级与更低一律让前一条放完。
	return priority(incoming) > priority(current)


## BGM 应该压到多少 dB：有 jingle 在响就压低，否则回到常态。
static func bgm_duck_db(base_db: float, playing: bool) -> float:
	return base_db + DUCK_DB if playing else base_db


static func validate() -> Array:
	var problems: Array = []
	if TABLE.is_empty():
		problems.append("jingle table is empty")
	var seen_cue: Dictionary = {}
	for id in TABLE.keys():
		var e: Dictionary = TABLE[id]
		for field in ["file", "source", "cue", "priority", "length", "volume_db", "desc"]:
			if not e.has(field):
				problems.append("%s missing %s" % [str(id), str(field)])
		if not str(e.get("file", "")).begins_with("res://assets/audio/sfx/"):
			problems.append("%s file must live under assets/audio/sfx" % str(id))
		if not str(e.get("file", "")).ends_with(".ogg"):
			problems.append("%s must be an ogg" % str(id))
		if not str(e.get("source", "")).begins_with("music-jingles/"):
			problems.append("%s source must cite the music-jingles pack" % str(id))
		var p := int(e.get("priority", 0))
		if p < 1 or p > 10:
			problems.append("%s priority out of range" % str(id))
		if float(e.get("length", 0.0)) <= 0.0 or float(e.get("length", 0.0)) > 3.0:
			problems.append("%s length out of range" % str(id))
		if float(e.get("volume_db", 0.0)) > 0.0:
			problems.append("%s volume must not boost" % str(id))
		var cue := str(e.get("cue", ""))
		if cue == "":
			problems.append("%s has no cue" % str(id))
		elif seen_cue.has(cue):
			problems.append("%s duplicates cue %s" % [str(id), cue])
		else:
			seen_cue[cue] = id
	return problems
