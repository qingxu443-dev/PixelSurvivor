extends RefCounted

## Boss 攻击动作的逐帧分解（1.2 §13.2）。
##
## 立绘只有一张，所以「动作」分两层承担：
##   1) 姿态量：后仰蓄力 → 压缩闪光 → 前扑释放 → 回收；
##   2) 逐帧表：每个阶段切成固定张数，手臂角度/伸展/斩击弧按帧跳变，
##      读起来是一格一格的挥击，而不是一条平滑插值曲线。
## 全部只影响绘制，不改判定；命中窗口仍然由 boss_timer / delayed_zones 决定。
## 放在独立模块里是为了能在 headless 下直接断言，不必起整局。

## 预警（蓄力）总时长，与 main.gd 里 `boss_timer <= 1.15` 的阈值保持一致。
const TELEGRAPH := 1.15
## 释放后的前扑时长；超过这个时间就该回到待机，避免动作粘在身上。
const RELEASE := 0.24

## 逐帧张数：蓄力 4 格（抬手→抬高→过肩→举到极限）、压缩 1 格、挥击 3 格（起手/挥出/收势）。
const WINDUP_FRAMES := 4
const BRACE_FRAMES := 1
const RELEASE_FRAMES := 3

## 每格的手臂角度（度，0 朝右，正数为屏幕下方）与伸展长度（相对 size）。
## 朝左目标时 x 分量取反，角度自然镜像，不用另写一套表。
const WINDUP_ARMS := [[35.0, 0.62], [5.0, 0.78], [-30.0, 0.92], [-62.0, 1.02]]
const BRACE_ARM := [-70.0, 1.04]
const RELEASE_ARMS := [[8.0, 1.20], [58.0, 1.30], [34.0, 1.02]]
## 挥击三格的斩击弧亮度：起手淡、挥出最亮、收势淡出。
const RELEASE_SLASH := [0.55, 1.0, 0.32]
## 蓄力四格的躯干后仰量，逐格加深，不做插值。
const WINDUP_LEAN := [-0.03, -0.07, -0.10, -0.115]
## 挥击三格的躯干前扑量。
const RELEASE_LEAN := [0.20, 0.26, 0.20]

## 一次攻击总格数，给界面/回归用。
static func total_frames() -> int:
	return WINDUP_FRAMES + BRACE_FRAMES + RELEASE_FRAMES

## 阶段内进度 → 帧号。progress 传 0..1；越界自动夹住。
static func frame_of(stage: String, progress: float) -> int:
	var p := clampf(progress, 0.0, 0.999)
	match stage:
		"windup":
			return clampi(int(p * float(WINDUP_FRAMES)), 0, WINDUP_FRAMES - 1)
		"release":
			return clampi(int(p * float(RELEASE_FRAMES)), 0, RELEASE_FRAMES - 1)
	return 0

static func _arm(deg: float, reach: float, lateral: float) -> Array:
	# 屏幕坐标 y 向下，sin 就是"往下"的方向；横向按目标位置镜像。
	var s := -1.0 if lateral < 0.0 else 1.0
	var rad := deg_to_rad(deg)
	return [Vector2(s * cos(rad), sin(rad)).normalized(), reach]

## 返回一个姿态字典：
## stage  idle / windup / brace / release
## frame  该阶段内的第几格（0 起）
## lean   -1..1，负数是后仰、正数是朝玩家前扑（乘 size 得到像素位移）
## scale  立绘缩放倍率
## glow   核心发光强度 0..1
## ring   释放冲击环进度 0..1，0 表示不画
## arm_dir / arm_reach  挥击手臂方向与长度（size 的倍数）；arm_reach 为 0 表示不画
## slash  斩击弧亮度 0..1，0 表示不画
static func pose(entry: Dictionary, time: float, target: Vector2) -> Dictionary:
	var out := {"stage": "idle", "frame": 0, "lean": 0.0, "scale": 1.0, "glow": 0.0, "ring": 0.0,
		"arm_dir": Vector2.ZERO, "arm_reach": 0.0, "slash": 0.0}
	var at: Vector2 = entry.get("pos", target)
	var toward := at.direction_to(target)
	# 朝玩家的横向分量：立绘是正面像，只能靠左右偏移读出「往哪边打」。
	var lateral := clampf(toward.x, -1.0, 1.0)
	var facing := 1.0 if lateral >= 0.0 else -1.0
	if bool(entry.get("boss_warning", false)):
		var t := clampf(time - float(entry.get("boss_attack_started_at", time)), 0.0, TELEGRAPH)
		var progress := t / TELEGRAPH
		if progress < 0.85:
			# 抬手四格：后仰一格比一格深，手臂一格一格举过肩。
			var f := frame_of("windup", progress / 0.85)
			var arm := _arm(float(WINDUP_ARMS[f][0]), float(WINDUP_ARMS[f][1]), lateral)
			out.stage = "windup"
			out.frame = f
			out.lean = float(WINDUP_LEAN[f]) * facing
			out.scale = 1.0 - 0.05 * progress
			out.glow = 0.18 + 0.42 * progress * progress
			out.arm_dir = arm[0]
			out.arm_reach = float(arm[1])
		else:
			# 最后 0.17 秒是「压缩蓄满」：缩到最小、抖一下、亮到接近过曝。
			var arm := _arm(float(BRACE_ARM[0]), float(BRACE_ARM[1]), lateral)
			out.stage = "brace"
			out.frame = 0
			out.lean = -0.11 * facing
			out.scale = 0.93 + 0.015 * sin(time * 46.0)
			out.glow = 0.88
			out.arm_dir = arm[0]
			out.arm_reach = float(arm[1])
		return out
	var since := time - float(entry.get("boss_release_at", -999.0))
	if since >= 0.0 and since < RELEASE:
		var p := since / RELEASE
		var f := frame_of("release", p)
		var arm := _arm(float(RELEASE_ARMS[f][0]), float(RELEASE_ARMS[f][1]), lateral)
		out.stage = "release"
		out.frame = f
		out.lean = float(RELEASE_LEAN[f]) * facing
		out.scale = 1.07 - 0.07 * p
		out.glow = 0.85 * (1.0 - p)
		out.ring = p
		out.arm_dir = arm[0]
		out.arm_reach = float(arm[1])
		out.slash = float(RELEASE_SLASH[f])
		return out
	# 待机：二阶段以后呼吸更快，但幅度不变，免得看起来像在抽搐。
	var phase := int(entry.get("boss_phase", 1))
	out.scale = 1.0 + 0.018 * sin(time * (2.4 if phase < 2 else 3.4))
	out.glow = 0.0
	return out
