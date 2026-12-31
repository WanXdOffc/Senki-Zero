extends Node

signal graphics_changed

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const PRESETS := ["low", "medium", "hd"]
const COLOR_GRADINGS := ["natural", "vivid", "cinematic", "manga_ink"]
const FPS_OPTIONS := [30, 60, 120, 0]

const PRESET_CAPS := {
	"low": {
		"hit_flash": false,
		"afterimage": false,
		"hit_stop": false,
		"camera_zoom_fx": false,
		"squash_stretch": false,
		"map_atmosphere": false,
		"map_atmosphere_level": "off",
		"foreground_parallax": false,
	},
	"medium": {
		"hit_flash": true,
		"afterimage": false,
		"hit_stop": false,
		"camera_zoom_fx": false,
		"squash_stretch": true,
		"map_atmosphere": true,
		"map_atmosphere_level": "light",
		"foreground_parallax": false,
	},
	"hd": {
		"hit_flash": true,
		"afterimage": true,
		"hit_stop": true,
		"camera_zoom_fx": true,
		"squash_stretch": true,
		"map_atmosphere": true,
		"map_atmosphere_level": "full",
		"foreground_parallax": true,
	},
}

var preset: String = "hd"
var color_grading: String = "natural"
var brightness: float = 1.0
var target_fps: int = 60
var smooth_motion: bool = true
var show_fps: bool = false

# Active preset capability flags (read directly by battle VFX & Tahap 2B map atmosphere)
var hit_flash: bool = true
var afterimage: bool = true
var hit_stop: bool = true
var camera_zoom_fx: bool = true
var squash_stretch: bool = true
var map_atmosphere: bool = true
var map_atmosphere_level: String = "full"
var foreground_parallax: bool = true

var _fps_layer: CanvasLayer = null
var _fps_panel: PanelContainer = null
var _fps_lbl: Label = null
var _fps_accum: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_all()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_place_fps_overlay):
		vp.size_changed.connect(_place_fps_overlay)

static func default_preset() -> String:
	return "medium" if OS.has_feature("mobile") else "hd"

func apply_all() -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		var raw_p: String = str(save.call("get_setting", "graphics_preset", default_preset()))
		preset = raw_p if PRESETS.has(raw_p) else default_preset()
		var raw_cg: String = str(save.call("get_setting", "color_grading", "natural"))
		color_grading = raw_cg if COLOR_GRADINGS.has(raw_cg) else "natural"
		brightness = clampf(float(save.call("get_setting", "brightness", 1.0)), 0.70, 1.30)
		var raw_fps: int = int(save.call("get_setting", "target_fps", 60))
		target_fps = raw_fps if FPS_OPTIONS.has(raw_fps) else 60
		smooth_motion = bool(save.call("get_setting", "smooth_motion", true))
		show_fps = bool(save.call("get_setting", "show_fps", false))
	else:
		preset = default_preset()
		color_grading = "natural"
		brightness = 1.0
		target_fps = 60
		smooth_motion = true
		show_fps = false

	var caps: Dictionary = PRESET_CAPS.get(preset, PRESET_CAPS["medium"])
	hit_flash = bool(caps.get("hit_flash", false))
	afterimage = bool(caps.get("afterimage", false))
	hit_stop = bool(caps.get("hit_stop", false))
	camera_zoom_fx = bool(caps.get("camera_zoom_fx", false))
	squash_stretch = bool(caps.get("squash_stretch", false))
	map_atmosphere = bool(caps.get("map_atmosphere", false))
	map_atmosphere_level = str(caps.get("map_atmosphere_level", "off"))
	foreground_parallax = bool(caps.get("foreground_parallax", false))

	Engine.max_fps = target_fps
	var tree := get_tree()
	if tree != null and "physics_interpolation" in tree:
		tree.set("physics_interpolation", smooth_motion)

	_sync_fps_overlay()
	graphics_changed.emit()

func set_preset(p: String) -> void:
	var next: String = p.to_lower()
	if not PRESETS.has(next):
		next = default_preset()
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "graphics_preset", next)
	apply_all()

func set_target_fps(fps: int) -> void:
	var next: int = fps if FPS_OPTIONS.has(fps) else 60
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "target_fps", next)
	apply_all()

func set_smooth_motion(on: bool) -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "smooth_motion", on)
	apply_all()

func set_show_fps(on: bool) -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "show_fps", on)
	apply_all()

func set_color_grading(style: String) -> void:
	var next: String = style.to_lower()
	if not COLOR_GRADINGS.has(next):
		next = "natural"
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "color_grading", next)
	apply_all()

func set_brightness(val: float) -> void:
	var next: float = clampf(roundf(val / 0.05) * 0.05, 0.70, 1.30)
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "brightness", next)
	apply_all()

func color_grading_summary(style: String) -> String:
	match style:
		"vivid":
			return Strings.t("gfx.cg.vivid", "Crisp, fresh anime saturation & clean highlights without harsh tinting.")
		"cinematic":
			return Strings.t("gfx.cg.cinematic", "Per-map atmospheric mood (warm canyon/hideout, cool rain/snow) with soft corner vignette.")
		"manga_ink":
			return Strings.t("gfx.cg.manga_ink", "Deeper contrast, punchy ink shadows, and a subtle warm/vermilion dramatic edge.")
		_:
			return Strings.t("gfx.cg.natural", "Original clean map & character colors with zero extra tint.")

func preset_summary(p: String) -> String:
	match p:
		"low":
			return Strings.t("gfx.preset.low", "Lightweight & battery saver. Disables hit-flash, afterimages, hit-stop, zoom FX, squash & stretch, and map atmosphere.")
		"medium":
			return Strings.t("gfx.preset.medium", "Balanced visuals for mobile & PC. Enables hit-flash, squash & stretch, and light map atmosphere.")
		_:
			return Strings.t("gfx.preset.hd", "Full visual experience. Enables hit-flash, afterimages, Ougi hit-stop & dynamic zoom, squash & stretch, full atmosphere & foreground parallax.")

# ---------------------------------------------------------------------------
# Global Sumi-Manga FPS Counter Overlay
# ---------------------------------------------------------------------------

func _sync_fps_overlay() -> void:
	if not show_fps:
		if _fps_layer != null and is_instance_valid(_fps_layer):
			_fps_layer.visible = false
		return
	if _fps_layer == null or not is_instance_valid(_fps_layer):
		_create_fps_overlay()
	_fps_layer.visible = true
	_fps_accum = 0.0
	_update_fps_label()
	_place_fps_overlay()

func _create_fps_overlay() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.name = "FpsOverlay"
	_fps_layer.layer = 120
	_fps_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fps_layer)

	_fps_panel = PanelContainer.new()
	var sb := _Theme.make_box(_Theme.INK, _Theme.OCHRE, 2, _Theme.INK, Vector2(3.0, 3.0))
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	_fps_panel.add_theme_stylebox_override("panel", sb)
	_fps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_layer.add_child(_fps_panel)

	_fps_lbl = Label.new()
	_fps_lbl.text = "60 FPS"
	_fps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fps_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_fps_lbl, 12, _Theme.OCHRE, false, 0, _Theme.INK, true)
	_fps_panel.add_child(_fps_lbl)

func _place_fps_overlay() -> void:
	if _fps_panel == null or not is_instance_valid(_fps_panel):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var ui_s: float = clampf(vp.y / 720.0, 0.72, 1.32)
	# Place cleanly to the LEFT of the Tactical Minimap so they never overlap
	var mini_w: float = 236.0 * ui_s
	var right_margin: float = 14.0 * ui_s
	_fps_panel.position = Vector2(vp.x - right_margin - mini_w - 94.0, 12.0 * ui_s)

func _update_fps_label() -> void:
	if _fps_lbl == null or not is_instance_valid(_fps_lbl):
		return
	var fps: int = Engine.get_frames_per_second()
	_fps_lbl.text = "%d FPS" % fps
	var col: Color = _Theme.OCHRE if fps >= 55 else (_Theme.PAPER if fps >= 30 else _Theme.VERMILION)
	_fps_lbl.add_theme_color_override("font_color", col)

func _process(delta: float) -> void:
	if not show_fps or _fps_layer == null or not _fps_layer.visible:
		return
	_fps_accum += delta
	if _fps_accum >= 0.25:
		_fps_accum = fmod(_fps_accum, 0.25)
		_update_fps_label()
