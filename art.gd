# 敌人贴图：用字符画生成。想换造型直接改字符
# o=描边 a=主色 b=亮色 w=白 d=暗色 .=透明
#
# 可玩角色不在这里——他们走下方的 HERO_LOOKS 动作表（16×20、六帧）。

const SHAPES := {
	"grunt": ["a.......a", ".a.....a.", "..aaaaa..", ".aaaaaaa.", "aawoaowaa", "aaaaaaaaa", ".adwdwda.", "..aaaaa..", ".a.a.a.a."],
	"runner": ["....a....", "...aba...", "...aaa...", "d.awawa.d", "ddaaaaadd", "d..aaa..d", "...ada...", "....d....", "....d...."],
	"shooter": [".....ooo.....", "....obbbo....", "...obwwwbo...", "...obbbbbo...", ".aaaaaaaaaaa.", "aawaawaawaawa", ".ddddddddddd.", "...d.....d..."],
	"tank": ["...ooooo...", ".ooaaaaaoo.", ".oaadaaaao.", "oaaaaaabaao", "oawwaaawwao", "oawoaaaowao", "oaaaaaaaaao", "oadaooooaao", ".oaaaaadao.", ".ooaaaaaoo.", "...ooooo..."],
	"dasher": ["......a......", ".....aba.....", ".....awa.....", "....aawaa....", "..aaaaaaaaa..", "aaaaadadaaaaa", "a...ada.a...a", ".....b.b.....", ".....w.w....."],
	# ===== 1.2 六个具名敌人（WP4，撤离模式）=====
	# 造型与 tools/art_preview_1_2.gd 的 ENEMY_SHAPES 逐字符一致：方向样张上看到的就是
	# 场上会出现的。识别靠轮廓而不是靠颜色——分数色在 tint 染色（减速/眩晕）时会被盖掉。
	# 追踪无人机：上宽下窄的十字四旋翼 + 单镜头。
	"tracking_drone": [".aaa.....aaa.", "..a.......a..", "..ao.....oa..", "...ooooooo...", "..oaaaaaaao..", "..oabwwwbao..", "..oaaabaaao..", "...ooaaaoo...", ".....ddd....."],
	# 干扰者：两根天线的窄肩 + 高跷腿。
	"jammer": ["...b...b...", "...a...a...", "..oaaaaao..", ".oaaaaaaao.", ".oaabbbaao.", ".oaaaaaaao.", "..oaaaaao..", "...oaaao...", "....ooo....", "...d...d...", "...d...d..."],
	# 自爆机械体：圆轮廓 + 顶部引信 + 两条短腿。
	"bomber": [".....a.....", "....oao....", "...oaaao...", "..oaabaao..", ".oaaaaaaao.", ".oaabwbaao.", ".oaaaaaaao.", "..oaaaaao..", "...d...d..."],
	# 装甲守卫：最宽最矮的方肩块 + 面甲横缝 + 护盾横带。
	"armored_guard": ["...ooooooo...", "..oaaaaaaao..", ".oaaaaaaaaao.", ".oaabbbbbaao.", ".oaaaaaaaaao.", "oaaaaaaaaaaao", "oaadaaaaaadao", "oaaabbbbbaaao", ".oaaaaaaaaao.", "..oaaaaaaao..", "...dd...dd..."],
	# 信号召唤者：最高的窄身 + 头顶天线 + 下摆散开。
	"signal_summoner": ["....a....", "...oao...", "...oao...", "..oaaao..", ".oaaaaao.", ".oaawwao.", ".oaaaaao.", ".oaadaao.", "..oaaao..", ".oaaaaao.", "..d...d.."],
	# 物资掠夺者：前倾 + 右肩隆起的大背包。
	"looter": ["......bbbbb..", "..ooo.bbbbb..", ".oaaaooaaaao.", ".oaawaadaaao.", ".oaaaaadaaao.", "..oaaaaaaao..", "...oaaao.....", "...o...o.....", "..dd...dd...."],
}
const COLORS := {
	"grunt": "e8434f", "runner": "ff9d2e", "shooter": "55e06a", "tank": "9a7b66", "dasher": "f04fd0",
	"tracking_drone": "7fa8c8", "jammer": "b07cff", "bomber": "ff7a4d",
	"armored_guard": "8e9bb7", "signal_summoner": "4dd0a8", "looter": "d8a24a",
}

## 六个可玩角色的动作表规格。骨架统一（16×20、同一套帧序），只换材质、
## 头饰与武器，这样六个人站在一起高度和体量一致，像同一套素材而不是拼贴。
## 帧序：0/1 待机、2 攻击、3 技能、4 受击、5/6 行走（两拍）、7 倒地。
## 5/6 是在 1.2 收尾时补的第二拍：只换腿的那一帧和待机帧只差 8 个像素，
## 22 px 显示尺寸下几乎看不出在跑；两拍交替才有"迈步"的节奏。
const HERO_LOOKS := {
	"mage": {
		"ink": "2a1420", "skin": "f4c7a4", "skin_shadow": "bd8060",
		"hair": "6d2a17", "hair_light": "c4581f",
		"coat": "e2601f", "coat_shadow": "99340f", "coat_light": "ff9350",
		"trim": "a72e4b", "trim_light": "ffb27a", "boot": "2a1616",
		"metal": "c8b08c", "silhouette": "robe", "head": "hat", "weapon": "staff",
	},
	"sniper": {
		"ink": "14212e", "skin": "f0c8a8", "skin_shadow": "b47f66",
		"hair": "243a4a", "hair_light": "3f6f86",
		"coat": "1b7f9e", "coat_shadow": "105569", "coat_light": "59d8f5",
		"trim": "2b4a8a", "trim_light": "8ee9fb", "boot": "101d26",
		"metal": "9fb8c6", "silhouette": "coat", "head": "goggles", "weapon": "rifle",
	},
	"engineer": {
		"ink": "2b2210", "skin": "f2c8a0", "skin_shadow": "b8815c",
		"hair": "3a2a12", "hair_light": "6b4c1e",
		"coat": "c99416", "coat_shadow": "8a620d", "coat_light": "ffdc63",
		"trim": "8a4a12", "trim_light": "ffe89a", "boot": "241c10",
		"metal": "ccd6e0", "silhouette": "armor", "head": "hardhat", "weapon": "wrench",
	},
	"warden": {
		"ink": "1c1630", "skin": "ecc6b2", "skin_shadow": "ad7f7a",
		"hair": "2e2350", "hair_light": "6a51ad",
		"coat": "6f4fc4", "coat_shadow": "46308a", "coat_light": "b18bff",
		"trim": "2a3f8a", "trim_light": "c9afff", "boot": "1c1530",
		"metal": "a99ad0", "silhouette": "robe", "head": "hood", "weapon": "shield",
	},
	"knight": {
		"ink": "132a1e", "skin": "e9c8a6", "skin_shadow": "ab7d63",
		"hair": "26442f", "hair_light": "4f8a5f",
		"coat": "2f9e63", "coat_shadow": "1c6b41", "coat_light": "7dffb0",
		"trim": "8a2334", "trim_light": "b6ffd0", "boot": "14261c",
		"metal": "e6efe9", "silhouette": "armor", "head": "helm", "weapon": "sword",
	},
	"phase": {
		"ink": "102834", "skin": "d8f4ff", "skin_shadow": "7fb6c9",
		"hair": "2b7f96", "hair_light": "8ce8ff",
		"coat": "2fa3bd", "coat_shadow": "1a6c81", "coat_light": "8bf4ff",
		"trim": "5a3aa8", "trim_light": "b9f8ff", "boot": "10262d",
		"metal": "9ee6f4", "silhouette": "coat", "head": "orb", "weapon": "blade", "floating": true,
	},
	# ===== 1.2 新增角色（原创形象，不使用任何外部/原作素材）=====
	# 佩施塔：冬林旅伴。灰白斗篷 + 暗红内衬 + 兜帽遮脸，
	# 武器是自带倒刺的荆棘飞刃。配色刻意压在深灰冷黑基底上，
	# 只留一处暗红作识别点，避免与暖金全局主题打架。
	"peschta": {
		"ink": "1b1718", "skin": "e8d6c2", "skin_shadow": "a98d78",
		"hair": "241d1e", "hair_light": "4b3a3c",
		"coat": "cfc7ba", "coat_shadow": "8d857a", "coat_light": "f2ece2",
		"trim": "6d2027", "trim_light": "c25a5a", "boot": "241c1d",
		"metal": "b9b0a4", "silhouette": "cloak", "head": "travel_hood", "weapon": "thorn",
	},
	# 拉普兰德：月痕追猎者。冷蓝黑长衣 + 银白短发 + 月痕面罩，
	# 双手不持实体武器，四枚浮游刃悬浮在身侧。
	"lappland": {
		"ink": "14161f", "skin": "ecdccb", "skin_shadow": "b39a8a",
		"hair": "e6e9f2", "hair_light": "ffffff",
		"coat": "2b3450", "coat_shadow": "1a2136", "coat_light": "8fc8ff",
		"trim": "dfe6f2", "trim_light": "bfe4ff", "boot": "171a26",
		"metal": "c3d2e6", "silhouette": "coat", "head": "moon_mask", "weapon": "floating_blade",
	},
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
	textures["semmelweis"] = _idle_frame_texture(sem_sheet)
	for id in HERO_LOOKS:
		var sheet := _build_hero_sheet(id)
		textures[id + "_sheet"] = sheet
		# 卡片、图鉴头像、结果页都读 textures[id]。直接换成动作表的待机帧，
		# 静态图和场上动画才不会变成两套画风（原来是 11×11 的字符画，
		# 和 16×20 的动画表摆在一起像两个游戏）。
		textures[id] = _idle_frame_texture(sheet)
	return textures


## 从动作表里裁出第 0 帧，当作"静态立绘"用。
static func _idle_frame_texture(sheet: ImageTexture) -> ImageTexture:
	var image := Image.create(16, 20, false, Image.FORMAT_RGBA8)
	image.blit_rect(sheet.get_image(), Rect2i(0, 0, 16, 20), Vector2i.ZERO)
	return ImageTexture.create_from_image(image)



static func _paint_pixel_rect(image: Image, frame: int, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(20, y + h)):
		for px in range(maxi(0, x), mini(16, x + w)):
			image.set_pixel(frame * 16 + px, py, color)


# ================= 六个可玩角色的动作表 =================
# 帧序与塞梅尔维斯一致：0/1 待机、2 攻击、3 技能、4 受击、5 行走。
#
# 骨架刻意照抄她（头 x4-11 / y1-7，躯干 x3-12 / y8-17，脚 y18-19）：
# 一开始试过"更写实"的 6×6 头 + 4 行腿，结果七个人站一排时她明显比
# 别人精细一档——她的每一块都有两三层颜色，而别的角色只剩一层。
# 同样的像素预算下，头大一点、腿短一点反而留得出分层空间。
#
# 差异只放三处：材质配色、头饰、武器。这样六个人像一套素材，而不是拼贴。

static func _build_hero_sheet(id: String) -> ImageTexture:
	# 8 帧 × 16 px = 128；帧 7 是倒地（死亡），只在玩家阵亡后播。
	var image := Image.create(128, 20, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var look: Dictionary = HERO_LOOKS.get(id, HERO_LOOKS["mage"])
	for frame in range(8):
		_paint_hero_frame(image, frame, look)
	return ImageTexture.create_from_image(image)


static func _paint_hero_frame(image: Image, frame: int, look: Dictionary) -> void:
	# 姿态只动三样：头部呼吸浮动、躯干前后倾、腿的开合。
	# 幅度都是 1 像素——27 px 高的角色再大就成"抽搐"了。
	if frame == 7:
		_hero_death(image, frame, look)
		return
	var bob := 0
	var lean := 0
	match frame:
		1: bob = -1
		2: lean = 1
		3: bob = -1
		4: lean = -1
		# 行走两拍都起伏一格，但起伏相位相反：两帧叠起来才像连续迈步。
		5: bob = -1
		6: bob = 0
	_hero_legs(image, frame, look)
	_hero_torso(image, frame, look, bob, lean)
	_hero_head(image, frame, look, bob, lean)
	_hero_weapon(image, frame, look)
	if frame == 4:
		# 受击帧不整张变白：三点高光就够读出"被打了一下"，也不会糊掉配色。
		_paint_pixel_rect(image, frame, 3, 10, 1, 2, Color.WHITE)
		_paint_pixel_rect(image, frame, 12, 13, 1, 2, Color.WHITE)
		_paint_pixel_rect(image, frame, 5, 3, 1, 1, Color.WHITE)


## 倒地帧（7）：整个人压到画面下沿，头朝右，武器脱手落在左侧。
## 不做"血迹"和"尸体细节"——这是 16×20 的占位动作，只要一眼读出"倒下了"就够。
static func _hero_death(image: Image, frame: int, look: Dictionary) -> void:
	var ink := Color(str(look["ink"]))
	var coat := Color(str(look["coat"]))
	var shadow := Color(str(look["coat_shadow"]))
	var light := Color(str(look["coat_light"]))
	var skin := Color(str(look["skin"]))
	var hair := Color(str(look["hair"]))
	var metal := Color(str(look["metal"]))
	# 躯干：横躺的 10×4，左右各留 1 px 描边
	_paint_pixel_rect(image, frame, 3, 14, 11, 5, ink)
	_paint_pixel_rect(image, frame, 4, 15, 9, 3, coat)
	_paint_pixel_rect(image, frame, 4, 15, 9, 1, shadow)
	_paint_pixel_rect(image, frame, 5, 17, 7, 1, light)
	# 头：落在躯干右侧，脸朝上
	_paint_pixel_rect(image, frame, 12, 13, 4, 5, ink)
	_paint_pixel_rect(image, frame, 12, 14, 3, 3, skin)
	_paint_pixel_rect(image, frame, 11, 13, 4, 1, hair)
	_paint_pixel_rect(image, frame, 11, 14, 1, 2, hair)
	# 摊开的披风/衣摆：向左散出去，让轮廓读成"倒下"而不是"站着变矮"
	_paint_pixel_rect(image, frame, 1, 16, 3, 1, shadow)
	_paint_pixel_rect(image, frame, 2, 17, 2, 1, shadow)
	# 脱手的武器
	_paint_pixel_rect(image, frame, 1, 18, 5, 1, ink)
	_paint_pixel_rect(image, frame, 1, 18, 4, 1, metal)


static func _hero_legs(image: Image, frame: int, look: Dictionary) -> void:
	var boot := Color(str(look["boot"]))
	var ink := Color(str(look["ink"]))
	if bool(look.get("floating", false)):
		# 相位体没有实体脚：下半身化成一段渐隐尾迹。
		# 这一条同时也是它和狙击（同样是风衣 + 右手武器）在缩略图里
		# 唯一拉得开的剪影差异。
		var glow := Color(str(look["coat_light"]))
		var fade := Color(str(look["coat_shadow"]))
		match frame:
			5:
				_paint_pixel_rect(image, frame, 4, 17, 4, 2, Color(glow, 0.55))
				_paint_pixel_rect(image, frame, 9, 18, 3, 1, Color(fade, 0.5))
			_:
				_paint_pixel_rect(image, frame, 5, 17, 3, 2, Color(glow, 0.5))
				_paint_pixel_rect(image, frame, 9, 17, 3, 2, Color(fade, 0.45))
		return
	match frame:
		5:
			# 行走第一拍：左腿在前、右腿抬起。
			_paint_pixel_rect(image, frame, 4, 18, 4, 2, boot)
			_paint_pixel_rect(image, frame, 9, 17, 3, 2, boot)
		6:
			# 行走第二拍：左右互换。两拍共用同一条下摆，只有脚换位置，
			# 所以看起来是"这一步走完接着下一步"，而不是两套不同的腿。
			_paint_pixel_rect(image, frame, 3, 17, 3, 2, boot)
			_paint_pixel_rect(image, frame, 9, 18, 4, 2, boot)
		3:
			# 技能：双脚分开站稳，重心下沉。
			_paint_pixel_rect(image, frame, 3, 18, 4, 2, boot)
			_paint_pixel_rect(image, frame, 9, 18, 4, 2, boot)
		2:
			# 攻击：前脚跨出半步。
			_paint_pixel_rect(image, frame, 4, 18, 4, 2, boot)
			_paint_pixel_rect(image, frame, 10, 18, 3, 2, boot)
		_:
			_paint_pixel_rect(image, frame, 5, 18, 3, 2, boot)
			_paint_pixel_rect(image, frame, 9, 18, 3, 2, boot)
	_paint_pixel_rect(image, frame, 5, 19, 3, 1, ink)
	_paint_pixel_rect(image, frame, 9, 19, 3, 1, ink)


static func _hero_torso(image: Image, frame: int, look: Dictionary, bob: int, lean: int) -> void:
	var ink := Color(str(look["ink"]))
	var coat := Color(str(look["coat"]))
	var shadow := Color(str(look["coat_shadow"]))
	var light := Color(str(look["coat_light"]))
	var trim := Color(str(look["trim"]))
	var trim_light := Color(str(look["trim_light"]))
	var x0 := 3 + lean
	var y0 := 8 + bob
	# 肩：比躯干宽出 1 px 并单独描边，读起来才不是一根方柱。
	_paint_pixel_rect(image, frame, x0 - 1, y0, 12, 2, ink)
	_paint_pixel_rect(image, frame, x0, y0, 10, 2, coat)
	_paint_pixel_rect(image, frame, x0 - 1, y0 + 2, 12, 1, ink)
	# 躯干 10×9
	_paint_pixel_rect(image, frame, x0, y0 + 2, 10, 7, ink)
	_paint_pixel_rect(image, frame, x0 + 1, y0 + 2, 8, 6, coat)
	_paint_pixel_rect(image, frame, x0, y0 + 3, 2, 5, shadow)
	_paint_pixel_rect(image, frame, x0 + 8, y0 + 3, 2, 5, shadow)
	# 敞开的外套：中间 4 px 深内衬。内衬若也用亮色，整件衣服会糊成一整块
	# 亮面（第一版就是这么翻车的）；主色要留在两侧，才读得出"衣襟敞开"。
	_paint_pixel_rect(image, frame, x0 + 3, y0 + 2, 4, 6, trim)
	_paint_pixel_rect(image, frame, x0 + 3, y0 + 2, 4, 1, trim_light)
	# 双臂：外套两侧各一条亮竖线。没有这两条，武器看着像浮在手边。
	_paint_pixel_rect(image, frame, x0 + 2, y0 + 3, 1, 4, light)
	_paint_pixel_rect(image, frame, x0 + 7, y0 + 3, 1, 4, light)
	# 腰带：一道横光分开上下身，也是"穿着衣服"最快读出来的信号。
	_paint_pixel_rect(image, frame, x0 + 1, y0 + 7, 8, 1, Color(trim_light, 0.75))
	_paint_pixel_rect(image, frame, x0 + 1, y0 + 8, 8, 1, ink)
	match str(look["silhouette"]):
		"robe":
			# 长袍：下摆比躯干再宽 1 px，重心低。
			_paint_pixel_rect(image, frame, x0 - 1, y0 + 8, 12, 2, ink)
			_paint_pixel_rect(image, frame, x0, y0 + 8, 10, 1, shadow)
		"armor":
			# 短甲：下摆收进裤腰，配一条亮甲缘。
			_paint_pixel_rect(image, frame, x0 + 1, y0 + 9, 8, 1, light)
		"coat":
			# 风衣：后摆向外多出 1 px，跑动时读起来更"轻"。
			_paint_pixel_rect(image, frame, x0 - 1, y0 + 4, 1, 5, shadow)
			_paint_pixel_rect(image, frame, x0 + 10, y0 + 4, 1, 5, shadow)
		"cloak":
			# 斗篷（佩施塔）：两侧各多铺 2 px，底摆收成错落的齿状，
			# 跑动时轮廓比风衣更散，也更好和既有七个角色区分开。
			_paint_pixel_rect(image, frame, x0 - 2, y0 + 3, 2, 7, shadow)
			_paint_pixel_rect(image, frame, x0 + 10, y0 + 3, 2, 7, shadow)
			_paint_pixel_rect(image, frame, x0 - 2, y0 + 9, 3, 1, shadow)
			_paint_pixel_rect(image, frame, x0 + 9, y0 + 9, 3, 1, shadow)
			_paint_pixel_rect(image, frame, x0 - 1, y0 + 6, 1, 3, ink)


static func _hero_head(image: Image, frame: int, look: Dictionary, bob: int, lean: int) -> void:
	var ink := Color(str(look["ink"]))
	var skin := Color(str(look["skin"]))
	var skin_shadow := Color(str(look["skin_shadow"]))
	var hair := Color(str(look["hair"]))
	var hair_light := Color(str(look["hair_light"]))
	var coat := Color(str(look["coat"]))
	var shadow := Color(str(look["coat_shadow"]))
	var light := Color(str(look["coat_light"]))
	var trim := Color(str(look["trim"]))
	var trim_light := Color(str(look["trim_light"]))
	var metal := Color(str(look["metal"]))
	var hx := lean
	var hy := bob
	# 脖子：不画这一格，头会像浮在肩膀上。
	_paint_pixel_rect(image, frame, 7 + hx, 7 + hy, 2, 2, skin_shadow)
	_paint_pixel_rect(image, frame, 4 + hx, 1 + hy, 8, 7, ink)
	_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 6, 3, hair)
	_paint_pixel_rect(image, frame, 6 + hx, 3 + hy, 4, 5, skin)
	_paint_pixel_rect(image, frame, 4 + hx, 3 + hy, 2, 6, hair)
	_paint_pixel_rect(image, frame, 10 + hx, 3 + hy, 2, 6, hair)
	_paint_pixel_rect(image, frame, 5 + hx, 2 + hy, 2, 1, hair_light)
	_paint_pixel_rect(image, frame, 8 + hx, 2 + hy, 2, 1, hair_light)
	_paint_pixel_rect(image, frame, 6 + hx, 4 + hy, 1, 1, skin_shadow)
	_paint_pixel_rect(image, frame, 9 + hx, 4 + hy, 1, 1, skin_shadow)
	_paint_pixel_rect(image, frame, 7 + hx, 5 + hy, 1, 1, ink)
	_paint_pixel_rect(image, frame, 9 + hx, 5 + hy, 1, 1, ink)
	_paint_pixel_rect(image, frame, 7 + hx, 7 + hy, 2, 1, skin_shadow)
	match str(look["head"]):
		"hat":
			# 法师尖帽：帽尖偏左，帽檐压在眉线上、宽度不超过肩。
			_paint_pixel_rect(image, frame, 6 + hx, 0 + hy, 4, 1, ink)
			_paint_pixel_rect(image, frame, 7 + hx, 0 + hy, 2, 1, shadow)
			_paint_pixel_rect(image, frame, 4 + hx, 1 + hy, 8, 2, shadow)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 4, 1, coat)
			_paint_pixel_rect(image, frame, 4 + hx, 2 + hy, 8, 1, ink)
		"goggles":
			# 狙击：护目镜整条压住眼睛，只留一条青色反光。
			_paint_pixel_rect(image, frame, 4 + hx, 4 + hy, 8, 2, ink)
			_paint_pixel_rect(image, frame, 5 + hx, 4 + hy, 6, 1, trim_light)
			_paint_pixel_rect(image, frame, 6 + hx, 4 + hy, 2, 1, Color.WHITE)
		"hardhat":
			# 工程师：安全帽前沿与头同宽，帽顶留一道高光。
			_paint_pixel_rect(image, frame, 5 + hx, 0 + hy, 6, 2, ink)
			_paint_pixel_rect(image, frame, 6 + hx, 0 + hy, 4, 2, shadow)
			_paint_pixel_rect(image, frame, 7 + hx, 0 + hy, 2, 1, coat)
			_paint_pixel_rect(image, frame, 5 + hx, 2 + hy, 6, 1, ink)
		"hood":
			# 守望者：兜帽罩到颧骨，两鬓被帽沿吃进去，脸窄一圈。
			_paint_pixel_rect(image, frame, 5 + hx, 0 + hy, 6, 1, shadow)
			_paint_pixel_rect(image, frame, 4 + hx, 1 + hy, 8, 3, shadow)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 3, 1, light)
			_paint_pixel_rect(image, frame, 5 + hx, 4 + hy, 1, 3, shadow)
			_paint_pixel_rect(image, frame, 10 + hx, 4 + hy, 1, 3, shadow)
		"travel_hood":
			# 佩施塔：行旅兜帽压到眉骨，整张脸落在阴影里，只留两点暗红眼光；
			# 帽檐两侧有耳罩，背面露一撮黑发，和守望者的窄兜帽不是同一款。
			_paint_pixel_rect(image, frame, 4 + hx, 0 + hy, 8, 1, shadow)
			_paint_pixel_rect(image, frame, 3 + hx, 1 + hy, 10, 3, shadow)
			_paint_pixel_rect(image, frame, 4 + hx, 1 + hy, 8, 1, light)
			_paint_pixel_rect(image, frame, 3 + hx, 3 + hy, 2, 3, shadow)
			_paint_pixel_rect(image, frame, 11 + hx, 3 + hy, 2, 3, shadow)
			_paint_pixel_rect(image, frame, 5 + hx, 4 + hy, 6, 4, ink)
			_paint_pixel_rect(image, frame, 6 + hx, 5 + hy, 1, 1, trim)
			_paint_pixel_rect(image, frame, 9 + hx, 5 + hy, 1, 1, trim)
		"moon_mask":
			# 拉普兰德：银白面罩盖住上半脸，眉眼处开一道月牙缺口，
			# 缺口里透出一点月痕蓝；短发压在面罩上方。
			_paint_pixel_rect(image, frame, 4 + hx, 0 + hy, 8, 1, hair)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 6, 3, hair)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 2, 1, Color(hair, 1.0).lightened(0.4))
			_paint_pixel_rect(image, frame, 5 + hx, 4 + hy, 6, 4, metal)
			_paint_pixel_rect(image, frame, 6 + hx, 5 + hy, 4, 1, ink)
			_paint_pixel_rect(image, frame, 6 + hx, 5 + hy, 1, 1, trim_light)
			_paint_pixel_rect(image, frame, 9 + hx, 6 + hy, 1, 1, trim_light)
			_paint_pixel_rect(image, frame, 5 + hx, 7 + hy, 6, 1, shadow)
		"helm":
			# 骑士：全盔 + 面甲缝 + 呼吸孔，头顶两格羽饰。
			_paint_pixel_rect(image, frame, 4 + hx, 1 + hy, 8, 7, ink)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 6, 6, metal)
			_paint_pixel_rect(image, frame, 5 + hx, 1 + hy, 4, 1, Color(metal, 0.75).lightened(0.35))
			_paint_pixel_rect(image, frame, 5 + hx, 4 + hy, 6, 1, ink)
			_paint_pixel_rect(image, frame, 6 + hx, 3 + hy, 1, 1, ink)
			_paint_pixel_rect(image, frame, 9 + hx, 3 + hy, 1, 1, ink)
			_paint_pixel_rect(image, frame, 5 + hx, 6 + hy, 2, 1, shadow)
			_paint_pixel_rect(image, frame, 9 + hx, 6 + hy, 2, 1, shadow)
			_paint_pixel_rect(image, frame, 8 + hx, 0 + hy, 2, 1, trim_light)
			for corner in [Vector2i(4, 1), Vector2i(11, 1)]:
				_paint_pixel_rect(image, frame, corner.x + hx, corner.y + hy, 1, 1, Color(0, 0, 0, 0))
		"orb":
			# 相位：没有五官。方形会读成"一块白板"，所以按圆形削角。
			_paint_pixel_rect(image, frame, 6 + hx, 1 + hy, 4, 1, Color(light, 0.8))
			_paint_pixel_rect(image, frame, 5 + hx, 2 + hy, 6, 4, Color(light, 0.8))
			_paint_pixel_rect(image, frame, 6 + hx, 6 + hy, 4, 1, Color(light, 0.8))
			_paint_pixel_rect(image, frame, 5 + hx, 7 + hy, 1, 1, Color(0, 0, 0, 0))
			_paint_pixel_rect(image, frame, 6 + hx, 2 + hy, 4, 4, trim_light)
			_paint_pixel_rect(image, frame, 7 + hx, 3 + hy, 2, 2, Color.WHITE)
			for corner in [Vector2i(4, 1), Vector2i(11, 1), Vector2i(4, 7), Vector2i(11, 7), Vector2i(7, 7)]:
				_paint_pixel_rect(image, frame, corner.x + hx, corner.y + hy, 1, 1, Color(0, 0, 0, 0))


static func _hero_weapon(image: Image, frame: int, look: Dictionary) -> void:
	var ink := Color(str(look["ink"]))
	var metal := Color(str(look["metal"]))
	var light := Color(str(look["coat_light"]))
	var trim := Color(str(look["trim"]))
	var trim_light := Color(str(look["trim_light"]))
	var shadow := Color(str(look["coat_shadow"]))
	match str(look["weapon"]):
		"staff":
			# 法杖：竖在左手侧。攻击帧把杖甩到身前，技能帧举高，
			# 两帧的杖尖位置差 6 px，扫一眼就能分出在做什么。
			_paint_pixel_rect(image, frame, 1, 6, 2, 12, Color("5e3f22"))
			_paint_pixel_rect(image, frame, 1, 6, 1, 12, Color("8f6537"))
			_paint_pixel_rect(image, frame, 1, 5, 2, 1, ink)
			var orb := Vector2i(0, 2)
			var orb_size := 3
			match frame:
				2:
					orb = Vector2i(11, 7)
					orb_size = 4
					_paint_pixel_rect(image, frame, 3, 10, 8, 2, Color("5e3f22"))
				3:
					orb = Vector2i(1, 0)
					orb_size = 4
			# 火球：外橙内黄，中心一格纯白当高光。
			_paint_pixel_rect(image, frame, orb.x, orb.y, orb_size, orb_size, Color("ff7a2f"))
			_paint_pixel_rect(image, frame, orb.x, orb.y, orb_size - 1, orb_size - 1, Color("ffb45c"))
			_paint_pixel_rect(image, frame, orb.x + 1, orb.y + 1, 1, 1, Color("fff3d2"))
			if frame == 3:
				_paint_pixel_rect(image, frame, 0, 4, 1, 1, Color("ff9350"))
				_paint_pixel_rect(image, frame, 5, 2, 1, 1, Color("ff9350"))
		"rifle":
			# 长枪只在右手侧露出，不横穿身体——之前一条浅色横杠把小人切成两半。
			match frame:
				2:
					# 攻击：枪口前顶 + 枪焰。
					_paint_pixel_rect(image, frame, 11, 11, 5, 2, ink)
					_paint_pixel_rect(image, frame, 11, 11, 5, 1, metal)
					_paint_pixel_rect(image, frame, 15, 10, 1, 3, Color("ffe9a8"))
					_paint_pixel_rect(image, frame, 10, 10, 2, 1, shadow)
				3:
					# 技能：举枪过肩，枪管斜向上。
					_paint_pixel_rect(image, frame, 11, 9, 2, 1, metal)
					_paint_pixel_rect(image, frame, 13, 8, 2, 1, metal)
					_paint_pixel_rect(image, frame, 14, 7, 2, 1, Color("ffe9a8"))
					_paint_pixel_rect(image, frame, 10, 9, 2, 2, shadow)
				_:
					# 待机：枪管贴腰，斜挂在手边。
					_paint_pixel_rect(image, frame, 11, 13, 4, 1, ink)
					_paint_pixel_rect(image, frame, 11, 13, 3, 1, metal)
					_paint_pixel_rect(image, frame, 11, 14, 2, 1, shadow)
		"wrench":
			# 扳手：开口朝外。攻击帧抡到身前，技能帧举过头顶。
			match frame:
				3:
					_paint_pixel_rect(image, frame, 12, 2, 2, 8, ink)
					_paint_pixel_rect(image, frame, 12, 3, 1, 6, metal)
					_paint_pixel_rect(image, frame, 11, 1, 4, 2, metal)
					_paint_pixel_rect(image, frame, 13, 1, 1, 1, ink)
				2:
					_paint_pixel_rect(image, frame, 11, 8, 3, 1, ink)
					_paint_pixel_rect(image, frame, 11, 8, 2, 1, metal)
					_paint_pixel_rect(image, frame, 13, 7, 2, 3, metal)
					_paint_pixel_rect(image, frame, 14, 8, 1, 1, ink)
				_:
					_paint_pixel_rect(image, frame, 12, 10, 2, 6, ink)
					_paint_pixel_rect(image, frame, 12, 10, 1, 5, metal)
					_paint_pixel_rect(image, frame, 11, 9, 4, 2, metal)
					_paint_pixel_rect(image, frame, 13, 9, 1, 1, ink)
		"shield":
			# 大盾：挡在左手侧，攻击帧向前顶，技能帧抬起并亮出符文。
			var sx := 0
			var sy := 0
			if frame == 2:
				sx = 1
			if frame == 3:
				sy = -1
			_paint_pixel_rect(image, frame, sx, 8 + sy, 4, 9, ink)
			_paint_pixel_rect(image, frame, sx + 1, 9 + sy, 2, 7, metal)
			_paint_pixel_rect(image, frame, sx + 1, 9 + sy, 2, 2, trim_light)
			_paint_pixel_rect(image, frame, sx + 1, 12 + sy, 2, 2, trim_light)
			_paint_pixel_rect(image, frame, sx + 1, 14 + sy, 2, 1, Color(trim_light, 0.55))
			if frame == 3:
				_paint_pixel_rect(image, frame, 0, 6, 1, 1, trim_light)
				_paint_pixel_rect(image, frame, 4, 7, 1, 1, trim_light)
		"sword":
			# 阔剑：待机竖在右手，攻击帧横斩，技能帧举过头顶蓄力。
			# 剑身用冷白而不是角色主色，否则和外套糊在一起读不出"兵器"。
			match frame:
				2:
					_paint_pixel_rect(image, frame, 9, 9, 6, 2, ink)
					_paint_pixel_rect(image, frame, 9, 9, 6, 1, metal)
					_paint_pixel_rect(image, frame, 11, 10, 3, 1, Color("c9a24a"))
					_paint_pixel_rect(image, frame, 8, 8, 2, 3, Color("c9a24a"))
				3:
					_paint_pixel_rect(image, frame, 11, 0, 2, 9, ink)
					_paint_pixel_rect(image, frame, 11, 1, 1, 7, metal)
					_paint_pixel_rect(image, frame, 10, 8, 4, 2, Color("c9a24a"))
					_paint_pixel_rect(image, frame, 11, 0, 1, 1, Color.WHITE)
				_:
					_paint_pixel_rect(image, frame, 12, 3, 2, 13, ink)
					_paint_pixel_rect(image, frame, 12, 4, 1, 9, metal)
					_paint_pixel_rect(image, frame, 11, 13, 4, 2, Color("c9a24a"))
					_paint_pixel_rect(image, frame, 12, 3, 1, 1, Color.WHITE)
		"blade":
			# 相位光刃：右手伸出去的一段虚光，没有实心剑身，用两层透明度叠。
			match frame:
				2:
					_paint_pixel_rect(image, frame, 12, 9, 4, 1, Color.WHITE)
					_paint_pixel_rect(image, frame, 12, 10, 3, 1, trim_light)
					_paint_pixel_rect(image, frame, 12, 11, 2, 1, Color(light, 0.7))
				3:
					_paint_pixel_rect(image, frame, 12, 6, 3, 1, Color.WHITE)
					_paint_pixel_rect(image, frame, 13, 7, 2, 2, trim_light)
					_paint_pixel_rect(image, frame, 0, 6, 3, 1, Color.WHITE)
					_paint_pixel_rect(image, frame, 0, 7, 2, 2, trim_light)
				_:
					_paint_pixel_rect(image, frame, 12, 10, 3, 1, trim_light)
					_paint_pixel_rect(image, frame, 13, 11, 2, 1, Color(light, 0.6))
		"thorn":
			# 佩施塔：荆棘飞刃。短刃横在右手外侧，刃身暗红、刃背带三颗倒刺，
			# 攻击帧整枚刃翻到身前，技能帧脱手悬在右上方（预备投掷）。
			match frame:
				2:
					_paint_pixel_rect(image, frame, 11, 10, 5, 1, trim)
					_paint_pixel_rect(image, frame, 15, 9, 1, 3, trim)
					_paint_pixel_rect(image, frame, 13, 9, 1, 1, trim_light)
					_paint_pixel_rect(image, frame, 14, 11, 1, 1, trim_light)
				3:
					_paint_pixel_rect(image, frame, 12, 4, 3, 1, trim)
					_paint_pixel_rect(image, frame, 11, 5, 1, 2, trim)
					_paint_pixel_rect(image, frame, 14, 5, 1, 2, trim)
					_paint_pixel_rect(image, frame, 13, 5, 1, 1, Color("ffe3c0"))
				_:
					_paint_pixel_rect(image, frame, 12, 10, 4, 1, trim)
					_paint_pixel_rect(image, frame, 15, 9, 1, 2, trim)
					_paint_pixel_rect(image, frame, 13, 9, 1, 1, trim_light)
		"floating_blade":
			# 拉普兰德：四枚浮游刃只画两枚（另两枚在身后，靠位移错觉补足），
			# 刃身是冷白窄条 + 月痕蓝高光；攻击帧两枚刃向目标方向前移，
			# 技能帧四枚同时亮起一圈，表示群刃解放。
			var blade_color := Color("e8f4ff")
			match frame:
				2:
					_paint_pixel_rect(image, frame, 12, 8, 4, 1, blade_color)
					_paint_pixel_rect(image, frame, 0, 8, 3, 1, blade_color)
					_paint_pixel_rect(image, frame, 13, 8, 2, 1, trim_light)
					_paint_pixel_rect(image, frame, 0, 8, 2, 1, trim_light)
				3:
					_paint_pixel_rect(image, frame, 11, 5, 5, 1, blade_color)
					_paint_pixel_rect(image, frame, 0, 5, 4, 1, blade_color)
					_paint_pixel_rect(image, frame, 12, 6, 3, 1, trim_light)
					_paint_pixel_rect(image, frame, 0, 6, 3, 1, trim_light)
					_paint_pixel_rect(image, frame, 7, 3, 2, 1, Color(trim_light, 0.8))
				_:
					_paint_pixel_rect(image, frame, 13, 6, 3, 1, blade_color)
					_paint_pixel_rect(image, frame, 0, 7, 3, 1, blade_color)
					_paint_pixel_rect(image, frame, 14, 6, 1, 1, trim_light)



static func _build_semmelweis_sheet() -> ImageTexture:
	# Eight crisp 16x20 frames: idle A/B, cast, blood-domain, hit, walk A/B, down.
	# 帧序与 hero_anim_frame() 对齐，7 号是阵亡，和程序生成的角色同一套约定。
	var image := Image.create(128, 20, false, Image.FORMAT_RGBA8)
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
	for frame in range(8):
		if frame == 7:
			_paint_semmelweis_down(image, frame, {"ink": ink, "hair": hair, "hair_light": hair_light, "skin": skin, "skin_shadow": skin_shadow, "coat": coat, "coat_shadow": coat_shadow, "red": red, "red_light": red_light, "brass": brass, "boot": boot})
			continue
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
		elif frame == 6:
			# Second walking beat: legs swapped, hem swings the other way.
			_paint_pixel_rect(image, frame, 5, 18, 4, 2, boot)
			_paint_pixel_rect(image, frame, 8, 17, 4, 2, boot)
			_paint_pixel_rect(image, frame, 12, 12, 2, 3, coat)
			_paint_pixel_rect(image, frame, 3, 10, 2, 4, coat)
	return ImageTexture.create_from_image(image)


## 塞梅尔维斯的阵亡帧：横躺、头朝右、手杖脱手。
## 只画在下方几行里，抬头看是"倒下"而不是"缩成一团"。
static func _paint_semmelweis_down(image: Image, frame: int, palette: Dictionary) -> void:
	var ink: Color = palette["ink"]
	var hair: Color = palette["hair"]
	var hair_light: Color = palette["hair_light"]
	var skin: Color = palette["skin"]
	var skin_shadow: Color = palette["skin_shadow"]
	var coat: Color = palette["coat"]
	var coat_shadow: Color = palette["coat_shadow"]
	var red: Color = palette["red"]
	var red_light: Color = palette["red_light"]
	var brass: Color = palette["brass"]
	var boot: Color = palette["boot"]
	# 地面血泊先铺，后面的人物压在上面。
	var pool := Color(red, 0.55)
	_paint_pixel_rect(image, frame, 1, 18, 13, 1, pool)
	# 外轮廓 + 大衣横躺的主体。
	_paint_pixel_rect(image, frame, 1, 11, 14, 7, ink)
	_paint_pixel_rect(image, frame, 2, 12, 8, 5, coat)
	_paint_pixel_rect(image, frame, 2, 16, 8, 2, coat_shadow)
	# 血色腰带与高光，保持和站立帧同一套配色。
	_paint_pixel_rect(image, frame, 4, 14, 4, 2, red)
	_paint_pixel_rect(image, frame, 5, 14, 1, 1, red_light)
	# 头朝右：皮肤 + 头发 + 闭上的眼睛。
	_paint_pixel_rect(image, frame, 10, 12, 4, 4, skin)
	_paint_pixel_rect(image, frame, 9, 10, 5, 3, hair)
	_paint_pixel_rect(image, frame, 10, 10, 2, 1, hair_light)
	_paint_pixel_rect(image, frame, 11, 14, 1, 1, skin_shadow)
	_paint_pixel_rect(image, frame, 13, 14, 1, 1, skin_shadow)
	_paint_pixel_rect(image, frame, 11, 13, 1, 1, ink)
	_paint_pixel_rect(image, frame, 13, 13, 1, 1, ink)
	# 脱手的手杖：横在身体上方，铜头还亮着。
	_paint_pixel_rect(image, frame, 2, 9, 8, 1, brass)
	_paint_pixel_rect(image, frame, 9, 8, 2, 2, red_light)
	# 一只靴子甩在左侧，说明人是倒下去的。
	_paint_pixel_rect(image, frame, 1, 15, 3, 3, boot)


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
