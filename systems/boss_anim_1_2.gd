extends RefCounted

## Boss 攻击动作的逐帧分解（1.2 §13.2）。
##
## 立绘只有一张，所以「动作」靠姿态量承担：后仰蓄力 → 压缩闪光 → 前扑释放 → 回收。
## 全部只影响绘制，不改判定；命中窗口仍然由 boss_timer / delayed_zones 决定。
## 放在独立模块里是为了能在 headless 下直接断言，不必起整局。

## 预警（蓄力）总时长，与 main.gd 里 `boss_timer <= 1.15` 的阈值保持一致。
const TELEGRAPH := 1.15
## 释放后的前扑时长；超过这个时间就该回到待机，避免动作粘在身上。
const RELEASE := 0.24

## 返回一个姿态字典：
## stage  idle / windup / brace / release
## lean   -1..1，负数是后仰、正数是朝玩家前扑（乘 size 得到像素位移）
## scale  立绘缩放倍率
## glow   核心发光强度 0..1
## ring   释放冲击环进度 0..1，0 表示不画
static func pose(entry: Dictionary, time: float, target: Vector2) -> Dictionary:
	var out := {"stage": "idle", "lean": 0.0, "scale": 1.0, "glow": 0.0, "ring": 0.0}
	var at: Vector2 = entry.get("pos", target)
	var toward := at.direction_to(target)
	# 朝玩家的横向分量：立绘是正面像，只能靠左右偏移读出「往哪边打」。
	var lateral := clampf(toward.x, -1.0, 1.0)
	if bool(entry.get("boss_warning", false)):
		var t := clampf(time - float(entry.get("boss_attack_started_at", time)), 0.0, TELEGRAPH)
		var progress := t / TELEGRAPH
		if progress < 0.85:
			out.stage = "windup"
			out.lean = -0.11 * progress * lateral
			out.scale = 1.0 - 0.05 * progress
			out.glow = 0.18 + 0.42 * progress * progress
		else:
			# 最后 0.17 秒是「压缩蓄满」：缩到最小、抖一下、亮到接近过曝。
			out.stage = "brace"
			out.lean = -0.11 * lateral
			out.scale = 0.93 + 0.015 * sin(time * 46.0)
			out.glow = 0.88
		return out
	var since := time - float(entry.get("boss_release_at", -999.0))
	if since >= 0.0 and since < RELEASE:
		var p := since / RELEASE
		out.stage = "release"
		out.lean = 0.24 * (1.0 - p) * lateral
		out.scale = 1.07 - 0.07 * p
		out.glow = 0.85 * (1.0 - p)
		out.ring = p
		return out
	# 待机：二阶段以后呼吸更快，但幅度不变，免得看起来像在抽搐。
	var phase := int(entry.get("boss_phase", 1))
	out.scale = 1.0 + 0.018 * sin(time * (2.4 if phase < 2 else 3.4))
	out.glow = 0.0
	return out
