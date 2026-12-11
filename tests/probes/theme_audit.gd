extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var theme := load("res://addons/pixel_ui_scifi/themes/pixel_survivor_gold.tres") as Theme
	if theme == null:
		push_error("THEME AUDIT FAIL: theme did not load")
		quit(1); return
	print("THEME AUDIT: loaded, default_font_size=", theme.default_font_size)
	# 验证 Button normal/hover/pressed/disabled 四个状态的九宫格纹理都在
	var sb_normal := theme.get_stylebox("normal", "Button") as StyleBoxTexture
	var sb_hover := theme.get_stylebox("hover", "Button") as StyleBoxTexture
	var sb_pressed := theme.get_stylebox("pressed", "Button") as StyleBoxTexture
	var sb_disabled := theme.get_stylebox("disabled", "Button") as StyleBoxTexture
	var ok := sb_normal != null and sb_hover != null and sb_pressed != null and sb_disabled != null
	if not ok or sb_normal.texture == null:
		push_error("THEME AUDIT FAIL: button styleboxes missing")
		quit(1); return
	print("THEME AUDIT: button normal tex=", sb_normal.texture.get_size(), " margins=", sb_normal.texture_margin_left, "/", sb_normal.texture_margin_top)
	# 暖金强调色检查：normal 边框像素应为暖金（R 明显大于 B）
	var img := sb_normal.texture.get_image()
	var goldish := false
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > c.b + 0.2:
				goldish = true
	if not goldish:
		push_error("THEME AUDIT FAIL: no warm-gold pixels found in button")
		quit(1); return
	# 字体加载
	if theme.default_font == null:
		push_error("THEME AUDIT FAIL: default font missing")
		quit(1); return

	# --- 全局默认主题（阶段3）：暖金样式 + CJK 安全字体 ---
	var global_theme := load("res://addons/pixel_ui_scifi/themes/project_global.tres") as Theme
	if global_theme == null:
		push_error("THEME AUDIT FAIL: global theme did not load")
		quit(1); return
	# 全局主题不能带 ASCII-only 像素字体，否则中文界面变方块
	if global_theme.default_font != null:
		push_error("THEME AUDIT FAIL: global theme has ASCII font (breaks CJK)")
		quit(1); return
	# 全局主题必须保留暖金九宫格
	var gsb := global_theme.get_stylebox("normal", "Button") as StyleBoxTexture
	if gsb == null or gsb.texture == null:
		push_error("THEME AUDIT FAIL: global theme lost warm-gold stylebox")
		quit(1); return
	# project.godot 必须指向全局主题
	var cfg := ConfigFile.new()
	cfg.load("res://project.godot")
	var custom := str(cfg.get_value("gui", "theme/custom", ""))
	if custom != "res://addons/pixel_ui_scifi/themes/project_global.tres":
		push_error("THEME AUDIT FAIL: project global theme not configured: " + custom)
		quit(1); return
	print("THEME AUDIT PASS: warm-gold palette, 9-slice margins, project global theme CJK-safe")
	quit(0)
