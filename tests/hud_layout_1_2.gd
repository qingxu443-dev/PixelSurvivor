extends SceneTree

## batch 28：HUD 右上角布局（纯计算）。
##
## 实机截图里「守点中」目标面板、击败/碎片计数面板和暂停/地图按钮互相压字。
## 这里锁住几何：一列两行 + 按钮在列左侧，任何一条边都不许相交。

const HudLayout12 = preload("res://systems/hud_layout_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("HUD LAYOUT FAILURE: " + label)


func _initialize() -> void:
	for width in [360.0, 420.0, 640.0, 800.0, 1024.0, 1280.0]:
		var lay: Dictionary = HudLayout12.top_right(width)
		var kills: Rect2 = lay["kills"]
		var extraction: Rect2 = lay["extraction"]
		var pause: Rect2 = lay["pause"]
		var map: Rect2 = lay["map"]
		_expect(not HudLayout12.overlaps(kills, extraction), "kills overlaps extraction @%d" % int(width))
		_expect(not HudLayout12.overlaps(pause, kills), "pause overlaps kills @%d" % int(width))
		_expect(not HudLayout12.overlaps(map, extraction), "map overlaps extraction @%d" % int(width))
		_expect(not HudLayout12.overlaps(pause, map), "pause overlaps map @%d" % int(width))
		_expect(not HudLayout12.overlaps(pause, extraction), "pause overlaps extraction @%d" % int(width))
		_expect(absf(extraction.position.y - (kills.end.y + HudLayout12.GAP)) < 0.01, "extraction gap @%d" % int(width))
		_expect(extraction.end.y <= 360.0, "extraction leaves screen bottom @%d" % int(width))
		_expect(pause.position.x >= 0.0, "pause pushed off left edge @%d" % int(width))
		_expect(kills.end.x <= width - 1.0, "column past right edge @%d" % int(width))

	# 列宽收敛：640 及更宽固定 226，窄屏按 42% 收缩但不低于 150。
	_expect(absf(HudLayout12.column_width(640.0) - 226.0) < 0.01, "640 column width")
	_expect(absf(HudLayout12.column_width(1280.0) - 226.0) < 0.01, "wide column width stays 226")
	_expect(HudLayout12.column_width(360.0) >= 150.0, "narrow column floor")
	_expect(HudLayout12.column_width(360.0) < HudLayout12.column_width(640.0), "column shrinks on narrow")

	# 贴边不算重叠：面板贴在一起时不误报。
	_expect(not HudLayout12.overlaps(Rect2(0, 0, 10, 10), Rect2(10, 0, 10, 10)), "touching edges counted as overlap")
	_expect(HudLayout12.overlaps(Rect2(0, 0, 10, 10), Rect2(9, 0, 10, 10)), "1px overlap missed")

	if failures.is_empty():
		print("HUD LAYOUT: assertions=%d failures=0" % assertions)
		print("HUD LAYOUT: ALL PASS")
		quit(0)
	else:
		print("HUD LAYOUT: assertions=%d failures=%d" % [assertions, failures.size()])
		quit(1)
