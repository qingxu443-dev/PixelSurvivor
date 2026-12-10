extends SceneTree

# PVFX Foundry 素材探针：验证官方 Godot 4 导入器能否在 headless 下把
# manifest.json + sprite-sheet.png 转成 SpriteFrames，并报告帧数、循环与速度。
# 用法：godot --headless --path . --script res://tests/probes/pvfx_import_probe.gd

const IMPORT_SCRIPT := "res://tools/pvfx_import.gd"

const TARGETS := [
	"res://assets/vfx/hit_spark/manifest.json",
	"res://assets/vfx/level_up/manifest.json",
	"res://assets/vfx/aoe_circle_warn/manifest.json",
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script: Script = load(IMPORT_SCRIPT)
	if script == null:
		print("PVFX PROBE: importer script missing at %s" % IMPORT_SCRIPT)
		quit(1)
		return
	var failed := 0
	for path in TARGETS:
		if not FileAccess.file_exists(path):
			print("MISS %-46s manifest not found" % path)
			failed += 1
			continue
		var frames = script.call("import_manifest", path)
		if frames == null or not (frames is SpriteFrames):
			print("FAIL %-46s importer returned null" % path)
			failed += 1
			continue
		var sf := frames as SpriteFrames
		var names: PackedStringArray = sf.get_animation_names()
		var anim := StringName(names[0])
		print("OK   %-46s anim=%s frames=%d loop=%s speed=%.1f" % [
			path, anim, sf.get_frame_count(anim), str(sf.get_animation_loop(anim)), sf.get_animation_speed(anim)
		])
	print("PVFX PROBE: %d ok / %d failed" % [TARGETS.size() - failed, failed])
	quit(0 if failed == 0 else 1)
