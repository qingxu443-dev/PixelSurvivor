extends RefCounted

## 1.2 batch 28 — HUD 右上角布局（纯计算，可单测）。
##
## 实机截图反馈：撤离局的「守点中」目标面板、击败/碎片计数面板与暂停/地图按钮
## 在右上角互相压字（面板宽度 226 + 计数面板 112 都从右边缘往左摆，必然重叠）。
## 这里把右上角改成**一列**：
##
##     [暂停][地图]   [击败 / 碎片]
##                    [撤离目标面板]
##
## 列宽随屏宽收敛（640 逻辑宽下 226，窄屏最多占 42%），按钮固定在列左侧，
## 这样面板再长也不会压到按钮，按钮再多也不会压到面板。
## 只做几何，不画东西：main.gd 用它算 Rect2，测试直接断言不重叠。

const COLUMN_MAX := 226.0
const COLUMN_MIN := 150.0
const COLUMN_RATIO := 0.42
const MARGIN := 6.0
const GAP := 6.0
const TOP := 10.0
const KILLS_H := 46.0
const EXTRACTION_H := 86.0
const BUTTON_W := 64.0
const BUTTON_H := 28.0


static func column_width(screen_width: float) -> float:
	return minf(COLUMN_MAX, maxf(COLUMN_MIN, screen_width * COLUMN_RATIO))


## 右上角一列的全部矩形。key：column / kills / extraction / pause / map。
static func top_right(screen_width: float) -> Dictionary:
	var w := column_width(screen_width)
	var column := Rect2(screen_width - w - MARGIN, TOP, w, KILLS_H)
	var extraction := Rect2(column.position.x, column.end.y + GAP, w, EXTRACTION_H)
	var button_x := column.position.x - GAP - BUTTON_W
	var pause := Rect2(button_x, TOP, BUTTON_W, BUTTON_H)
	var map := Rect2(button_x, pause.end.y + GAP, BUTTON_W, BUTTON_H)
	return {
		"column": column,
		"kills": column,
		"extraction": extraction,
		"pause": pause,
		"map": map,
	}


## 两个矩形是否真的重叠（贴边不算）。测试与运行时都能用。
static func overlaps(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b, false)


## 中间可用区：左栏（200 宽）与右列之间。模式名、事件名、Boss 血条都放这里，
## 宽度不够时自动收窄，不再压到右边的计数面板上。
static func center_span(screen_width: float) -> Rect2:
	var left := 210.0
	# 右边界要让开「暂停 / 地图」两个按钮，否则中间计时面板会被按钮压住。
	var right := screen_width - column_width(screen_width) - MARGIN - GAP - BUTTON_W - 8.0
	var w := clampf(right - left, 120.0, 210.0)
	var x := left + maxf(0.0, (right - left) - w) * 0.5
	return Rect2(x, 0.0, w, 0.0)


## 屏幕太窄（列会压到中间计时器）时，返回 true，调用方可以只保留计数行。
static func is_narrow(screen_width: float) -> bool:
	return screen_width < 420.0
