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
	"rune": {"shape": "diamond", "color": "8fe3ff", "radius": 1.0},
	"slash": {"shape": "fan", "color": "9effc7", "radius": 1.15},
	"sight": {"shape": "crosshair", "color": "ffd166", "radius": 0.9},
	"gear": {"shape": "gear", "color": "e0a96d", "radius": 1.0},
	"well": {"shape": "implode", "color": "b79bff", "radius": 1.2},
	"blade": {"shape": "blades", "color": "bfe4ff", "radius": 1.05},
	"blood": {"shape": "sigil", "color": "ff5f7a", "radius": 1.25},
	"rift": {"shape": "rift", "color": "8b63ff", "radius": 1.1},
	"thorn": {"shape": "bramble", "color": "c25a5a", "radius": 1.0},
}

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
	return {"shape": "ring", "color": "ffffff", "radius": 1.0}

static func kinds() -> Array:
	return KINDS.keys()
