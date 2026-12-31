@tool
class_name HdAssets
extends RefCounted

const MANIFEST_PATH := "res://assets/hd_scale_manifest.json"

static var _loaded: bool = false
static var _scales: Dictionary = {}

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_scales.clear()
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var text: String = FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var assets: Variant = (parsed as Dictionary).get("assets", {})
	if not (assets is Dictionary):
		return
	for k in (assets as Dictionary).keys():
		var entry: Variant = (assets as Dictionary)[k]
		if entry is Dictionary:
			var sc: float = float((entry as Dictionary).get("scale", 1.0))
			if sc > 1.0:
				_scales[str(k)] = sc

static func reload() -> void:
	_loaded = false
	_scales.clear()

static func path_scale(res_path: String) -> float:
	_ensure_loaded()
	return maxf(1.0, float(_scales.get(res_path, 1.0)))

static func atlas_scale(atlas: String) -> float:
	return path_scale("res://assets/atlas/%s.png" % atlas)

static func texture_scale(tex: Texture2D) -> float:
	if tex == null:
		return 1.0
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas != null:
			return path_scale(at.atlas.resource_path)
	return path_scale(tex.resource_path)

static func desired_filter(gm: Node = null, allow_mipmaps: bool = true) -> CanvasItem.TextureFilter:
	var preset: String = "hd"
	if gm != null and is_instance_valid(gm):
		preset = str(gm.get("preset"))
	if preset == "low":
		return CanvasItem.TEXTURE_FILTER_NEAREST
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if allow_mipmaps else CanvasItem.TEXTURE_FILTER_LINEAR
