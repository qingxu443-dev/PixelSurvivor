extends SceneTree

## SEM-ART-001..006: pixel-art atlas, portrait and pose separation.
const Art = preload("res://art.gd")
var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("SEMMELWEIS ART FAILURE: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var textures: Dictionary = Art.build()
	_expect(textures.has("semmelweis_sheet"), "six-pose sprite atlas exists")
	_expect(textures.has("semmelweis_portrait"), "dedicated character portrait exists")
	if textures.has("semmelweis_sheet"):
		var sheet: Texture2D = textures["semmelweis_sheet"]
		_expect(sheet.get_width() == 128 and sheet.get_height() == 20, "atlas is eight 16x20 frames")
		var pixels := sheet.get_image()
		var frame_signatures: Array[int] = []
		for frame in range(7):
			var opaque := 0
			var signature := 0
			for y in range(20):
				for x in range(16):
					var pixel := pixels.get_pixel(frame * 16 + x, y)
					if pixel.a > 0.0:
						opaque += 1
						signature += int(round(pixel.r * 31.0 + pixel.g * 17.0 + pixel.b * 7.0))
			_expect(opaque >= 35, "frame %d is not empty" % frame)
			frame_signatures.append(signature)
		_expect(frame_signatures[0] != frame_signatures[2], "idle and casting poses differ")
		_expect(frame_signatures[2] != frame_signatures[3], "casting and domain poses differ")
		_expect(frame_signatures[0] != frame_signatures[4], "idle and hit poses differ")
		_expect(frame_signatures[0] != frame_signatures[5], "idle and walking poses differ")
		_expect(frame_signatures[5] != frame_signatures[6], "the two walking beats differ")
		# 7 号阵亡帧：像素集中在下方，读起来是"躺下"而不是"缩水"。
		var down_pixels := 0
		var down_top := 20
		for y in range(20):
			for x in range(16):
				if pixels.get_pixel(7 * 16 + x, y).a > 0.0:
					down_pixels += 1
					down_top = mini(down_top, y)
		_expect(down_pixels >= 60, "down frame is not empty (%d px)" % down_pixels)
		_expect(down_top >= 8, "down frame lies in the lower half (top %d)" % down_top)
	if textures.has("semmelweis_portrait"):
		var portrait: Texture2D = textures["semmelweis_portrait"]
		_expect(portrait.get_width() == 64 and portrait.get_height() == 80, "portrait keeps crisp 4x nearest-neighbour scale")
	if failures.is_empty():
		print("SEMMELWEIS ART REGRESSION PASSED")
		quit(0)
	else:
		push_error("SEMMELWEIS ART REGRESSION FAILED: %d" % failures.size())
		quit(1)
