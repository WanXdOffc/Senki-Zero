class_name BattleHUD
extends CanvasLayer

const _Theme := preload("res://scripts/ui/manga_theme.gd")
const _TrainingPanel := preload("res://scripts/battle/hud/training_panel.gd")
const _BattleMinimap := preload("res://scripts/battle/hud/battle_minimap.gd")
const _KillFeed := preload("res://scripts/battle/hud/kill_feed.gd")
const _ComboCounter := preload("res://scripts/battle/hud/combo_counter.gd")

const DESIGN_H := 320.0
const BTN_SCALE := 0.8
const UI := "UI"
const MAP := "Map"
const HPBAR := "UI/hpBar/hpBar"
const FONT_DEFAULT := 36.0
const FONT_SCORE := 48.0
const FONT_COIN := 10.0

const CHAKRA_BLUE := Color("#1E88E5")
const HP_GREEN := Color("#2E9E5B")

const KEYCAP_MAP := {
	"attack": "J",
	"skill1": "U",
	"skill2": "I",
	"skill3": "O",
	"ougi1": "K",
	"ougi2": "H",
	"item": "L",
	"gear06": "1",
	"gear00": "2",
	"gear03": "3",
}

const GEAR_SLOT_IDS := ["gear_a", "gear_b", "gear_c"]

class _SumiJoystick extends Control:
	var knob_offset: Vector2 = Vector2.ZERO
	var active: bool = false
	var dir_vec: Vector2 = Vector2.ZERO

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.46
		var ink := Color("#141518")
		var paper := Color("#F4EFE6")
		var vermilion := Color("#D92B2B")
		var ochre := Color("#F2A900")
		var charcoal := Color("#23252A")

		# Hard offset shadow ring
		draw_circle(c + Vector2(2.0, 2.0), r, Color(ink.r, ink.g, ink.b, 0.42))
		# Outer semi-transparent dark ring + crisp border
		draw_circle(c, r, Color(ink.r, ink.g, ink.b, 0.44))
		draw_arc(c, r, 0.0, TAU, 48, paper if not active else ochre, 2.0, true)
		draw_arc(c, r * 0.68, 0.0, TAU, 36, Color(paper.r, paper.g, paper.b, 0.16), 1.0, true)

		# 4 directional chevron arrows
		var dirs: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
		for d in dirs:
			var lit: bool = active and dir_vec.dot(d) > 0.35
			var tip: Vector2 = c + d * (r * 0.88)
			var perp := Vector2(-d.y, d.x)
			var base_c: Vector2 = c + d * (r * 0.72)
			var col: Color = ochre if lit else Color(paper.r, paper.g, paper.b, 0.55)
			draw_colored_polygon(PackedVector2Array([tip, base_c + perp * 4.5, base_c - perp * 4.5]), col)

		# Inner movable knob
		var kr: float = r * 0.42
		var kc: Vector2 = c + knob_offset
		draw_circle(kc + Vector2(2.0, 2.0), kr, Color(ink.r, ink.g, ink.b, 0.55))
		draw_circle(kc, kr, vermilion if active else charcoal)
		draw_arc(kc, kr, 0.0, TAU, 32, ochre if active else paper, 2.2, true)
		draw_circle(kc, kr * 0.28, ochre if active else Color(paper.r, paper.g, paper.b, 0.65))

class _AttackGlyph extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var ink := Color("#141518")
		var paper := Color("#F4EFE6")
		var vermilion := Color("#D92B2B")
		var ochre := Color("#F2A900")

		# Hard offset shadow + dark comic body
		draw_rect(Rect2(3.0, 3.0, w - 3.0, h - 3.0), ink, true)
		draw_rect(Rect2(0.0, 0.0, w - 3.0, h - 3.0), ink, true)
		# Diagonal vermilion corner slash accent
		var s: float = w - 3.0
		var sh: float = h - 3.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(s * 0.58, 2.0),
			Vector2(s - 2.0, 2.0),
			Vector2(s - 2.0, sh * 0.42),
		]), vermilion)
		draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, sh * 0.62),
			Vector2(s * 0.38, sh - 2.0),
			Vector2(2.0, sh - 2.0),
		]), Color(vermilion.r, vermilion.g, vermilion.b, 0.55))
		# Outer sharp border
		draw_rect(Rect2(0.0, 0.0, s, sh), paper, false, 2.4)
		# Crossed kunai / blade slash vector glyph
		var c := Vector2(s * 0.5, sh * 0.5)
		var b: float = minf(s, sh) * 0.30
		# Main diagonal blade
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(b * 1.15, -b * 1.15),
			c + Vector2(b * 0.15, -b * 0.55),
			c + Vector2(-b * 0.72, b * 0.32),
			c + Vector2(-b * 0.32, b * 0.72),
			c + Vector2(b * 0.55, -b * 0.15),
		]), paper)
		# Highlight glint along blade spine
		draw_line(c + Vector2(b * 1.0, -b * 1.0), c + Vector2(-b * 0.45, b * 0.45), ochre, 1.8, true)
		# Handle + pommel ring
		draw_line(c + Vector2(-b * 0.52, b * 0.52), c + Vector2(-b * 0.92, b * 0.92), vermilion, 3.0, true)
		draw_arc(c + Vector2(-b * 1.05, b * 1.05), maxf(2.5, b * 0.22), 0.0, TAU, 16, paper, 1.6, true)
		# Secondary speed slash arc
		draw_arc(c, b * 1.18, deg_to_rad(-118.0), deg_to_rad(-28.0), 18, ochre, 2.0, true)
		draw_arc(c, b * 1.18, deg_to_rad(62.0), deg_to_rad(145.0), 18, Color(paper.r, paper.g, paper.b, 0.72), 1.6, true)

var scale_s := 1.0
var design_w := 570.0
var ui_s := 1.0
var player: BattleCharacter

var _root: Control
var _joy_region: Control
var _joy_widget: _SumiJoystick
var _joy_base_center := Vector2.ZERO
var _joy_active := false
var _joy_size_px := Vector2(88.0, 88.0)
var _touch_mode := false
var _editor_forcing_joy := false
var _breath_t := 0.0

# Sumi-Manga Top-Left Status Panel
var _hero_name_lbl: Label
var _lv_lbl: Label
var _hp_delay_fill: ColorRect
var _hp_bar_fill: ColorRect
var _hp_bar_max_w: float = 0.0
var _hp_delay_ratio: float = 1.0
var _hp_label: Label
var _exp_label: Label
var _coin_label: Label
var _chakra_track: ColorRect
var _chakra_bar_fill: ColorRect
var _chakra_bar_max_w: float = 0.0
var _chakra_label: Label
var _chakra_flash_tw: Tween = null
var _ougi_bar_fill: ColorRect
var _ougi_bar_max_w: float = 0.0
var _ougi_ready_lbl: Label

# Top-Center Score & Timer
var _kill_label: Label
var _dead_label: Label
var _kono_label: Label
var _aka_label: Label
var _clock: Label
var _pause_label: Label
var _pause_btn: TextureButton

var _minimap: RefCounted
var _kill_feed: RefCounted
var _training_ui: RefCounted
var _combo: RefCounted

var _buttons := {}
var _paused := false
var _pause_layer: PauseLayer
var _shop: GearShop
var _layout_editor: LayoutEditor
var _movable := {}
var _joy_home_center := Vector2(68, 56)
var _gear_face: TextureButton
var _gear_slots := {}
var _face_unit := ""
var _action_form := ""
var _ougi_lock := {}
var _ougi_gauge := {}
var _cost_badges := {}
var _keycaps: Array[Control] = []
var _show_keycaps: bool = true
var _suppress_opening := false

# Dirty-check caches
var _last_hp := -1
var _last_max_hp := -1
var _last_lv := -1
var _last_exp_text := ""
var _last_coin := -1
var _last_chakra_text := ""
var _last_ougi_ckr := -1
var _last_kill := -1
var _last_dead := -1
var _last_kono := -1
var _last_aka := -1
var _last_clock := ""
var _last_hero_name := ""

func _init() -> void:
	_minimap = _BattleMinimap.new()
	_kill_feed = _KillFeed.new()
	_combo = _ComboCounter.new()
	_touch_mode = OS.has_feature("mobile")
	_show_keycaps = not _touch_mode

func _ready() -> void:
	_ready_setup_lang()
	layer = 10
	BattleContext.register_hud(self)
	_build()
	get_viewport().size_changed.connect(_rebuild)

func _ready_setup_lang() -> void:
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)

func _on_language_changed(_lang: String) -> void:
	_reset_label_caches()
	if is_instance_valid(_pause_label):
		_pause_label.text = Strings.t("hud.paused", "PAUSED")
	if _training_ui != null:
		_training_ui.refresh()

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	if _layout_editor != null and is_instance_valid(_layout_editor):
		_layout_editor.queue_free()
	_layout_editor = null
	_buttons.clear()
	_gear_slots.clear()
	_movable.clear()
	_ougi_lock.clear()
	_ougi_gauge.clear()
	_cost_badges.clear()
	_keycaps.clear()
	if _training_ui != null:
		_training_ui.clear_ui()
	_minimap.clear_ui()
	_combo.clear_ui()
	_build()

func _reset_label_caches() -> void:
	_last_hp = -1
	_last_max_hp = -1
	_last_lv = -1
	_last_exp_text = ""
	_last_coin = -1
	_last_chakra_text = ""
	_last_ougi_ckr = -1
	_last_kill = -1
	_last_dead = -1
	_last_kono = -1
	_last_aka = -1
	_last_clock = ""
	_last_hero_name = ""

func _px(cx: float, cy: float) -> Vector2:
	return Vector2(cx * scale_s, (DESIGN_H - cy) * scale_s)

func _tl(x: float, y: float, _w: float, h: float) -> Vector2:
	return Vector2(x * scale_s, (DESIGN_H - y - h) * scale_s)

func _add_sprite(atlas: String, frame: String, top_left: Vector2, z: int, centered := false, center := Vector2.ZERO) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = UiAtlas.texture(atlas, frame)
	sp.centered = centered
	sp.position = center if centered else top_left
	sp.scale = Vector2(scale_s, scale_s)
	sp.z_index = z
	_root.add_child(sp)
	return sp

func _layout_center(id: String, cx: float, cy: float) -> Vector2:
	return HudLayout.center(id, Vector2(cx, cy), design_w)

func _build() -> void:
	var vp := get_viewport().get_visible_rect().size
	scale_s = vp.y / DESIGN_H
	design_w = vp.x / scale_s
	ui_s = clampf(vp.y / 720.0, 0.72, 1.32)
	_reset_label_caches()

	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	player = BattleContext.player()

	_build_joystick(vp)
	_build_status_panel(vp)
	_build_score_banner(vp)
	_build_buttons()
	var mm_rect: Rect2 = _build_minimap()
	_build_training_tools()
	_build_pause()
	_kill_feed.attach(_root, scale_s, mm_rect, ui_s)
	_combo.attach(_root, vp)
	_schedule_opening()

func _schedule_opening() -> void:
	if _suppress_opening:
		_suppress_opening = false
		return
	var tree := get_tree()
	if tree == null:
		return
	var t := tree.create_timer(0.5)
	t.timeout.connect(func() -> void:
		if is_instance_valid(_root):
			play_opening())

func play_opening() -> void:
	var sf := SpriteFrames.new()
	sf.add_animation("open")
	sf.set_animation_speed("open", 10.0)
	sf.set_animation_loop("open", false)
	for i in range(1, GameData.COM_COUNT):
		var tex := UiAtlas.texture("Ougis", "gameStart_%03d.png" % i)
		if tex != null:
			sf.add_frame("open", tex)
	if sf.get_frame_count("open") == 0:
		return
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = sf
	sp.scale = Vector2(scale_s, scale_s)
	var vp := get_viewport().get_visible_rect().size
	sp.position = vp * 0.5 + Vector2(32, 0) * scale_s
	sp.z_index = 4096
	_root.add_child(sp)
	sp.play("open")
	sp.animation_finished.connect(sp.queue_free)

# ---------------------------------------------------------------------------
# Virtual Joystick — Sumi-Manga Style & Auto-Hide on PC
# ---------------------------------------------------------------------------

func _build_joystick(_vp: Vector2) -> void:
	_joy_home_center = _layout_center("joystick", 68.0, 56.0)
	_joy_size_px = Vector2(90.0, 90.0) * scale_s

	_joy_region = Control.new()
	_joy_region.name = "JoyRegion"
	_joy_region.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_region.gui_input.connect(_on_joy_input)
	_root.add_child(_joy_region)

	_joy_widget = _SumiJoystick.new()
	_joy_widget.name = "SumiJoystick"
	_joy_widget.size = _joy_size_px
	_joy_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_widget.z_index = 12
	_root.add_child(_joy_widget)

	_movable["joystick"] = {"node": null, "default": Vector2(68, 56)}
	_apply_joystick_home()
	_sync_joystick_visibility()

func _apply_joystick_home() -> void:
	if _joy_widget == null or not is_instance_valid(_joy_widget):
		return
	_joy_size_px = Vector2(90.0, 90.0) * scale_s
	var center := _px(_joy_home_center.x, _joy_home_center.y)
	_joy_base_center = center
	_joy_widget.size = _joy_size_px
	_joy_widget.position = center - _joy_size_px * 0.5
	_joy_widget.queue_redraw()
	if _joy_region != null and is_instance_valid(_joy_region):
		var rsize := Vector2(maxf(156.0, 90.0 * 1.9), maxf(156.0, 90.0 * 1.9)) * scale_s
		_joy_region.position = center - rsize * 0.5
		_joy_region.size = rsize

func _set_touch_mode(on: bool) -> void:
	if _touch_mode == on:
		return
	_touch_mode = on
	_sync_joystick_visibility()

func _sync_joystick_visibility() -> void:
	var show_joy: bool = _touch_mode or _editor_forcing_joy
	if not show_joy and _joy_active:
		_joy_release()
	if _joy_widget != null and is_instance_valid(_joy_widget):
		_joy_widget.visible = show_joy
	if _joy_region != null and is_instance_valid(_joy_region):
		_joy_region.visible = show_joy and not _editor_forcing_joy
		_joy_region.mouse_filter = Control.MOUSE_FILTER_STOP if (show_joy and not _editor_forcing_joy) else Control.MOUSE_FILTER_IGNORE

# ---------------------------------------------------------------------------
# Sumi-Manga Top-Left Status Panel (HP + Delayed Damage, Chakra, Ougi, Gear)
# ---------------------------------------------------------------------------

func _build_status_panel(_vp: Vector2) -> void:
	var card_w: float = 382.0 * ui_s
	var card_h: float = 110.0 * ui_s
	var card := Panel.new()
	card.name = "StatusPanel"
	card.position = Vector2(14.0 * ui_s, 12.0 * ui_s)
	card.size = Vector2(card_w, card_h)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 120
	card.add_theme_stylebox_override("panel", _Theme.make_box(
		_Theme.INK, _Theme.INK, maxi(2, int(3 * ui_s)), _Theme.VERMILION, Vector2(5.0, 5.0) * ui_s))
	_root.add_child(card)

	var top_acc := ColorRect.new()
	top_acc.color = _Theme.VERMILION
	top_acc.position = Vector2(3.0, 3.0) * ui_s
	top_acc.size = Vector2(card_w - 6.0 * ui_s, 4.0 * ui_s)
	top_acc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(top_acc)

	# Portrait button (clickable to open Gear Shop)
	var face_sz: float = 82.0 * ui_s
	_gear_face = TextureButton.new()
	_gear_face.name = "gear_face"
	_gear_face.texture_normal = UiAtlas.texture(UI, "Kakashi_avator.png")
	_gear_face.ignore_texture_size = true
	_gear_face.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_gear_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gear_face.position = Vector2(10.0, 14.0) * ui_s
	_gear_face.size = Vector2(face_sz, face_sz)
	_gear_face.z_index = 122
	_gear_face.pressed.connect(_on_gear_face)
	card.add_child(_gear_face)
	_face_unit = ""

	var face_bg := Panel.new()
	face_bg.position = _gear_face.position - Vector2(2.0, 2.0) * ui_s
	face_bg.size = _gear_face.size + Vector2(4.0, 4.0) * ui_s
	face_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_bg.z_index = 121
	face_bg.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.OCHRE, maxi(1, int(2 * ui_s)), _Theme.INK, Vector2.ZERO))
	card.add_child(face_bg)

	# Level badge on portrait bottom-left
	var lv_box := ColorRect.new()
	lv_box.color = _Theme.OCHRE
	lv_box.position = Vector2(-2.0, face_sz - 20.0 * ui_s)
	lv_box.size = Vector2(42.0, 20.0) * ui_s
	lv_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_face.add_child(lv_box)

	_lv_lbl = Label.new()
	_lv_lbl.text = "LV 1"
	_lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lv_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lv_lbl.size = lv_box.size
	_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_lv_lbl, maxi(8, int(10 * ui_s)), _Theme.INK, false, 0, _Theme.INK, true)
	lv_box.add_child(_lv_lbl)

	# Shop keycap [B] on portrait bottom-right
	_attach_keycap(_gear_face, "B")

	# Right side: Name/Coins/KD + HP/Chakra/Ougi bars
	var rx: float = 104.0 * ui_s
	var rw: float = card_w - rx - 14.0 * ui_s

	_hero_name_lbl = Label.new()
	_hero_name_lbl.text = "SHINOBI"
	_hero_name_lbl.position = Vector2(rx, 11.0 * ui_s)
	_hero_name_lbl.size = Vector2(rw * 0.44, 22.0 * ui_s)
	_hero_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hero_name_lbl.clip_text = true
	_hero_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_hero_name_lbl, maxi(9, int(14 * ui_s)), _Theme.PAPER, true, 0, _Theme.INK)
	card.add_child(_hero_name_lbl)

	# Coins pill
	var coin_pill := ColorRect.new()
	coin_pill.color = _Theme.OCHRE
	coin_pill.position = Vector2(rx + rw * 0.44, 13.0 * ui_s)
	coin_pill.size = Vector2(rw * 0.30, 19.0 * ui_s)
	coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(coin_pill)

	_coin_label = Label.new()
	_coin_label.text = "0 G"
	_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_coin_label.size = coin_pill.size
	_coin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_coin_label, maxi(8, int(11 * ui_s)), _Theme.INK, false, 0, _Theme.INK, true)
	coin_pill.add_child(_coin_label)

	# K/D pill
	var kd_pill := ColorRect.new()
	kd_pill.color = _Theme.CHARCOAL
	kd_pill.position = Vector2(rx + rw * 0.76, 13.0 * ui_s)
	kd_pill.size = Vector2(rw * 0.24, 19.0 * ui_s)
	kd_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(kd_pill)

	_kill_label = Label.new()
	_kill_label.text = "0"
	_kill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_kill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_kill_label.position = Vector2(0.0, 0.0)
	_kill_label.size = Vector2(kd_pill.size.x * 0.42, kd_pill.size.y)
	_kill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_kill_label, maxi(8, int(10 * ui_s)), _Theme.PAPER, false, 0, _Theme.INK, true)
	kd_pill.add_child(_kill_label)

	var sep_kd := Label.new()
	sep_kd.text = "/"
	sep_kd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sep_kd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sep_kd.position = Vector2(kd_pill.size.x * 0.42, 0.0)
	sep_kd.size = Vector2(kd_pill.size.x * 0.16, kd_pill.size.y)
	sep_kd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sep_kd, maxi(8, int(10 * ui_s)), _Theme.OCHRE, false, 0, _Theme.INK, true)
	kd_pill.add_child(sep_kd)

	_dead_label = Label.new()
	_dead_label.text = "0"
	_dead_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dead_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dead_label.position = Vector2(kd_pill.size.x * 0.58, 0.0)
	_dead_label.size = Vector2(kd_pill.size.x * 0.42, kd_pill.size.y)
	_dead_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_dead_label, maxi(8, int(10 * ui_s)), _Theme.VERMILION, false, 0, _Theme.INK, true)
	kd_pill.add_child(_dead_label)

	# 1. Delayed HP Bar
	var hp_h: float = 21.0 * ui_s
	var hp_bg := ColorRect.new()
	hp_bg.color = _Theme.CHARCOAL
	hp_bg.position = Vector2(rx, 37.0 * ui_s)
	hp_bg.size = Vector2(rw, hp_h)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hp_bg)

	_hp_bar_max_w = maxf(8.0, rw - 4.0)
	_hp_delay_fill = ColorRect.new()
	_hp_delay_fill.color = _Theme.PAPER
	_hp_delay_fill.position = Vector2(2.0, 2.0)
	_hp_delay_fill.size = Vector2(_hp_bar_max_w, maxf(2.0, hp_h - 4.0))
	_hp_delay_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_delay_fill)

	_hp_bar_fill = ColorRect.new()
	_hp_bar_fill.color = HP_GREEN
	_hp_bar_fill.position = Vector2(2.0, 2.0)
	_hp_bar_fill.size = Vector2(_hp_bar_max_w, maxf(2.0, hp_h - 4.0))
	_hp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_bar_fill)

	_hp_label = Label.new()
	_hp_label.text = "0 / 0"
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.size = hp_bg.size
	_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_hp_label, maxi(8, int(11 * ui_s)), _Theme.PAPER, false, maxi(1, int(2 * ui_s)), _Theme.INK, true)
	hp_bg.add_child(_hp_label)

	# 2. Chakra Bar (#1E88E5)
	var ck_h: float = 16.0 * ui_s
	_chakra_track = ColorRect.new()
	_chakra_track.color = _Theme.CHARCOAL
	_chakra_track.position = Vector2(rx, 61.0 * ui_s)
	_chakra_track.size = Vector2(rw, ck_h)
	_chakra_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_chakra_track)

	_chakra_bar_max_w = maxf(8.0, rw - 4.0)
	_chakra_bar_fill = ColorRect.new()
	_chakra_bar_fill.color = CHAKRA_BLUE
	_chakra_bar_fill.position = Vector2(2.0, 2.0)
	_chakra_bar_fill.size = Vector2(_chakra_bar_max_w, maxf(2.0, ck_h - 4.0))
	_chakra_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chakra_track.add_child(_chakra_bar_fill)

	_chakra_label = Label.new()
	_chakra_label.text = "CKR 100 / 100"
	_chakra_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chakra_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chakra_label.size = _chakra_track.size
	_chakra_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_chakra_label, maxi(7, int(9 * ui_s)), _Theme.PAPER, false, maxi(1, int(2 * ui_s)), _Theme.INK, true)
	_chakra_track.add_child(_chakra_label)

	# 3. Ougi / Spirit Gauge (#F2A900) + EXP readout
	var og_w: float = rw - 58.0 * ui_s
	var og_h: float = 12.0 * ui_s
	var og_bg := ColorRect.new()
	og_bg.color = _Theme.CHARCOAL
	og_bg.position = Vector2(rx, 81.0 * ui_s)
	og_bg.size = Vector2(og_w, og_h)
	og_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(og_bg)

	_ougi_bar_max_w = maxf(6.0, og_w - 4.0)
	_ougi_bar_fill = ColorRect.new()
	_ougi_bar_fill.color = _Theme.OCHRE
	_ougi_bar_fill.position = Vector2(2.0, 2.0)
	_ougi_bar_fill.size = Vector2(0.0, maxf(2.0, og_h - 4.0))
	_ougi_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	og_bg.add_child(_ougi_bar_fill)

	_ougi_ready_lbl = Label.new()
	_ougi_ready_lbl.text = "OUGI"
	_ougi_ready_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ougi_ready_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ougi_ready_lbl.size = og_bg.size
	_ougi_ready_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_ougi_ready_lbl, maxi(6, int(8 * ui_s)), _Theme.PAPER, false, 1, _Theme.INK, true)
	og_bg.add_child(_ougi_ready_lbl)

	_exp_label = Label.new()
	_exp_label.text = "EXP 0%"
	_exp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_exp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_exp_label.position = Vector2(rx + og_w + 4.0 * ui_s, 79.0 * ui_s)
	_exp_label.size = Vector2(54.0 * ui_s, 16.0 * ui_s)
	_exp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_exp_label, maxi(7, int(9 * ui_s)), _Theme.OCHRE, false, 0, _Theme.INK, true)
	card.add_child(_exp_label)

	# 3 Equipped Gear Slots cleanly beneath Status Card
	var slot_sz: float = 42.0 * ui_s
	var slot_gap: float = 8.0 * ui_s
	var slot_y: float = 12.0 * ui_s + card_h + 10.0 * ui_s
	for i in GEAR_SLOT_IDS.size():
		_add_gear_bg_slot(str(GEAR_SLOT_IDS[i]), 16.0 * ui_s + float(i) * (slot_sz + slot_gap), slot_y, slot_sz)

	_sync_gear_face()

# ---------------------------------------------------------------------------
# Top-Center Score, Timer & Pause Banner
# ---------------------------------------------------------------------------

func _build_score_banner(vp: Vector2) -> void:
	var bw: float = 290.0 * ui_s
	var bh: float = 46.0 * ui_s
	var bx: float = (vp.x - bw) * 0.5
	var by: float = 10.0 * ui_s

	var banner := Panel.new()
	banner.name = "ScoreBanner"
	banner.position = Vector2(bx, by)
	banner.size = Vector2(bw, bh)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 120
	banner.add_theme_stylebox_override("panel", _Theme.make_box(
		_Theme.INK, _Theme.INK, maxi(2, int(3 * ui_s)), _Theme.OCHRE, Vector2(4.0, 4.0) * ui_s))
	_root.add_child(banner)

	var left_bg := ColorRect.new()
	left_bg.color = CHAKRA_BLUE
	left_bg.position = Vector2(3.0, 3.0) * ui_s
	left_bg.size = Vector2(64.0 * ui_s, bh - 6.0 * ui_s)
	left_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(left_bg)

	_kono_label = Label.new()
	_kono_label.text = "0"
	_kono_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kono_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_kono_label.size = left_bg.size
	_kono_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_kono_label, maxi(12, int(24 * ui_s)), _Theme.PAPER, true, 1, _Theme.INK)
	left_bg.add_child(_kono_label)

	var right_bg := ColorRect.new()
	right_bg.color = _Theme.VERMILION
	right_bg.position = Vector2(bw - 67.0 * ui_s, 3.0 * ui_s)
	right_bg.size = Vector2(64.0 * ui_s, bh - 6.0 * ui_s)
	right_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(right_bg)

	_aka_label = Label.new()
	_aka_label.text = "0"
	_aka_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aka_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aka_label.size = right_bg.size
	_aka_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_aka_label, maxi(12, int(24 * ui_s)), _Theme.PAPER, true, 1, _Theme.INK)
	right_bg.add_child(_aka_label)

	_clock = Label.new()
	_clock.text = "00:00"
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock.position = Vector2(67.0 * ui_s, 3.0 * ui_s)
	_clock.size = Vector2(bw - 134.0 * ui_s, bh - 6.0 * ui_s)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_clock, maxi(11, int(20 * ui_s)), _Theme.PAPER, false, 0, _Theme.INK, true)
	banner.add_child(_clock)

	# Compact Pause button right next to score banner
	var p_btn := Button.new()
	p_btn.name = "PauseBtn"
	p_btn.text = "II"
	p_btn.focus_mode = Control.FOCUS_NONE
	p_btn.position = Vector2(bx + bw + 12.0 * ui_s, by + 2.0 * ui_s)
	p_btn.size = Vector2(44.0, 42.0) * ui_s
	p_btn.z_index = 122
	p_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p_btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	p_btn.add_theme_font_size_override("font_size", maxi(10, int(15 * ui_s)))
	p_btn.add_theme_color_override("font_color", _Theme.INK)
	p_btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.PAPER, _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	p_btn.add_theme_stylebox_override("hover", _Theme.make_box(_Theme.OCHRE, _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	p_btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.VERMILION, _Theme.INK, 2, _Theme.INK, Vector2(1.0, 1.0)))
	p_btn.pressed.connect(_on_pause_pressed)
	_root.add_child(p_btn)
	_attach_keycap(p_btn, "ESC")

# ---------------------------------------------------------------------------
# Action Buttons, Gear Slots & Auto Keycaps
# ---------------------------------------------------------------------------

func _build_buttons() -> void:
	var cx := design_w * 0.5
	_button("attack", "n_attack.png", design_w - 30, 30, 55, 1.0, "")
	_button("skill1", _skill_frame(1), cx - 82, 24, 44, BTN_SCALE, "skill_freeze.png", true)
	_button("skill2", _skill_frame(2), cx - 30, 24, 44, BTN_SCALE, "skill_freeze.png", true)
	_button("skill3", _skill_frame(3), cx + 22, 24, 44, BTN_SCALE, "skill_freeze.png", true)
	_button("ougi1", _skill_frame(4), cx + 74, 24, 44, BTN_SCALE, "skill_freeze.png")
	_button("ougi2", _skill_frame(5), cx + 126, 24, 44, BTN_SCALE, "skill_freeze.png")
	_ougi_lock["ougi1"] = _add_lock_label("ougi1", "LV2")
	_ougi_lock["ougi2"] = _add_lock_label("ougi2", "LV4")
	_button("item", "item1.png", 30, 129, 44, BTN_SCALE, "skill_freeze.png")
	_add_gear_slot("gear06", 6, "item2.png", 120, 95)
	_add_gear_slot("gear00", 0, "item3.png", 164, 95)
	_add_gear_slot("gear03", 3, "item4.png", 208, 95)

func set_player(hero: BattleCharacter) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	player = hero
	_face_unit = ""
	_hp_delay_ratio = float(hero.hp) / maxf(1.0, float(hero.max_hp))
	_sync_gear_face()

func _sync_gear_face() -> void:
	if _gear_face == null or not is_instance_valid(player):
		return
	var av_name := _ui_unit_name()
	if av_name == "" or av_name == _face_unit:
		return
	var frame := "%s_avator.png" % av_name
	var tex := UiAtlas.texture(UI, frame)
	if tex == null:
		return
	_face_unit = av_name
	_gear_face.texture_normal = tex
	_refresh_action_icons()

func _refresh_action_icons() -> void:
	var slots := {"skill1": 1, "skill2": 2, "skill3": 3, "ougi1": 4, "ougi2": 5}
	for id in slots:
		var e: Dictionary = _buttons.get(id, {})
		if e.is_empty():
			continue
		var node: Control = e["node"]
		var icon_rect: TextureRect = e.get("icon_rect") as TextureRect
		if icon_rect != null and is_instance_valid(icon_rect):
			icon_rect.texture = UiAtlas.texture(UI, _skill_frame(slots[id]))
		elif node is TextureButton:
			(node as TextureButton).texture_normal = UiAtlas.texture(UI, _skill_frame(slots[id]))

func _add_gear_bg_slot(id: String, x: float, y: float, slot_sz: float) -> void:
	var btn := TextureButton.new()
	btn.name = id
	btn.position = Vector2(x, y)
	btn.size = Vector2(slot_sz, slot_sz)
	btn.z_index = 120
	btn.pressed.connect(_on_gear_slot.bind(id))
	_root.add_child(btn)

	var frame_bg := Panel.new()
	frame_bg.size = btn.size
	frame_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_bg.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 2, _Theme.INK, Vector2(2.0, 2.0)))
	btn.add_child(frame_bg)

	var cd := TextureProgressBar.new()
	var freeze_tex := UiAtlas.texture(UI, "gear_freeze.png")
	cd.texture_progress = freeze_tex
	cd.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	cd.max_value = 100.0
	cd.value = 0.0
	var freeze_size := freeze_tex.get_size() if freeze_tex != null else Vector2(36, 36)
	freeze_size.x = maxf(freeze_size.x, 1.0)
	freeze_size.y = maxf(freeze_size.y, 1.0)
	cd.size = freeze_size
	cd.scale = Vector2(btn.size.x / freeze_size.x, btn.size.y / freeze_size.y)
	cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd.z_index = 2
	btn.add_child(cd)

	var plus := Sprite2D.new()
	plus.texture = UiAtlas.texture(UI, "gearsign.png")
	plus.centered = true
	plus.position = btn.size * 0.5
	plus.scale = Vector2(ui_s, ui_s) * 0.85
	plus.z_index = 3
	btn.add_child(plus)

	var icon := Sprite2D.new()
	icon.centered = true
	icon.position = btn.size * 0.5
	icon.scale = Vector2(ui_s, ui_s) * 0.92
	icon.z_index = 4
	icon.visible = false
	btn.add_child(icon)

	_gear_slots[id] = {"node": btn, "cd": cd, "plus": plus, "icon": icon, "gear": -1}

func _on_gear_face() -> void:
	if is_instance_valid(player) and player.gear_enabled:
		_open_shop()

func _on_gear_slot(_id: String) -> void:
	if is_instance_valid(player) and player.gear_enabled:
		_open_shop()

func _add_gear_slot(id: String, gear_type: int, frame: String, cx: float, cy: float) -> void:
	_button(id, frame, cx, cy, 40, BTN_SCALE, "gear_freeze.png", true)
	var e: Dictionary = _buttons.get(id, {})
	if e.is_empty():
		return
	e["gear"] = gear_type
	e.node.visible = false

func _ui_unit_name() -> String:
	var n := player.unit_name if player != null else "Kakashi"
	if n == "RockLee":
		return "Lee"
	return n

func _skill_frame(idx: int) -> String:
	var unit_name := _ui_unit_name()
	var f := "%s_skill%d.png" % [unit_name, idx]
	if player != null:
		if unit_name == "Kakashi" and player._skill_change_buff != 0:
			if idx == 1:
				f = "Kakashi_skill1_1.png"
			elif idx == 2:
				f = "Kakashi_skill2_1.png"
		elif unit_name == "Minato" and player._skill_change_buff == 17 and idx == 1:
			f = "Minato_skill1_1.png"
	if UiAtlas.texture(UI, f) == null:
		f = "n_attack.png"
	return f

func _button(id: String, frame: String, cx: float, cy: float, size: int, bscale: float, freeze: String, number := false) -> void:
	var btn_scale := HudLayout.button_scale()
	var w := float(size) * bscale * btn_scale
	var d := _layout_center(id, cx, cy)
	var px_sz := Vector2(w, w) * scale_s
	var is_attack := (id == "attack")

	var b := Button.new()
	b.name = id
	b.text = ""
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size = px_sz
	b.position = _px(d.x, d.y) - px_sz * 0.5
	b.pivot_offset = px_sz * 0.5
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.z_index = 100
	var empty_sb := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty_sb)
	b.add_theme_stylebox_override("hover", empty_sb)
	b.add_theme_stylebox_override("pressed", empty_sb)
	b.add_theme_stylebox_override("focus", empty_sb)
	b.add_theme_stylebox_override("disabled", empty_sb)
	_root.add_child(b)

	var frame_panel: Panel = null
	var icon_rect: TextureRect = null
	if is_attack:
		var glyph := _AttackGlyph.new()
		glyph.name = "AttackGlyph"
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(glyph)
	else:
		frame_panel = Panel.new()
		frame_panel.name = "Frame"
		frame_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame_panel.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.INK, _Theme.PAPER, maxi(1, int(2.0 * ui_s)), _Theme.INK, Vector2(2.5, 2.5) * ui_s))
		b.add_child(frame_panel)

		var clip := Control.new()
		clip.name = "IconClip"
		clip.set_anchors_preset(Control.PRESET_FULL_RECT)
		clip.offset_left = 3.0 * ui_s
		clip.offset_top = 3.0 * ui_s
		clip.offset_right = -3.0 * ui_s
		clip.offset_bottom = -3.0 * ui_s
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(clip)

		icon_rect = TextureRect.new()
		icon_rect.name = "Icon"
		icon_rect.texture = UiAtlas.texture(UI, frame)
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(icon_rect)

	var cd_sweep: ColorRect = null
	var low_ckr_tint: ColorRect = null
	if freeze != "":
		cd_sweep = ColorRect.new()
		cd_sweep.name = "CdSweep"
		cd_sweep.color = Color(0.06, 0.07, 0.09, 0.78)
		cd_sweep.position = Vector2(3.0 * ui_s, 3.0 * ui_s)
		cd_sweep.size = Vector2(maxf(2.0, px_sz.x - 6.0 * ui_s), 0.0)
		cd_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_sweep.z_index = 101
		b.add_child(cd_sweep)

	if id in ["skill1", "skill2", "skill3"]:
		low_ckr_tint = ColorRect.new()
		low_ckr_tint.name = "LowChakraTint"
		low_ckr_tint.color = Color(CHAKRA_BLUE.r, CHAKRA_BLUE.g, CHAKRA_BLUE.b, 0.40)
		low_ckr_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
		low_ckr_tint.offset_left = 3.0 * ui_s
		low_ckr_tint.offset_top = 3.0 * ui_s
		low_ckr_tint.offset_right = -3.0 * ui_s
		low_ckr_tint.offset_bottom = -3.0 * ui_s
		low_ckr_tint.visible = false
		low_ckr_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		low_ckr_tint.z_index = 101
		b.add_child(low_ckr_tint)

	var entry := {
		"node": b,
		"frame": frame_panel,
		"icon_rect": icon_rect,
		"cd_sweep": cd_sweep,
		"low_ckr_tint": low_ckr_tint,
		"cd": null,
		"timer": 0.0,
		"max": 0.0,
		"inner_h": maxf(2.0, px_sz.y - 6.0 * ui_s),
		"inner_w": maxf(2.0, px_sz.x - 6.0 * ui_s),
	}
	if number:
		var lbl := Label.new()
		lbl.text = ""
		lbl.add_theme_font_size_override("font_size", maxi(9, int(12.0 * scale_s * btn_scale)))
		lbl.add_theme_color_override("font_color", _Theme.PAPER)
		lbl.add_theme_color_override("font_outline_color", _Theme.INK)
		lbl.add_theme_constant_override("outline_size", maxi(2, int(3.0 * scale_s)))
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.z_index = 103
		b.add_child(lbl)
		entry["label"] = lbl

	# Chakra cost badge for Skill 1-3 (attached as child so it moves with LayoutEditor)
	if id in ["skill1", "skill2", "skill3"]:
		var cost_box := ColorRect.new()
		cost_box.color = CHAKRA_BLUE
		cost_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		cost_box.offset_left = -24.0 * ui_s
		cost_box.offset_right = 2.0 * ui_s
		cost_box.offset_top = -4.0 * ui_s
		cost_box.offset_bottom = 13.0 * ui_s
		cost_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_box.z_index = 104
		b.add_child(cost_box)

		var cost_lbl := Label.new()
		cost_lbl.text = ""
		cost_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(cost_lbl, maxi(7, int(9 * ui_s)), _Theme.PAPER, false, 1, _Theme.INK, true)
		cost_box.add_child(cost_lbl)
		_cost_badges[id] = {"box": cost_box, "label": cost_lbl, "idx": int(id.substr(5))}

	# Auto keycap prompt badge (child of button -> follows LayoutEditor drag/scale)
	if KEYCAP_MAP.has(id):
		_attach_keycap(b, str(KEYCAP_MAP[id]))

	_buttons[id] = entry
	_movable[id] = {"node": b, "default": Vector2(cx, cy)}
	if is_attack:
		b.button_down.connect(_on_attack_down)
		b.button_up.connect(_on_attack_up)
	else:
		b.pressed.connect(_on_button_pressed.bind(id))

func _attach_keycap(parent: Control, key_text: String) -> void:
	var cap := PanelContainer.new()
	cap.name = "Keycap_" + key_text
	var sb := _Theme.make_box(_Theme.INK, _Theme.PAPER, 1, _Theme.INK, Vector2.ZERO)
	sb.content_margin_left = 4.0 * ui_s
	sb.content_margin_right = 4.0 * ui_s
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	cap.add_theme_stylebox_override("panel", sb)
	cap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var cw: float = (28.0 if key_text.length() > 1 else 20.0) * ui_s
	var ch: float = 17.0 * ui_s
	cap.offset_left = -cw + 3.0 * ui_s
	cap.offset_right = 3.0 * ui_s
	cap.offset_top = -ch + 3.0 * ui_s
	cap.offset_bottom = 3.0 * ui_s
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.z_index = 106
	cap.visible = _show_keycaps

	var lbl := Label.new()
	lbl.text = key_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(lbl, maxi(7, int(9 * ui_s)), _Theme.PAPER, false, 0, _Theme.INK, true)
	cap.add_child(lbl)

	parent.add_child(cap)
	_keycaps.append(cap)

func _set_keycaps_visible(on: bool) -> void:
	if _show_keycaps == on:
		return
	_show_keycaps = on
	for k in _keycaps:
		if is_instance_valid(k):
			k.visible = on

func _add_lock_label(id: String, text: String) -> Label:
	var e: Dictionary = _buttons.get(id, {})
	if e.is_empty():
		return null
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", maxi(8, int(10.0 * scale_s * HudLayout.button_scale())))
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", maxi(1, int(2.0 * scale_s)))
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 103
	e.node.add_child(lbl)
	return lbl

func _build_minimap() -> Rect2:
	var vp := get_viewport().get_visible_rect().size
	var mm_rect: Rect2 = _minimap.attach(_root, vp, ui_s)
	var hit := Button.new()
	hit.name = "MinimapHit"
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = mm_rect.position
	hit.size = mm_rect.size
	hit.z_index = 121
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var esb := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", esb)
	hit.add_theme_stylebox_override("hover", esb)
	hit.add_theme_stylebox_override("pressed", esb)
	hit.add_theme_stylebox_override("focus", esb)
	hit.pressed.connect(_on_pause_pressed)
	_root.add_child(hit)
	return mm_rect

func _is_training_match() -> bool:
	var cfg := get_node_or_null("/root/GameConfig")
	if cfg != null:
		return str(cfg.mode) == "training"
	var battle := BattleContext.battle()
	return battle != null and bool(battle.get("training_mode"))

func _build_training_tools() -> void:
	if not _is_training_match():
		return
	if _training_ui == null:
		_training_ui = _TrainingPanel.new()
	_training_ui.build(_root, design_w, scale_s)

func track_minimap(unit: BattleCharacter, kind: String) -> void:
	_minimap.track(unit, kind)

func mark_tower_destroyed(tower: BattleCharacter) -> void:
	_minimap.mark_tower_destroyed(tower)

func report_kill(slayer_name: String, dead_name: String, kill_num: int, is_tower: bool, slayer_team: int = -1) -> void:
	_kill_feed.report(slayer_name, dead_name, kill_num, is_tower, slayer_team)

func register_player_hit() -> void:
	if _combo != null:
		_combo.register_hit()

func flash_no_chakra() -> void:
	if not is_instance_valid(_chakra_track):
		return
	if _chakra_flash_tw != null and _chakra_flash_tw.is_valid():
		_chakra_flash_tw.kill()
	_chakra_track.color = _Theme.VERMILION
	_chakra_bar_fill.color = _Theme.PAPER
	_chakra_flash_tw = create_tween()
	_chakra_flash_tw.tween_interval(0.12)
	_chakra_flash_tw.tween_callback(func() -> void:
		if is_instance_valid(_chakra_track):
			_chakra_track.color = _Theme.CHARCOAL
		if is_instance_valid(_chakra_bar_fill):
			_chakra_bar_fill.color = CHAKRA_BLUE)

func _build_pause() -> void:
	var vp := get_viewport().get_visible_rect().size
	_pause_label = Label.new()
	_pause_label.text = Strings.t("hud.paused", "PAUSED")
	_pause_label.add_theme_font_size_override("font_size", int(28 * scale_s))
	_pause_label.add_theme_color_override("font_color", Color.WHITE)
	_pause_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_pause_label.add_theme_constant_override("outline_size", 4)
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.size = Vector2(240, 44) * scale_s
	_pause_label.position = Vector2(vp.x * 0.5 - 120 * scale_s, vp.y * 0.35)
	_pause_label.visible = false
	_pause_label.z_index = 4096
	_root.add_child(_pause_label)

# ---------------------------------------------------------------------------
# Input & Joystick Handlers
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_set_keycaps_visible(true)
		_set_touch_mode(false)
	elif event is InputEventMouseButton and event.device != -1:
		_set_keycaps_visible(true)
		_set_touch_mode(false)
	elif event is InputEventScreenTouch and (OS.has_feature("mobile") or event.device >= 0):
		_set_keycaps_visible(false)
		_set_touch_mode(true)

func _on_joy_input(event: InputEvent) -> void:
	if not _touch_mode or _editor_forcing_joy:
		return
	var origin := _joy_region.position
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_joy_begin()
				_joystick_dir(event.position + origin)
			else:
				_joy_release()
	elif event is InputEventMouseMotion and _joy_active:
		_joystick_dir(event.position + origin)
	elif event is InputEventScreenDrag and _joy_active:
		_joystick_dir(event.position + origin)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_joy_begin()
			_joystick_dir(event.position + origin)
		else:
			_joy_release()

func _joy_begin() -> void:
	_joy_active = true
	_joy_base_center = _px(_joy_home_center.x, _joy_home_center.y)
	if _joy_widget != null and is_instance_valid(_joy_widget):
		_joy_widget.active = true
		_joy_widget.knob_offset = Vector2.ZERO
		_joy_widget.dir_vec = Vector2.ZERO
		_joy_widget.queue_redraw()

func _joystick_dir(local: Vector2) -> void:
	var sp := local - _joy_base_center
	var dist := sp.length()
	var dir := Vector2.ZERO
	if dist > 0.01:
		dir = _quantize(sp.angle())
	if _joy_widget != null and is_instance_valid(_joy_widget):
		_joy_widget.knob_offset = dir * minf(dist, 26.0 * scale_s)
		_joy_widget.dir_vec = dir
		_joy_widget.queue_redraw()
	if player != null:
		player.virtual_dir = dir

func _quantize(ang: float) -> Vector2:
	var d := rad_to_deg(ang)
	if d >= -22.5 and d < 22.5:
		return Vector2(1, 0)
	elif d >= 22.5 and d < 67.5:
		return Vector2(1, 1)
	elif d >= 67.5 and d < 112.5:
		return Vector2(0, 1)
	elif d >= 112.5 and d < 157.5:
		return Vector2(-1, 1)
	elif d >= 157.5 or d < -157.5:
		return Vector2(-1, 0)
	elif d >= -157.5 and d < -112.5:
		return Vector2(-1, -1)
	elif d >= -112.5 and d < -67.5:
		return Vector2(0, -1)
	return Vector2(1, -1)

func _joy_release() -> void:
	_joy_active = false
	if _joy_widget != null and is_instance_valid(_joy_widget):
		_joy_widget.active = false
		_joy_widget.knob_offset = Vector2.ZERO
		_joy_widget.dir_vec = Vector2.ZERO
		_joy_widget.queue_redraw()
	if player != null:
		player.virtual_dir = Vector2.ZERO

func _on_button_pressed(id: String) -> void:
	if not is_instance_valid(player) or player.is_dead or _is_all_locked():
		return
	if player.is_controlled and not player._mc_player_body:
		return
	match id:
		"attack":
			player.start_attack(0)
		"skill1":
			player.cast_skill(1)
		"skill2":
			player.cast_skill(2)
		"skill3":
			player.cast_skill(3)
		"ougi1":
			player.cast_ougi(1)
		"ougi2":
			player.cast_ougi(2)
		"item":
			player.use_item()
		"gear06":
			player.use_gear(6)
		"gear00":
			player.use_gear(0)
		"gear03":
			player.use_gear(3)

func _on_attack_down() -> void:
	var e: Dictionary = _buttons.get("attack", {})
	var btn: Control = e.get("node") as Control
	if btn != null and is_instance_valid(btn):
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.90, 0.90), 0.05)
	if not is_instance_valid(player) or player.is_dead or _is_all_locked():
		return
	if player.is_controlled and not player._mc_player_body:
		return
	player.press_attack()

func _on_attack_up() -> void:
	var e: Dictionary = _buttons.get("attack", {})
	var btn: Control = e.get("node") as Control
	if btn != null and is_instance_valid(btn):
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if not is_instance_valid(player):
		return
	player.release_attack()

func _open_shop() -> void:
	if not is_instance_valid(player):
		return
	if _shop == null:
		_shop = GearShop.new()
		_shop.name = "GearShop"
		add_child(_shop)
	_shop.open(player)

func refresh_gears() -> void:
	_update_gear_buttons()

# ---------------------------------------------------------------------------
# HudLayout / LayoutEditor Public Contract (DO NOT BREAK)
# ---------------------------------------------------------------------------

func set_button_scale(value: float) -> void:
	HudLayout.set_button_scale(value)
	_suppress_opening = true
	_rebuild()
	if is_instance_valid(player):
		_process(0.0)

func open_layout_editor() -> LayoutEditor:
	if _layout_editor == null or not is_instance_valid(_layout_editor):
		_layout_editor = LayoutEditor.new()
		_layout_editor.name = "LayoutEditor"
		add_child(_layout_editor)
		_layout_editor.closed.connect(func(_saved: bool) -> void:
			_editor_forcing_joy = false
			_sync_joystick_visibility())
	_editor_forcing_joy = true
	_sync_joystick_visibility()
	_layout_editor.open(self)
	return _layout_editor

func layout_ids() -> Array:
	var out: Array = []
	for id in HudLayout.order():
		if _movable.has(id):
			out.append(id)
	return out

func layout_default_design(id: String) -> Vector2:
	var e: Dictionary = _movable.get(id, {})
	return e.get("default", Vector2.ZERO)

func layout_center_px(id: String) -> Vector2:
	if id == "joystick":
		return _px(_joy_home_center.x, _joy_home_center.y)
	var node = _movable.get(id, {}).get("node")
	if node == null or not is_instance_valid(node):
		return Vector2.ZERO
	return (node as Control).position + (node as Control).size * 0.5

func layout_size_px(id: String) -> Vector2:
	if id == "joystick":
		return _joy_size_px
	var node = _movable.get(id, {}).get("node")
	if node == null or not is_instance_valid(node):
		return Vector2(44, 44) * scale_s
	return (node as Control).size

func set_layout_center_px(id: String, pos: Vector2) -> void:
	if id == "joystick":
		_joy_home_center = Vector2(pos.x / scale_s, DESIGN_H - pos.y / scale_s)
		_apply_joystick_home()
		return
	var node = _movable.get(id, {}).get("node")
	if node == null or not is_instance_valid(node):
		return
	(node as Control).position = pos - (node as Control).size * 0.5

# ---------------------------------------------------------------------------
# Gear, Pause & Process Sync
# ---------------------------------------------------------------------------

func _update_gear_buttons() -> void:
	if not is_instance_valid(player):
		return
	var gear_on: bool = player.gear_enabled
	var gears_owned: Array = player.gear_array
	var i := 0
	for id in _gear_slots:
		var e: Dictionary = _gear_slots[id]
		var node: Control = e["node"]
		var gear_type := -1
		if gear_on and i < gears_owned.size():
			gear_type = int(gears_owned[i])
		var prev_gear: int = int(e.get("gear", -2))
		e["gear"] = gear_type
		i += 1
		node.visible = gear_on
		var has_gear := gear_type >= 0
		var plus: Sprite2D = e["plus"]
		var icon: Sprite2D = e["icon"]
		var cd: TextureProgressBar = e["cd"]
		plus.visible = gear_on and not has_gear
		icon.visible = has_gear
		cd.visible = has_gear
		if has_gear:
			if gear_type != prev_gear:
				icon.texture = GearShop.gear_icon(gear_type)
			cd.value = clampf(float(player._gear_cd.get(gear_type, 0.0)) / 15.0, 0.0, 1.0) * 100.0
		else:
			cd.value = 0.0

	var slot_types := {"gear06": 6, "gear00": 0, "gear03": 3}
	for id in slot_types:
		var gear_type: int = slot_types[id]
		var e: Dictionary = _buttons.get(id, {})
		if e.is_empty():
			continue
		if not gear_on:
			e.node.visible = false
			if e.cd != null:
				e.cd.visible = false
			_set_cd_label(e, 0.0)
			continue
		var owned: bool = gear_type in player.gear_array
		e.node.visible = owned
		var remaining := float(player._gear_cd.get(gear_type, 0.0))
		_set_freeze(e, clampf(remaining / 15.0, 0.0, 1.0) * 100.0 if owned else 0.0)
		_set_cd_label(e, remaining if owned else 0.0)

func _is_all_locked() -> bool:
	return _paused

func _on_pause_pressed() -> void:
	_toggle_pause()

func _toggle_pause() -> void:
	if _paused:
		return
	_paused = true
	if _pause_label != null:
		_pause_label.visible = false
	if _pause_layer == null or not is_instance_valid(_pause_layer):
		_pause_layer = PauseLayer.new()
		_pause_layer.name = "PauseLayer"
		add_child(_pause_layer)
		_pause_layer.resumed.connect(_on_resume)
	_pause_layer.open()

func _on_resume() -> void:
	_paused = false
	_pause_layer = null

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _shop != null and is_instance_valid(_shop) and _shop.is_open():
			return
		if _pause_layer != null and is_instance_valid(_pause_layer):
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if not _paused and is_instance_valid(player) and player.gear_enabled:
			match event.keycode:
				KEY_B:
					if _shop != null and is_instance_valid(_shop) and _shop.is_open():
						_shop.close()
					else:
						_open_shop()
					get_viewport().set_input_as_handled()
				KEY_1:
					player.use_gear(6)
					get_viewport().set_input_as_handled()
				KEY_2:
					player.use_gear(0)
					get_viewport().set_input_as_handled()
				KEY_3:
					player.use_gear(3)
					get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_breath_t += delta
	if not is_instance_valid(player):
		player = BattleContext.player()
		if player == null:
			return
	_sync_gear_face()
	var form := "%s|%d" % [player.unit_name, player._skill_change_buff]
	if form != _action_form:
		_action_form = form
		_refresh_action_icons()
	var no_cd: bool = player.cooldown_bypass()
	_sync_button("skill1", player._cd[1], player._cd_max[1], player._can[1], player.has_enough_chakra(1))
	_sync_button("skill2", player._cd[2], player._cd_max[2], player._can[2], player.has_enough_chakra(2))
	_sync_button("skill3", player._cd[3], player._cd_max[3], player._can[3], player.has_enough_chakra(3))
	var kankuro_ougi1_lock: bool = player.unit_name == "Kankuro" and player._has_mon("Sanshouuo")
	var kankuro_ougi2_lock: bool = player.unit_name == "Kankuro" and player._has_mon("Saso")
	var ougi2_auto: bool = BattleOverrides.ougi2_is_auto(player.unit_name)
	_sync_ougi("ougi1", player.ckr, false, false, no_cd, kankuro_ougi1_lock)
	_sync_ougi("ougi2", player.ckr2, true, ougi2_auto, no_cd, kankuro_ougi2_lock)
	_sync_button("item", player._item_cd, 3.0, player._can_item)
	_update_gear_buttons()
	_sync_ougi_locks(no_cd, kankuro_ougi1_lock, kankuro_ougi2_lock, ougi2_auto)
	_sync_status_labels(delta)
	_minimap.tick(delta)
	_combo.tick(delta)

func _sync_ougi_locks(no_cd: bool, k1_lock: bool, k2_lock: bool, ougi2_auto: bool) -> void:
	var lock1: Label = _ougi_lock.get("ougi1")
	if lock1 != null:
		var t1 := "LOCK" if k1_lock else "LV2"
		var v1 := (not no_cd) if k1_lock else (not no_cd and not player.ougi1_unlocked)
		if lock1.text != t1:
			lock1.text = t1
		if lock1.visible != v1:
			lock1.visible = v1
	var lock2: Label = _ougi_lock.get("ougi2")
	if lock2 != null:
		var t2 := "LV4"
		var v2 := not no_cd and not player.ougi2_unlocked
		if k2_lock:
			t2 = "LOCK"
			v2 = not no_cd
		elif ougi2_auto:
			if player.ougi2_unlocked:
				t2 = "AUTO"
				v2 = true
			else:
				t2 = "LV4"
				v2 = not no_cd
		if lock2.text != t2:
			lock2.text = t2
		if lock2.visible != v2:
			lock2.visible = v2

func _sync_status_labels(delta: float) -> void:
	# Hero Name & Level
	var h_name: String = player.unit_name.to_upper()
	if h_name != _last_hero_name:
		_last_hero_name = h_name
		if is_instance_valid(_hero_name_lbl):
			_hero_name_lbl.text = h_name
	if player.level != _last_lv:
		_last_lv = player.level
		if is_instance_valid(_lv_lbl):
			_lv_lbl.text = "LV %d" % _last_lv

	# HP Bar + smooth delayed damage trail
	var hp_ratio: float = clampf(float(player.hp) / maxf(1.0, float(player.max_hp)), 0.0, 1.0)
	if player.hp != _last_hp or player.max_hp != _last_max_hp:
		_last_hp = player.hp
		_last_max_hp = player.max_hp
		if is_instance_valid(_hp_label):
			_hp_label.text = "%d / %d" % [_last_hp, _last_max_hp]
		if is_instance_valid(_hp_bar_fill):
			_hp_bar_fill.size.x = maxf(0.0, _hp_bar_max_w * hp_ratio)
			_hp_bar_fill.color = _Theme.VERMILION if hp_ratio < 0.28 else (_Theme.OCHRE if hp_ratio < 0.55 else HP_GREEN)
	if hp_ratio > _hp_delay_ratio:
		_hp_delay_ratio = hp_ratio
	elif _hp_delay_ratio > hp_ratio:
		_hp_delay_ratio = lerpf(_hp_delay_ratio, hp_ratio, clampf(delta * 3.8, 0.0, 1.0))
		if absf(_hp_delay_ratio - hp_ratio) < 0.002:
			_hp_delay_ratio = hp_ratio
	if is_instance_valid(_hp_delay_fill):
		_hp_delay_fill.size.x = maxf(0.0, _hp_bar_max_w * _hp_delay_ratio)

	# EXP
	var exp_text := "MAX" if player.level >= BattleCharacter.MAX_LEVEL else "EXP %d%%" % int(fmod(float(player.experience), 500.0) / 500.0 * 100.0)
	if exp_text != _last_exp_text:
		_last_exp_text = exp_text
		if is_instance_valid(_exp_label):
			_exp_label.text = exp_text

	# Coins
	if player.coin != _last_coin:
		_last_coin = player.coin
		if is_instance_valid(_coin_label):
			_coin_label.text = "%d G" % _last_coin

	# Chakra Bar
	if is_instance_valid(_chakra_bar_fill) and is_instance_valid(_chakra_label):
		var c_cur: int = int(round(player.chakra))
		var c_max: int = maxi(1, int(round(player.max_chakra)))
		var c_txt: String = "CKR %d / %d" % [c_cur, c_max]
		if c_txt != _last_chakra_text:
			_last_chakra_text = c_txt
			_chakra_label.text = c_txt
			_chakra_bar_fill.size.x = maxf(0.0, _chakra_bar_max_w * clampf(player.chakra / maxf(1.0, player.max_chakra), 0.0, 1.0))

	# Ougi Spirit Bar
	if player.ckr != _last_ougi_ckr:
		_last_ougi_ckr = player.ckr
		var ougi_ratio: float = clampf(float(player.ckr) / 15000.0, 0.0, 1.0)
		var ougi_ready: bool = player.ckr >= 15000 and player.ougi1_unlocked
		if is_instance_valid(_ougi_bar_fill):
			_ougi_bar_fill.size.x = maxf(0.0, _ougi_bar_max_w * ougi_ratio)
			_ougi_bar_fill.color = _Theme.VERMILION if ougi_ready else _Theme.OCHRE
		if is_instance_valid(_ougi_ready_lbl):
			_ougi_ready_lbl.text = Strings.t("hud.ougi_ready", "OUGI READY") if ougi_ready else Strings.t("hud.ougi_pct_fmt", "OUGI %d%%", [int(round(ougi_ratio * 100.0))])

	# K / D & Scores & Timer
	if player.kill_num != _last_kill:
		_last_kill = player.kill_num
		if is_instance_valid(_kill_label):
			_kill_label.text = str(_last_kill)
	if player.dead_num != _last_dead:
		_last_dead = player.dead_num
		if is_instance_valid(_dead_label):
			_dead_label.text = str(_last_dead)
	var kono := _team_score(player.team)
	if kono != _last_kono:
		_last_kono = kono
		if is_instance_valid(_kono_label):
			_kono_label.text = str(kono)
	var aka := _team_score(3 - player.team)
	if aka != _last_aka:
		_last_aka = aka
		if is_instance_valid(_aka_label):
			_aka_label.text = str(aka)
	var clock_text := _format_time()
	if clock_text != _last_clock:
		_last_clock = clock_text
		if is_instance_valid(_clock):
			_clock.text = clock_text

func _sync_button(id: String, remaining: float, maxv: float, _ready_flag: bool, has_chakra: bool = true) -> void:
	var e: Dictionary = _buttons.get(id, {})
	if e.is_empty():
		return
	var low_ckr: bool = (not has_chakra) and remaining <= 0.05
	var tint_rect: ColorRect = e.get("low_ckr_tint") as ColorRect
	if tint_rect != null and is_instance_valid(tint_rect):
		tint_rect.visible = low_ckr
	var frame_panel: Panel = e.get("frame") as Panel
	if frame_panel != null and is_instance_valid(frame_panel):
		var b_state: int = 1 if low_ckr else (0 if remaining <= 0.05 else 2)
		if int(e.get("b_state", -1)) != b_state:
			e["b_state"] = b_state
			var bcol: Color = CHAKRA_BLUE if b_state == 1 else (_Theme.PAPER if b_state == 0 else _Theme.CHARCOAL)
			frame_panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, bcol, maxi(1, int(2.0 * ui_s)), _Theme.INK, Vector2(2.5, 2.5) * ui_s))
	if _cost_badges.has(id):
		var cb: Dictionary = _cost_badges[id]
		var box: ColorRect = cb["box"]
		var lbl: Label = cb["label"]
		var cost: int = int(round(player.skill_chakra_cost(int(cb["idx"]))))
		var c_str: String = str(cost)
		if lbl.text != c_str:
			lbl.text = c_str
		box.color = _Theme.VERMILION if low_ckr else CHAKRA_BLUE
	if maxv <= 0.0:
		_set_freeze(e, 0.0)
		_set_cd_label(e, 0.0)
		return
	_set_freeze(e, clampf(remaining / maxv, 0.0, 1.0) * 100.0)
	_set_cd_label(e, remaining)

func _set_cd_label(e: Dictionary, remaining_seconds: float) -> void:
	var lbl: Label = e.get("label")
	if lbl == null:
		return
	var next_txt := "" if remaining_seconds <= 0.05 else str(maxi(1, ceili(remaining_seconds)))
	if lbl.text != next_txt:
		lbl.text = next_txt

func _sync_ougi(id: String, chakra: int, is_ougi2: bool, auto: bool, no_cd: bool, locked: bool) -> void:
	var e: Dictionary = _buttons.get(id, {})
	if e.is_empty():
		return
	if auto:
		_drop_gauge(id)
		_set_freeze(e, 0.0)
		return
	var unlocked: bool = no_cd or (player.ougi2_unlocked if is_ougi2 else player.ougi1_unlocked)
	var was_unlocked := bool(e.get("unlocked_seen", true))
	if not unlocked:
		_drop_gauge(id)
		e["unlocked_seen"] = false
		_set_freeze(e, 0.0 if no_cd else 100.0)
		return
	_set_freeze(e, 0.0)
	if not was_unlocked:
		e["unlocked_seen"] = true
		_pop_button(e.node)
	var g: OugiGauge = _ougi_gauge.get(id)
	if g == null or not is_instance_valid(g):
		g = OugiGauge.new()
		g.name = "OugiGauge_" + id
		g.setup(is_ougi2)
		e.node.add_child(g)
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ougi_gauge[id] = g
	var threshold := 25000 if is_ougi2 else 15000
	var is_ready: bool = no_cd or chakra >= threshold
	g.set_state(chakra, is_ready, locked or player.ougi_locked)
	var fp: Panel = e.get("frame") as Panel
	if fp != null and is_instance_valid(fp):
		var ready_col: Color = _Theme.VERMILION if is_ougi2 else _Theme.OCHRE
		var is_lit: bool = is_ready and not (locked or player.ougi_locked)
		var lit_state: int = 1 if is_lit else 0
		var sb: StyleBoxFlat = e.get("ougi_sb") as StyleBoxFlat
		if sb == null or int(e.get("ougi_lit", -1)) != lit_state:
			e["ougi_lit"] = lit_state
			sb = _Theme.make_box(_Theme.INK, ready_col if is_lit else _Theme.CHARCOAL,
				maxi(2, int(3.0 * ui_s)) if is_lit else maxi(1, int(2.0 * ui_s)),
				ready_col if is_lit else _Theme.INK, Vector2(2.5, 2.5) * ui_s)
			e["ougi_sb"] = sb
			fp.add_theme_stylebox_override("panel", sb)
		if is_lit:
			var pulse: float = 0.72 + 0.28 * sin(_breath_t * 5.0)
			sb.border_color = Color(ready_col.r, ready_col.g, ready_col.b, pulse)

func _set_freeze(e: Dictionary, value: float) -> void:
	var sweep: ColorRect = e.get("cd_sweep") as ColorRect
	if sweep == null or not is_instance_valid(sweep):
		return
	var ratio: float = clampf(value / 100.0, 0.0, 1.0)
	var ih: float = float(e.get("inner_h", 36.0))
	var iw: float = float(e.get("inner_w", 36.0))
	var h: float = ih * ratio
	sweep.visible = ratio > 0.005
	sweep.position = Vector2(3.0 * ui_s, 3.0 * ui_s + (ih - h))
	sweep.size = Vector2(iw, h)

func _drop_gauge(id: String) -> void:
	var g: OugiGauge = _ougi_gauge.get(id)
	if g != null and is_instance_valid(g):
		g.queue_free()
	_ougi_gauge.erase(id)

func _pop_button(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.1, 1.1), 0.2)
	tw.tween_property(node, "scale", Vector2.ONE, 0.2)

func _team_score(t: int) -> int:
	var b := BattleContext.battle()
	if b != null and b.has_method("team_score"):
		return b.team_score(t)
	return 0

func _format_time() -> String:
	var b := BattleContext.battle()
	if b != null and b.has_method("elapsed_seconds"):
		var t := int(b.elapsed_seconds())
		return "%02d:%02d" % [int(t / 60.0), t % 60]
	return "00:00"
