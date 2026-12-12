extends SceneTree

## 1.2 P1-01 Boss 帧表取帧回归。
##
## 验的是「哪一格配哪个动作」这条映射，不验画面：
##   - 帧号必须落在 0..15，且每个阶段至少覆盖到一格互不相同的格子；
##   - 帧号 → 图集矩形必须是 96×96 且不越出 384×384；
##   - 暴露/重启/阶段三件事的优先级高于动作，不能被 idle 帧盖掉。
## 画面观感仍归真机人工验收。

const BossSheet = preload("res://systems/boss_sheet_1_2.gd")

var failures: Array[String] = []
var assertions := 0

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("BOSS SHEET 1.2 FAILURE: " + label)


func _initialize() -> void:
	# 1) idle 四格在动：3 格/秒，1 秒内应该跨过 4 格。
	var idle_seen := {}
	for t in [0.0, 0.35, 0.66, 0.97]:
		idle_seen[BossSheet.frame_for("idle", 0, false, false, 1, t)] = true
	expect(idle_seen.size() == 4, "idle 在 1 秒内循环四格")

	# 2) 蓄力 4 格、压缩 1 格、挥击 3 格，各占不同的格子。
	var windup := []
	for f in 4:
		windup.append(BossSheet.frame_for("windup", f, false, false, 1, 0.0))
	expect(windup == [4, 5, 6, 7], "windup 按帧号直取 4..7")
	expect(BossSheet.frame_for("brace", 0, false, false, 1, 0.0) == 8, "brace 固定第 8 格")
	var release := []
	for f in 3:
		release.append(BossSheet.frame_for("release", f, false, false, 1, 0.0))
	expect(release == [9, 10, 11], "release 按帧号直取 9..11")

	# 3) 优先级：暴露 > 重启 > 动作。
	expect(BossSheet.frame_for("windup", 2, true, true, 1, 0.1) >= 14, "暴露压过动作")
	expect(BossSheet.frame_for("release", 1, false, true, 1, 0.1) in [12, 13], "重启压过动作")
	expect(BossSheet.frame_for("idle", 0, false, false, 2, 0.0) == 12, "二阶段待机用转换帧")

	# 4) 越界与负数不得画到图集外：帧号夹在 0..15。
	var bad := [
		BossSheet.frame_for("windup", 99, false, false, 1, 0.0),
		BossSheet.frame_for("release", -3, false, false, 1, 0.0),
		BossSheet.frame_for("idle", 0, false, false, 1, -5.0),
		BossSheet.frame_for("unknown_stage", 0, false, false, 1, 3.7),
	]
	for idx in bad:
		expect(idx >= 0 and idx <= 15, "帧号在 0..15：" + str(idx))

	# 5) 帧号 → 矩形：96×96，且在 384×384 内。
	for idx in range(0, 16):
		var r: Rect2 = BossSheet.region(idx)
		expect(r.size == Vector2(96, 96), "第 %d 格尺寸 96×96" % idx)
		expect(r.position.x >= 0.0 and r.position.y >= 0.0, "第 %d 格起点非负" % idx)
		expect(r.end.x <= 384.0 and r.end.y <= 384.0, "第 %d 格不越界" % idx)
	expect(BossSheet.region(-1) == BossSheet.region(0), "负帧号夹到第 0 格")
	expect(BossSheet.region(99) == BossSheet.region(15), "超界帧号夹到最后一格")

	# 6) 两个 Boss 各有一张帧表，命名规则和生成器一致。
	expect(BossSheet.sheet_key("furnace_overseer") == "boss_furnace_overseer_sheet", "熔炉帧表 key")
	expect(BossSheet.sheet_key("warden_zero_ai") == "boss_warden_zero_ai_sheet", "零号帧表 key")
	expect(BossSheet.total_frames() == 16, "帧表共 16 格")
	expect(BossSheet.stages_covered().size() == 6, "六个阶段都登记")

	if failures.is_empty():
		print("BOSS SHEET 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("BOSS SHEET 1.2 FAIL: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
