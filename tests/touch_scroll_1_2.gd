extends SceneTree

## batch 28：触屏拖动滚动。
##
## 实机反馈「设置界面滑不了」：ScrollContainer 只认滚轮与滚动条，触摸拖动不滚。
## 这里真正建一个 ScrollContainer 装超长内容，再塞 InputEventScreenDrag / PanGesture，
## 断言滚动值确实变了、越界被夹住、被禁用的轴一动不动。

const TouchScroll12 = preload("res://systems/touch_scroll_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("TOUCH SCROLL FAILURE: " + label)


func _make_scroll(vertical: bool, horizontal: bool) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(200, 100)
	scroll.custom_minimum_size = Vector2(200, 100)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if vertical else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if horizontal else ScrollContainer.SCROLL_MODE_DISABLED
	var content := Control.new()
	content.custom_minimum_size = Vector2(900, 900)
	scroll.add_child(content)
	root.add_child(scroll)
	return scroll


func _drag(rel: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.relative = rel
	event.position = Vector2(100, 50)
	return event


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var v := _make_scroll(true, false)
	var h := _make_scroll(false, true)
	TouchScroll12.attach(v)
	TouchScroll12.attach(v)  # 重复 attach 不应重复连信号
	_expect(bool(v.get_meta("touch_scroll_1_2", false)), "attach marks scroll")
	await process_frame
	await process_frame

	var before := v.scroll_vertical
	TouchScroll12.handle(v, _drag(Vector2(0, -40)))
	_expect(v.scroll_vertical > before, "vertical drag scrolls down")
	_expect(v.scroll_vertical == before + 40, "vertical drag maps 1:1 (got %d)" % v.scroll_vertical)

	var clamped := v.scroll_vertical
	TouchScroll12.handle(v, _drag(Vector2(0, 100000)))
	_expect(v.scroll_vertical < clamped, "reverse drag scrolls back")
	_expect(v.scroll_vertical == 0, "scroll clamps at top")

	TouchScroll12.handle(h, _drag(Vector2(-50, 0)))
	_expect(h.scroll_horizontal > 0, "horizontal drag scrolls right")

	# 被禁用的轴不该动。
	var v2 := _make_scroll(true, false)
	await process_frame
	TouchScroll12.handle(v2, _drag(Vector2(-80, 0)))
	_expect(v2.scroll_horizontal == 0, "disabled axis ignores horizontal drag")

	# 触控板 pan：手势方向和手指一致（向上推 = 内容向下翻），0.5 格 ≈ 12 px。
	var v3 := _make_scroll(true, false)
	await process_frame
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(0, -0.5)
	TouchScroll12.handle(v3, pan)
	_expect(v3.scroll_vertical > 0, "pan gesture scrolls")

	# 无关事件不得改滚动。
	var v4 := _make_scroll(true, false)
	await process_frame
	TouchScroll12.handle(v4, InputEventMouseButton.new())
	_expect(v4.scroll_vertical == 0, "unrelated event ignored")

	if failures.is_empty():
		print("TOUCH SCROLL: assertions=%d failures=0" % assertions)
		print("TOUCH SCROLL: ALL PASS")
		quit(0)
	else:
		print("TOUCH SCROLL: assertions=%d failures=%d" % [assertions, failures.size()])
		quit(1)
