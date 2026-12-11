extends SceneTree

## 1.2 美术方向样张生成器（只出图，不改游戏）。
## 用途：在把任何东西写进 art.gd / main.gd 之前，先把「六个具名敌人 / 两个 Boss / 六类设施」
## 的剪影方向摆到同一张图上，按真实显示尺寸判断能不能认出来。
##
## 运行：godot --headless --path <repo> --script res://tools/art_preview_1_2.gd -- <输出绝对路径>
## 图上没有文字（headless 不能渲染字体），顺序固定：
##   第 1 行 六敌：tracking_drone / jammer / bomber / armored_guard / signal_summoner / looter
##   第 2 行 四格：furnace_warden 一阶 / 二阶，overseer_ai 一阶 / 二阶
##   第 3 行 六设施（待机态）：power_node / furnace_valve / alarm_tower / surveillance_terminal / jam_zone / transfer_point
##   第 4 行 六设施（激活态）：同上顺序

const INK := Color("15132b")
const BG := Color("0b0d22")
const CELL_W := 120
const CELL_H := 130
const PAD := 8

## 六个具名敌人（WP4）。字符画口径与 art.gd 的 SHAPES 一致：
## o=描边 a=主色 b=亮色 w=白 d=暗色 .=透明
const ENEMY_SHAPES := {
	# 追踪无人机：四旋翼 + 单个镜头。靠「上宽下窄的十字」和现有五种区分。
	"tracking_drone": [
		".aaa.....aaa.",
		"..a.......a..",
		"..ao.....oa..",
		"...ooooooo...",
		"..oaaaaaaao..",
		"..oabwwwbao..",
		"..oaaabaaao..",
		"...ooaaaoo...",
		".....ddd.....",
	],
	# 干扰者：双天线 + 大裙摆 + 高跷腿。识别点是「两根天线」，和中段宽平台型不同。
	"jammer": [
		"...b...b...",
		"...a...a...",
		"..oaaaaao..",
		".oaaaaaaao.",
		".oaabbbaao.",
		".oaaaaaaao.",
		"..oaaaaao..",
		"...oaaao...",
		"....ooo....",
		"...d...d...",
		"...d...d...",
	],
	# 自爆机械体：圆球 + 顶上一根引信 + 两条短腿。圆轮廓是关键，其余五种都是方肩。
	"bomber": [
		".....a.....",
		"....oao....",
		"...oaaao...",
		"..oaabaao..",
		".oaaaaaaao.",
		".oaabwbaao.",
		".oaaaaaaao.",
		"..oaaaaao..",
		"...d...d...",
	],
	# 装甲守卫：最宽最矮的方肩块 + 面甲横缝 + 护盾横带。
	"armored_guard": [
		"...ooooooo...",
		"..oaaaaaaao..",
		".oaaaaaaaaao.",
		".oaabbbbbaao.",
		".oaaaaaaaaao.",
		"oaaaaaaaaaaao",
		"oaadaaaaaadao",
		"oaaabbbbbaaao",
		".oaaaaaaaaao.",
		"..oaaaaaaao..",
		"...dd...dd...",
	],
	# 信号召唤者：最高的窄身 + 头顶天线 + 下摆散开。站桩体型，靠「高」区分。
	"signal_summoner": [
		"....a....",
		"...oao...",
		"...oao...",
		"..oaaao..",
		".oaaaaao.",
		".oaawwao.",
		".oaaaaao.",
		".oaadaao.",
		"..oaaao..",
		".oaaaaao.",
		"..d...d..",
	],
	# 物资掠夺者：前倾 + 背上一个大包。靠「右肩隆起」和其余五种区分。
	"looter": [
		"......bbbbb..",
		"..ooo.bbbbb..",
		".oaaaooaaaao.",
		".oaawaadaaao.",
		".oaaaaadaaao.",
		"..oaaaaaaao..",
		"...oaaao.....",
		"...o...o.....",
		"..dd...dd....",
	],
}

const ENEMY_COLORS := {
	"tracking_drone": "7fa8c8",
	"jammer": "b07cff",
	"bomber": "ff7a4d",
	"armored_guard": "8e9bb7",
	"signal_summoner": "4dd0a8",
	"looter": "d8a24a",
}

const ENEMY_ORDER: Array = ["tracking_drone", "jammer", "bomber", "armored_guard", "signal_summoner", "looter"]
const FACILITY_ORDER: Array = ["power_node", "furnace_valve", "alarm_tower", "surveillance_terminal", "jam_zone", "transfer_point"]


func _initialize() -> void:
	# 默认落在 user:// 而不是 res://：仓库里不留一张会在 asset_integrity_audit 里被当成
	# 「缺失资源引用」的路径，产物由调用方给绝对路径决定去向。
	var out_path := "user://art_preview_1_2.png"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_path = str(args[0])

	for id in ENEMY_ORDER:
		var rows: Array = ENEMY_SHAPES[id]
		var w: int = str(rows[0]).length()
		for row in rows:
			if str(row).length() != w:
				push_error("%s 行宽不一致：期望 %d，实际 %d（%s）" % [id, w, str(row).length(), str(row)])
				quit(1)
				return

	var sheet := Image.create(CELL_W * 6, CELL_H * 4, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	for i in range(7):
		var x := i * CELL_W
		if x < sheet.get_width():
			sheet.fill_rect(Rect2i(x, 0, 1, sheet.get_height()), Color(0.30, 0.55, 0.75, 0.35))
	for i in range(5):
		sheet.fill_rect(Rect2i(0, i * CELL_H, sheet.get_width(), 1), Color(0.30, 0.55, 0.75, 0.35))

	# 第 1 行：六敌。左放大 6 倍看造型，右下角贴一个游戏内实际尺寸（18~21 px）。
	for i in ENEMY_ORDER.size():
		var id: String = ENEMY_ORDER[i]
		var native := _char_texture(ENEMY_SHAPES[id], Color(ENEMY_COLORS[id]))
		var ox := i * CELL_W
		_blit_scaled(sheet, native, Vector2i(ox + 10, 14), 6)
		var actual_w := int(round(_display_width(id)))
		var small: Image = native.duplicate()
		small.resize(actual_w, maxi(1, int(round(actual_w * native.get_height() / float(native.get_width())))), Image.INTERPOLATE_NEAREST)
		var panel_w := small.get_width() + 10
		var panel_h := small.get_height() + 10
		_blend_rect(sheet, Rect2i(ox + CELL_W - panel_w - 8, 16, panel_w, panel_h), Color(1, 1, 1, 0.07))
		_blend(sheet, small, Vector2i(ox + CELL_W - panel_w - 3, 21))

	# 第 2 行：两个 Boss 的两个阶段（原生 48×48，放大两倍看细节）。
	for i in range(4):
		var boss_img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		if i < 2:
			_draw_warden(boss_img, Vector2i.ZERO, i == 1)
		else:
			_draw_overseer(boss_img, Vector2i.ZERO, i == 3)
		_blit_scaled(sheet, boss_img, Vector2i(i * CELL_W + 12, CELL_H + 16), 2)

	# 第 3、4 行：六设施待机态 / 激活态（原生 20×24，放大四倍）。
	for i in FACILITY_ORDER.size():
		var fid: String = FACILITY_ORDER[i]
		for row in range(2):
			var fac := Image.create(20, 24, false, Image.FORMAT_RGBA8)
			_draw_facility(fac, fid, Vector2i.ZERO, row == 1)
			_blit_scaled(sheet, fac, Vector2i(i * CELL_W + 20, (2 + row) * CELL_H + 16), 4)

	var dir_path := out_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var err := sheet.save_png(out_path)
	if err != OK:
		push_error("保存失败 %s (%d)" % [out_path, err])
		quit(1)
		return
	print("ART_PREVIEW_OK %s %dx%d" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)


## 与 main.gd 一致：敌人按 e.size * 1.5 显示。
func _display_width(id: String) -> float:
	var size := 12.0
	match id:
		"tracking_drone": size = 14.0
		"jammer": size = 14.0
		"bomber": size = 12.0
		"armored_guard": size = 18.0
		"signal_summoner": size = 14.0
		"looter": size = 13.0
	return size * 1.5


func _char_texture(rows: Array, base: Color) -> Image:
	var w: int = str(rows[0]).length()
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var c := str(rows[y]).substr(x, 1)
			var color := Color(0, 0, 0, 0)
			if c == "a": color = base
			elif c == "b": color = base.lightened(0.45)
			elif c == "d": color = base.darkened(0.45)
			elif c == "o": color = INK
			elif c == "w": color = Color.WHITE
			if color.a > 0.0:
				img.set_pixel(x, y, color)
	return img


func _blit_scaled(dst: Image, src: Image, at: Vector2i, scale: int) -> void:
	var big: Image = src.duplicate()
	big.resize(src.get_width() * scale, src.get_height() * scale, Image.INTERPOLATE_NEAREST)
	_blend(dst, big, at)


func _blend(dst: Image, src: Image, at: Vector2i) -> void:
	var sx := maxi(0, -at.x)
	var sy := maxi(0, -at.y)
	var w := mini(src.get_width() - sx, dst.get_width() - maxi(0, at.x))
	var h := mini(src.get_height() - sy, dst.get_height() - maxi(0, at.y))
	if w <= 0 or h <= 0:
		return
	dst.blend_rect(src, Rect2i(sx, sy, w, h), Vector2i(maxi(0, at.x), maxi(0, at.y)))


func _rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	if color.a >= 0.999:
		img.fill_rect(Rect2i(x, y, w, h), color)
		return
	for py in range(y, y + h):
		for px in range(x, x + w):
			_blend_px(img, px, py, color)


## 半透明像素必须和底色混合。用 set_pixel 直接写 RGBA8 会把底下画好的东西整块擦掉，
## 上一版「激活态」因此全变成白饼。
func _blend_px(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if color.a >= 0.999:
		img.set_pixel(x, y, color)
		return
	var under := img.get_pixel(x, y)
	var out_a := color.a + under.a * (1.0 - color.a)
	if out_a <= 0.001:
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		return
	var r := (color.r * color.a + under.r * under.a * (1.0 - color.a)) / out_a
	var g := (color.g * color.a + under.g * under.a * (1.0 - color.a)) / out_a
	var b := (color.b * color.a + under.b * under.a * (1.0 - color.a)) / out_a
	img.set_pixel(x, y, Color(r, g, b, out_a))


func _disc(img: Image, cx: int, cy: int, r: int, color: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				_blend_px(img, x, y, color)


func _ring(img: Image, cx: int, cy: int, r: int, thickness: int, color: Color) -> void:
	for y in range(cy - r - thickness, cy + r + thickness + 1):
		for x in range(cx - r - thickness, cx + r + thickness + 1):
			var d2 := (x - cx) * (x - cx) + (y - cy) * (y - cy)
			if d2 <= r * r and d2 >= (r - thickness) * (r - thickness):
				_blend_px(img, x, y, color)


func _blend_rect(img: Image, rect: Rect2i, color: Color) -> void:
	for py in range(rect.position.y, rect.position.y + rect.size.y):
		for px in range(rect.position.x, rect.position.x + rect.size.x):
			_blend_px(img, px, py, color)


## 熔炉监管者：矮胖工业炉体 + 双烟囱 + 炉口栅栏 + 两侧夹钳臂。
## 一阶炉口是暗红余烬，二阶炉口白热、肩部泄压口亮起。
func _draw_warden(sheet: Image, at: Vector2i, phase2: bool) -> void:
	var iron := Color("2a2320")
	var iron_light := Color("4a3a32")
	var iron_dark := Color("1a1614")
	var ember := Color("ffb05a") if phase2 else Color("7a3216")
	var glow := Color("ffd9a0") if phase2 else Color("ff8a3c")
	var x := at.x
	var y := at.y
	# 主体
	_rect(sheet, x + 8, y + 12, 30, 26, INK)
	_rect(sheet, x + 9, y + 13, 28, 24, iron)
	_rect(sheet, x + 9, y + 13, 28, 3, iron_light)
	_rect(sheet, x + 9, y + 34, 28, 3, iron_dark)
	# 双烟囱
	_rect(sheet, x + 13, y + 2, 7, 11, INK)
	_rect(sheet, x + 14, y + 3, 5, 9, iron_dark)
	_rect(sheet, x + 24, y + 4, 6, 9, INK)
	_rect(sheet, x + 25, y + 5, 4, 7, iron_dark)
	# 炉口栅栏
	_rect(sheet, x + 14, y + 19, 18, 12, Color("0d0a09"))
	_rect(sheet, x + 15, y + 20, 16, 10, ember)
	for i in range(3):
		_rect(sheet, x + 16 + i * 5, y + 20, 2, 10, Color("0d0a09"))
	_rect(sheet, x + 15, y + 20, 16, 1, glow)
	if phase2:
		# 泄压口
		_rect(sheet, x + 6, y + 17, 4, 3, glow)
		_rect(sheet, x + 36, y + 17, 4, 3, glow)
		_rect(sheet, x + 6, y + 24, 4, 2, ember)
		_rect(sheet, x + 36, y + 24, 4, 2, ember)
	# 两侧夹钳臂
	_rect(sheet, x + 2, y + 16, 7, 18, INK)
	_rect(sheet, x + 3, y + 17, 5, 16, iron_light)
	_rect(sheet, x + 37, y + 16, 7, 18, INK)
	_rect(sheet, x + 38, y + 17, 5, 16, iron_light)
	_rect(sheet, x + 3, y + 16, 5, 4, glow if phase2 else iron_dark)
	_rect(sheet, x + 38, y + 16, 5, 4, glow if phase2 else iron_dark)
	# 底座警示带
	for i in range(5):
		_rect(sheet, x + 11 + i * 5, y + 38, 3, 4, Color("ffc62e") if i % 2 == 0 else Color("2a2320"))


## 零号监管 AI：无腿悬浮核心 + 四段断环 + 顶部天线。一阶冷青、二阶转为警戒红。
func _draw_overseer(sheet: Image, at: Vector2i, phase2: bool) -> void:
	var shell := Color("8e9bb7")
	var shell_dark := Color("2b3450")
	var accent := Color("ff5368") if phase2 else Color("8bf4ff")
	var eye := Color("ffd0d6") if phase2 else Color.WHITE
	var x := at.x
	var y := at.y
	# 悬浮虚影
	_rect(sheet, x + 14, y + 44, 24, 2, Color(0, 0, 0, 0.35))
	# 四段断环
	_rect(sheet, x + 12, y + 4, 28, 5, shell_dark)
	_rect(sheet, x + 12, y + 39, 28, 5, shell_dark)
	_rect(sheet, x + 4, y + 12, 5, 24, shell_dark)
	_rect(sheet, x + 43, y + 12, 5, 24, shell_dark)
	_rect(sheet, x + 12, y + 4, 28, 1, shell)
	_rect(sheet, x + 4, y + 12, 1, 24, shell)
	# 断口
	_rect(sheet, x + 22, y + 4, 8, 5, Color(0, 0, 0, 0))
	_rect(sheet, x + 4, y + 21, 5, 6, Color(0, 0, 0, 0))
	if phase2:
		# 二阶：断口位移成斜切，读作「环在转」
		_rect(sheet, x + 12, y + 4, 8, 5, Color(0, 0, 0, 0))
		_rect(sheet, x + 32, y + 4, 8, 5, Color(0, 0, 0, 0))
		_rect(sheet, x + 12, y + 39, 8, 5, Color(0, 0, 0, 0))
		_rect(sheet, x + 32, y + 39, 8, 5, Color(0, 0, 0, 0))
	# 核心
	_rect(sheet, x + 15, y + 14, 22, 22, INK)
	_rect(sheet, x + 16, y + 15, 20, 20, shell_dark)
	_ring(sheet, x + 26, y + 25, 9, 2, shell)
	_disc(sheet, x + 26, y + 25, 6, Color("0d1424"))
	_disc(sheet, x + 26, y + 25, 4, accent)
	_rect(sheet, x + 22, y + 24, 8, 2, eye)
	# 顶部天线
	_rect(sheet, x + 18, y + 0, 2, 6, shell)
	_rect(sheet, x + 25, y + 0, 2, 4, accent)
	_rect(sheet, x + 32, y + 0, 2, 6, shell)


## 六类撤离设施，20×24 原生；active 是通电/开阀/警报等「正在工作」的状态。
func _draw_facility(sheet: Image, id: String, at: Vector2i, active: bool) -> void:
	var x := at.x
	var y := at.y
	var metal := Color("8e9bb7")
	var dark := Color("2b3450")
	var lit := Color("4de1ff")
	var warn := Color("ff5368")
	var gold := Color("ffc62e")
	match id:
		"power_node":
			_rect(sheet, x + 2, y + 18, 16, 5, dark)
			_rect(sheet, x + 4, y + 8, 12, 11, INK)
			_rect(sheet, x + 5, y + 9, 10, 9, dark)
			_rect(sheet, x + 6, y + 4, 8, 4, Color("3a4560"))
			_rect(sheet, x + 7, y + 2, 6, 2, metal)
			# 闪电
			_rect(sheet, x + 10, y + 10, 2, 4, lit if active else Color("2f5f70"))
			_rect(sheet, x + 8, y + 13, 4, 2, lit if active else Color("2f5f70"))
			_rect(sheet, x + 9, y + 15, 2, 2, lit if active else Color("2f5f70"))
			if active:
				_disc(sheet, x + 10, y + 12, 9, Color(lit, 0.16))
		"furnace_valve":
			_rect(sheet, x + 1, y + 13, 18, 6, dark)
			_rect(sheet, x + 1, y + 13, 18, 1, metal)
			_ring(sheet, x + 10, y + 9, 7, 2, metal if not active else gold)
			var spokes: Array = [Vector2i(0, -6), Vector2i(6, 0), Vector2i(0, 6), Vector2i(-6, 0)]
			for spoke in spokes:
				_rect(sheet, x + 10 + int(spoke.x), y + 9 + int(spoke.y), 1, 1, metal)
			_rect(sheet, x + 9, y + 9, 3, 3, INK)
			if active:
				_rect(sheet, x + 4, y + 1, 3, 3, Color(1, 1, 1, 0.5))
				_rect(sheet, x + 9, y + 0, 4, 2, Color(1, 1, 1, 0.35))
				_rect(sheet, x + 13, y + 2, 3, 3, Color(1, 1, 1, 0.28))
		"alarm_tower":
			_rect(sheet, x + 6, y + 6, 8, 14, INK)
			_rect(sheet, x + 7, y + 7, 6, 13, dark)
			_rect(sheet, x + 7, y + 7, 6, 1, metal)
			_disc(sheet, x + 10, y + 5, 4, INK)
			_disc(sheet, x + 10, y + 5, 3, warn if active else Color("5a2030"))
			_rect(sheet, x + 3, y + 19, 14, 2, INK)
			_rect(sheet, x + 3, y + 21, 14, 2, dark)
			if active:
				_rect(sheet, x + 2, y + 4, 1, 2, warn)
				_rect(sheet, x + 17, y + 4, 1, 2, warn)
				_rect(sheet, x + 9, y + 1, 2, 1, warn)
				_disc(sheet, x + 10, y + 5, 7, Color(warn, 0.16))
		"surveillance_terminal":
			_rect(sheet, x + 2, y + 4, 16, 11, INK)
			_rect(sheet, x + 3, y + 5, 14, 9, Color("101a24"))
			if active:
				_rect(sheet, x + 3, y + 5, 14, 9, Color("0c2a33"))
				for i in range(3):
					_rect(sheet, x + 4, y + 7 + i * 2, 12, 1, Color(lit, 0.75))
			else:
				_rect(sheet, x + 6, y + 8, 8, 1, Color("2f5f70"))
			_rect(sheet, x + 9, y + 15, 2, 4, metal)
			_rect(sheet, x + 5, y + 19, 10, 2, dark)
			_rect(sheet, x + 15, y + 2, 3, 3, metal)
			_rect(sheet, x + 16, y + 3, 1, 1, lit if active else INK)
		"jam_zone":
			_rect(sheet, x + 7, y + 8, 6, 12, INK)
			_rect(sheet, x + 8, y + 9, 4, 11, dark)
			_rect(sheet, x + 4, y + 4, 3, 4, dark)
			_rect(sheet, x + 13, y + 4, 3, 4, dark)
			_rect(sheet, x + 9, y + 2, 2, 3, metal)
			_ring(sheet, x + 10, y + 20, 7, 1, lit if active else Color("2f5f70"))
			_rect(sheet, x + 2, y + 20, 16, 1, dark)
			if active:
				_ring(sheet, x + 10, y + 20, 10, 1, Color(lit, 0.5))
				for i in range(4):
					_rect(sheet, x + 3 + i * 4, y + 14 + (i % 2) * 2, 1, 1, lit)
		"transfer_point":
			_rect(sheet, x + 1, y + 17, 18, 5, INK)
			_rect(sheet, x + 2, y + 18, 16, 3, dark)
			_rect(sheet, x + 2, y + 18, 16, 1, lit if active else Color("2f5f70"))
			for i in range(3):
				_rect(sheet, x + 5 + i * 4, y + 20, 2, 1, lit if active else Color("2f5f70"))
			_rect(sheet, x + 9, y + 3, 2, 12, metal)
			_rect(sheet, x + 7, y + 5, 6, 2, lit if active else dark)
			_rect(sheet, x + 8, y + 7, 4, 2, lit if active else dark)
			if active:
				_disc(sheet, x + 10, y + 19, 9, Color(lit, 0.14))
