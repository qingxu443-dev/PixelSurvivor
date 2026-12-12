extends SceneTree

## 1.2 角色动作表回归（WP7）。
##
## 验的是「动作表的帧数、帧序、关键帧真的不一样」：
## 8 帧 × 16×20，0/1 待机、2 攻击、3 技能、4 受击、5/6 行走两拍、7 倒地。
## 只比对像素，不看画面好不好看——观感仍归真机。

const Art = preload("res://art.gd")

var failures: Array[String] = []
var assertions := 0

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO ANIM FAILURE: " + label)


func _frame_stats(image: Image, frame: int) -> Dictionary:
	var count := 0
	var sum_y := 0.0
	var min_y := 999
	var max_y := -1
	for y in range(20):
		for x in range(16):
			var c := image.get_pixel(frame * 16 + x, y)
			if c.a <= 0.02:
				continue
			count += 1
			sum_y += float(y)
			min_y = mini(min_y, y)
			max_y = maxi(max_y, y)
	return {"count": count, "mean_y": (sum_y / float(count)) if count > 0 else 0.0,
		"min_y": min_y, "max_y": max_y}


func _pixels(image: Image, frame: int) -> PackedByteArray:
	var out := PackedByteArray()
	for y in range(20):
		for x in range(16):
			var c := image.get_pixel(frame * 16 + x, y)
			out.append(int(round(c.a * 255.0)))
			out.append(int(round(c.r * 255.0)))
			out.append(int(round(c.g * 255.0)))
			out.append(int(round(c.b * 255.0)))
	return out


func _initialize() -> void:
	for hero_id in ["peschta", "lappland", "phase", "mage"]:
		if not Art.HERO_LOOKS.has(hero_id):
			expect(false, "HERO_LOOKS 缺少角色：" + hero_id)
			continue
		var sheet: ImageTexture = Art._build_hero_sheet(hero_id)
		expect(sheet.get_width() == 128, "%s 动作表宽 128（8 帧）" % hero_id)
		expect(sheet.get_height() == 20, "%s 动作表高 20" % hero_id)
		var image := sheet.get_image()
		var stats := []
		for frame in range(8):
			var st := _frame_stats(image, frame)
			stats.append(st)
			expect(int(st["count"]) > 60, "%s 第 %d 帧不是空帧" % [hero_id, frame])
		# 行走两拍必须真的不同，否则切帧等于没切
		expect(_pixels(image, 5) != _pixels(image, 6), "%s 5/6 行走两拍不同" % hero_id)
		# 倒地帧：重心明显比待机低
		expect(float(stats[7]["mean_y"]) > float(stats[0]["mean_y"]) + 3.0, "%s 倒地帧重心更低" % hero_id)
		expect(int(stats[7]["max_y"]) >= 18, "%s 倒地帧贴到底部" % hero_id)
		# 攻击/技能必须和待机不同，否则状态切换看不出来
		expect(_pixels(image, 2) != _pixels(image, 0), "%s 攻击帧不同于待机" % hero_id)
		expect(_pixels(image, 3) != _pixels(image, 0), "%s 技能帧不同于待机" % hero_id)
	if failures.is_empty():
		print("HERO ANIM 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("HERO ANIM 1.2 FAIL: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
