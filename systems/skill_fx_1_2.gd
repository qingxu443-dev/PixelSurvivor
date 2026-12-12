extends RefCounted

## 技能施法的逐帧表现（batch 7）。
##
## 之前技能只有"环 + 闪光"这类一次性矢量特效，看不出施法过程，也分不出是哪个技能。
## 这里把施法拆成三格：收束 → 爆发 → 消散，每格的形状按技能族固定，
## 同一族复用同一套几何，只是颜色和半径不同。
##
## 纯静态 + 不依赖场景，headless 下可以直接断言帧号与形状表。

## 一次施法固定三格，不做插值。
const FRAMES := 3

## 技能族 → 形状 / 主题色 / 半径系数。kind 由调用点按技能名给出。
const KINDS := {
	"rune": {"shape": "diamond", "color": "8fe3ff", "radius": 1.0, "prio": 2},
	"slash": {"shape": "fan", "color": "9effc7", "radius": 1.15, "prio": 2},
	"sight": {"shape": "crosshair", "color": "ffd166", "radius": 0.9, "prio": 2},
	"gear": {"shape": "gear", "color": "e0a96d", "radius": 1.0, "prio": 2},
	"well": {"shape": "implode", "color": "b79bff", "radius": 1.2, "prio": 2},
	"blade": {"shape": "blades", "color": "bfe4ff", "radius": 1.05, "prio": 3},
	"blood": {"shape": "sigil", "color": "ff5f7a", "radius": 1.25, "prio": 3},
	"rift": {"shape": "rift", "color": "8b63ff", "radius": 1.1, "prio": 3},
	"thorn": {"shape": "bramble", "color": "c25a5a", "radius": 1.0, "prio": 2},
}

## 同时最多几条施法特效。高难度后期同屏十来个技能时，只保留最要紧的几条；
## 火花/血点这类噪声优先级 1，超预算时先被淘汰。
const MAX_LIVE := 6
## 同位置同技能在收束格内重复触发时不再新建条目，而是"刷新"现有那条，
## 避免多目标技能一次结算就刷出四五张同形符文。
const MERGE_DISTANCE := 40.0
## 剩余寿命高于总时长的这个比例才算「还在收束格」，可以合并。
const MERGE_WINDOW := 0.55

## 每格对应的进度区间（从 1 开始往下掉，和 fx 的 life/total 一致）。
static func frame_of(k: float) -> int:
	var p := clampf(k, 0.0, 0.999)
	return clampi(int((1.0 - p) * float(FRAMES)), 0, FRAMES - 1)

## 某一格的阶段名，给动效语气用：收束 / 爆发 / 消散。
static func phase_name(frame: int) -> String:
	match frame:
		0:
			return "charge"
		1:
			return "burst"
	return "fade"

static func spec(kind: String) -> Dictionary:
	if KINDS.has(kind):
		return KINDS[kind]
	return {"shape": "ring", "color": "ffffff", "radius": 1.0, "prio": 1}

## 技能族的绘制优先级：3 = 招牌技能（血域/群刃/裂隙），2 = 常规技能，1 = 未登记。
static func priority(kind: String) -> int:
	return int(spec(kind).get("prio", 1))

static func kinds() -> Array:
	return KINDS.keys()
