extends RefCounted

## 1.2 batch 28 — 触屏拖动滚动（ScrollContainer 补丁）。
##
## 实机反馈「设置界面滑不了」：Godot 的 ScrollContainer 只处理滚轮与滚动条，
## 触摸拖动默认不滚动；设置页有 19 张卡、编年史正文更长，手机上等于翻不动。
##
## 这里只做两件事：
##   1. ScreenDrag → 按相对位移滚动（手指上移，内容跟着上移）；
##   2. PanGesture（触控板/某些安卓手势）→ 同样换算。
## 不改 ScrollContainer 自己的滚轮/滚动条逻辑，也不拦截点击：
## 只连 gui_input，返回 false 时事件继续冒泡给卡片按钮。

const DEADZONE := 6.0


static func attach(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	if bool(scroll.get_meta("touch_scroll_1_2", false)):
		return
	scroll.set_meta("touch_scroll_1_2", true)
	scroll.gui_input.connect(func(event: InputEvent) -> void:
		handle(scroll, event)
	)


## 纯函数式入口：测试可直接构造事件调用，不依赖真实触摸。
static func handle(scroll: ScrollContainer, event: InputEvent) -> bool:
	if scroll == null:
		return false
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if absf(drag.relative.x) + absf(drag.relative.y) < DEADZONE * 0.25:
			return false
		_apply(scroll, -drag.relative.x, -drag.relative.y)
		return true
	if event is InputEventPanGesture:
		var pan := event as InputEventPanGesture
		_apply(scroll, -pan.delta.x * 24.0, -pan.delta.y * 24.0)
		return true
	return false


static func _apply(scroll: ScrollContainer, dx: float, dy: float) -> void:
	# 直接改会由 ScrollContainer 自己夹到 [0, max]，不在这里重算 max，避免和
	# 动态内容高度不同步时把滚动值写成越界值。
	if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and absf(dx) > 0.01:
		scroll.scroll_horizontal += int(round(dx))
	if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and absf(dy) > 0.01:
		scroll.scroll_vertical += int(round(dy))
