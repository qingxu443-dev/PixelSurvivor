# 把七个角色的动作表放大拼成一张图，用来肉眼检查六帧是否真的不同。
extends SceneTree

func _initialize() -> void:
	var Art = load("res://art.gd")
	var textures: Dictionary = Art.build()
	var ids := ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis"]
	var scale := 7
	var cell_w := 96 * scale
	var cell_h := 20 * scale
	var pad := 10
	var out := Image.create(cell_w + pad * 2, (cell_h + pad) * ids.size() + pad, false, Image.FORMAT_RGBA8)
	out.fill(Color("0b0d22"))
	for i in ids.size():
		var key: String = ids[i] + "_sheet"
		if not textures.has(key):
			push_error("missing sheet: " + key)
			continue
		var img: Image = (textures[key] as Texture2D).get_image()
		img.resize(cell_w, cell_h, Image.INTERPOLATE_NEAREST)
		out.blit_rect(img, Rect2i(0, 0, cell_w, cell_h), Vector2i(pad, pad + i * (cell_h + pad)))
		# 帧分隔线：每 16 源像素一条，方便数第几帧。
		for f in range(1, 6):
			var x := pad + f * 16 * scale
			for y in range(pad + i * (cell_h + pad), pad + i * (cell_h + pad) + cell_h):
				out.set_pixel(x, y, Color(0.3, 0.45, 0.6, 0.85))
	out.save_png("/workspace/hero_sheets.png")
	print("HERO SHEETS -> /workspace/hero_sheets.png  ", out.get_width(), "x", out.get_height())
	quit()
