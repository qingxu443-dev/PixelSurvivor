extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var t := load("res://addons/pixel_ui_scifi/themes/project_global.tres") as Theme
	if t == null:
		push_error("GLOBAL THEME FAIL: did not load")
		quit(1); return
	if t.default_font != null:
		push_error("GLOBAL THEME FAIL: default font present (would break CJK)")
		quit(1); return
	var btn := t.get_stylebox("normal", "Button") as StyleBoxTexture
	if btn == null or btn.texture == null:
		push_error("GLOBAL THEME FAIL: button stylebox missing")
		quit(1); return
	var img := btn.texture.get_image()
	var goldish := false
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > c.b + 0.2:
				goldish = true
	if not goldish:
		push_error("GLOBAL THEME FAIL: no warm-gold pixels")
		quit(1); return
	print("GLOBAL THEME PASS: warm-gold styleboxes, no ASCII font (CJK-safe), default_size=", t.default_font_size)
	quit(0)
