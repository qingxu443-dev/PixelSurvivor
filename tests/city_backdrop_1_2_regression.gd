extends SceneTree

## 失控城区背景体量回归（验收标准 §13.4）。
##
## 验两件事：
## 1. city 图会铺建筑断墙与机械残骸，而且只压在空地上（不进墙里、数量受控）；
## 2. industrial 图不会被塞进城区背景，避免"换图就多出一堆楼"。

var failures: Array[String] = []
var assertions := 0

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("CITY BACKDROP 1.2 FAILURE: " + label)


func _new_game(map: String) -> Node2D:
	var game: Node2D = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	# 城区属于撤离线；生存模式会把 map 拉回工业区，这里必须走撤离。
	game.set("mode_id", "extraction")
	game.set("map_id", map)
	game.set("difficulty_id", "normal")
	game.set("hero", "mage")
	game.call("start_new_run")
	return game


func _settle(frames: int = 3) -> void:
	for i in range(frames):
		await process_frame


func _count(decal_list: Array, kind: String) -> int:
	var total := 0
	for entry in decal_list:
		if str((entry as Dictionary).get("kind", "")) == kind:
			total += 1
	return total


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city := _new_game("city")
	await _settle()
	var city_decals: Array = city.get("map_decals")
	var buildings := _count(city_decals, "building")
	var wrecks := _count(city_decals, "wreck")
	var city_world: Dictionary = city.get("world_map")
	var city_walls: Array = city_world.get("wall_rects", [])
	expect(buildings >= 2, "城区至少铺 2 张建筑断墙（实际 %d）" % buildings)
	expect(wrecks >= 1, "城区至少铺 1 处机械残骸（实际 %d）" % wrecks)
	# 背景不能压在墙上：墙体矩形内出现建筑中心，说明摆位逻辑漏了过滤。
	var inside := 0
	for entry in city_decals:
		var decal: Dictionary = entry
		var kind := str(decal.get("kind", ""))
		if kind != "building" and kind != "wreck":
			continue
		var at: Vector2 = decal.get("pos", Vector2.ZERO)
		for wall in city_walls:
			# wall_rects 在不同地图生成器里既可能是 Rect2，也可能是 {rect: Rect2}，两种都接。
			var rect := Rect2()
			if wall is Rect2:
				rect = wall
			elif wall is Dictionary:
				rect = (wall as Dictionary).get("rect", Rect2())
			if rect.has_point(at):
				inside += 1
				break
	expect(inside == 0, "背景没有压进墙体（%d 处越界）" % inside)
	# 尺寸受控：太大就变成遮挡战斗的大色块，太小又看不出是楼。
	for entry in city_decals:
		var decal: Dictionary = entry
		var kind := str(decal.get("kind", ""))
		if kind != "building" and kind != "wreck":
			continue
		var span := float(decal.get("scale", 0.0))
		expect(span >= 40.0 and span <= 90.0, "%s 尺寸在 40~90（%0.1f）" % [kind, span])
	city.free()

	var industrial := _new_game("industrial")
	await _settle()
	var ind_decals: Array = industrial.get("map_decals")
	expect(_count(ind_decals, "building") == 0, "工业区不铺城区建筑")
	expect(_count(ind_decals, "wreck") == 0, "工业区不铺城区残骸")
	industrial.free()

	_report()


func _report() -> void:
	if failures.is_empty():
		print("CITY BACKDROP 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("CITY BACKDROP 1.2 FAILED: %d/%d" % [failures.size(), assertions])
		quit(1)
