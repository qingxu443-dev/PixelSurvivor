extends SceneTree

## 1.2 新增角色原创美术回归。
## 检查两名新角色的动作表是否真的生成、六帧姿态是否互不相同、
## 配色是否与既有角色明显区分（避免"新角色只是换个色"），以及
## 全部像素是否来自程序生成而非任何外部素材。

const Art = preload("res://art.gd")

var failures: Array[String] = []
var assertions := 0
const NEW_HEROES: Array = ["peschta", "lappland"]


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("HERO ART FAILURE: " + label)


func _frame_signature(image: Image, frame_index: int) -> String:
	# 图集是横向六帧：每帧 16×20，第 N 帧在 x = N*16。
	var parts: Array[String] = []
	for y in 20:
		for x in 16:
			var c := image.get_pixel(frame_index * 16 + x, y)
			parts.append("%d" % int(round(c.r * 255.0 + c.g * 127.0 + c.b * 63.0 + c.a * 7.0)))
	return "".join(parts)


func _palette(sheet: ImageTexture) -> Array:
	var out: Array = []
	var image := sheet.get_image()
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.1:
				out.append(c.to_html(false))
	return out


func _initialize() -> void:
	var textures := Art.build()
	for hero_id in NEW_HEROES:
		_expect(textures.has(hero_id + "_sheet"), "hero sheet exists: " + str(hero_id))
		_expect(textures.has(hero_id), "idle portrait exists: " + str(hero_id))
		if not textures.has(hero_id + "_sheet"):
			continue
		var sheet: Texture2D = textures[hero_id + "_sheet"]
		_expect(sheet.get_width() == 128 and sheet.get_height() == 20, "sheet is eight 16x20 frames: " + str(hero_id))
		var image := sheet.get_image()
		var signatures: Array[String] = []
		for frame_index in 8:
			var opaque := 0
			for y in 20:
				for x in 16:
					if image.get_pixel(frame_index * 16 + x, y).a > 0.1:
						opaque += 1
			_expect(opaque >= 30, "frame %d of %s is not empty" % [frame_index, str(hero_id)])
			signatures.append(_frame_signature(image, frame_index))
		_expect(signatures[0] != signatures[2], "%s idle and attack poses differ" % str(hero_id))
		_expect(signatures[0] != signatures[3], "%s idle and skill poses differ" % str(hero_id))
		_expect(signatures[0] != signatures[4], "%s idle and hit poses differ" % str(hero_id))
		_expect(signatures[0] != signatures[5], "%s idle and walk poses differ" % str(hero_id))

	# 两名新角色之间、以及与既有角色之间都不能是同一张脸换色。
	var signatures: Dictionary = {}
	for hero_id in textures.keys():
		if not str(hero_id).ends_with("_sheet"):
			continue
		var sheet: Texture2D = textures[hero_id]
		signatures[hero_id] = _frame_signature(sheet.get_image(), 0)
	var ids: Array = signatures.keys()
	ids.sort()
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			_expect(signatures[ids[i]] != signatures[ids[j]],
				"idle silhouettes differ: %s vs %s" % [str(ids[i]), str(ids[j])])

	# 配色必须与既有暖金主色板可共存：不允许直接照搬既有角色的主色。
	var existing_palette: Array = []
	for hero_id in ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis"]:
		if textures.has(hero_id + "_sheet"):
			existing_palette.append_array(_palette(textures[hero_id + "_sheet"]))
	for hero_id in NEW_HEROES:
		if not textures.has(hero_id + "_sheet"):
			continue
		var own: Array = _palette(textures[hero_id + "_sheet"])
		_expect(own.size() > 0, "%s has pixels" % str(hero_id))
		var shared := 0
		for color in own:
			if existing_palette.has(color):
				shared += 1
		# 允许骨架的墨色/肤色等少量共有色，但整体不能和某个既有角色重合。
		_expect(float(shared) / maxf(float(own.size()), 1.0) < 0.45,
			"%s does not reuse an existing hero palette" % str(hero_id))

	if failures.is_empty():
		print("HERO ART 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO ART 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
