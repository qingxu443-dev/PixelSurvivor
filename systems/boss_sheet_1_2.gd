extends RefCounted

## 1.2 P1-01 美术终稿 — Boss 帧表的取帧规则（纯计算）。
##
## 贴图：assets/art_1_2/boss_<id>_sheet.png，由 tools/art_1_2/gen_extra.py 生成。
## 布局 4×4，每格 96×96：
##   row0 0-3   idle（呼吸四格）
##   row1 4-7   windup（抬手四格，角度/后仰与 boss_anim_1_2.gd 的表同源）
##   row2 8     brace（压缩蓄满）
##   row2 9-11  release（挥出三格）
##   row3 12-13 phase（二阶段转换）
##   row3 14-15 expose（弱点暴露）
##
## 为什么单独一层：帧号决定"画哪一格"，和"画多大/什么颜色"分开，
## 这样取帧逻辑能在 headless 里直接断言，不必起一整局。

const FRAME := 96
const COLS := 4
const ROWS := 4
const IDLE_FRAMES := 4
const WINDUP_FRAMES := 4
const RELEASE_FRAMES := 3
## 待机帧的播放速度：每秒切几格。3.2 格/秒 ≈ 呼吸节奏，不至于抽帧。
const IDLE_FPS := 3.2

static func total_frames() -> int:
	return COLS * ROWS

static func sheet_key(boss_id: String) -> String:
	return "boss_" + boss_id + "_sheet"

## 状态 + 阶段帧号 + 时钟 → 帧表里的第几格。
## 优先级：暴露 > 重启/阶段 > 攻击动作 > 待机。
static func frame_for(stage: String, frame: int, exposed: bool, reboot: bool, phase: int, time: float) -> int:
	if exposed:
		return 14 + int(floor(maxf(time, 0.0) * 6.0)) % 2
	if reboot:
		return 12 + int(floor(maxf(time, 0.0) * 4.0)) % 2
	if phase >= 2 and stage == "idle":
		# 二阶段的待机用转换帧里较稳的一格，读起来"已经变了"但不是一直闪。
		return 12
	match stage:
		"windup":
			return 4 + clampi(frame, 0, WINDUP_FRAMES - 1)
		"brace":
			return 8
		"release":
			return 9 + clampi(frame, 0, RELEASE_FRAMES - 1)
		_:
			return int(floor(maxf(time, 0.0) * IDLE_FPS)) % IDLE_FRAMES

## 帧号 → 图集内的矩形。越界自动夹到最后一格，避免画到空白区域。
static func region(index: int) -> Rect2:
	var i := clampi(index, 0, COLS * ROWS - 1)
	return Rect2(float((i % COLS) * FRAME), float((i / COLS) * FRAME), float(FRAME), float(FRAME))

## 帧表是否覆盖了所有需要画的阶段（给回归用）。
static func stages_covered() -> Array:
	return ["idle", "windup", "brace", "release", "phase", "expose"]
