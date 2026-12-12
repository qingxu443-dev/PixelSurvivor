extends RefCounted
## 1.2 手工像素美术的加载器。
##
## 贴图由 tools/art_1_2/gen_art.py 生成到 assets/art_1_2/，构建时随源码提交；
## 这里只做「按名字拿 Texture2D + 缓存」，拿不到就返回 null，
## 调用方（main.gd / facility_sites_1_2.gd）各自退回程序化画法。
## 这样美术包缺失只会让画面变回 1.1 的样子，不会崩、不会黑屏。

const DIR := "res://assets/art_1_2/"

static var _cache: Dictionary = {}

static func tex(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var path := DIR + key + ".png"
	var out: Texture2D = null
	if ResourceLoader.exists(path):
		out = load(path) as Texture2D
	_cache[key] = out
	return out

static func has(key: String) -> bool:
	return tex(key) != null

static func keys() -> Array:
	var out: Array = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for file in dir.get_files():
		if not file.ends_with(".png"):
			continue
		if file.begins_with("_"):
			continue
		out.append(file.get_basename())
	out.sort()
	return out
