extends SceneTree

## 塞梅尔维斯升级卡与图鉴的三列版式回归（规格 §10-P1）。
##
## 只验证"结构与数据同源"，不比较像素：
## 1. 升级卡带 rows 时，卡片里出现真实的 "before→after" 行，且内容不溢出卡片；
## 2. 图鉴分支详情对塞梅尔维斯使用三列 GridContainer，其他角色保持旧版式；
## 3. 同一张卡的 rows 与 SemRules.preview() 逐行一致，没有第二套公式。

const SemRules = preload("res://systems/semmelweis_rules.gd")

var failures: Array[String] = []
var assertions := 0

func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("SEM CARD UI FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _check_upgrade_cards()
	await _check_evolution_compare()
	await _check_codex_curve()
	_report()

func _report() -> void:
	if failures.is_empty():
		print("SEM CARD UI REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("SEM CARD UI REGRESSION FAILED: %d" % failures.size())
		quit(1)

func _new_game() -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("hero", "semmelweis")
	game.call("start_new_run")
	# start_new_run 会按上一局/最近挑战回填模式，把模式重新钉死，避免
	# 存档里的“上次挑战”把生存局变成挑战局（挑战池没有 spreading 分支）。
	game.set("mode_id", "survival")
	game.set("challenge_id", "")
	return game

func _settle(frames: int = 4) -> void:
	for i in range(frames):
		await process_frame

func _labels(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is Label:
			out.append(child)
		_labels(child, out)

func _check_upgrade_cards() -> void:
	var game := _new_game()
	await _settle()
	var offers: Array = []
	var branches := ["coagulation", "red_domain", "circulation", "sacrifice", "spreading"]
	for branch in branches:
		var rows := SemRules.preview(branch, 0)
		offers.append({
			"id": branch, "tag": "角色专属", "name": "%s 1" % str(SemRules.BRANCHES[branch]["name"]),
			"desc": "以生命开启血红之域，靠血液循环维持节奏。", "delta": "",
			"rows": rows, "color": Color("c94b63"),
		})
	game.call("show_cards", offers)
	await _settle()
	var buttons: Array = game.get("card_buttons")
	_expect(buttons.size() == branches.size(), "five branch cards built (%d)" % buttons.size())
	for index in range(buttons.size()):
		var button: Button = buttons[index]
		var layout := button.get_child(0) as Control
		_expect(layout != null, "card %d has a layout" % (index + 1))
		if layout == null:
			continue
		_expect(layout.size.y <= button.size.y + 0.5, "card %d content fits vertically (%.1f <= %.1f)" % [index + 1, layout.size.y, button.size.y])
		_expect(layout.size.x <= button.size.x + 0.5, "card %d content fits horizontally" % (index + 1))
		var labels: Array = []
		_labels(button, labels)
		var has_row := false
		for label in labels:
			if str(label.text).contains("→") and float(label.get_theme_font_size("font_size")) <= 10.0:
				has_row = true
		_expect(has_row, "card %d shows a before->after row" % (index + 1))
		# 卡片数据必须与规则模块逐行一致，防止 UI 自己算第二套。
		var expected := SemRules.preview(branches[index], 0)
		var found := 0
		for row in expected.slice(0, 2):
			var text := SemRules.row_text(row, true)
			for label in labels:
				if str(label.text) == text:
					found += 1
					break
		_expect(found == mini(2, expected.size()), "card %d rows match SemRules.preview" % (index + 1))
	# 立即释放：延迟释放会把 ShapedText 留在引擎退出前，CI 的 ERROR 扫描会判失败。
	game.free()

func _check_evolution_compare() -> void:
	var game := _new_game()
	await _settle()
	# 把鲜血共鸣推到 3 级，再升一级就会弹出该分支的两个进化方案。
	var levels: Dictionary = game.get("skills")
	levels["spreading"] = 3
	game.set("skills", levels)
	game.set("xp", 999)
	game.call("level_up")
	await _settle()
	var buttons: Array = game.get("card_buttons")
	# 进化卡占前两位，通用卡继续补满一行（既有行为，不因对照而改变）。
	_expect(buttons.size() >= 2, "evolution row keeps two options first (%d)" % buttons.size())
	var info_label: Label = game.get("info")
	_expect(str(info_label.text).contains("两方案对照"), "info line announces the comparison")
	var names: Array = []
	for evo_id in SemRules.EVOLUTIONS["spreading"]:
		names.append(str(SemRules.EVOLUTIONS["spreading"][evo_id]["name"]))
	for name in names:
		_expect(str(info_label.text).contains(name), "info line names %s" % name)
	for index in range(mini(2, buttons.size())):
		var button: Button = buttons[index]
		var layout := button.get_child(0) as Control
		_expect(layout != null, "evolution card %d has a layout" % (index + 1))
		if layout == null:
			continue
		_expect(layout.size.y <= button.size.y + 0.5, "evolution card %d content fits (%.1f <= %.1f)" % [index + 1, layout.size.y, button.size.y])
		var labels: Array = []
		_labels(button, labels)
		var points_hit := 0
		for label in labels:
			if str(label.text).begins_with("· "):
				points_hit += 1
		_expect(points_hit >= 1, "evolution card %d lists its numbers (%d)" % [index + 1, points_hit])
	game.free()

func _find_grid(node: Node) -> GridContainer:
	if node is GridContainer:
		return node as GridContainer
	for child in node.get_children():
		var found := _find_grid(child)
		if found != null:
			return found
	return null

func _check_codex_curve() -> void:
	var game := _new_game()
	await _settle()
	var panel = game.call("codex_branch_detail", "semmelweis", "spreading", Color("c94b63"))
	_expect(panel != null, "semmelweis branch detail builds")
	var grid := _find_grid(panel) if panel != null else null
	_expect(grid != null, "semmelweis uses the 3-column curve grid")
	if grid != null:
		_expect(grid.columns == 3, "curve grid has three columns (%d)" % grid.columns)
		# 表头 3 个 + 9 级 × 3 列 = 30 个控件。
		_expect(grid.get_child_count() == 30, "curve grid lists Lv1-10 (%d cells)" % grid.get_child_count())
		var labels: Array = []
		_labels(grid, labels)
		var hits := 0
		for label in labels:
			if str(label.text).contains("→"):
				hits += 1
		_expect(hits >= 9, "every level row shows before->after (%d)" % hits)
	var mage_panel = game.call("codex_branch_detail", "mage", "explode", Color("ff8b43"))
	var mage_grid := _find_grid(mage_panel) if mage_panel != null else null
	_expect(mage_grid == null, "other heroes keep the legacy one-line curve")
	# 两个详情面板是未挂树的临时节点，必须显式释放，否则文字 RID 会漏到退出。
	if panel != null:
		panel.free()
	if mage_panel != null:
		mage_panel.free()
	game.free()
