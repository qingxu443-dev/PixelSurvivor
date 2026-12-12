extends SceneTree

## Boss 攻击动作分解回归（验收标准 §13.2）。
##
## 立绘只有一张，动作靠姿态量承担：后仰蓄力 → 压缩闪光 → 前扑释放 → 回收。
## 这里只验姿态曲线本身，不验像素：headless 下就能跑，不必起整局。

const BossAnim = preload("res://systems/boss_anim_1_2.gd")

var failures: Array[String] = []
var assertions := 0

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("BOSS ANIM 1.2 FAILURE: " + label)


func _entry(warning: bool, started: float) -> Dictionary:
	return {"pos": Vector2(0, 0), "boss_warning": warning, "boss_attack_started_at": started, "boss_phase": 1}


func _initialize() -> void:
	# 1) 待机：只有呼吸，没有位移，没有冲击环。
	var idle := BossAnim.pose({"pos": Vector2(0, 0), "boss_phase": 1}, 1.0, Vector2(100, 0))
	expect(str(idle["stage"]) == "idle", "待机阶段是 idle")
	expect(absf(float(idle["lean"])) < 0.001, "待机不位移")
	expect(float(idle["ring"]) == 0.0, "待机没有冲击环")
	expect(float(idle["glow"]) == 0.0, "待机核心不发光")
	var idle_t2: Dictionary = BossAnim.pose({"pos": Vector2.ZERO, "boss_phase": 2}, 1.0, Vector2(100, 0))
	expect(float(idle_t2["scale"]) > 0.95 and float(idle_t2["scale"]) < 1.05, "二阶段呼吸幅度仍在 5% 内")

	# 2) 蓄力：朝右目标时后仰（lean 为负），随时间单调变亮、变矮。
	var w0 := BossAnim.pose(_entry(true, 10.0), 10.02, Vector2(100, 0))
	var w_mid := BossAnim.pose(_entry(true, 10.0), 10.45, Vector2(100, 0))
	var w_end := BossAnim.pose(_entry(true, 10.0), 10.0 + BossAnim.TELEGRAPH * 0.93, Vector2(100, 0))
	expect(str(w0["stage"]) == "windup", "预警开头是 windup")
	expect(str(w_mid["stage"]) == "windup", "预警中段是 windup")
	expect(str(w_end["stage"]) == "brace", "预警末尾进入 brace")
	expect(float(w0["lean"]) < 0.0, "朝右目标时后仰（lean 为负）")
	expect(float(w_mid["glow"]) > float(w0["glow"]), "蓄力过程中核心变亮")
	expect(float(w_mid["scale"]) < float(w0["scale"]), "蓄力过程中立绘压低")
	expect(float(w_end["glow"]) > 0.8, "压缩蓄满时接近过曝")
	expect(float(w_end["scale"]) < 0.96, "压缩蓄满时立绘更矮")
	# 朝左目标时符号相反：动作要"对着人"，不能只朝右后仰。
	var left := BossAnim.pose(_entry(true, 10.0), 10.45, Vector2(-100, 0))
	expect(float(left["lean"]) > 0.0, "朝左目标时后仰方向翻转")
	# 蓄力不能超过 TELEGRAPH：给一个远大于窗口的时间，仍应停在 brace。
	var late := BossAnim.pose(_entry(true, 10.0), 30.0, Vector2(100, 0))
	expect(str(late["stage"]) == "brace", "超出窗口仍停在 brace（不闪到别处）")

	# 3) 释放：前扑，冲击环从 0 走到 1，0.24 秒后收干净。
	var r0 := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0, "boss_warning": false}, 20.02, Vector2(100, 0))
	var r_mid := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0, "boss_warning": false}, 20.12, Vector2(100, 0))
	var r_end := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0, "boss_warning": false}, 20.30, Vector2(100, 0))
	expect(str(r0["stage"]) == "release", "释放开头是 release")
	expect(float(r0["lean"]) > 0.0 and float(r0["lean"]) <= 0.25, "释放时朝目标前扑且幅度受限")
	expect(float(r0["ring"]) > 0.0 and float(r0["ring"]) < 0.2, "冲击环从很小开始")
	expect(float(r_mid["ring"]) > float(r0["ring"]), "冲击环随时间扩张")
	expect(float(r_end["glow"]) < 0.01, "释放结束核心熄灭")
	expect(str(r_end["stage"]) == "idle", "释放结束后回到待机")
	expect(float(r_end["ring"]) == 0.0, "释放结束后不再画冲击环")
	# 释放阶段朝左目标时，前扑方向同样翻转。
	var r_left := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0, "boss_warning": false}, 20.02, Vector2(-100, 0))
	expect(float(r_left["lean"]) < 0.0, "释放阶段朝左目标时前扑方向翻转")

	# 4) 边界：刚好落在窗口端点上不能出现"双阶段"或负数。
	var edge := BossAnim.pose(_entry(true, 10.0), 10.0 + BossAnim.TELEGRAPH, Vector2(100, 0))
	expect(str(edge["stage"]) == "brace", "t = TELEGRAPH 落在 brace")
	var zero := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 0.0, "boss_warning": false}, 0.0, Vector2(100, 0))
	expect(float(zero["ring"]) >= 0.0 and float(zero["ring"]) <= 1.0, "冲击环取值在 0..1")
	expect(str(zero["stage"]) == "release", "t = release_at 也算 release 的第 0 帧")

	# 5) 逐帧：抬手 4 格 / 压缩 1 格 / 挥击 3 格，角度按帧跳变而不是连续插值。
	expect(BossAnim.total_frames() == 8, "一次攻击共 8 格")
	expect(BossAnim.frame_of("windup", 0.0) == 0, "抬手第 0 格")
	expect(BossAnim.frame_of("windup", 0.30) == 1, "抬手第 1 格")
	expect(BossAnim.frame_of("windup", 0.60) == 2, "抬手第 2 格")
	expect(BossAnim.frame_of("windup", 0.99) == 3, "抬手第 3 格")
	expect(BossAnim.frame_of("release", 0.0) == 0, "挥击第 0 格")
	expect(BossAnim.frame_of("release", 0.50) == 1, "挥击第 1 格")
	expect(BossAnim.frame_of("release", 0.92) == 2, "挥击第 2 格")
	var a0 := BossAnim.pose(_entry(true, 10.0), 10.05, Vector2(100, 0))
	var a1 := BossAnim.pose(_entry(true, 10.0), 10.30, Vector2(100, 0))
	var a3 := BossAnim.pose(_entry(true, 10.0), 10.90, Vector2(100, 0))
	expect(int(a0["frame"]) == 0 and int(a1["frame"]) == 1 and int(a3["frame"]) == 3, "抬手逐格推进")
	# 同一格内小幅推进，角度不变：说明是离散帧，不是插值。
	var a1_late := BossAnim.pose(_entry(true, 10.0), 10.36, Vector2(100, 0))
	expect(int(a1_late["frame"]) == 1, "同格内不跳帧")
	expect((a1_late["arm_dir"] as Vector2).is_equal_approx(a1["arm_dir"] as Vector2), "同格内手臂角度不动")
	expect(not (a0["arm_dir"] as Vector2).is_equal_approx((a1["arm_dir"] as Vector2)), "跨格手臂角度跳变")
	expect(float(a3["arm_reach"]) > float(a0["arm_reach"]), "抬手越举越展")
	expect(float(a0["lean"]) > float(a3["lean"]), "抬手越举越后仰")
	# 手臂朝目标镜像：朝左目标时 x 分量取反、y 不变。
	var a1_left := BossAnim.pose(_entry(true, 10.0), 10.30, Vector2(-100, 0))
	expect(is_equal_approx((a1_left["arm_dir"] as Vector2).x, -(a1["arm_dir"] as Vector2).x), "手臂随目标镜像")
	expect(is_equal_approx((a1_left["arm_dir"] as Vector2).y, (a1["arm_dir"] as Vector2).y), "镜像只翻横向")
	# 挥击：斩击弧只在这三格出现，第 1 格最亮。
	var s0 := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0}, 20.02, Vector2(100, 0))
	var s1 := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0}, 20.12, Vector2(100, 0))
	var s2 := BossAnim.pose({"pos": Vector2.ZERO, "boss_release_at": 20.0}, 20.22, Vector2(100, 0))
	expect(float(s0["slash"]) > 0.0 and float(s2["slash"]) > 0.0, "挥击起手与收势都带弧光")
	expect(float(s1["slash"]) > float(s0["slash"]) and float(s1["slash"]) >= float(s2["slash"]), "挥出那格最亮")
	expect(float(BossAnim.pose({"pos": Vector2.ZERO}, 1.0, Vector2(100, 0))["slash"]) == 0.0, "待机不画弧光")
	expect(float(idle["arm_reach"]) == 0.0, "待机不画独立手臂")

	_report()

func _report() -> void:
	if failures.is_empty():
		print("BOSS ANIM 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("BOSS ANIM 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		quit(1)
