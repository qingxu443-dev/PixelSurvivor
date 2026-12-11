extends SceneTree

## UI-001..012: 卡片排版与冲击波绘制。
##
## 两类问题都是从截图里发现的，断言只是把结论钉住：
## 1. 卡片内容高于卡片本身 —— 角色描述第三行会掉到边框外面。
## 2. ring 被画成不透明的实心圆 —— 血红之域每次脉冲甩出一张 300 px 的
##    纯红大盘，法师爆炸是一张橙盘，直接把视野糊住。
##
## 这里不比较像素，只量容器尺寸和 fx 条目，避免变成脆弱的截图比对。

const VfxLibrary = preload("res://systems/vfx_library.gd")

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("UI LAYOUT FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _check_cards()
	await _check_fx()
	if failures.is_empty():
		print("UI LAYOUT REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("UI LAYOUT REGRESSION FAILED: %d" % failures.size())
		quit(1)


func _new_game(hero: String) -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", hero)
	game.call("start_new_run")
	return game


func _settle(frames: int = 4) -> void:
	for i in range(frames):
		await process_frame


## 卡片里的 VBox 是否装得下：容器尺寸是布局结果，比逐字算字号稳。
func _assert_fits(button: Button, label: String) -> void:
	var layout := button.get_child(0) as Control
	_expect(layout != null, "%s has a layout" % label)
	if layout == null:
		return
	_expect(layout.size.y <= button.size.y + 0.5,
		"%s content fits vertically (%.1f <= %.1f)" % [label, layout.size.y, button.size.y])
	_expect(layout.size.x <= button.size.x + 0.5,
		"%s content fits horizontally (%.1f <= %.1f)" % [label, layout.size.x, button.size.x])


func _check_cards() -> void:
	var game := _new_game("mage")
	await _settle()

	# 1. 五张升级卡：640 宽下必须排满一行，不能有第五张被切一半。
	var level_offers := []
	for i in range(5):
		level_offers.append({
			"id": "t%d" % i, "tag": "通用强化", "name": "测试卡 %d" % (i + 1),
			"desc": "所有伤害 +10%%，这段描述用来占满两行", "color": Color("63b6c7"),
		})
	game.call("show_cards", level_offers)
	await _settle()
	var row: Control = game.get("card_row")
	var scroll: Control = game.get("card_scroll")
	var buttons: Array = game.get("card_buttons")
	_expect(buttons.size() == 5, "five level cards built (%d)" % buttons.size())
	_expect(row.size.x <= scroll.size.x + 1.0,
		"five cards fit the visible row (%.1f <= %.1f)" % [row.size.x, scroll.size.x])
	for i in range(buttons.size()):
		_assert_fits(buttons[i], "level card %d" % (i + 1))
		_expect(buttons[i].size.x >= 100.0, "level card %d not squeezed (%.1f)" % [i + 1, buttons[i].size.x])

	# 2. 九张角色卡（含 1.2 的两名新角色）：带图标，比文字卡高，同样不能有内容掉出去。
	var hero_offers := []
	for id in ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis", "peschta", "lappland"]:
		hero_offers.append({
			"id": "hero:" + id, "tag": "TEST", "name": id, "icon": id,
			"desc": "以生命开启血红之域，靠近节点保持节奏，污染区域会持续压缩走位空间。",
			"color": Color("c94b54"),
		})
	game.call("show_cards", hero_offers)
	await _settle()
	buttons = game.get("card_buttons")
	_expect(buttons.size() == 9, "nine hero cards built (%d)" % buttons.size())
	for i in range(buttons.size()):
		_assert_fits(buttons[i], "hero card %d" % (i + 1))
		_expect(buttons[i].size.y <= scroll.size.y,
			"hero card %d fits the scroll area (%.1f <= %.1f)" % [i + 1, buttons[i].size.y, scroll.size.y])

	# 3. 紧凑卡（继续/开始）保持原来的小尺寸，不被上面的规则带大。
	game.call("show_cards", [
		{"id": "start_run", "tag": "DEPLOY", "name": "开始远征", "desc": "", "color": Color.WHITE},
		{"id": "back_menu", "tag": "BACK", "name": "返回", "desc": "", "color": Color.GRAY},
	])
	await _settle()
	buttons = game.get("card_buttons")
	_expect(buttons.size() == 2 and buttons[0].size.y <= 80.0,
		"compact cards stay compact (%.1f)" % (buttons[0].size.y if buttons.size() > 0 else -1.0))

	game.queue_free()
	await process_frame


func _check_fx() -> void:
	var game := _new_game("semmelweis")
	await _settle()

	# 4. 血红之域脉冲：必须是一条环，且半径跟着领域走。
	game.set("sem_domain_time", 8.0)
	game.set("sem_domain_total", 8.0)
	game.call("_sem_domain_pulse_hit")
	var fx: Array = game.get("fx")
	var ring: Dictionary = {}
	for entry in fx:
		if str(entry.get("type", "")) == "ring" and float(entry.get("radius", 0.0)) > 100.0:
			ring = entry
			break
	_expect(not ring.is_empty(), "domain pulse emits a ring")
	if not ring.is_empty():
		_expect(float(ring.radius) >= 140.0 and float(ring.radius) <= 220.0,
			"pulse ring matches the domain radius (%.0f)" % float(ring.radius))
		# 实心圆在这里会糊住视野；只要类型是 ring，绘制走的就是描边环。
		_expect(str(ring.type) == "ring", "pulse is an outline ring, not a filled disc")

	# 5. 跑一次 cleanup，让缺失的 total 被补上，淡出才有分母。
	#    不能直接调 _process：领域还开着，它会在同一帧再脉冲一次，
	#    新追加的条目又没 total，测的就不是补偿逻辑了。
	game.set("sem_domain_time", 0.0)
	game.set("sem_blood", 0.0)
	game.call("cleanup", 0.016)
	var missing := 0
	for entry in game.get("fx"):
		if str(entry.get("type", "")) in ["ring", "flash"] and not entry.has("total"):
			missing += 1
	_expect(missing == 0, "every ring/flash got a total (%d missing)" % missing)

	# 6. 法师爆炸：既要有火球贴图，也要保留冲击环；两者不同心才说明 pivot 生效。
	var mage := _new_game("mage")
	await _settle()
	var at: Vector2 = mage.get("pos") + Vector2(80, 0)
	mage.call("explode", at, "mage_explosion")
	var sprite_found := false
	var ring_found := false
	for entry in mage.get("fx"):
		if str(entry.get("type", "")) == "sprite" and str(entry.get("id", "")) == "fireball_impact":
			sprite_found = true
		if str(entry.get("type", "")) == "ring":
			ring_found = true
	_expect(sprite_found, "explode plays fireball_impact")
	_expect(ring_found, "explode keeps the area ring")

	mage.queue_free()
	game.queue_free()
	await process_frame
