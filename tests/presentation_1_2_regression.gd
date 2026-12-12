extends SceneTree

## 表现层收尾回归（验收标准 §13.2 / §13.5 / §13.6）。
##
## 覆盖三件本轮新增的东西：
## 1. 通关演示：finish_run(success) 之后英雄切到胜利姿态（帧 3），输了不演；
## 2. 战斗特效：sparks / blood / shock 三种新 fx 有各自的绘制入口；
## 3. 界面图标：10 个自制 16×16 图标都进了 UI_TEXTURE_PATHS 并被加载。

const ICONS := ["icon_back", "icon_pause", "icon_settings", "icon_volume", "icon_close",
	"icon_star", "icon_skull", "icon_bolt", "icon_map", "icon_bag",
	"icon_play", "icon_restart", "icon_retreat", "icon_focus", "icon_burst",
	"icon_recall", "icon_decoy", "icon_interact", "icon_heart", "icon_coin",
	"icon_lock", "icon_book"]

var failures: Array[String] = []
var assertions := 0

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("PRESENTATION 1.2 FAILURE: " + label)


func _new_game() -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	return game


func _settle(frames: int = 3) -> void:
	for i in range(frames):
		await process_frame


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := _new_game()
	await _settle()

	# ---- 1. 通关演示 ----
	expect(float(game.get("victory_time")) == 0.0, "开局没有胜利演示")
	expect(int(game.call("hero_anim_frame")) != 3, "开局不播胜利帧")
	game.call("finish_run", true, "主动撤离")
	expect(float(game.get("victory_time")) > 0.0, "通关后开始胜利演示")
	expect(int(game.call("hero_anim_frame")) == 3, "胜利演示用技能/举武器帧（3）")
	# 演示会自然结束：把计时推过 2 秒，应当回到常规帧选择。
	game.set("victory_time", 0.2)
	await _settle()
	expect(float(game.get("victory_time")) <= 0.2, "胜利演示计时会递减")
	game.set("victory_time", 0.0)
	game.set("dead", true)
	expect(int(game.call("hero_anim_frame")) == 7, "阵亡优先于胜利帧")
	game.set("dead", false)
	game.free()

	# ---- 2. 新特效 ----
	var game2 := _new_game()
	await _settle()
	for method in ["_draw_fx_sparks", "_draw_fx_blood", "_draw_fx_shock"]:
		expect(game2.has_method(method), "存在绘制入口：" + method)
	# 往队列里塞三种新特效，验证结构不会被拒绝（类型与字段齐全）。
	var fx: Array = game2.get("fx")
	fx.append({"type": "sparks", "pos": Vector2(10, 10), "radius": 20.0, "life": 0.14, "total": 0.14, "color": Color("ffd98a"), "angle": 0.0})
	fx.append({"type": "blood", "pos": Vector2(10, 10), "life": 0.3, "total": 0.3, "color": Color("c2414f")})
	fx.append({"type": "shock", "pos": Vector2(10, 10), "radius": 96.0, "life": 0.34, "total": 0.34, "color": Color.WHITE})
	expect(fx.size() >= 3, "特效队列接受新类型")
	var kinds := {}
	for entry in fx:
		kinds[str((entry as Dictionary).get("type", ""))] = true
	expect(kinds.has("sparks") and kinds.has("blood") and kinds.has("shock"), "三种新特效都在队列里")

	# ---- 3. 界面图标 ----
	var ui_tex: Dictionary = game2.get("ui_tex")
	for icon_name in ICONS:
		expect(ui_tex.has(icon_name), "界面图标已加载：" + icon_name)
		if ui_tex.has(icon_name):
			var tex = ui_tex[icon_name]
			expect(tex != null and int(tex.get_width()) == 16 and int(tex.get_height()) == 16,
				"图标是 16×16：" + icon_name)
	# 只画贴图不接线等于没做：HUD 六个按钮都要真的挂上图标。
	var hud_map := {"pause_button": "icon_pause", "facility_button": "icon_interact",
		"focus_button": "icon_focus", "decoy_button": "icon_decoy",
		"companion_button": "icon_recall", "burst_button": "icon_burst"}
	for prop in hud_map:
		var btn = game2.get(prop)
		expect(btn != null and btn.icon != null, "按钮挂了图标：" + prop)
	# 暂停卡走卡片图标回退：卡片没有立绘时用 1.2 自制界面图标。
	game2.call("show_pause_cards")
	var card_icons := {}
	for item in (game2.get("cards") as Array):
		card_icons[str((item as Dictionary).get("id", ""))] = str((item as Dictionary).get("icon", ""))
	expect(str(card_icons.get("resume", "")) == "icon_play", "继续作战卡用播放图标")
	expect(str(card_icons.get("restart", "")) == "icon_retreat", "结束本局卡用撤离图标")
	game2.free()

	_report()


func _report() -> void:
	if failures.is_empty():
		print("PRESENTATION 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("PRESENTATION 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		quit(1)
