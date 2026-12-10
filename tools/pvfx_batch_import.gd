extends SceneTree

# 批量为 assets/vfx/ 下的每个 manifest.json 生成 SpriteFrames .tres。
# 运行时不需要它：VfxLibrary 只读 .tres，这样导出时资源一定被打包
# （Godot 默认不打包 .json，直接读 manifest 会在导出包里失效）。
#
# 用法：godot --headless --path . --script res://tools/pvfx_batch_import.gd

const IMPORT_SCRIPT := "res://tools/pvfx_import.gd"
const VFX_ROOT := "res://assets/vfx"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var script: Script = load(IMPORT_SCRIPT)
	if script == null:
		print("PVFX BATCH: importer missing at %s" % IMPORT_SCRIPT)
		quit(1)
		return
	var manifests: Array[String] = []
	_collect(VFX_ROOT, manifests)
	manifests.sort()
	var ok := 0
	for path in manifests:
		if script.call("import_manifest", path) != null:
			ok += 1
	print("PVFX BATCH: %d / %d imported" % [ok, manifests.size()])
	quit(0 if ok == manifests.size() else 1)


func _collect(root: String, out: Array[String]) -> void:
	var dir := DirAccess.open(root)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name.is_empty():
			break
		if name.begins_with("."):
			continue
		var full := root.path_join(name)
		if dir.current_is_dir():
			_collect(full, out)
		elif name == "manifest.json":
			out.append(full)
	dir.list_dir_end()
