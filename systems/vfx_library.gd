class_name VfxLibrary
extends RefCounted

## 精灵特效库：把 assets/vfx/ 下的 SpriteFrames 摊平成"纯数据"，供 _draw 直接画。
##
## 为什么不用 AnimatedSprite2D：这个游戏所有画面都在 main.gd 的 _draw 里画，
## 没有节点树。为一次性特效建节点池会引入另一套生命周期，而 fx 数组已经有
## 这一套了。
##
## 为什么读 .tres 不读 manifest.json：Godot 导出时默认不打包 .json，只读
## manifest 的代码在导出包里会静默失效。.tres 是资源，必然打包。
##
## 每个 clip 在第一次请求时加载并缓存；缺失的 id 只警告一次。

const ROOT := "res://assets/vfx/"

## 摊平后的一帧：源图 + 源图上的矩形。
class Clip:
	var texture: Texture2D = null
	var regions: Array = []          # Array[Rect2]，与 durations 一一对应
	var durations: Array = []        # Array[float]，单位秒
	var cum: Array = []              # Array[float]，累积结束时间，递增
	var total: float = 0.0
	var size: Vector2 = Vector2.ZERO
	var pivot: Vector2 = Vector2.ZERO

	## t 是 0..total 的播放进度，返回帧下标；越界夹到首/末帧。
	func index_at(t: float) -> int:
		var n: int = cum.size()
		if n == 0:
			return -1
		var i := cum.bsearch(t, false)
		return clampi(i, 0, n - 1)

	## 让 pivot 对齐到 center 时，左上角该画在哪。
	func origin_for(center: Vector2, scale: float) -> Vector2:
		return center - pivot * scale


static var _clips: Dictionary = {}
static var _missing: Dictionary = {}


## 返回已缓存的 clip；不存在或加载失败返回 null（调用方必须判空）。
static func clip(id: String) -> Clip:
	if _clips.has(id):
		return _clips[id]
	if _missing.has(id):
		return null
	var loaded := _load(id)
	if loaded == null:
		_missing[id] = true
		push_warning("VfxLibrary: no clip for '%s' under %s" % [id, ROOT])
		return null
	_clips[id] = loaded
	return loaded


static func has(id: String) -> bool:
	return clip(id) != null


## 全部 id，供测试与调试枚举。
static func ids() -> Array:
	var out: Array = []
	var dir := DirAccess.open(ROOT)
	if dir == null:
		return out
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name.is_empty():
			break
		if name.begins_with(".") or not dir.current_is_dir():
			continue
		out.append(name)
	dir.list_dir_end()
	out.sort()
	return out


static func _load(id: String) -> Clip:
	var dir_path := ROOT + id
	var path := _resolve(dir_path, id)
	if path == "":
		return null
	var sf := load(path) as SpriteFrames
	if sf == null:
		return null
	var names := sf.get_animation_names()
	if names.is_empty():
		return null
	var anim := StringName(names[0])
	var count := sf.get_frame_count(anim)
	if count <= 0:
		return null
	# SpriteFrames 的 frame duration 是"以 animation speed 为单位"的倍数，
	# 真实秒数要除以 speed。导入器把 speed 设成每帧基准帧率，两者相除才是
	# manifest.json 里写的毫秒数。
	var playback := maxf(float(sf.get_animation_speed(anim)), 0.001)

	var out := Clip.new()
	var cum := 0.0
	for i in count:
		var frame_tex := sf.get_frame_texture(anim, i)
		if frame_tex == null:
			return null
		if frame_tex is AtlasTexture:
			var atlas := frame_tex as AtlasTexture
			if atlas.atlas == null:
				return null
			out.texture = atlas.atlas
			out.regions.append(atlas.region)
		else:
			out.texture = frame_tex
			out.regions.append(Rect2(Vector2.ZERO, frame_tex.get_size()))
		var d := maxf(float(sf.get_frame_duration(anim, i)) / playback, 0.0)
		out.durations.append(d)
		cum += d
		out.cum.append(cum)

	if out.texture == null or out.regions.is_empty():
		return null
	out.total = cum
	var first: Rect2 = out.regions[0]
	out.size = first.size
	var src = sf.get_meta("pvfx_source_size", null)
	if typeof(src) == TYPE_VECTOR2 and (src as Vector2) != Vector2.ZERO:
		out.size = src
	var pv = sf.get_meta("pvfx_pivot", null)
	if typeof(pv) == TYPE_VECTOR2 and (pv as Vector2) != Vector2.ZERO:
		out.pivot = pv
	else:
		out.pivot = out.size * 0.5
	return out


## 目录名用下划线，文件名用短横线；缺失时回退为扫目录。
static func _resolve(dir_path: String, id: String) -> String:
	var direct := "%s/%s.tres" % [dir_path, id.replace("_", "-")]
	if ResourceLoader.exists(direct):
		return direct
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return ""
	var found := ""
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name.is_empty():
			break
		if name.ends_with(".tres"):
			found = dir_path + "/" + name
			break
	dir.list_dir_end()
	return found
