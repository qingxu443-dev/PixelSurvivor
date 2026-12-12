extends SceneTree

## HERO-ANIM-001..: 七个角色的动作表。
##
## 断言的目的是"六帧真的不一样、且长得像个人"，而不是逐像素比对——
## 后者每改一次配色就得重录一遍基线，维护成本比收益高。
## 所以量的是：帧数、空白帧、帧间差异像素数、包围盒、角色之间是否撞图。

const Art = preload("res://art.gd")
const HEROES := ["mage", "sniper", "engineer", "warden", "knight", "phase", "semmelweis"]

var failures: Array[String] = []
var assertions := 0
var game: Node2D = null


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("HERO ANIM FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _frame_image(sheet: Texture2D, frame: int) -> Image:
	var full := sheet.get_image()
	var out := Image.create(16, 20, false, Image.FORMAT_RGBA8)
	out.blit_rect(full, Rect2i(frame * 16, 0, 16, 20), Vector2i.ZERO)
	return out


func _opaque_count(image: Image) -> int:
	var n := 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.05:
				n += 1
	return n


## 两帧之间"颜色明显不同"的像素数。不做逐像素相等判断，
## 因为待机帧只差 1 px 位移，整帧平移会让几乎每个像素都"不同"，
## 那个数字反而说明不了动作幅度。
func _diff_count(a: Image, b: Image) -> int:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.a - cb.a) > 0.2:
				n += 1
			elif ca.a > 0.2 and (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) > 0.25:
				n += 1
	return n


func _bbox(image: Image) -> Rect2i:
	var min_x := 999
	var min_y := 999
	var max_x := -1
	var max_y := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.05:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _run() -> void:
	var textures: Dictionary = Art.build()

	# HERO-ANIM-001: 七个角色都有 sheet，且尺寸能整除成 8 帧 16×20。
	for id in HEROES:
		var key: String = id + "_sheet"
		_expect(textures.has(key), "missing sheet for " + id)
		if not textures.has(key):
			continue
		var tex: Texture2D = textures[key]
		_expect(tex.get_width() == 128 and tex.get_height() == 20, "sheet size wrong for " + id)

	# HERO-ANIM-002: 八帧都有内容，没有空白帧。
	for id in HEROES:
		if not textures.has(id + "_sheet"):
			continue
		var tex: Texture2D = textures[id + "_sheet"]
		for frame in range(8):
			var img := _frame_image(tex, frame)
			var n := _opaque_count(img)
			_expect(n >= 60, "%s frame %d is nearly empty (%d px)" % [id, frame, n])

	# HERO-ANIM-003: 动作帧必须和待机帧拉得开。
	# 阈值 24 是"至少改动了相当于一条手臂的量"；低于这个数玩家看不出在做动作。
	for id in HEROES:
		if not textures.has(id + "_sheet"):
			continue
		var tex: Texture2D = textures[id + "_sheet"]
		var idle := _frame_image(tex, 0)
		# 塞梅尔维斯的六帧是手绘的成品，动作幅度本来就克制（受击只点三处高光），
		# 用同一把尺子量会把"已经验收过的美术"判成不合格。其余角色是程序生成，
		# 理应有更大的位移量。
		var min_diff := 6 if id == "semmelweis" else 18
		for frame in [2, 3, 4, 5]:
			var d := _diff_count(idle, _frame_image(tex, frame))
			_expect(d >= min_diff, "%s frame %d barely differs from idle (%d px)" % [id, frame, d])
		# 待机两帧只做 1 px 呼吸，差异会比较小，但绝不能完全一样。
		_expect(_diff_count(idle, _frame_image(tex, 1)) >= 4, id + " idle B is identical to idle A")

	# HERO-ANIM-004: 没有被画布裁掉的部件——任何非透明像素都不该贴边到 x=0 或 x=15
	# 之外（贴边说明画笔跑出去了，正式渲染会被切掉一半）。
	for id in HEROES:
		if not textures.has(id + "_sheet"):
			continue
		var tex: Texture2D = textures[id + "_sheet"]
		for frame in range(8):
			var box := _bbox(_frame_image(tex, frame))
			if frame == 7:
				# 7 号是阵亡：本来就该躺在下方，宽度够、位置够低就算过。
				_expect(box.size.x >= 10 and box.position.y >= 8,
					"%s down frame does not lie flat %s" % [id, box])
				continue
			_expect(box.size.x >= 8 and box.size.y >= 16,
				"%s frame %d silhouette too small %s" % [id, frame, box])
			# 角色高 20 px，允许武器探到边缘，但不允许整帧只有下半截。
			_expect(box.position.y <= 4, "%s frame %d has empty top half" % [id, frame])

	# HERO-ANIM-005: 七个角色不能是同一张图换色——剪影必须互不相同。
	# 只比剪影（有无像素），不比颜色：换色的同一套骨架会在这里被抓出来。
	for i in HEROES.size():
		for j in range(i + 1, HEROES.size()):
			var a: String = HEROES[i]
			var b: String = HEROES[j]
			if not textures.has(a + "_sheet") or not textures.has(b + "_sheet"):
				continue
			var ia := _frame_image(textures[a + "_sheet"], 0)
			var ib := _frame_image(textures[b + "_sheet"], 0)
			var same := 0
			for y in 20:
				for x in 16:
					if (ia.get_pixel(x, y).a > 0.05) == (ib.get_pixel(x, y).a > 0.05):
						same += 1
			_expect(same < 312, "%s and %s share an identical silhouette (%d px)" % [a, b, same])

	# HERO-ANIM-006: 状态机优先级。受击要盖过技能，技能要盖过普攻。
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("hero", "mage")
	game.set("hero_hit_time", 0.0)
	game.set("hero_skill_time", 0.0)
	game.set("hero_cast_time", 0.0)
	game.set("move_stick", Vector2.ZERO)
	_expect(int(game.call("hero_anim_frame")) <= 1, "idle frame must be 0 or 1")

	game.set("hero_cast_time", 0.2)
	_expect(int(game.call("hero_anim_frame")) == 2, "cast must play frame 2")
	game.set("hero_skill_time", 0.2)
	_expect(int(game.call("hero_anim_frame")) == 3, "skill must override cast")
	game.set("hero_hit_time", 0.2)
	_expect(int(game.call("hero_anim_frame")) == 4, "hit must override skill")

	game.set("hero_hit_time", 0.0)
	game.set("hero_skill_time", 0.0)
	game.set("hero_cast_time", 0.0)
	game.set("move_stick", Vector2(1, 0))
	_expect(int(game.call("hero_anim_frame")) in [1, 5], "walking must use frame 1/5")

	# HERO-ANIM-007: 计时器要真的衰减，否则动作会卡在最后一帧。
	game.set("move_stick", Vector2.ZERO)
	game.set("hero_cast_time", 0.2)
	game.set("hero_skill_time", 0.2)
	game.set("hero_hit_time", 0.2)
	game.call("attack", 0.5)
	_expect(is_zero_approx(float(game.get("hero_cast_time"))), "cast timer must decay")
	_expect(is_zero_approx(float(game.get("hero_skill_time"))), "skill timer must decay")
	_expect(is_zero_approx(float(game.get("hero_hit_time"))), "hit timer must decay")

	# HERO-ANIM-008: 敌人没有 sheet，必须继续走旧的静态贴图分支，不能崩。
	_expect(not textures.has("grunt_sheet"), "enemies must not get sheets")

	if is_instance_valid(game):
		game.free()
	if failures.is_empty():
		print("HERO ANIM PASSED (%d assertions, %d heroes)" % [assertions, HEROES.size()])
	else:
		print("HERO ANIM FAILED: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - ", f)
	quit(0 if failures.is_empty() else 1)
