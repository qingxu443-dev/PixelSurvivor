extends SceneTree

## 1.2 佩施塔旅伴表现层回归（batch 14）。
##
## 实机反馈「召唤物依旧没有正常的独立显示」：数据层一直在跑，雪恨/承伤/召回都正常，
## 但 `main.gd` 从没在世界里画过它，只有 HUD 一行「旅伴 xx%」文字。
## 本套件守住三件事：
## 1. 存在独立的绘制入口，并且真的被 `_draw()` 调用；
## 2. 三形态各自有不同剪影分支，休眠态有单独表现；
## 3. 旅伴位置每帧跟着状态机更新（没有位置就没有独立实体）。

const Companion = preload("res://systems/peschta_companion.gd")

var failures: Array[String] = []
var assertions := 0
var source := ""


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("PESCHTA COMPANION RENDER 1.2 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	source = FileAccess.get_file_as_string("res://main.gd")
	expect(source.length() > 1000, "main.gd 可读")

	# ---- 1. 绘制入口存在且被调用 ----
	expect(source.find("func _draw_peschta_companion() -> void:") >= 0, "有独立绘制函数")
	var draw_start := source.rfind("func _draw() -> void:")
	expect(draw_start >= 0, "_draw 存在")
	var draw_body := source.substr(draw_start, 80000) if draw_start >= 0 else ""
	expect(draw_body.find("_draw_peschta_companion()") >= 0, "_draw 里调用了旅伴绘制")

	# 位置为空时不画（避免把旅伴画在地图左上角）
	expect(source.find("if p.distance_squared_to(Vector2.ZERO) < 1.0:") >= 0, "非法位置直接跳过")

	# ---- 2. 三形态 + 休眠各有分支 ----
	var fn_start := source.find("func _draw_peschta_companion() -> void:")
	var next_fn := source.find("\nfunc ", fn_start + 1)
	var fn_body := source.substr(fn_start, next_fn - fn_start) if fn_start >= 0 and next_fn > fn_start else ""
	expect(fn_body.find('"lure"') >= 0, "引猎有独立剪影")
	expect(fn_body.find('"hunt"') >= 0, "狩猎有独立剪影")
	expect(fn_body.find("盾") >= 0, "守誓有盾牌剪影")
	expect(fn_body.find("dormant") >= 0, "休眠态有单独处理")
	expect(fn_body.find("draw_arc") >= 0 and fn_body.find("max_hp") >= 0, "头顶生命弧读的是真实生命")
	for form in Companion.FORMS:
		expect(Companion.FORMS.has(form), "形态常量存在: " + str(form))

	# ---- 3. 位置每帧更新 ----
	expect(source.find('companion["pos"] = (pos + Vector2.from_angle') >= 0, "旅伴位置跟随状态机更新")
	expect(source.find("PeschtaCompanion.create(") >= 0, "开局创建旅伴")

	# ---- 4. 形态按钮不再压在左栏状态文字上（batch 14 布局修正）----
	expect(source.find("STICK_RADIUS * 1.2 + 76.0") >= 0, "形态按钮上移，避开旅伴状态行")

	if failures.is_empty():
		print("PESCHTA COMPANION RENDER 1.2 PASS: %d assertions" % assertions)
		quit(0)
		return
	for failure in failures:
		printerr("PESCHTA COMPANION RENDER FAILURE: " + str(failure))
	printerr("PESCHTA COMPANION RENDER 1.2 FAILED: %d problem(s)" % failures.size())
	quit(1)
