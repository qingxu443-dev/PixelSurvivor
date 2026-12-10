extends SceneTree

## VFX-001..010: PVFX sprite layer.
##
## 这一层的存在理由是"素材能用且不会把 _draw 搞崩"。所以断言集中在：
## 十个 clip 都能摊平、帧时长正确、pivot 换算正确、缺素材不报错、
## 并发有上限、屏幕外的特效根本不生成、跨局节流清零。

const VfxLibrary = preload("res://systems/vfx_library.gd")

# aoe_circle_warn 有意不在其中：它的画布是 96x64 的椭圆（素材按斜视角地面
# 投影制作），而本作是俯视、按圆判定伤害。接上去玩家会照椭圆估安全区。
const EXPECTED := [
	"block_guard", "crit_hit", "death_poof", "heal_plus", "hit_spark",
	"level_up", "lock_on_reticle", "lock_unlock", "xp_orb_absorb",
]

var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("VFX SPRITES FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_library()
	await _check_runtime()
	if failures.is_empty():
		print("VFX SPRITES REGRESSION PASSED (%d assertions)" % assertions)
		quit(0)
	else:
		print("VFX SPRITES REGRESSION FAILED: %d" % failures.size())
		quit(1)


func _check_library() -> void:
	var found: Array = VfxLibrary.ids()
	for id in EXPECTED:
		_expect(found.has(id), "effect folder present: " + id)
	for id in EXPECTED:
		var clip = VfxLibrary.clip(id)
		_expect(clip != null, "clip loads: " + id)
		if clip == null:
			continue
		_expect(clip.regions.size() >= 5, "%s has multiple frames (%d)" % [id, clip.regions.size()])
		_expect(clip.total > 0.3 and clip.total < 3.0, "%s duration is sane (%.2fs)" % [id, clip.total])
		_expect(clip.texture != null, "%s resolved a sheet texture" % id)
		_expect(clip.size.x > 16.0 and clip.size.y > 16.0, "%s source size read (%s)" % [id, clip.size])
		# pivot 必须落在画布内，否则特效会被画到离命中点很远的地方。
		_expect(clip.pivot.x >= 0.0 and clip.pivot.x <= clip.size.x, "%s pivot x in canvas" % id)
		_expect(clip.pivot.y >= 0.0 and clip.pivot.y <= clip.size.y, "%s pivot y in canvas" % id)
		_expect(clip.index_at(0.0) == 0, "%s starts on frame 0" % id)
		_expect(clip.index_at(clip.total + 10.0) == clip.regions.size() - 1, "%s clamps to last frame" % id)
		var mid: int = clip.index_at(clip.total * 0.5)
		_expect(mid >= 0 and mid < clip.regions.size(), "%s mid-progress index is valid" % id)
		# 累积时间表必须严格递增，否则 bsearch 会挑错帧。
		var increasing := true
		for i in range(1, clip.cum.size()):
			if float(clip.cum[i]) <= float(clip.cum[i - 1]):
				increasing = false
		_expect(increasing, "%s timeline increases" % id)
		var origin: Vector2 = clip.origin_for(Vector2(100, 200), 2.0)
		_expect(origin.is_equal_approx(Vector2(100, 200) - clip.pivot * 2.0), "%s anchor math" % id)

	# 缺素材必须安静地返回 null，不能抛错。
	_expect(VfxLibrary.clip("no_such_effect") == null, "unknown id returns null")
	_expect(VfxLibrary.clip("no_such_effect") == null, "unknown id stays null on repeat")


func _check_runtime() -> void:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "breakout")
	game.set("hero", "mage")
	game.call("start_new_run")
	await process_frame

	# 1. 正常播放：生命等于素材时长除以倍速。
	game.set("fx", [])
	game.call("vfx_play", "hit_spark", Vector2(game.get("pos")), 1.0, 2.0)
	var fx: Array = game.get("fx")
	_expect(fx.size() == 1, "vfx_play appends exactly one entry")
	if fx.size() == 1:
		var entry: Dictionary = fx[0]
		_expect(str(entry.get("type", "")) == "sprite", "entry type is sprite")
		_expect(str(entry.get("id", "")) == "hit_spark", "entry keeps its id")
		var clip = VfxLibrary.clip("hit_spark")
		var expected_life: float = clip.total / 2.0
		_expect(absf(float(entry.get("life", 0.0)) - expected_life) < 0.01, "life honours playback speed")

	# 2. 屏幕外不生成：相机在玩家身上，420 像素以外直接丢弃。
	game.set("fx", [])
	game.call("vfx_play", "hit_spark", Vector2(game.get("pos")) + Vector2(900, 0), 1.0, 1.0)
	_expect((game.get("fx") as Array).is_empty(), "off-screen effect is dropped")

	# 3. 未知 id 不生成，也不报错。
	game.set("fx", [])
	game.call("vfx_play", "definitely_missing", Vector2(game.get("pos")), 1.0, 1.0)
	_expect((game.get("fx") as Array).is_empty(), "unknown id adds nothing")

	# 4. 并发上限：超过 48 个时丢最早的一个，总数不涨。
	game.set("fx", [])
	for i in range(70):
		game.call("vfx_play", "hit_spark", Vector2(game.get("pos")) + Vector2(float(i % 5), float(i % 3)), 0.5, 1.0)
	var live := 0
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			live += 1
	_expect(live <= 48, "concurrent sprite effects stay capped (%d)" % live)

	# 5. 节流：同一 id 在一个冷却窗口内只播一次。
	game.set("fx", [])
	game.set("time", 100.0)
	game.call("vfx_impact", "hit_spark", Vector2(game.get("pos")), 10.0)
	game.call("vfx_impact", "hit_spark", Vector2(game.get("pos")), 10.0)
	_expect((game.get("fx") as Array).size() == 1, "impact cooldown blocks the second call")
	game.set("time", 101.0)
	game.call("vfx_impact", "hit_spark", Vector2(game.get("pos")), 10.0)
	_expect((game.get("fx") as Array).size() == 2, "cooldown releases after it elapses")

	# 6. 跨局清零：上一局的时间戳不能压制下一局的特效。
	game.call("start_new_run")
	await process_frame
	_expect((game.get("_vfx_cd") as Dictionary).is_empty(), "cooldown table resets between runs")
	game.set("fx", [])
	game.call("vfx_impact", "hit_spark", Vector2(game.get("pos")), 5.0)
	_expect((game.get("fx") as Array).size() == 1, "effects fire on the first hit of a new run")

	# 7. 真的进渲染：把九种特效同时摆出来跑几帧，_draw 不能中断。
	# 清场是必须的：不清的话角色会在这三秒里继续打怪、拾取、升级，
	# 那些事件会补新的 sprite，测的就不是"自然过期"了。
	game.set("enemies", [])
	game.set("gems", [])
	game.set("hearts", [])
	game.set("chests", [])
	game.set("delayed_zones", [])
	game.set("fx", [])
	var longest := 0.0
	for id in EXPECTED:
		game.call("vfx_play", id, Vector2(game.get("pos")), 1.0, 1.0)
		longest = maxf(longest, VfxLibrary.clip(id).total)
	_expect((game.get("fx") as Array).size() == EXPECTED.size(), "all effects queue at once")
	# 用游戏时钟判断何时播完，不按帧数：headless 下每帧的 delta 不等于 1/60，
	# 按帧数循环会提前收工，把"还没播完"误判成"没有过期"。
	var started_at := float(game.get("time"))
	var guard := 0
	while float(game.get("time")) - started_at < longest + 0.3 and guard < 4000:
		guard += 1
		game.set("enemies", [])
		game.queue_redraw()
		await process_frame
	# 跑完之后素材都该播完，fx 里只剩其他来源的条目。
	var leftover := 0
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			leftover += 1
	_expect(leftover == 0, "sprite entries expire on their own (%d left)" % leftover)

	# 8. 实战路径：打一下敌人应该产生命中火花。
	game.set("fx", [])
	game.set("time", 200.0)
	var target := {
		"pos": Vector2(game.get("pos")) + Vector2(30, 0), "hp": 100.0, "max_life": 100.0,
		"size": 12.0, "kind": "chaser", "speed": 0.0, "uid": 9001, "elite": false, "boss": false,
		"slow_time": 0.0, "stun": 0.0, "shield_time": 0.0, "shield_hp": 0.0, "timer": 0.0,
	}
	game.call("hit", target, 12.0, "test_source")
	var hit_fx := 0
	for entry in game.get("fx"):
		if str(entry.get("type", "")) == "sprite":
			hit_fx += 1
	_expect(hit_fx >= 1, "a real hit spawns a sprite impact")

	# 9. 击杀要留下死亡特效，且只留一次。
	game.set("fx", [])
	game.set("time", 300.0)
	var dying := target.duplicate()
	dying["hp"] = 4.0
	dying["uid"] = 9002
	game.call("hit", dying, 99.0, "test_source")
	var poofs := 0
	for entry in game.get("fx"):
		if str(entry.get("id", "")) == "death_poof":
			poofs += 1
	_expect(poofs == 1, "a kill spawns exactly one death poof (%d)" % poofs)
	game.call("hit", dying, 99.0, "test_source")
	poofs = 0
	for entry in game.get("fx"):
		if str(entry.get("id", "")) == "death_poof":
			poofs += 1
	_expect(poofs == 1, "hitting a corpse adds no second poof")

	# 10. Boss 不给 poof：它的死亡走结算，不该在尸体上补一撮烟。
	game.set("fx", [])
	game.set("time", 400.0)
	var boss := target.duplicate()
	boss["hp"] = 3.0
	boss["boss"] = true
	boss["uid"] = 9003
	game.call("hit", boss, 99.0, "test_source")
	poofs = 0
	for entry in game.get("fx"):
		if str(entry.get("id", "")) == "death_poof":
			poofs += 1
	_expect(poofs == 0, "boss deaths skip the generic poof")

	game.queue_free()
	await process_frame
