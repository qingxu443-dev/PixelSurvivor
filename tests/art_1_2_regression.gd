extends SceneTree

## 1.2 美术包回归（WP6）。
##
## 验的是「美术包在不在、能不能被代码拿到、尺寸对不对」：
## 22 张手工像素贴图全部存在且能被 Art12 加载成 Texture2D，地面/墙体是可平铺的
## 64×64 / 32×32，Boss 96×96，设施 32×40，道具在 16 px 栅格上。
## 画面好不好看归真机验收；这里保证构建不会因为漏图退回到 1.1 的程序化画面。

const Art12 = preload("res://systems/art_1_2.gd")

var failures: Array[String] = []
var assertions := 0

const EXPECTED := {
	"floor_industrial": Vector2i(64, 64),
	"floor_city": Vector2i(64, 64),
	"floor_industrial_b": Vector2i(64, 64),
	"floor_city_b": Vector2i(64, 64),
	"wall_industrial": Vector2i(32, 32),
	"wall_city": Vector2i(32, 32),
	"wall_industrial_broken": Vector2i(32, 32),
	"wall_city_broken": Vector2i(32, 32),
	"boss_furnace_overseer": Vector2i(96, 96),
	"boss_warden_zero_ai": Vector2i(96, 96),
	"facility_power_node": Vector2i(32, 40),
	"facility_furnace_valve": Vector2i(32, 40),
	"facility_alarm_tower": Vector2i(32, 40),
	"facility_surveillance_terminal": Vector2i(32, 40),
	"facility_jam_zone": Vector2i(32, 40),
	"facility_transfer_point": Vector2i(32, 40),
	"facility_power_node_active": Vector2i(32, 40),
	"facility_power_node_idle": Vector2i(32, 40),
	"facility_furnace_valve_active": Vector2i(32, 40),
	"facility_furnace_valve_idle": Vector2i(32, 40),
	"facility_alarm_tower_active": Vector2i(32, 40),
	"facility_alarm_tower_idle": Vector2i(32, 40),
	"facility_surveillance_terminal_active": Vector2i(32, 40),
	"facility_surveillance_terminal_idle": Vector2i(32, 40),
	"facility_jam_zone_active": Vector2i(32, 40),
	"facility_jam_zone_idle": Vector2i(32, 40),
	"facility_transfer_point_active": Vector2i(32, 40),
	"facility_transfer_point_idle": Vector2i(32, 40),
	"building_ruin_1": Vector2i(56, 56),
	"building_ruin_2": Vector2i(56, 56),
	"machine_wreck": Vector2i(56, 36),
	"icon_back": Vector2i(16, 16),
	"icon_pause": Vector2i(16, 16),
	"icon_settings": Vector2i(16, 16),
	"icon_volume": Vector2i(16, 16),
	"icon_close": Vector2i(16, 16),
	"icon_star": Vector2i(16, 16),
	"icon_skull": Vector2i(16, 16),
	"icon_bolt": Vector2i(16, 16),
	"icon_map": Vector2i(16, 16),
	"icon_bag": Vector2i(16, 16),
	"icon_play": Vector2i(16, 16),
	"icon_restart": Vector2i(16, 16),
	"icon_retreat": Vector2i(16, 16),
	"icon_focus": Vector2i(16, 16),
	"icon_burst": Vector2i(16, 16),
	"icon_recall": Vector2i(16, 16),
	"icon_decoy": Vector2i(16, 16),
	"icon_interact": Vector2i(16, 16),
	"icon_heart": Vector2i(16, 16),
	"icon_coin": Vector2i(16, 16),
	"icon_lock": Vector2i(16, 16),
	"icon_book": Vector2i(16, 16),
	"prop_crate": Vector2i(16, 16),
	"prop_barrel": Vector2i(14, 16),
	"prop_pipe": Vector2i(24, 12),
	"prop_vent": Vector2i(16, 12),
	"prop_rubble": Vector2i(20, 14),
	"prop_sign": Vector2i(16, 16),
	# batch 11：Boss 逐帧帧表 4×4（每格 96×96）、墙顶盖、撤离台地标。
	"boss_furnace_overseer_sheet": Vector2i(384, 384),
	"boss_warden_zero_ai_sheet": Vector2i(384, 384),
	"wall_cap_industrial": Vector2i(64, 12),
	"wall_cap_city": Vector2i(64, 12),
	"evac_pad": Vector2i(128, 128),
}

func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("ART 1.2 FAILURE: " + label)


func _initialize() -> void:
	for key in EXPECTED:
		var tex := Art12.tex(key)
		expect(tex != null, "贴图存在：" + key)
		if tex == null:
			continue
		var want: Vector2i = EXPECTED[key]
		expect(Vector2i(tex.get_width(), tex.get_height()) == want,
			"%s 尺寸 %s" % [key, str(want)])
		expect(tex.get_width() > 0 and tex.get_height() > 0, "%s 有像素" % key)
	# 二义性防护：unknown key 必须是 null 而不是报错，调用方才能安全回退。
	expect(Art12.tex("__missing__") == null, "缺图返回 null")
	# 清单完整性：目录里除联系表外每张 png 都在 EXPECTED 里，防止加了图却没登记。
	for key in Art12.keys():
		expect(EXPECTED.has(key), "目录里的图都登记过：" + key)
	# 帧表不能有空格：16 格全空等于动作阶段在游戏里看不到。
	for sheet_key in ["boss_furnace_overseer_sheet", "boss_warden_zero_ai_sheet"]:
		var sheet := Art12.tex(sheet_key)
		if sheet == null:
			continue
		var img := sheet.get_image()
		for cell in 16:
			var px := Vector2i((cell % 4) * 96 + 48, (cell / 4) * 96 + 48)
			expect(img.get_pixelv(px).a > 0.0, "%s 第 %d 格有像素" % [sheet_key, cell])
	# 缓存命中：第二次拿同一张必须是同一个对象。
	var a := Art12.tex("floor_city")
	var b := Art12.tex("floor_city")
	expect(a == b, "贴图走缓存")
	if failures.is_empty():
		print("ART 1.2 PASS: %d assertions" % assertions)
		quit(0)
	else:
		print("ART 1.2 FAIL: %d/%d" % [failures.size(), assertions])
		for f in failures:
			print("  - " + f)
		quit(1)
