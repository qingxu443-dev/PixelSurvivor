extends SceneTree

## 技能施法逐帧特效回归（batch 7）。
##
## 验两层：
## 1. 帧表本身：三格、进度 → 格号、阶段名、九个技能族都能解析出形状；
## 2. 接线：skill_fx() 真的往 fx 队列里塞了 type=cast 的条目，且带形状与颜色。
## 不验像素 —— 形状好不好看归真机，这里保证"有东西可画、画的是对应那一格"。

const SkillFx = preload("res://systems/skill_fx_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("SKILL FX 1.2 FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# ---- 1. 帧表 ----
	expect(SkillFx.FRAMES == 3, "施法固定三格")
	expect(SkillFx.frame_of(1.0) == 0, "刚释放是第 0 格（收束）")
	expect(SkillFx.frame_of(0.90) == 0, "进度九成仍在收束格")
	expect(SkillFx.frame_of(0.66) == 1, "过了三分之二进入爆发格")
	expect(SkillFx.frame_of(0.5) == 1, "中段是第 1 格（爆发）")
	expect(SkillFx.frame_of(0.2) == 2, "尾段是第 2 格（消散）")
	expect(SkillFx.frame_of(0.0) == 2, "归零仍在最后一格，不跳回开头")
	expect(SkillFx.phase_name(0) == "charge", "第 0 格叫 charge")
	expect(SkillFx.phase_name(1) == "burst", "第 1 格叫 burst")
	expect(SkillFx.phase_name(2) == "fade", "第 2 格叫 fade")

	# ---- 2. 九个技能族 ----
	var kinds: Array = SkillFx.kinds()
	expect(kinds.size() >= 9, "至少覆盖九个技能族")
	var shapes := {}
	for kind in kinds:
		var spec: Dictionary = SkillFx.spec(str(kind))
		var shape := str(spec.get("shape", ""))
		expect(shape != "", "有形状：" + str(kind))
		expect(str(spec.get("color", "")) != "", "有主题色：" + str(kind))
		expect(float(spec.get("radius", 0.0)) > 0.0, "有半径系数：" + str(kind))
		shapes[shape] = true
	# 形状不能全是一个圆：至少要有 6 种不同几何，否则"分不出是哪个技能"。
	expect(shapes.size() >= 6, "形状种类 ≥ 6（%d）" % shapes.size())
	expect(str(SkillFx.spec("__missing__").get("shape", "")) == "ring", "未知技能族回退成圆环")

	# ---- 3. 接线 ----
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("hero", "mage")
	game.call("start_new_run")
	for i in 3:
		await process_frame
	expect(game.has_method("_draw_fx_cast"), "存在施法绘制入口")
	expect(game.has_method("skill_fx"), "存在 skill_fx 发射入口")
	var before: int = (game.get("fx") as Array).size()
	game.call("skill_fx", "rune", Vector2(40, 40), 64.0)
	var fx: Array = game.get("fx")
	expect(fx.size() == before + 1, "施法多了一条 fx")
	var entry: Dictionary = fx[-1]
	expect(str(entry.get("type", "")) == "cast", "条目类型是 cast")
	expect(str(entry.get("kind", "")) == "rune", "条目记了技能族")
	expect(str(entry.get("shape", "")) == "diamond", "符文族解析成菱形")
	expect(float(entry.get("total", 0.0)) > 0.0, "条目带总时长，能算帧")
	expect(float(entry.get("life", 0.0)) == float(entry.get("total", -1.0)), "刚发射时寿命是满的")
	# 发射瞬间应当落在收束格，之后随时长推进到爆发、消散。
	expect(SkillFx.frame_of(float(entry["life"]) / float(entry["total"])) == 0, "刚发射落在收束格")
	entry["life"] = float(entry["total"]) * 0.5
	expect(SkillFx.frame_of(float(entry["life"]) / float(entry["total"])) == 1, "寿命过半落在爆发格")
	entry["life"] = float(entry["total"]) * 0.2
	expect(SkillFx.frame_of(float(entry["life"]) / float(entry["total"])) == 2, "寿命将尽落在消散格")

	# ---- 4. 优先级、合并与上限（batch 8）----
	expect(SkillFx.MAX_LIVE >= 4 and SkillFx.MAX_LIVE <= 10, "施法同屏上限是个位数")
	expect(SkillFx.MERGE_WINDOW > 0.0 and SkillFx.MERGE_WINDOW < 1.0, "合并窗口在 0~1 之间")
	expect(SkillFx.priority("blood") > SkillFx.priority("rune"), "招牌技能优先级高于常规技能")
	expect(SkillFx.priority("__missing__") == 1, "未登记技能优先级最低")
	expect(int(entry.get("prio", 0)) == SkillFx.priority("rune"), "条目记了优先级")
	# 同位置同族连打两次：只刷新，不叠第二条。
	var origin := Vector2(60, 60)
	fx.clear()
	game.call("skill_fx", "rune", origin, 48.0)
	game.call("skill_fx", "rune", origin, 48.0)
	expect(_count_casts(fx) == 1, "同位置同族连打合并成一条")
	# 换个位置就不再合并：多目标技能在两地各有一张。
	game.call("skill_fx", "rune", origin + Vector2(240, 0), 48.0)
	expect(_count_casts(fx) == 2, "不同位置各自独立")
	# 上限：把九个族全打一遍，存活的施法特效不超过 MAX_LIVE。
	fx.clear()
	var all_kinds: Array = SkillFx.kinds()
	for i in all_kinds.size():
		game.call("skill_fx", str(all_kinds[i]), origin + Vector2(float(i) * 120.0, 0), 48.0)
	expect(_count_casts(fx) <= SkillFx.MAX_LIVE, "施法特效不超过上限（%d）" % SkillFx.MAX_LIVE)
	# 招牌技能不该被常规技能挤掉：先塞满常规，再打一条血红之域。
	fx.clear()
	for i in SkillFx.MAX_LIVE:
		game.call("skill_fx", "rune", origin + Vector2(float(i) * 90.0, 0), 48.0)
	game.call("skill_fx", "blood", origin + Vector2(0, 120), 90.0, 0.5)
	var kept_blood := false
	for f in fx:
		if str((f as Dictionary).get("kind", "")) == "blood":
			kept_blood = true
	expect(kept_blood, "满额时施法招牌技能仍能入列")
	# 满额时被挤掉的是常规技能，且总数回落到上限。
	expect(_count_casts(fx) == SkillFx.MAX_LIVE, "满额后仍为 %d 条" % SkillFx.MAX_LIVE)
	var rune_left := 0
	for f in fx:
		if str((f as Dictionary).get("kind", "")) == "rune":
			rune_left += 1
	expect(rune_left == SkillFx.MAX_LIVE - 1, "被挤掉一条常规技能（剩 %d）" % rune_left)

	# 全局超预算：先砍低优先级噪声，施法本体要留着。
	# cleanup() 只在正常游玩时跑（选卡/暂停/死亡都跳过），先摆回游玩态。
	game.set("choosing", false)
	game.set("paused", false)
	game.set("dead", false)
	fx.clear()
	for i in 56:
		fx.append({"type": "sparks", "pos": Vector2(10, 10), "life": 0.5, "total": 0.5, "prio": 1})
	game.call("skill_fx", "blood", Vector2(30, 30), 60.0, 0.6)
	# 直接调裁剪入口，避免依赖主循环当前是否在跑（选卡/暂停会跳过 cleanup）。
	game.call("trim_fx_budget")
	# 裁剪是整体替换数组，必须读 game.fx，本地引用还是旧的。
	var after_cut: Array = game.fx
	expect(after_cut.size() <= 48, "超预算后总量回到上限内（%d）" % after_cut.size())
	expect(_count_casts(after_cut) == 1, "超预算后施法招牌仍留着")
	var sparks_left := 0
	for f in after_cut:
		if str((f as Dictionary).get("type", "")) == "sparks":
			sparks_left += 1
	expect(sparks_left == 47, "被砍掉的是低优先级火花（剩 %d 条）" % sparks_left)

	# 真实技能路径也要留痕：塞梅尔维斯开领域是全局技能，最容易手动触发。
	game.free()
	var sem: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(sem)
	sem.set("mode_id", "survival")
	sem.set("map_id", "industrial")
	sem.set("hero", "semmelweis")
	sem.call("start_new_run")
	for i in 3:
		await process_frame
	var fx2: Array = sem.get("fx")
	var had_cast := false
	for f in fx2:
		if str((f as Dictionary).get("type", "")) == "cast":
			had_cast = true
	# 开局不一定已经施法，没触发就不强求；触发了就必须是合法三格之一。
	if had_cast:
		for f in fx2:
			var e2: Dictionary = f
			if str(e2.get("type", "")) != "cast":
				continue
			var k2 := clampf(float(e2.get("life", 0.0)) / maxf(float(e2.get("total", 0.001)), 0.001), 0.0, 1.0)
			expect(SkillFx.frame_of(k2) >= 0 and SkillFx.frame_of(k2) <= 2, "运行中的施法帧号合法")
			break
	sem.free()

	_report()


func _count_casts(list: Array) -> int:
	var n := 0
	for f in list:
		if str((f as Dictionary).get("type", "")) == "cast":
			n += 1
	return n


func _report() -> void:
	if failures.is_empty():
		print("SKILL FX 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("SKILL FX 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
