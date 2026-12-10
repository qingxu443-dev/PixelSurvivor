# 像素图：用字符画生成贴图。想换造型直接改字符
# o=描边 a=主色 b=亮色 w=白 d=暗色 .=透明

const SHAPES := {
	"mage": [".....a.....", "....aaa....", "...aabaa...", "..aaaaaaa..", "..ooooooo..", "..owbbbwo..", "..obbbbbo..", ".aaooooaaa.", "aaaaabaaaaa", "..aaa.aaa..", "..dd...dd.."],
	"sniper": ["...ooooo...", "..oaaaaao..", "..oawwwao..", "..oaaaaao..", "...ooooo...", ".daaabaddww", "dwwwwwwwwww", ".daaaaad...", "...aaaaa...", "...aa.aa...", "..dd...dd.."],
	"engineer": ["...aaaaa...", "..aabbbaa..", ".aaaaaaaaa.", "..obbbbbo..", "..obwbwbo..", "ddooooooodd", "ddaaawaaadd", "ddaawwwaadd", "..aaaaaaa..", "...aa.aa...", "..dd...dd.."],
	"warden": ["....www....", "..ww...ww..", ".w..ooo..w.", "w..oaaao..w", "...awawa...", "...oaaao...", "..aabbbaa..", ".aaabwbaaa.", "..aaabaaa..", ".aaaaaaaaa.", "aaa.aaa.aaa"],
	"knight":[".....w....b","...ooooo..b","..oaaaaao.b","..obbbbbo.b","..oaaaaao.b",".aaooooaaab","aaaawwaaaww","aaaawwaaa.d","..aaaaaaa..","...aa.aa...","..dd...dd.."],
	"phase":["....ww.....","...wbbbw...","..wbaaabw..",".wbaaooabw.","wbaaaaaaabw",".wbaababw..","..wbaaabw..","...wbbbw...","....w.w....","...a...a...","..dd...dd.."],
	"semmelweis": ["....aaa....", "...aabaa...", "..aaaaaaa..", "..owbbbwo..", "..obwbwbo..", ".aaaaaaaaa.", "aaabbbbaaaa", ".aabwwwbaa.", "..aaaaaaa..", "...aa.aa...", "..dd...dd.."],
	"grunt": ["a.......a", ".a.....a.", "..aaaaa..", ".aaaaaaa.", "aawoaowaa", "aaaaaaaaa", ".adwdwda.", "..aaaaa..", ".a.a.a.a."],
	"runner": ["....a....", "...aba...", "...aaa...", "d.awawa.d", "ddaaaaadd", "d..aaa..d", "...ada...", "....d....", "....d...."],
	"shooter": [".....ooo.....", "....obbbo....", "...obwwwbo...", "...obbbbbo...", ".aaaaaaaaaaa.", "aawaawaawaawa", ".ddddddddddd.", "...d.....d..."],
	"tank": ["...ooooo...", ".ooaaaaaoo.", ".oaadaaaao.", "oaaaaaabaao", "oawwaaawwao", "oawoaaaowao", "oaaaaaaaaao", "oadaooooaao", ".oaaaaadao.", ".ooaaaaaoo.", "...ooooo..."],
	"dasher": ["......a......", ".....aba.....", ".....awa.....", "....aawaa....", "..aaaaaaaaa..", "aaaaadadaaaaa", "a...ada.a...a", ".....b.b.....", ".....w.w....."],
}
const COLORS := {
	"mage": "ff7a2f", "sniper": "35d0ff", "engineer": "ffd23f", "warden": "b78bff", "knight": "7dffb0", "phase": "55d9e8", "semmelweis": "c94b63",
	"grunt": "e8434f", "runner": "ff9d2e", "shooter": "55e06a", "tank": "9a7b66", "dasher": "f04fd0",
}

static func build() -> Dictionary:
	var textures = {}
	for id in SHAPES:
		var rows = SHAPES[id]
		var base = Color(COLORS[id])
		var image = Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var c = rows[y][x]
				var color = Color(0, 0, 0, 0)
				if c == "a": color = base
				elif c == "b": color = base.lightened(0.45)
				elif c == "d": color = base.darkened(0.45)
				elif c == "o": color = Color("15132b")
				elif c == "w": color = Color.WHITE
				image.set_pixel(x, y, color)
		textures[id] = ImageTexture.create_from_image(image)
	var sem_sheet := _build_semmelweis_sheet()
	textures["semmelweis_sheet"] = sem_sheet
	textures["semmelweis_portrait"] = _build_semmelweis_portrait(sem_sheet)
	return textures



static func _paint_pixel_rect(image: Image, frame: int, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(20, y + h)):
		for px in range(maxi(0, x), mini(16, x + w)):
			image.set_pixel(frame * 16 + px, py, color)


static func _build_semmelweis_sheet() -> ImageTexture:
	# Six crisp 16x20 frames: idle A/B, cast, blood-domain, hit and walk.
	var image := Image.create(96, 20, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var ink := Color("241725")
	var hair := Color("4a2038")
	var hair_light := Color("8c3854")
	var skin := Color("f0c6b4")
	var skin_shadow := Color("bd7d83")
	var coat := Color("eee7dc")
	var coat_shadow := Color("a99aa4")
	var red := Color("a72e4b")
	var red_light := Color("ed657b")
	var brass := Color("d9bd82")
	var boot := Color("332638")
	for frame in range(6):
		_paint_pixel_rect(image, frame, 4, 1, 8, 7, ink)
		_paint_pixel_rect(image, frame, 5, 1, 6, 3, hair)
		_paint_pixel_rect(image, frame, 6, 3, 4, 5, skin)
		_paint_pixel_rect(image, frame, 4, 3, 2, 6, hair)
		_paint_pixel_rect(image, frame, 10, 3, 2, 6, hair)
		_paint_pixel_rect(image, frame, 5, 2, 2, 2, hair_light)
		_paint_pixel_rect(image, frame, 8, 2, 3, 1, hair_light)
		_paint_pixel_rect(image, frame, 6, 4, 1, 1, skin_shadow)
		_paint_pixel_rect(image, frame, 9, 4, 1, 1, skin_shadow)
		_paint_pixel_rect(image, frame, 7, 5, 1, 1, ink)
		_paint_pixel_rect(image, frame, 9, 5, 1, 1, ink)
		_paint_pixel_rect(image, frame, 7, 7, 2, 2, skin)
		_paint_pixel_rect(image, frame, 3, 8, 10, 10, ink)
		_paint_pixel_rect(image, frame, 4, 8, 8, 9, coat)
		_paint_pixel_rect(image, frame, 3, 9, 2, 7, coat_shadow)
		_paint_pixel_rect(image, frame, 11, 9, 2, 7, coat_shadow)
		_paint_pixel_rect(image, frame, 6, 9, 4, 8, red)
		_paint_pixel_rect(image, frame, 7, 9, 2, 2, red_light)
		_paint_pixel_rect(image, frame, 5, 11, 1, 5, coat)
		_paint_pixel_rect(image, frame, 10, 11, 1, 5, coat)
		_paint_pixel_rect(image, frame, 6, 17, 4, 1, brass)
		_paint_pixel_rect(image, frame, 5, 18, 3, 2, boot)
		_paint_pixel_rect(image, frame, 9, 18, 3, 2, boot)
		_paint_pixel_rect(image, frame, 10, 11, 1, 1, red)
		_paint_pixel_rect(image, frame, 10, 12, 1, 1, brass)
		_paint_pixel_rect(image, frame, 7, 12, 1, 1, brass)
		_paint_pixel_rect(image, frame, 8, 14, 1, 1, coat_shadow)
		if frame == 1:
			_paint_pixel_rect(image, frame, 5, 0, 3, 1, hair_light)
			_paint_pixel_rect(image, frame, 11, 10, 1, 2, coat)
		elif frame == 2:
			_paint_pixel_rect(image, frame, 2, 6, 3, 3, ink)
			_paint_pixel_rect(image, frame, 2, 5, 2, 3, coat)
			_paint_pixel_rect(image, frame, 1, 4, 2, 2, skin)
			_paint_pixel_rect(image, frame, 1, 2, 2, 1, red_light)
			_paint_pixel_rect(image, frame, 2, 1, 1, 1, brass)
		elif frame == 3:
			_paint_pixel_rect(image, frame, 1, 10, 3, 3, ink)
			_paint_pixel_rect(image, frame, 1, 9, 3, 3, coat)
			_paint_pixel_rect(image, frame, 12, 10, 3, 3, ink)
			_paint_pixel_rect(image, frame, 12, 9, 3, 3, coat)
			_paint_pixel_rect(image, frame, 0, 8, 2, 2, red)
			_paint_pixel_rect(image, frame, 14, 8, 2, 2, red)
			_paint_pixel_rect(image, frame, 7, 10, 2, 2, red_light)
		elif frame == 4:
			_paint_pixel_rect(image, frame, 3, 10, 1, 3, red_light)
			_paint_pixel_rect(image, frame, 12, 13, 1, 2, red_light)
			_paint_pixel_rect(image, frame, 6, 3, 1, 1, red_light)
		elif frame == 5:
			# Walking stride: asymmetric boots and a moving coat hem.
			_paint_pixel_rect(image, frame, 4, 18, 4, 2, boot)
			_paint_pixel_rect(image, frame, 9, 17, 4, 2, boot)
			_paint_pixel_rect(image, frame, 3, 12, 2, 3, coat)
			_paint_pixel_rect(image, frame, 11, 10, 2, 4, coat)
	return ImageTexture.create_from_image(image)


static func _build_semmelweis_portrait(sheet: ImageTexture) -> ImageTexture:
	var image := Image.create(16, 20, false, Image.FORMAT_RGBA8)
	image.blit_rect(sheet.get_image(), Rect2i(0, 0, 16, 20), Vector2i.ZERO)
	image.resize(64, 80, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


static func build_relic_icons() -> Dictionary:
	var ids = ["pact", "shell", "phoenix", "overclock", "prism", "lens", "comet", "anchor", "redgiant", "medbeacon", "stasis", "blackhole", "satellite"]
	var colors = ["e94b62", "7dd7e8", "ffb52e", "52c9ff", "b78bff", "83e5ff", "ff9d46", "8e9bb7", "ed5d4d", "63df9b", "72b9ff", "a77aff", "e8d46a"]
	var result = {}
	for index in ids.size():
		var image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		var color = Color(colors[index])
		for y in range(16):
			for x in range(16):
				var dx = x - 7
				var dy = y - 7
				var ax = abs(dx)
				var ay = abs(dy)
				var on = false
				match ids[index]:
					"pact": on = (y < 7 and ((x >= 3 and x <= 6) or (x >= 9 and x <= 12)) and y >= 3) or (y >= 6 and y <= 12 and ax <= (12 - y))
					"shell": on = ax + ay <= 7 and (ax + ay >= 3 or y >= 5)
					"phoenix": on = (ax <= 1 and ay <= 6) or (dx == -dy and ax <= 6) or (dx == dy and ax <= 5)
					"overclock": on = (ax <= 1 and ay >= 4) or (ay <= 1 and ax >= 4) or (ax <= 4 and ay <= 4 and ax + ay >= 5)
					"prism": on = y >= 3 and y <= 12 and ax <= int((y - 2) * 0.65) and ((x + y) % 3 != 0)
					"lens": on = abs(dx * dx + dy * dy - 25) <= 7
					"comet": on = (dx + dy >= 1 and dx + dy <= 8 and ax <= 1) or (dx * dx + dy * dy <= 5)
					"anchor": on = (ax <= 1 and y >= 2 and y <= 12) or (ay <= 1 and ax <= 5 and y >= 4) or (y >= 10 and ay <= 5 and ax >= 3)
					"redgiant": on = dx * dx + dy * dy <= 16 or (ay <= 1 and ax >= 5) or (ax <= 1 and ay >= 5)
					"medbeacon": on = (ax <= 1 and ay <= 6) or (ay <= 1 and ax <= 6)
					"stasis": on = abs(dx * dx + dy * dy - 30) <= 5 or (ax <= 1 and dy <= 0 and dy >= -4) or (dx >= 0 and dx <= 4 and ay <= 1)
					"blackhole": on = (dx * dx + dy * dy <= 5) or (abs(dx * dx + dy * dy - 30) <= 5 and not (dx < 0 and dy > 0))
					"satellite": on = (ax <= 2 and ay <= 2) or (dx == dy and ax >= 3 and ax <= 6) or (dx == -dy and ax >= 4 and ax <= 6)
				if on:
					image.set_pixel(x, y, color.lightened(0.35) if (x + y) % 4 == 0 else color)
		image.set_pixel(7, 7, Color.WHITE)
		result[ids[index]] = ImageTexture.create_from_image(image)
	return result
