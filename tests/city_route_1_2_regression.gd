extends SceneTree

## 1.2 城区空间结构回归（P1-03）。
##
## 验的是「地图讲不讲得清」：分区覆盖全部房间、出生区低风险、竞技场在深处且可达、
## 设施都有归属房间、三跳路线真能走通、同一 seed 结果完全一致。
## 真实画面（区域色调/提示条是否好看）仍归真机验收，这里只保证结构与文案不虚。

const MapLayout = preload("res://systems/map_layout_1_2.gd")
const CityRoute = preload("res://systems/city_route_1_2.gd")

var failures: Array[String] = []
var assertions := 0
const SEEDS := [1337, 4242, 9001]
const MAPS := ["city", "industrial"]


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("CITY ROUTE FAILURE: " + label)


func _initialize() -> void:
	for map_id in MAPS:
		for seed_value in SEEDS:
			var map: Dictionary = MapLayout.build(map_id, seed_value)
			var route: Dictionary = CityRoute.build(map)
			var tag := "%s/%d" % [map_id, seed_value]
			_test_shape(map, route, tag)
			_test_spawn_area(map, route, tag)
			_test_arenas(map, route, tag)
			_test_facility_ownership(map, route, tag)
			_test_legs(route, tag)
			_test_validate(map, route, tag)
			_test_determinism(map_id, seed_value, tag)
	_test_boss_spawn_point()
	_test_empty_route()
	if failures.is_empty():
		print("CITY ROUTE 1.2 REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("CITY ROUTE 1.2 REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_shape(map: Dictionary, route: Dictionary, tag: String) -> void:
	var zones: Array = route.get("zones", [])
	expect(zones.size() == (map.get("rooms", []) as Array).size(), tag + " 分区数等于房间数")
	expect(zones.size() >= 8, tag + " 分区数量够用")
	var ids := {}
	for z in zones:
		var zone: Dictionary = z
		var zone_id := int(zone.get("id", -1))
		expect(zone_id >= 0 and not ids.has(zone_id), tag + " 分区 id 唯一")
		ids[zone_id] = true
		expect(str(zone.get("role", "")) != "", tag + " 分区有名字")
		expect(str(zone.get("tag", "")) != "", tag + " 分区有标签")
		expect(str(zone.get("hint", "")).begins_with("低风险") or str(zone.get("hint", "")).begins_with("中风险") or str(zone.get("hint", "")).begins_with("高风险"), tag + " 提示带风险等级")
		var risk := int(zone.get("risk", 0))
		expect(risk >= CityRoute.RISK_LOW and risk <= CityRoute.RISK_HIGH, tag + " 风险在 1..3")
		expect((zone.get("rect") as Rect2).size.x > 0.0, tag + " 分区有面积")
	expect(CityRoute.summary(route) != "", tag + " summary 非空")


func _test_spawn_area(map: Dictionary, route: Dictionary, tag: String) -> void:
	var spawn_zone_id := int(route.get("spawn_zone", -1))
	expect(spawn_zone_id >= 0, tag + " 有出生分区")
	var zones: Array = route.get("zones", [])
	if spawn_zone_id < 0 or spawn_zone_id >= zones.size():
		return
	var spawn_zone: Dictionary = zones[spawn_zone_id]
	expect(int(spawn_zone["risk"]) == CityRoute.RISK_LOW, tag + " 出生区是低风险")
	expect(str(spawn_zone["role"]) == "入口区", tag + " 出生区叫入口区")
	var hit := CityRoute.area_at(route, map.get("spawn", Vector2.ZERO))
	expect(not hit.is_empty() and int(hit["id"]) == spawn_zone_id, tag + " 出生点落在出生分区内")
	expect(CityRoute.area_at(route, Vector2(-400, -400)).is_empty(), tag + " 图外点不归属任何分区")


func _test_arenas(map: Dictionary, route: Dictionary, tag: String) -> void:
	var zones: Array = route.get("zones", [])
	var boss_arena := int(route.get("boss_arena", -1))
	var elite_arena := int(route.get("elite_arena", -1))
	expect(boss_arena >= 0 and boss_arena < zones.size(), tag + " 有首领竞技场")
	expect(elite_arena >= 0 and elite_arena < zones.size(), tag + " 有精英竞技场")
	if boss_arena < 0 or boss_arena >= zones.size() or elite_arena < 0:
		return
	expect(boss_arena != elite_arena, tag + " 两个竞技场不是同一间")
	var arena: Dictionary = zones[boss_arena]
	expect(str(arena["tag"]) == "首领", tag + " 竞技场标签为首领")
	expect(int(arena["risk"]) == CityRoute.RISK_HIGH, tag + " 竞技场是高风险")
	var spawn: Vector2 = map.get("spawn", Vector2.ZERO)
	expect(Vector2(arena["center"]).distance_to(spawn) > 520.0, tag + " 竞技场离出生点够远")
	var arena_point := Vector2(arena.get("arena_point", Vector2.ZERO))
	expect(arena_point != Vector2.ZERO, tag + " 竞技场有可用落点")
	expect((arena["rect"] as Rect2).has_point(arena_point), tag + " 竞技场落点在房间内")
	expect(not MapLayout.blocks_point(map, arena_point), tag + " 竞技场落点不在墙里")


func _test_facility_ownership(map: Dictionary, route: Dictionary, tag: String) -> void:
	var spots: Array = map.get("facility_spots", [])
	expect(spots.size() >= 1, tag + " 设施至少落了一个")
	var owner := {}
	for spot in spots:
		var zone := CityRoute.area_at(route, Vector2(spot))
		expect(not zone.is_empty(), tag + " 设施在某个分区内")
		if zone.is_empty():
			continue
		expect(str(zone.get("tag", "")) != "撤离", tag + " 设施没塞进撤离平台")
		var zone_id := int(zone["id"])
		expect(not owner.has(zone_id), tag + " 一个分区最多一个设施")
		owner[zone_id] = true


func _test_legs(route: Dictionary, tag: String) -> void:
	var legs: Array = route.get("legs", [])
	expect(legs.size() == 2, tag + " 路线是两跳（出生→终端→撤离台）")
	for leg in legs:
		var entry: Dictionary = leg
		expect(float(entry.get("length", 0.0)) > 0.0, tag + " 每段有长度")
		expect(bool(entry.get("path_ok", false)), tag + " 每段真能走通")
		var risk := int(entry.get("risk", 0))
		expect(risk >= CityRoute.RISK_LOW and risk <= CityRoute.RISK_HIGH, tag + " 每段风险合法")
		expect(not (entry.get("zones", []) as Array).is_empty(), tag + " 每段记录了穿过的分区")
		expect(str(entry.get("hint", "")) != "", tag + " 每段有提示语")


func _test_validate(map: Dictionary, route: Dictionary, tag: String) -> void:
	var problems := CityRoute.validate(map, route)
	expect(problems.is_empty(), tag + " validate 无问题: " + str(problems))


func _test_determinism(map_id: String, seed_value: int, tag: String) -> void:
	var a: Dictionary = CityRoute.build(MapLayout.build(map_id, seed_value))
	var b: Dictionary = CityRoute.build(MapLayout.build(map_id, seed_value))
	expect(str(a.get("route_hash", "")) == str(b.get("route_hash", "")), tag + " 同 seed 路线哈希一致")
	var roles_a: Array = []
	var roles_b: Array = []
	for zone in a.get("zones", []):
		roles_a.append(str((zone as Dictionary)["role"]))
	for zone in b.get("zones", []):
		roles_b.append(str((zone as Dictionary)["role"]))
	expect(roles_a == roles_b, tag + " 同 seed 分区顺序一致")
	expect(int(a.get("boss_arena", -1)) == int(b.get("boss_arena", -1)), tag + " 同 seed 竞技场一致")


func _test_boss_spawn_point() -> void:
	var map: Dictionary = MapLayout.build("city", 1337)
	var route: Dictionary = CityRoute.build(map)
	var zones: Array = route.get("zones", [])
	var arena_id := int(route.get("boss_arena", -1))
	if arena_id < 0 or arena_id >= zones.size():
		expect(false, "boss 落点：竞技场缺失")
		return
	var arena_center := Vector2((zones[arena_id] as Dictionary)["center"])
	var arena_point := Vector2((zones[arena_id] as Dictionary).get("arena_point", arena_center))
	var far_player := Vector2(0, 0)
	var point := CityRoute.boss_spawn_point(route, map, far_player)
	expect(point.distance_to(arena_point) < 40.0, "boss 落在竞技场落点上")
	expect(not MapLayout.blocks_point(map, point), "boss 落点不在墙里")
	var on_arena := CityRoute.boss_spawn_point(route, map, arena_point)
	expect(on_arena.distance_to(arena_point) >= 300.0, "玩家就在竞技场时退回旧落点")
	expect(on_arena == arena_point + Vector2(0, -340), "退回落点是玩家上方 340")


func _test_empty_route() -> void:
	var route := CityRoute.build({})
	expect((route.get("zones", []) as Array).is_empty(), "空地图返回空分区")
	expect(CityRoute.area_at(route, Vector2(10, 10)).is_empty(), "空地图 area_at 为空")
	expect(CityRoute.boss_spawn_point(route, {}, Vector2(100, 100)) == Vector2(100, -240), "空地图 boss 落点走旧逻辑")
