extends SceneTree

## batch 28：长正文页（结算/成就/档案）在 360 高手机上的高度约束。
##
## 实机问题：信息面板原来是一个裸 Label，直接放进居中面板；结算页 20 行统计
## 把整页撑到 486 px，上下都被屏幕裁掉，滑也滑不动。改成 ScrollContainer 后，
## 这里用真实 main.tscn 断言：长文本被限制在可视高度内、可滚动，短文本不多占空白。

var game: Node
var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("UI LAYOUT FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _frame() -> PanelContainer:
	return game.get("overlay").get_child(0).get_child(0) as PanelContainer


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame

	var info: Label = game.get("info")
	var scroll: ScrollContainer = game.get("info_scroll")
	_expect(scroll != null, "info_scroll exists")
	_expect(info.get_parent() == scroll, "info label lives inside the scroll container")

	# 长文本：20 行结算统计。
	var lines: Array[String] = []
	for i in 20:
		lines.append("第 %d 行：伤害 1234 · 承受 567 · 实际治疗 89" % i)
	info.text = "\n".join(lines)
	game.call("show_cards", [{"id": "a", "tag": "T", "name": "再来一局", "desc": "", "color": Color("55d9e8")}])
	game.call("_fit_info_scroll", 360.0)
	await process_frame
	await process_frame
	var tall: float = scroll.custom_minimum_size.y
	_expect(tall <= 146.5, "long body capped for 360-high screens (got %.1f)" % tall)
	_expect(tall >= 72.0, "long body keeps usable height")
	_expect(_frame().size.y <= 358.0, "overlay frame fits 360-high screen (got %.0f)" % _frame().size.y)

	# 长正文确实能滚：把滚动值推到很大的数，应该被夹在 >0 的位置。
	scroll.scroll_vertical = 100000
	await process_frame
	_expect(scroll.scroll_vertical > 0, "long body is scrollable")

	# 短文本：不应该因为容器最小高度留下大片空白。
	info.text = "短说明一行。"
	game.call("_fit_info_scroll", 360.0)
	await process_frame
	var short_h: float = scroll.custom_minimum_size.y
	_expect(short_h < 40.0, "short body does not reserve space (got %.1f)" % short_h)
	_expect(_frame().size.y < 240.0, "short page stays compact (got %.0f)" % _frame().size.y)

	# 设置页（19 张卡）仍然能正常开，正文容器存在。
	game.call("show_settings")
	await process_frame
	_expect(game.get("overlay").visible, "settings overlay visible")

	if failures.is_empty():
		print("UI LAYOUT: assertions=%d failures=0" % assertions)
		print("UI LAYOUT: ALL PASS")
		quit(0)
	else:
		print("UI LAYOUT: assertions=%d failures=%d" % [assertions, failures.size()])
		quit(1)
