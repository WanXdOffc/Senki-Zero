class_name MangaTheme
extends RefCounted

## Reusable Sumi-Manga Zine UI theme & widget helpers.
## Strict palette, sharp corners, thick ink borders, hard offset shadows (no blur/glass/neon).

const INK := Color("#141518")
const CHARCOAL := Color("#23252A")
const PAPER := Color("#F4EFE6")
const VERMILION := Color("#D92B2B")
const OCHRE := Color("#F2A900")

const DISPLAY_FONT_PATH := "res://njnaruto.ttf"
const SKEW_SHADER_PATH := "res://assets/shaders/ui/skew_panel.gdshader"
const HALFTONE_SHADER_PATH := "res://assets/shaders/ui/manga_halftone.gdshader"
const SILHOUETTE_SHADER_PATH := "res://assets/shaders/ui/ink_silhouette.gdshader"

const CJK_SANS_FONTS := [
	"Noto Sans CJK SC",
	"Noto Sans SC",
	"PingFang SC",
	"Microsoft YaHei",
	"Source Han Sans SC",
	"Droid Sans Fallback",
	"Noto Sans",
	"DejaVu Sans",
	"Liberation Sans",
	"Roboto",
	"Arial",
	"sans-serif",
]

static var _display_font: Font = null
static var _display_variation_cache: Font = null
static var _ui_font: Font = null
static var _ui_font_heavy: Font = null
static var _skew_shader: Shader = null
static var _halftone_shader: Shader = null
static var _silhouette_shader: Shader = null

static func current_lang() -> String:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var strings_node: Node = (loop as SceneTree).root.get_node_or_null("Strings")
		if strings_node != null:
			var code: String = str(strings_node.get("current_language"))
			if code != "":
				return code
	return "en"

static func display_font() -> Font:
	if _display_variation_cache != null:
		return _display_variation_cache
	if ResourceLoader.exists(DISPLAY_FONT_PATH):
		var loaded := load(DISPLAY_FONT_PATH) as Font
		if loaded != null:
			_display_font = loaded
			var fv := FontVariation.new()
			fv.base_font = loaded
			fv.fallbacks = [ui_font_heavy()]
			_display_variation_cache = fv
			return _display_variation_cache
	_display_variation_cache = ui_font_heavy()
	return _display_variation_cache

static func get_display_font(lang: String = "") -> Font:
	var code: String = lang if lang != "" else current_lang()
	if code == "zh":
		return ui_font_heavy()
	return display_font()

static func get_body_font(_lang: String = "", heavy: bool = false) -> Font:
	return ui_font_heavy() if heavy else ui_font()

static func ui_font() -> Font:
	if _ui_font != null:
		return _ui_font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(CJK_SANS_FONTS)
	sf.font_weight = 700
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_ui_font = sf
	return _ui_font

static func ui_font_heavy() -> Font:
	if _ui_font_heavy != null:
		return _ui_font_heavy
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(CJK_SANS_FONTS)
	sf.font_weight = 900
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_ui_font_heavy = sf
	return _ui_font_heavy

static func skew_shader() -> Shader:
	if _skew_shader == null and ResourceLoader.exists(SKEW_SHADER_PATH):
		_skew_shader = load(SKEW_SHADER_PATH) as Shader
	return _skew_shader

static func halftone_shader() -> Shader:
	if _halftone_shader == null and ResourceLoader.exists(HALFTONE_SHADER_PATH):
		_halftone_shader = load(HALFTONE_SHADER_PATH) as Shader
	return _halftone_shader

static func silhouette_shader() -> Shader:
	if _silhouette_shader == null and ResourceLoader.exists(SILHOUETTE_SHADER_PATH):
		_silhouette_shader = load(SILHOUETTE_SHADER_PATH) as Shader
	return _silhouette_shader

static func make_box(bg: Color, border := INK, border_w := 3,
		shadow_col := INK, shadow_off := Vector2(5.0, 5.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	if shadow_off != Vector2.ZERO and shadow_col.a > 0.0:
		sb.shadow_color = shadow_col
		sb.shadow_size = 0
		sb.shadow_offset = shadow_off
	return sb

static func style_label(lbl: Label, size_px: int, color := PAPER,
		use_display := false, outline_px := 0, outline_col := INK, heavy := false) -> void:
	var f: Font = get_display_font() if use_display else get_body_font("", heavy)
	lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", color)
	if outline_px > 0:
		lbl.add_theme_color_override("font_outline_color", outline_col)
		lbl.add_theme_constant_override("outline_size", outline_px)

static func make_badge(text: String, bg := PAPER, fg := INK,
		accent_bar := VERMILION, font_px := 14, shadow_off := Vector2(4.0, 4.0)) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := make_box(bg, INK, 3, INK, shadow_off)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)

	if accent_bar.a > 0.0:
		var bar := ColorRect.new()
		bar.color = accent_bar
		bar.custom_minimum_size = Vector2(6.0, 16.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bar)

	var lbl := Label.new()
	lbl.name = "Text"
	lbl.text = text
	style_label(lbl, font_px, fg, false, 0, INK, true)
	row.add_child(lbl)
	return panel

static func make_skew_material(base_col: Color, hover_col: Color, border_col := INK,
		stripe_col := OCHRE, size := Vector2(340.0, 62.0), skew_px := 18.0,
		border_px := 3.0, accent_bar_px := 8.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = skew_shader()
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("hover_color", hover_col)
	mat.set_shader_parameter("border_color", border_col)
	mat.set_shader_parameter("stripe_color", stripe_col)
	mat.set_shader_parameter("panel_size", size)
	mat.set_shader_parameter("skew_px", skew_px)
	mat.set_shader_parameter("border_px", border_px)
	mat.set_shader_parameter("accent_bar_px", accent_bar_px)
	mat.set_shader_parameter("hover_progress", 0.0)
	return mat

static func make_silhouette_material(tint := VERMILION) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = silhouette_shader()
	mat.set_shader_parameter("tint_color", tint)
	return mat
