extends SceneTree

## PixelSurvivor 1.1 UI 样板页：主菜单 / 战斗HUD / 升级选择。
## 使用 Pixel UI Sci-Fi Free 的暖金变体主题，隔离展示，不接入正式游戏 UI。
## 用法：xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/probes/theme_showcase.gd

const GOLD := Color("ffc830")
const CYAN := Color("55d9e8")
const RED := Color("ef5364")
const INK := Color("0e1118")
const PAPER := Color("161b24")

var theme: Theme
var layer: CanvasLayer

func _initialize() -> void:
	call_deferred("_run")

func _shot(tag: String) -> void:
	for i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("SHOWCASE %s: no image" % tag); return
	var path := "/workspace/ui_sample_%s.png" % tag
	var err := img.save_png(path)
	print("SHOWCASE %s %dx%d err=%d" % [tag, img.get_width(), img.get_height(), err])

func _mk_theme() -> Theme:
	return load("res://addons/pixel_ui_scifi/themes/pixel_survivor_gold.tres") as Theme

func _new_button(text: String, variation: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.theme = theme
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 22)
	if variation != "":
		b.theme_type_variation = variation
	return b

func _new_label(text: String, color: Color, size: int = 8) -> Label:
	var l := Label.new()
	l.text = text
	l.theme = theme
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	return l

func _clear() -> void:
	if is_instance_valid(layer):
		layer.free()
	layer = CanvasLayer.new()
	root.add_child(layer)

func _page_base(title_text: String) -> Control:
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.theme = theme
	layer.add_child(root_ctrl)
	var bg := ColorRect.new()
	bg.color = INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(bg)
	var title := _new_label(title_text, GOLD, 8)
	title.position = Vector2(12, 8)
	root_ctrl.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.5)
	rule.position = Vector2(12, 20)
	rule.size = Vector2(210, 1)
	root_ctrl.add_child(rule)
	return root_ctrl

func _menu() -> void:
	_clear()
	var p := _page_base("// PIXELSURVIVOR  v1.1")
	var sub := _new_label("SELECT OPERATION MODE", CYAN)
	sub.position = Vector2(12, 28); p.add_child(sub)
	var modes := ["SURVIVAL  -  STANDARD", "INFINITE  -  ENDLESS", "CHALLENGE  -  TRIALS"]
	for i in modes.size():
		var b := _new_button(modes[i])
		b.position = Vector2(20, 44 + i * 26)
		b.size = Vector2(190, 22)
		if i == 0: b.theme_type_variation = "" 
		p.add_child(b)
	var b2 := _new_button("CODEX / SETTINGS")
	b2.position = Vector2(20, 126); b2.size = Vector2(92, 20); p.add_child(b2)
	var back := _new_button("BACK")
	back.position = Vector2(118, 126); back.size = Vector2(92, 20); p.add_child(back)
	var foot := _new_label("UI THEME: PIXEL UI SCI-FI FREE (GOLD)", Color("8a8f9c"))
	foot.position = Vector2(12, 166); p.add_child(foot)

func _hud() -> void:
	_clear()
	var p := _page_base("// COMBAT HUD")
	# 生命条
	var hp_lbl := _new_label("HULL", GOLD); hp_lbl.position = Vector2(12, 28); p.add_child(hp_lbl)
	var hpbg := ColorRect.new(); hpbg.color = Color("2a1c14"); hpbg.position = Vector2(44, 30); hpbg.size = Vector2(120, 7); p.add_child(hpbg)
	var hp := ColorRect.new(); hp.color = RED; hp.position = Vector2(44, 30); hp.size = Vector2(88, 7); p.add_child(hp)
	# 经验条（青色科技信息色少量）
	var xplbl := _new_label("XP", CYAN); xplbl.position = Vector2(12, 40); p.add_child(xplbl)
	var xpbg := ColorRect.new(); xpbg.color = Color("14222a"); xpbg.position = Vector2(44, 42); xpbg.size = Vector2(120, 5); p.add_child(xpbg)
	var xp := ColorRect.new(); xp.color = CYAN; xp.position = Vector2(44, 42); xp.size = Vector2(66, 5); p.add_child(xp)
	# 时间/击杀
	var stat := _new_label("TIME 02:34   KILLS 128   LV 12", PAPER); stat.add_theme_color_override("font_color", Color("d8dee9")); stat.position = Vector2(12, 54); p.add_child(stat)
	# 技能槽（PanelContainer + InsetPanel 变体）
	for i in range(4):
		var slot := PanelContainer.new()
		slot.theme = theme
		slot.theme_type_variation = "InsetPanel"
		slot.position = Vector2(12 + i * 28, 70)
		slot.custom_minimum_size = Vector2(24, 24)
		var ic := _new_label(["Q","W","E","R"][i], GOLD)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(ic)
		p.add_child(slot)
	var pause := _new_button("II  PAUSE")
	pause.position = Vector2(160, 8); pause.size = Vector2(58, 18); p.add_child(pause)

func _levelup() -> void:
	_clear()
	var p := _page_base("// LEVEL UP  -  CHOOSE ONE")
	var titles := ["COAGULATE", "RED DOMAIN", "CIRCULATION"]
	var descs := ["BOLT DMG +12%, PIERCE +1", "FIELD RADIUS +8%, PULSE +12%", "HIT HEAL 3, CD 0.60s"]
	var tags := ["MAIN", "ULT", "AUX"]
	var colors := [GOLD, RED, CYAN]
	for i in range(3):
		var card := PanelContainer.new()
		card.theme = theme
		card.theme_type_variation = "InsetPanel"
		card.position = Vector2(10, 32 + i * 42)
		card.custom_minimum_size = Vector2(206, 38)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		card.add_child(vb)
		var t := _new_label("[%s] %s" % [tags[i], titles[i]], colors[i])
		vb.add_child(t)
		var d := _new_label(descs[i], Color("c8ced9"))
		vb.add_child(d)
		var b := _new_button("SELECT")
		b.custom_minimum_size = Vector2(80, 16)
		vb.add_child(b)
		p.add_child(card)

func _run() -> void:
	theme = _mk_theme()
	root.content_scale_factor = 3.0
	_menu();    await _shot("menu")
	_hud();     await _shot("hud")
	_levelup(); await _shot("levelup")
	print("SHOWCASE DONE")
	quit(0)
