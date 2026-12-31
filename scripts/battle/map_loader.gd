@tool
class_name MapLoader
extends RefCounted

const DIR := "res://assets/maps/generated/"
const DIR_SD := "res://assets/maps/"
const DIR_BAKED := "res://assets/maps_baked/"

static func tier_name(preset: String) -> String:
	match preset.to_lower():
		"hd":
			return "hd"
		"medium":
			return "med"
		_:
			return "low"

static func backdrop_path(id: int, preset: String = "low") -> String:
	var t := tier_name(preset)
	if t != "low":
		var baked_bg := "%s%s/map_bg%d.png" % [DIR_BAKED, t, id]
		if ResourceLoader.exists(baked_bg):
			return baked_bg
	var sd := "%smap_bg%d.png" % [DIR_SD, id]
	if ResourceLoader.exists(sd):
		return sd
	return "%smap_bg1.png" % DIR_SD

static func baked_chunks(id: int, preset: String = "low") -> Array:
	var t := tier_name(preset)
	var defs: Array = []
	match t:
		"hd":
			defs = [
				{"path": "%shd/map%d_c0.png" % [DIR_BAKED, id], "x": 0.0, "w": 1024.0, "h": 320.0},
				{"path": "%shd/map%d_c1.png" % [DIR_BAKED, id], "x": 1024.0, "w": 1024.0, "h": 320.0},
				{"path": "%shd/map%d_c2.png" % [DIR_BAKED, id], "x": 2048.0, "w": 1024.0, "h": 320.0},
			]
		"med":
			defs = [
				{"path": "%smed/map%d_c0.png" % [DIR_BAKED, id], "x": 0.0, "w": 1536.0, "h": 320.0},
				{"path": "%smed/map%d_c1.png" % [DIR_BAKED, id], "x": 1536.0, "w": 1536.0, "h": 320.0},
			]
		_:
			defs = [
				{"path": "%slow/map%d.png" % [DIR_BAKED, id], "x": 0.0, "w": 3072.0, "h": 320.0},
			]
	for d in defs:
		if not ResourceLoader.exists(str(d["path"])):
			return []
	return defs

static func load_map(id: int) -> Dictionary:
	var path := "%s%d.json" % [DIR, id]
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}

static func layer_texture(id: int, layer_name: String) -> Texture2D:
	var path := "%s%d_%s.png" % [DIR, id, _safe(layer_name)]
	if ResourceLoader.exists(path):
		return load(path)
	return null

static func map_pixel_size(info: Dictionary) -> Vector2:
	var w := float(info.get("width", 0)) * float(info.get("tilewidth", 32))
	var h := float(info.get("height", 0)) * float(info.get("tileheight", 32))
	return Vector2(w, h)

static func objects(info: Dictionary, group: String) -> Array:
	var objs = info.get("objects", {})
	if objs is Dictionary:
		return objs.get(group, [])
	return []

static func _safe(n: String) -> String:
	var re := RegEx.new()
	re.compile("[^A-Za-z0-9_.-]")
	return re.sub(n, "_", true)
