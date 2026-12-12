extends RefCounted

## 1.2 循环底噪（batch 9）。
##
## 1.1 的 8 个音效池位都是「一次性」播放器：起播、播完归还，没有循环概念。
## `core/entity_feedback.gd` 里 `foe_drone_approach`（追踪无人机接近）和
## `world_facility_hum`（设施运转）标着 `loop=true`，素材也早就入仓，但一直没有
## 能循环播放、按距离衰减、离场淡出的通道，所以这两条一直没启用。
##
## 这里只放**纯计算**：给定听者与声源点，算出该给多少增益；以及按秒推进淡入淡出。
## 真正的 AudioStreamPlayer 挂在 `main.gd`（渲染/播放层），本模块可在 headless 断言。

## 底噪刷新间隔（秒）。每帧算一次没必要，10 Hz 足够跟手。
const TICK := 0.10
## 淡入淡出时长（秒）。硬切会"啪"一声，尤其在循环点上。
const FADE_TIME := 0.35
## 低于这个增益就当静音，直接停播放器。
const SILENT := 0.004

## 两类底噪的距离曲线。`full` 以内满增益，`range` 之外静音，中间线性衰减。
const VOICES := {
	"drone": {
		"sfx": "foe_drone_approach", "full": 120.0, "range": 520.0,
		"floor_db": -30.0, "ceil_db": -13.0,
		"note": "追踪无人机接近：靠近才听得见，远了自动退场",
	},
	"hum": {
		"sfx": "world_facility_hum", "full": 110.0, "range": 280.0,
		"floor_db": -34.0, "ceil_db": -15.0,
		"note": "设施运转底噪：跟着设施存活启停，离场淡出",
	},
}


static func voices() -> Array:
	var out: Array = VOICES.keys()
	out.sort()
	return out


static func spec(voice: String) -> Dictionary:
	if VOICES.has(voice):
		return VOICES[voice]
	return {"sfx": "", "full": 0.0, "range": 0.0, "floor_db": -60.0, "ceil_db": -60.0, "note": ""}


static func sfx_key(voice: String) -> String:
	return str(spec(voice).get("sfx", ""))


## 距离 → 增益 0..1。内圈满、外圈零，中间线性；负数距离按 0 处理。
static func gain_at(voice: String, distance: float) -> float:
	var s := spec(voice)
	var full := float(s.get("full", 0.0))
	var reach := float(s.get("range", 0.0))
	if reach <= full or reach <= 0.0:
		return 0.0
	var d := maxf(distance, 0.0)
	if d <= full:
		return 1.0
	if d >= reach:
		return 0.0
	return clampf(1.0 - (d - full) / (reach - full), 0.0, 1.0)


## 增益 → 分贝。增益 0 时不要返回 -inf，返回 floor 让淡出最后一段也听得见。
static func gain_to_db(voice: String, gain: float) -> float:
	var s := spec(voice)
	var floor_db := float(s.get("floor_db", -60.0))
	var ceil_db := float(s.get("ceil_db", -60.0))
	var g := clampf(gain, 0.0, 1.0)
	if g <= 0.0:
		return floor_db
	return lerpf(floor_db, ceil_db, g)


## 一批声源里挑最近的活声源。`points` 元素只要求是 Vector2 或带 `pos` 的字典。
static func nearest(listener: Vector2, points: Array) -> Dictionary:
	var best := {"index": -1, "distance": INF}
	for i in points.size():
		var raw: Variant = points[i]
		var at: Vector2
		if raw is Vector2:
			at = raw
		elif raw is Dictionary:
			at = Vector2((raw as Dictionary).get("pos", Vector2.ZERO))
		else:
			continue
		var d := listener.distance_to(at)
		if d < float(best["distance"]):
			best = {"index": i, "distance": d}
	return best


## 一帧（或一拍）的目标增益：有声源就按最近的距离算，没有就 0。
static func target_gain(voice: String, listener: Vector2, points: Array) -> float:
	if points.is_empty():
		return 0.0
	var near := nearest(listener, points)
	if int(near.get("index", -1)) < 0:
		return 0.0
	return gain_at(voice, float(near.get("distance", INF)))


## 把当前增益朝目标推进一步。返回推进后的值（调用方负责写回状态）。
static func approach(current: float, target: float, delta: float) -> float:
	if delta <= 0.0:
		return clampf(current, 0.0, 1.0)
	var step := delta / maxf(FADE_TIME, 0.001)
	var c := clampf(current, 0.0, 1.0)
	if c < target:
		return minf(target, c + step)
	if c > target:
		return maxf(target, c - step)
	return c


static func is_audible(gain: float) -> bool:
	return gain > SILENT
