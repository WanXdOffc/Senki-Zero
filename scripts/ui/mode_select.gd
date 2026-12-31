extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")
const _ParallaxRig := preload("res://scripts/ui/parallax_rig.gd")

const START_SCENE := "res://scenes/start_menu.tscn"
const SELECT_SCENE := "res://scenes/select.tscn"
const LOAD_SCENE := "res://scenes/load.tscn"
const MAP_BG_TRAINING := "res://assets/maps/map_bg1.png"

const BGM_MENU := "res://assets/audio/Music/menu_music.ogg"
const SFX_SELECT := "res://assets/audio/Menu/select.ogg"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CONFIRM2 := "res://assets/audio/Menu/confirm2.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

const PARALLAX_BG := Vector2(10.0, 7.0)
const PARALLAX_PREVIEW := Vector2(18.0, 11.0)
const PARALLAX_UI := Vector2(5.0, 3.0)
const BG_OVERSCAN := 44.0

const COLOR_EASY := Color("#2E9E5B")
const COLOR_NORMAL := Color("#3B82C4")
const COLOR_HARD := Color("#F2A900")
const COLOR_HARDCORE := Color("#D92B2B")

enum MenuState { ROOT, BATTLE_SUB, DIFFICULTY, COMING_SOON }

const STATE_INPUT_LOCK := 0.14

func _root_items() -> Array:
	return [
		{
			"id": "story",
			"coming_soon": true,
			"title": Strings.t("mode.story.title", "STORY"),
			"tag": Strings.t("mode.story.tag", "COMING SOON"),
			"badge": Strings.t("mode.story.badge", "SHINOBI CHRONICLES  •  UNLOCK HEROES"),
			"soon_title": Strings.t("mode.story.soon_title", "STORY MODE — COMING SOON"),
			"soon_desc": Strings.t("mode.story.soon_desc", "2D Story Chapters & Character Unlock system is currently in development."),
		},
		{
			"id": "battle",
			"coming_soon": false,
			"title": Strings.t("mode.battle.title", "BATTLE"),
			"tag": Strings.t("mode.battle.tag", "1v1 • 3v3 • 4v4"),
			"badge": Strings.t("mode.battle.badge", "FREE BATTLE  •  4 AI DIFFICULTIES"),
		},
		{
			"id": "deathmatch",
			"coming_soon": false,
			"title": Strings.t("mode.deathmatch.title", "DEATHMATCH"),
			"tag": Strings.t("mode.deathmatch.tag", "15 KILLS"),
			"badge": Strings.t("mode.deathmatch.badge", "15 KILLS  •  RANDOM HERO RESPAWN"),
		},
		{
			"id": "training",
			"coming_soon": false,
			"title": Strings.t("mode.training.title", "TRAINING"),
			"tag": Strings.t("mode.training.tag", "PRACTICE"),
			"badge": Strings.t("mode.training.badge", "COMBO LAB  •  NO CD  •  DUMMY CONTROL"),
		},
		{
			"id": "lan",
			"coming_soon": true,
			"title": Strings.t("mode.lan.title", "LAN MODE (WI-FI)"),
			"tag": Strings.t("mode.lan.tag", "COMING SOON"),
			"badge": Strings.t("mode.lan.badge", "LOCAL WI-FI MULTIPLAYER"),
			"soon_title": Strings.t("mode.lan.soon_title", "LAN MODE (WI-FI) — COMING SOON"),
			"soon_desc": Strings.t("mode.lan.soon_desc", "Local Wi-Fi PvP Multiplayer is currently in development."),
		},
	]

func _battle_sub_items() -> Array:
	return [
		{
			"id": "1v1",
			"title": Strings.t("mode.1v1.title", "1 VS 1"),
			"tag": Strings.t("mode.1v1.tag", "RIVAL DUEL"),
			"badge": Strings.t("mode.1v1.badge", "FULL LEVEL 6  •  3000 COINS  •  PURE DUEL"),
		},
		{
			"id": "3v3",
			"title": Strings.t("mode.3v3.title", "3 VS 3"),
			"tag": Strings.t("mode.3v3.tag", "SHINOBI SQUAD"),
			"badge": Strings.t("mode.3v3.badge", "CLASSIC 3v3 TEAM BATTLE"),
		},
		{
			"id": "4v4",
			"title": Strings.t("mode.4v4.title", "4 VS 4"),
			"tag": Strings.t("mode.4v4.tag", "GREAT NINJA WAR"),
			"badge": Strings.t("mode.4v4.badge", "ALL-OUT 4v4 ARENA WAR"),
		},
	]

func _difficulty_items() -> Array:
	return [
		{
			"id": "easy",
			"title": Strings.t("diff.easy.title", "EASY"),
			"tag": Strings.t("diff.easy.tag", "GENIN"),
			"coin": Strings.t("diff.easy.coin", "0.75x COINS"),
			"accent": COLOR_EASY,
			"hero": "Naruto",
			"blurb": Strings.t("diff.easy.blurb", "Relaxed reaction speed. Enemy AI hesitates before skills, skips substitution logs, and rarely uses Ougi."),
			"stats": [0.25, 0.25, 0.35, 0.38],
		},
		{
			"id": "normal",
			"title": Strings.t("diff.normal.title", "NORMAL"),
			"tag": Strings.t("diff.normal.tag", "CHUNIN"),
			"coin": Strings.t("diff.normal.coin", "1.0x COINS"),
			"accent": COLOR_NORMAL,
			"hero": "Kakashi",
			"blurb": Strings.t("diff.normal.blurb", "Balanced shinobi combat. Standard stats, Y-axis alignment, steady gear buys, and regular Ougi usage."),
			"stats": [0.55, 0.52, 0.55, 0.50],
		},
		{
			"id": "hard",
			"title": Strings.t("diff.hard.title", "HARD"),
			"tag": Strings.t("diff.hard.tag", "JONIN"),
			"coin": Strings.t("diff.hard.coin", "1.5x COINS"),
			"accent": COLOR_HARD,
			"hero": "Itachi",
			"blurb": Strings.t("diff.hard.blurb", "Aggressive tactics. Combo chaining, smart kiting, low-HP focus, fast gear buys, and coordinated squad AI."),
			"stats": [0.82, 0.84, 0.78, 0.75],
		},
		{
			"id": "hardcore",
			"title": Strings.t("diff.hardcore.title", "HARDCORE"),
			"tag": Strings.t("diff.hardcore.tag", "KAGE"),
			"coin": Strings.t("diff.hardcore.coin", "2.0x COINS"),
			"accent": COLOR_HARDCORE,
			"hero": "Pain",
			"blurb": Strings.t("diff.hardcore.blurb", "Relentless Kage AI. Dodges Ougis, instant counter-substitutions, peak stats, and intense soundtrack."),
			"stats": [1.0, 1.0, 1.0, 1.0],
		},
	]

var _parallax: Node = null
var _bg_layer: Control = null
var _preview_layer: Control = null
var _preview_frame: Control = null
var _preview_content: Control = null
var _preview_flash: ColorRect = null
var _ui_layer: Control = null
var _list_holder: Control = null
var _header_lbl: Label = null
var _header_sub_lbl: Label = null
var _coin_lbl: Label = null
var _item_entries: Array = []

var _state: int = MenuState.ROOT
var _focus_main: int = 0
var _focus_sub: int = 0
var _focus_diff: int = 1
var _pending_battle_mode: String = "1v1"

var _coming_soon_overlay: Control = null
var _leaving: bool = false
var _input_lock: float = 0.0
var _wheel_cd: float = 0.0
var _touch_active: bool = false
var _touch_start_y: float = 0.0
var _touch_accum_y: float = 0.0
var _preview_tw: Tween = null
var _flash_tw: Tween = null
var _list_tw: Tween = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ensure_menu_bgm()

	_parallax = _ParallaxRig.new()
	_parallax.name = "ParallaxRig"
	add_child(_parallax)

	_build_all()
	_bind_save_signals()
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)
	get_viewport().size_changed.connect(_on_resized)

func _on_language_changed(_lang: String) -> void:
	_build_all()

func _process(delta: float) -> void:
	if _input_lock > 0.0:
		_input_lock = maxf(0.0, _input_lock - delta)
	if _wheel_cd > 0.0:
		_wheel_cd = maxf(0.0, _wheel_cd - delta)

func _bind_save_signals() -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null and save.has_signal("coin_changed"):
		if not save.is_connected("coin_changed", _on_coin_changed):
			save.connect("coin_changed", _on_coin_changed)

func _on_coin_changed(val: int) -> void:
	if is_instance_valid(_coin_lbl):
		_coin_lbl.text = Strings.t("common.coins_fmt", "%d COINS", [val])

func _on_resized() -> void:
	_build_all()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _get_coins() -> int:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		return int(save.get("coin"))
	return 0

func _current_items() -> Array:
	match _state:
		MenuState.BATTLE_SUB:
			return _battle_sub_items()
		MenuState.DIFFICULTY:
			return _difficulty_items()
		_:
			return _root_items()

func _current_focus() -> int:
	match _state:
		MenuState.BATTLE_SUB:
			return _focus_sub
		MenuState.DIFFICULTY:
			return _focus_diff
		_:
			return _focus_main

func _set_current_focus(idx: int) -> void:
	var items: Array = _current_items()
	if items.is_empty():
		return
	var wrapped: int = (idx + items.size()) % items.size()
	match _state:
		MenuState.BATTLE_SUB:
			_focus_sub = wrapped
		MenuState.DIFFICULTY:
			_focus_diff = wrapped
		_:
			_focus_main = wrapped

func _enter_state(next_state: int, animate: bool = true) -> void:
	_state = next_state
	_input_lock = STATE_INPUT_LOCK
	_touch_active = false
	_touch_accum_y = 0.0
	_rebuild_list(animate)
	_rebuild_preview(animate)

# ---------------------------------------------------------------------------
# Full Scene Construction
# ---------------------------------------------------------------------------

func _build_all() -> void:
	_parallax.call("clear_layers")
	_item_entries.clear()
	_coming_soon_overlay = null
	for c in get_children():
		if c == _parallax:
			continue
		c.queue_free()

	var vp: Vector2 = _vp()
	_build_bg_layer(vp)
	_build_preview_layer(vp)
	_build_ui_layer(vp)
	_rebuild_list(false)
	_rebuild_preview(false)

func _build_bg_layer(vp: Vector2) -> void:
	_bg_layer = Control.new()
	_bg_layer.name = "BgLayer"
	_bg_layer.position = Vector2(-BG_OVERSCAN, -BG_OVERSCAN)
	_bg_layer.size = vp + Vector2(BG_OVERSCAN * 2.0, BG_OVERSCAN * 2.0)
	_bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("viewport_size", _bg_layer.size)
		mat.set_shader_parameter("split_x", 0.42)
		mat.set_shader_parameter("split_slope", -0.14)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.24)
		bg.material = mat
	else:
		bg.color = _Theme.CHARCOAL
	_bg_layer.add_child(bg)

	# Crisp top and bottom ink trim bars
	var top_bar := ColorRect.new()
	top_bar.color = _Theme.INK
	top_bar.position = Vector2(0.0, BG_OVERSCAN - 4.0)
	top_bar.size = Vector2(_bg_layer.size.x, 8.0)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_layer.add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.color = _Theme.INK
	bot_bar.position = Vector2(0.0, BG_OVERSCAN + vp.y - 6.0)
	bot_bar.size = Vector2(_bg_layer.size.x, 12.0)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_layer.add_child(bot_bar)

	_parallax.call("register_layer", _bg_layer, PARALLAX_BG, _bg_layer.position)

func _build_preview_layer(vp: Vector2) -> void:
	_preview_layer = Control.new()
	_preview_layer.name = "PreviewLayer"
	_preview_layer.position = Vector2.ZERO
	_preview_layer.size = vp
	_preview_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview_layer)

	var px: float = vp.x * 0.425
	var pw: float = vp.x - px - 34.0
	var py: float = 96.0
	var ph: float = vp.y - py - 68.0

	# Hard offset shadow behind preview stage
	var shadow := ColorRect.new()
	shadow.color = _Theme.INK
	shadow.position = Vector2(px + 10.0, py + 10.0)
	shadow.size = Vector2(pw, ph)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_layer.add_child(shadow)

	var shadow_red := ColorRect.new()
	shadow_red.color = _Theme.VERMILION
	shadow_red.position = Vector2(px + 5.0, py + 5.0)
	shadow_red.size = Vector2(pw, ph)
	shadow_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_layer.add_child(shadow_red)

	var border := Panel.new()
	border.position = Vector2(px, py)
	border.size = Vector2(pw, ph)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 4, _Theme.INK, Vector2.ZERO))
	_preview_layer.add_child(border)

	_preview_frame = Control.new()
	_preview_frame.name = "PreviewFrame"
	_preview_frame.position = Vector2(4.0, 4.0)
	_preview_frame.size = Vector2(pw - 8.0, ph - 8.0)
	_preview_frame.clip_contents = true
	_preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.add_child(_preview_frame)

	_preview_content = Control.new()
	_preview_content.name = "Content"
	_preview_content.position = Vector2.ZERO
	_preview_content.size = _preview_frame.size
	_preview_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_content)

	_preview_flash = ColorRect.new()
	_preview_flash.name = "InkFlash"
	_preview_flash.color = Color(_Theme.VERMILION.r, _Theme.VERMILION.g, _Theme.VERMILION.b, 0.0)
	_preview_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_flash)

	_parallax.call("register_layer", _preview_layer, PARALLAX_PREVIEW, _preview_layer.position)

func _build_ui_layer(vp: Vector2) -> void:
	_ui_layer = Control.new()
	_ui_layer.name = "UiLayer"
	_ui_layer.position = Vector2.ZERO
	_ui_layer.size = vp
	_ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_layer)

	# Top Header Bar
	var back_btn := _make_comic_button(Strings.t("common.back", "◂  BACK"), Vector2(126.0, 44.0), _Theme.PAPER, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 15)
	back_btn.position = Vector2(28.0, 26.0)
	back_btn.pressed.connect(_on_back_pressed)
	_ui_layer.add_child(back_btn)

	_header_lbl = Label.new()
	_header_lbl.position = Vector2(172.0, 16.0)
	_header_lbl.size = Vector2(vp.x * 0.52, 46.0)
	_header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_header_lbl, 38, _Theme.PAPER, true, 5, _Theme.INK)
	_header_lbl.add_theme_color_override("font_shadow_color", _Theme.VERMILION)
	_header_lbl.add_theme_constant_override("shadow_offset_x", 3)
	_header_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_ui_layer.add_child(_header_lbl)

	_header_sub_lbl = Label.new()
	_header_sub_lbl.position = Vector2(174.0, 62.0)
	_header_sub_lbl.size = Vector2(vp.x * 0.50, 22.0)
	_header_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_header_sub_lbl, 12, _Theme.OCHRE, false, 2, _Theme.INK, true)
	_ui_layer.add_child(_header_sub_lbl)

	# Coin badge top-right
	var coin_badge := _Theme.make_badge(Strings.t("common.coins_fmt", "%d COINS", [_get_coins()]), _Theme.PAPER, _Theme.INK, _Theme.OCHRE, 15, Vector2(4.0, 4.0))
	coin_badge.position = Vector2(vp.x - 196.0, 28.0)
	coin_badge.custom_minimum_size = Vector2(162.0, 38.0)
	coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(coin_badge)
	var coin_node := coin_badge.find_child("Text", true, false)
	if coin_node is Label:
		_coin_lbl = coin_node as Label

	# Left Storm-style menu container
	var list_w: float = clampf(vp.x * 0.37, 360.0, 490.0)
	_list_holder = Control.new()
	_list_holder.name = "ListHolder"
	_list_holder.position = Vector2(28.0, 114.0)
	_list_holder.size = Vector2(list_w, vp.y - 166.0)
	_list_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_list_holder)

	# Bottom subtle navigation hint strip (right aligned under preview)
	var hint := Label.new()
	hint.text = Strings.t("mode.hint", "W / S  OR  SCROLL  TO  SELECT   •   TAP  AGAIN  OR  ENTER  TO  CONFIRM   •   ESC  BACK")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.position = Vector2(vp.x * 0.425, vp.y - 44.0)
	hint.size = Vector2(vp.x - vp.x * 0.425 - 34.0, 26.0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(hint, 11, _Theme.PAPER, false, 2, _Theme.INK, true)
	hint.modulate.a = 0.85
	_ui_layer.add_child(hint)

	_parallax.call("register_layer", _ui_layer, PARALLAX_UI, _ui_layer.position)

func _make_comic_button(text: String, sz: Vector2, bg: Color, fg: Color,
		hover_bg: Color, hover_fg: Color, font_px: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size = sz
	btn.custom_minimum_size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", hover_fg)
	btn.add_theme_color_override("font_pressed_color", _Theme.PAPER)
	btn.add_theme_stylebox_override("normal", _Theme.make_box(bg, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	btn.add_theme_stylebox_override("hover", _Theme.make_box(hover_bg, _Theme.INK, 3, _Theme.INK, Vector2(5.0, 5.0)))
	btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.OCHRE, 3, _Theme.INK, Vector2(2.0, 2.0)))
	return btn

# ---------------------------------------------------------------------------
# Left Storm-Style Menu Rail
# ---------------------------------------------------------------------------

func _update_header_text() -> void:
	if not is_instance_valid(_header_lbl):
		return
	match _state:
		MenuState.BATTLE_SUB:
			_header_lbl.text = Strings.t("mode.battle_header", "BATTLE MODE")
			_header_sub_lbl.text = Strings.t("mode.battle_header_sub", "SELECT MATCH FORMAT")
		MenuState.DIFFICULTY:
			var mode_title: String = _pending_battle_mode.to_upper().replace("V", " VS ")
			_header_lbl.text = Strings.t("mode.diff_header_fmt", "%s  •  DIFFICULTY", [mode_title])
			_header_sub_lbl.text = Strings.t("mode.diff_header_sub", "CHOOSE ENEMY AI STRENGTH")
		_:
			_header_lbl.text = Strings.t("mode.header", "GAME MODE")
			_header_sub_lbl.text = Strings.t("mode.header_sub", "CHOOSE YOUR SHINOBI PATH")

func _rebuild_list(animate: bool) -> void:
	_update_header_text()
	_item_entries.clear()
	for c in _list_holder.get_children():
		c.queue_free()

	var items: Array = _current_items()
	var list_w: float = _list_holder.size.x
	var count: int = items.size()
	var item_h: float = 80.0 if count <= 3 else (74.0 if count == 4 else 68.0)
	var gap: float = 16.0 if count <= 3 else (14.0 if count == 4 else 12.0)
	var total_h: float = count * item_h + (count - 1) * gap
	var start_y: float = maxf(6.0, (_list_holder.size.y - total_h) * 0.44)

	for i in count:
		var def: Dictionary = items[i]
		var accent: Color = def.get("accent", _Theme.OCHRE) if _state == MenuState.DIFFICULTY else _Theme.OCHRE
		var card_w: float = list_w - 30.0
		var base_pos := Vector2(4.0, start_y + i * (item_h + gap))

		var holder := Control.new()
		holder.position = base_pos
		holder.size = Vector2(card_w, item_h)
		holder.pivot_offset = Vector2(0.0, item_h * 0.5)
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_list_holder.add_child(holder)

		# Hard comic shadow
		var shadow := ColorRect.new()
		shadow.color = _Theme.INK
		shadow.position = Vector2(8.0, 6.0)
		shadow.size = Vector2(card_w - 14.0, item_h)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(shadow)

		# Skewed panel body
		var panel := ColorRect.new()
		panel.position = Vector2.ZERO
		panel.size = Vector2(card_w, item_h)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hover_col: Color = def.get("accent", _Theme.VERMILION) if _state == MenuState.DIFFICULTY else _Theme.VERMILION
		var skew_mat: ShaderMaterial = _Theme.make_skew_material(
			_Theme.CHARCOAL, hover_col, _Theme.INK, accent, Vector2(card_w, item_h), 18.0, 3.0, 10.0)
		panel.material = skew_mat
		holder.add_child(panel)

		# Left active arrow stamp
		var arrow := Label.new()
		arrow.text = "▸"
		arrow.position = Vector2(20.0, item_h * 0.5 - 16.0)
		arrow.size = Vector2(24.0, 32.0)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(arrow, 22, _Theme.PAPER, false, 3, _Theme.INK, true)
		holder.add_child(arrow)

		# Main title
		var title_lbl := Label.new()
		title_lbl.text = str(def.get("title", ""))
		title_lbl.position = Vector2(44.0, 10.0)
		title_lbl.size = Vector2(card_w - 150.0, item_h * 0.52)
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title_px: int = 23 if count <= 4 else 21
		_Theme.style_label(title_lbl, title_px, _Theme.PAPER, true, 3, _Theme.INK)
		holder.add_child(title_lbl)

		# Tag pill / sublabel
		var tag_text: String = str(def.get("tag", ""))
		var is_soon: bool = bool(def.get("coming_soon", false))
		var coin_text: String = str(def.get("coin", ""))
		var sub_lbl := Label.new()
		sub_lbl.text = ("%s   •   %s" % [tag_text, coin_text]) if coin_text != "" else tag_text
		sub_lbl.position = Vector2(46.0, item_h - 24.0)
		sub_lbl.size = Vector2(card_w - 76.0, 18.0)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sub_col: Color = Color("#C8BFA8") if is_soon else _Theme.OCHRE
		_Theme.style_label(sub_lbl, 11, sub_col, false, 2, _Theme.INK, true)
		holder.add_child(sub_lbl)

		# Right-side action/rank stamp for active clarity
		var stamp := Label.new()
		stamp.text = Strings.t("mode.soon_short", "SOON") if is_soon else (str(def.get("tag", "")) if _state == MenuState.DIFFICULTY else "GO")
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stamp.position = Vector2(card_w - 118.0, 12.0)
		stamp.size = Vector2(86.0, 22.0)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(stamp, 11, _Theme.PAPER, false, 2, _Theme.INK, true)
		stamp.visible = is_soon
		holder.add_child(stamp)

		var idx: int = i
		holder.gui_input.connect(func(ev: InputEvent) -> void: _on_item_gui_input(ev, idx))

		_item_entries.append({
			"holder": holder,
			"base_pos": base_pos,
			"mat": skew_mat,
			"arrow": arrow,
			"title": title_lbl,
			"sub": sub_lbl,
			"shadow": shadow,
			"hover_col": hover_col,
			"is_soon": is_soon,
		})

	_apply_focus_visuals(false)

	if animate:
		if _list_tw != null and _list_tw.is_valid():
			_list_tw.kill()
		_list_holder.modulate.a = 0.0
		var orig_x: float = 28.0
		_list_holder.position.x = orig_x - 56.0
		_list_tw = create_tween().set_parallel(true)
		_list_tw.tween_property(_list_holder, "position:x", orig_x, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_list_tw.tween_property(_list_holder, "modulate:a", 1.0, 0.18)

func _on_item_gui_input(event: InputEvent, idx: int) -> void:
	if _leaving or _input_lock > 0.0 or _state == MenuState.COMING_SOON:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if _current_focus() == idx:
			_activate_index(idx)
		else:
			_change_focus(idx, true)

func _change_focus(idx: int, play_sfx: bool) -> void:
	var prev: int = _current_focus()
	_set_current_focus(idx)
	if _current_focus() == prev:
		return
	if play_sfx:
		_play(SFX_SELECT)
	_apply_focus_visuals(true)
	_rebuild_preview(true)

func _apply_focus_visuals(animate: bool) -> void:
	var active: int = _current_focus()
	for i in _item_entries.size():
		var e: Dictionary = _item_entries[i]
		var holder: Control = e["holder"]
		var mat: ShaderMaterial = e["mat"]
		var arrow: Label = e["arrow"]
		var title_lbl: Label = e["title"]
		var sub_lbl: Label = e["sub"]
		var shadow: ColorRect = e["shadow"]
		var base_pos: Vector2 = e["base_pos"]
		var is_active: bool = (i == active)
		var is_soon: bool = bool(e.get("is_soon", false))

		var target_pos: Vector2 = base_pos + Vector2(18.0 if is_active else 0.0, 0.0)
		var target_scale: Vector2 = Vector2(1.045, 1.045) if is_active else Vector2.ONE
		var target_p: float = 1.0 if is_active else 0.0
		var active_fg: Color = _Theme.INK if (is_active and _state == MenuState.DIFFICULTY and _current_items()[i].get("id") == "hard") else _Theme.PAPER
		var sub_fg: Color = (_Theme.INK if active_fg == _Theme.INK else _Theme.PAPER) if is_active else (Color("#C8BFA8") if is_soon else _Theme.OCHRE)

		arrow.visible = is_active
		title_lbl.add_theme_color_override("font_color", active_fg)
		if active_fg == _Theme.INK:
			title_lbl.add_theme_constant_override("outline_size", 0)
			sub_lbl.add_theme_constant_override("outline_size", 0)
		else:
			title_lbl.add_theme_constant_override("outline_size", 3)
			sub_lbl.add_theme_constant_override("outline_size", 2)
		sub_lbl.add_theme_color_override("font_color", sub_fg)
		shadow.color = _Theme.INK if not is_active else Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 1.0)
		shadow.position = Vector2(11.0, 8.0) if is_active else Vector2(6.0, 5.0)
		holder.z_index = 5 if is_active else 0

		if animate:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(holder, "position", target_pos, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(holder, "scale", target_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("hover_progress", v),
				float(mat.get_shader_parameter("hover_progress")), target_p, 0.14)
		else:
			holder.position = target_pos
			holder.scale = target_scale
			mat.set_shader_parameter("hover_progress", target_p)

# ---------------------------------------------------------------------------
# Activation & Multi-Level Back Stack
# ---------------------------------------------------------------------------

func _confirm_button_text(def: Dictionary) -> String:
	if bool(def.get("coming_soon", false)):
		return Strings.t("mode.btn_info", "INFO  ▸")
	if _state == MenuState.DIFFICULTY:
		return Strings.t("mode.btn_select_fmt", "SELECT %s  ▸", [str(def.get("title", "")).to_upper()])
	if _state == MenuState.BATTLE_SUB:
		return Strings.t("mode.btn_difficulty", "DIFFICULTY  ▸")
	if str(def.get("id", "")) == "battle":
		return Strings.t("mode.btn_battle", "BATTLE  ▸")
	return Strings.t("mode.btn_start", "START  ▸")

func _activate_index(idx: int) -> void:
	if _leaving or _input_lock > 0.0 or _state == MenuState.COMING_SOON:
		return
	var items: Array = _current_items()
	if idx < 0 or idx >= items.size():
		return
	var def: Dictionary = items[idx]
	var id: String = str(def.get("id", ""))

	match _state:
		MenuState.ROOT:
			match id:
				"story", "lan":
					_play(SFX_CONFIRM)
					_show_coming_soon(str(def.get("soon_title", "COMING SOON")), str(def.get("soon_desc", "")))
				"battle":
					_play(SFX_CONFIRM)
					_focus_sub = 0
					_enter_state(MenuState.BATTLE_SUB, true)
				"deathmatch":
					_leaving = true
					_input_lock = STATE_INPUT_LOCK
					_play(SFX_CONFIRM2)
					var cfg: Node = get_node_or_null("/root/GameConfig")
					if cfg != null:
						cfg.call("start_mode", "deathmatch")
						cfg.call("randomize_map")
					ScreenFx.transition_to_scene(LOAD_SCENE, 0.35, _Theme.INK)
				"training":
					_leaving = true
					_input_lock = STATE_INPUT_LOCK
					_play(SFX_CONFIRM)
					var cfg: Node = get_node_or_null("/root/GameConfig")
					if cfg != null:
						cfg.call("start_mode", "training")
					ScreenFx.transition_to_scene(SELECT_SCENE, 0.3, _Theme.INK)
		MenuState.BATTLE_SUB:
			_play(SFX_CONFIRM)
			_pending_battle_mode = id
			_focus_diff = 1
			_enter_state(MenuState.DIFFICULTY, true)
		MenuState.DIFFICULTY:
			_leaving = true
			_input_lock = STATE_INPUT_LOCK
			_play(SFX_CONFIRM2)
			var cfg: Node = get_node_or_null("/root/GameConfig")
			if cfg != null:
				cfg.call("start_mode", _pending_battle_mode)
				cfg.call("set_difficulty", id)
			ScreenFx.transition_to_scene(SELECT_SCENE, 0.3, _Theme.INK)

func _on_back_pressed() -> void:
	if _leaving or _input_lock > 0.0:
		return
	if _state == MenuState.COMING_SOON or _coming_soon_overlay != null:
		_close_coming_soon()
		return
	_play(SFX_CANCEL)
	match _state:
		MenuState.DIFFICULTY:
			_enter_state(MenuState.BATTLE_SUB, true)
		MenuState.BATTLE_SUB:
			_enter_state(MenuState.ROOT, true)
		_:
			_leaving = true
			_input_lock = STATE_INPUT_LOCK
			ScreenFx.transition_to_scene(START_SCENE, 0.28, _Theme.INK)

# ---------------------------------------------------------------------------
# Right Dynamic Preview Stage
# ---------------------------------------------------------------------------

func _rebuild_preview(animate: bool) -> void:
	if not is_instance_valid(_preview_content):
		return
	for c in _preview_content.get_children():
		c.queue_free()

	var sz: Vector2 = _preview_frame.size
	_preview_content.size = sz
	var items: Array = _current_items()
	var idx: int = _current_focus()
	if idx < 0 or idx >= items.size():
		return
	var def: Dictionary = items[idx]
	var id: String = str(def.get("id", ""))

	match _state:
		MenuState.ROOT:
			match id:
				"story":
					_preview_story(sz, str(def.get("badge", "")))
				"battle":
					_preview_battle_hub(sz, str(def.get("badge", "")))
				"deathmatch":
					_preview_deathmatch(sz, str(def.get("badge", "")))
				"training":
					_preview_training(sz, str(def.get("badge", "")))
				"lan":
					_preview_lan(sz, str(def.get("badge", "")))
		MenuState.BATTLE_SUB:
			match id:
				"1v1":
					_preview_1v1(sz, str(def.get("badge", "")))
				"3v3":
					_preview_3v3(sz, str(def.get("badge", "")))
				"4v4":
					_preview_4v4(sz, str(def.get("badge", "")))
		MenuState.DIFFICULTY:
			_preview_difficulty(sz, def)

	if animate:
		if _preview_tw != null and _preview_tw.is_valid():
			_preview_tw.kill()
		_preview_content.position = Vector2(46.0, 0.0)
		_preview_content.modulate.a = 0.35
		_preview_tw = create_tween().set_parallel(true)
		_preview_tw.tween_property(_preview_content, "position:x", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_preview_tw.tween_property(_preview_content, "modulate:a", 1.0, 0.16)

		if _flash_tw != null and _flash_tw.is_valid():
			_flash_tw.kill()
		var flash_col: Color = def.get("accent", _Theme.VERMILION) if _state == MenuState.DIFFICULTY else _Theme.PAPER
		_preview_flash.color = Color(flash_col.r, flash_col.g, flash_col.b, 0.62)
		_flash_tw = create_tween()
		_flash_tw.tween_property(_preview_flash, "color:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_preview_content.position = Vector2.ZERO
		_preview_content.modulate.a = 1.0
		_preview_flash.color.a = 0.0

func _portrait_tex(hero: String) -> Texture2D:
	return UiAtlas.texture("Select", "%s_half.png" % hero)

func _add_stage_bg(sz: Vector2, left_col: Color, right_col: Color, accent: Color, split_x := 0.5) -> void:
	var bg := ColorRect.new()
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("ink_color", left_col)
		mat.set_shader_parameter("charcoal_color", left_col.lightened(0.08))
		mat.set_shader_parameter("paper_color", right_col)
		mat.set_shader_parameter("accent_color", accent)
		mat.set_shader_parameter("viewport_size", sz)
		mat.set_shader_parameter("split_x", split_x)
		mat.set_shader_parameter("split_slope", -0.22)
		mat.set_shader_parameter("dot_spacing", 11.0)
		mat.set_shader_parameter("speedline_strength", 0.28)
		bg.material = mat
	else:
		bg.color = left_col
	_preview_content.add_child(bg)

func _add_hero_cutout(hero: String, rect: Rect2, flip_h := false,
		silhouette := false, sil_col := _Theme.INK, shadow_col := _Theme.INK) -> void:
	var tex: Texture2D = _portrait_tex(hero)
	if tex == null:
		return
	if not silhouette and shadow_col.a > 0.0:
		var sh := TextureRect.new()
		sh.texture = tex
		sh.position = rect.position + Vector2(8.0, 6.0)
		sh.size = rect.size
		sh.flip_h = flip_h
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sh.material = _Theme.make_silhouette_material(shadow_col)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_preview_content.add_child(sh)

	var tr := TextureRect.new()
	tr.texture = tex
	tr.position = rect.position
	tr.size = rect.size
	tr.flip_h = flip_h
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if silhouette:
		tr.material = _Theme.make_silhouette_material(sil_col)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(tr)

func _add_preview_ribbon(sz: Vector2, title_text: String, badge_text: String, accent := _Theme.VERMILION) -> void:
	# Bottom dark manga caption strip
	var strip_h: float = 92.0
	var strip := ColorRect.new()
	strip.color = _Theme.INK
	strip.position = Vector2(0.0, sz.y - strip_h)
	strip.size = Vector2(sz.x, strip_h)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(strip)

	var accent_line := ColorRect.new()
	accent_line.color = accent
	accent_line.position = Vector2(0.0, sz.y - strip_h)
	accent_line.size = Vector2(sz.x, 5.0)
	accent_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(accent_line)

	var ttl := Label.new()
	ttl.text = title_text
	ttl.position = Vector2(24.0, sz.y - strip_h + 12.0)
	ttl.size = Vector2(sz.x - 246.0, 40.0)
	ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(ttl, 30, _Theme.PAPER, true, 3, _Theme.INK)
	_preview_content.add_child(ttl)

	var sub := Label.new()
	sub.text = badge_text
	sub.position = Vector2(26.0, sz.y - strip_h + 54.0)
	sub.size = Vector2(sz.x - 248.0, 26.0)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sub, 13, _Theme.OCHRE, false, 0, _Theme.INK, true)
	_preview_content.add_child(sub)

	var items: Array = _current_items()
	var active_idx: int = _current_focus()
	var c_text: String = Strings.t("common.confirm", "CONFIRM  ▸")
	if active_idx >= 0 and active_idx < items.size():
		c_text = _confirm_button_text(items[active_idx])
	var confirm_bg: Color = accent if _state == MenuState.DIFFICULTY else _Theme.VERMILION
	var confirm_fg: Color = _Theme.INK if confirm_bg == COLOR_HARD else _Theme.PAPER
	var confirm_btn := _make_comic_button(c_text, Vector2(198.0, 48.0), confirm_bg, confirm_fg, _Theme.OCHRE, _Theme.INK, 16)
	confirm_btn.position = Vector2(sz.x - 218.0, sz.y - strip_h + 24.0)
	confirm_btn.z_index = 2
	confirm_btn.pressed.connect(func() -> void: _activate_index(_current_focus()))
	_preview_content.add_child(confirm_btn)

func _add_corner_stamp(text: String, pos: Vector2, bg: Color, fg: Color) -> void:
	var badge := _Theme.make_badge(text, bg, fg, _Theme.INK, 12, Vector2(4.0, 4.0))
	badge.position = pos
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(badge)

func _add_vs_emblem(center: Vector2, px_size := 64) -> void:
	var sq: float = float(px_size) * 1.48
	var sh := ColorRect.new()
	sh.color = _Theme.INK
	sh.size = Vector2(sq, sq)
	sh.pivot_offset = sh.size * 0.5
	sh.position = center - sh.size * 0.5 + Vector2(6.0, 6.0)
	sh.rotation_degrees = -14.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(sh)

	var box := ColorRect.new()
	box.color = _Theme.VERMILION
	box.size = Vector2(sq, sq)
	box.pivot_offset = box.size * 0.5
	box.position = center - box.size * 0.5
	box.rotation_degrees = -14.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(box)

	var inner := ColorRect.new()
	inner.color = _Theme.INK
	inner.size = Vector2(sq - 10.0, sq - 10.0)
	inner.position = Vector2(5.0, 5.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)

	var inner_red := ColorRect.new()
	inner_red.color = _Theme.VERMILION
	inner_red.size = Vector2(sq - 16.0, sq - 16.0)
	inner_red.position = Vector2(8.0, 8.0)
	inner_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner_red)

	var vs := Label.new()
	vs.text = "VS"
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs.size = Vector2(sq + 30.0, sq + 10.0)
	vs.position = center - vs.size * 0.5
	vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(vs, px_size, _Theme.PAPER, true, 6, _Theme.INK)
	_preview_content.add_child(vs)

func _add_slanted_strip(poly_pts: PackedVector2Array, fill_col: Color, hero: String,
		hero_rect: Rect2, flip_h := false, border_col := _Theme.INK) -> void:
	var clip := Polygon2D.new()
	clip.polygon = poly_pts
	clip.color = fill_col
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_preview_content.add_child(clip)

	var tex: Texture2D = _portrait_tex(hero)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = hero_rect.position
		tr.size = hero_rect.size
		tr.flip_h = flip_h
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(tr)

	var outline := Line2D.new()
	var closed := PackedVector2Array(poly_pts)
	closed.append(poly_pts[0])
	outline.points = closed
	outline.width = 4.0
	outline.default_color = border_col
	_preview_content.add_child(outline)

# --- Individual Preview Builders ---

func _preview_story(sz: Vector2, badge: String) -> void:
	_add_stage_bg(sz, _Theme.INK, _Theme.PAPER, _Theme.VERMILION, 0.52)
	var area_h: float = sz.y - 92.0
	# Akatsuki looming silhouettes on right
	_add_hero_cutout("Pain", Rect2(sz.x * 0.50, 20.0, sz.x * 0.44, area_h * 0.96), true, true, _Theme.VERMILION, Color.TRANSPARENT)
	_add_hero_cutout("Pain", Rect2(sz.x * 0.48, 12.0, sz.x * 0.44, area_h * 0.96), true, true, _Theme.INK, Color.TRANSPARENT)
	_add_hero_cutout("Itachi", Rect2(sz.x * 0.62, 56.0, sz.x * 0.36, area_h * 0.88), true, true, _Theme.CHARCOAL, Color.TRANSPARENT)
	# Team 7 foreground on left
	_add_hero_cutout("Kakashi", Rect2(14.0, 26.0, sz.x * 0.36, area_h * 0.90), false, false, _Theme.INK, _Theme.VERMILION)
	_add_hero_cutout("Sasuke", Rect2(sz.x * 0.22, 62.0, sz.x * 0.32, area_h * 0.84), false, false, _Theme.INK, _Theme.INK)
	_add_hero_cutout("Naruto", Rect2(sz.x * 0.08, 72.0, sz.x * 0.38, area_h * 0.88), false, false, _Theme.INK, _Theme.OCHRE)
	_add_corner_stamp(Strings.t("mode.coming_soon", "COMING SOON"), Vector2(22.0, 20.0), _Theme.OCHRE, _Theme.INK)
	_add_preview_ribbon(sz, Strings.t("mode.story.preview", "STORY MODE"), badge, _Theme.OCHRE)

func _preview_battle_hub(sz: Vector2, badge: String) -> void:
	_add_stage_bg(sz, _Theme.INK, _Theme.PAPER, _Theme.VERMILION, 0.49)
	var area_h: float = sz.y - 92.0
	var skew: float = 52.0
	_add_slanted_strip(
		PackedVector2Array([Vector2(0, 0), Vector2(sz.x * 0.54 + skew, 0), Vector2(sz.x * 0.46 - skew, area_h), Vector2(0, area_h)]),
		_Theme.PAPER, "Naruto", Rect2(-10.0, 12.0, sz.x * 0.54, area_h))
	_add_slanted_strip(
		PackedVector2Array([Vector2(sz.x * 0.54 + skew, 0), Vector2(sz.x, 0), Vector2(sz.x, area_h), Vector2(sz.x * 0.46 - skew, area_h)]),
		_Theme.CHARCOAL, "Pain", Rect2(sz.x * 0.44, 12.0, sz.x * 0.54, area_h), true)
	_add_hero_cutout("Kakashi", Rect2(sz.x * 0.02, area_h * 0.30, sz.x * 0.28, area_h * 0.72), false, false, _Theme.INK, _Theme.INK)
	_add_hero_cutout("Itachi", Rect2(sz.x * 0.70, area_h * 0.26, sz.x * 0.28, area_h * 0.74), true, false, _Theme.INK, _Theme.VERMILION)
	_add_vs_emblem(Vector2(sz.x * 0.50, area_h * 0.48), 54)
	_add_corner_stamp(Strings.t("mode.battle.stamp", "KONOHA  VS  AKATSUKI"), Vector2(20.0, 18.0), _Theme.INK, _Theme.PAPER)
	_add_preview_ribbon(sz, Strings.t("mode.battle.preview", "FREE BATTLE"), badge, _Theme.VERMILION)

func _preview_deathmatch(sz: Vector2, badge: String) -> void:
	_add_stage_bg(sz, Color("#3B0A0A"), Color("#8E1616"), _Theme.OCHRE, 0.52)
	var area_h: float = sz.y - 92.0
	_add_hero_cutout("Deidara", Rect2(sz.x * 0.02, 24.0, sz.x * 0.34, area_h * 0.90), false, false, _Theme.INK, _Theme.INK)
	_add_hero_cutout("Kisame", Rect2(sz.x * 0.64, 18.0, sz.x * 0.34, area_h * 0.92), true, false, _Theme.INK, _Theme.INK)
	_add_hero_cutout("Gaara", Rect2(sz.x * 0.18, 42.0, sz.x * 0.32, area_h * 0.86), false, false, _Theme.INK, _Theme.OCHRE)
	_add_hero_cutout("Tobi", Rect2(sz.x * 0.48, 40.0, sz.x * 0.32, area_h * 0.88), true, false, _Theme.INK, _Theme.VERMILION)
	_add_hero_cutout("Lee", Rect2(sz.x * 0.30, 56.0, sz.x * 0.40, area_h * 0.90), false, false, _Theme.INK, _Theme.INK)
	_add_corner_stamp(Strings.t("mode.deathmatch.stamp", "FIRST TO 15 KILLS"), Vector2(22.0, 20.0), _Theme.OCHRE, _Theme.INK)
	_add_preview_ribbon(sz, Strings.t("mode.deathmatch.title", "DEATHMATCH"), badge, _Theme.OCHRE)

func _preview_training(sz: Vector2, badge: String) -> void:
	var area_h: float = sz.y - 92.0
	var bg := ColorRect.new()
	bg.color = _Theme.CHARCOAL
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(bg)

	if ResourceLoader.exists(MAP_BG_TRAINING):
		var map_tr := TextureRect.new()
		map_tr.texture = load(MAP_BG_TRAINING) as Texture2D
		map_tr.position = Vector2(0.0, 0.0)
		map_tr.size = Vector2(sz.x, area_h)
		map_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		map_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		map_tr.modulate = Color(0.88, 0.85, 0.78, 1.0)
		map_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_preview_content.add_child(map_tr)

	# Ground ink wash for readability
	var wash := ColorRect.new()
	wash.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.25)
	wash.size = Vector2(sz.x, area_h)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(wash)

	_add_hero_cutout("Kakashi", Rect2(sz.x * 0.50, 32.0, sz.x * 0.44, area_h * 0.92), true, false, _Theme.INK, _Theme.INK)
	_add_hero_cutout("Naruto", Rect2(sz.x * 0.08, 44.0, sz.x * 0.44, area_h * 0.90), false, false, _Theme.INK, _Theme.OCHRE)
	_add_corner_stamp(Strings.t("mode.training.stamp", "TRAINING LAB"), Vector2(22.0, 20.0), _Theme.PAPER, _Theme.INK)
	_add_preview_ribbon(sz, Strings.t("mode.training.preview", "TRAINING MODE"), badge, _Theme.OCHRE)

func _preview_lan(sz: Vector2, badge: String) -> void:
	_add_stage_bg(sz, _Theme.CHARCOAL, _Theme.INK, _Theme.OCHRE, 0.50)
	var area_h: float = sz.y - 92.0
	var skew: float = 48.0
	_add_slanted_strip(
		PackedVector2Array([Vector2(18, 18), Vector2(sz.x * 0.48 + skew * 0.6, 18), Vector2(sz.x * 0.48 - skew * 0.6, area_h - 18), Vector2(18, area_h - 18)]),
		_Theme.VERMILION, "Naruto", Rect2(10.0, 24.0, sz.x * 0.44, area_h - 24.0))
	_add_slanted_strip(
		PackedVector2Array([Vector2(sz.x * 0.52 + skew * 0.6, 18), Vector2(sz.x - 18, 18), Vector2(sz.x - 18, area_h - 18), Vector2(sz.x * 0.52 - skew * 0.6, area_h - 18)]),
		_Theme.PAPER, "Sasuke", Rect2(sz.x * 0.50, 24.0, sz.x * 0.46, area_h - 24.0), true)

	# Lightning / signal bolt across center
	var bolt := Line2D.new()
	var cx: float = sz.x * 0.50
	var cy: float = area_h * 0.48
	bolt.points = PackedVector2Array([
		Vector2(cx - 22.0, 0.0),
		Vector2(cx + 16.0, cy - 72.0),
		Vector2(cx - 24.0, cy - 26.0),
		Vector2(cx + 22.0, cy + 28.0),
		Vector2(cx - 18.0, cy + 84.0),
		Vector2(cx + 14.0, area_h),
	])
	bolt.width = 10.0
	bolt.default_color = _Theme.OCHRE
	_preview_content.add_child(bolt)

	var bolt_core := Line2D.new()
	bolt_core.points = bolt.points
	bolt_core.width = 4.0
	bolt_core.default_color = _Theme.PAPER
	_preview_content.add_child(bolt_core)

	# Wi-Fi arc waves in center
	var badge_wifi := _Theme.make_badge(Strings.t("mode.lan.wifi", "LOCAL WI-FI  ⚡"), _Theme.INK, _Theme.OCHRE, _Theme.VERMILION, 14, Vector2(4.0, 4.0))
	badge_wifi.position = Vector2(cx - 86.0, cy - 20.0)
	badge_wifi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(badge_wifi)

	_add_corner_stamp(Strings.t("mode.coming_soon", "COMING SOON"), Vector2(22.0, 20.0), _Theme.OCHRE, _Theme.INK)
	_add_preview_ribbon(sz, Strings.t("mode.lan.title", "LAN MODE (WI-FI)"), badge, _Theme.OCHRE)

func _preview_1v1(sz: Vector2, badge: String) -> void:
	var area_h: float = sz.y - 92.0
	var skew: float = 64.0
	_add_stage_bg(sz, _Theme.INK, _Theme.PAPER, _Theme.VERMILION, 0.50)
	_add_slanted_strip(
		PackedVector2Array([Vector2(0, 0), Vector2(sz.x * 0.50 + skew, 0), Vector2(sz.x * 0.50 - skew, area_h), Vector2(0, area_h)]),
		_Theme.PAPER, "Naruto", Rect2(-18.0, 14.0, sz.x * 0.58, area_h))
	_add_slanted_strip(
		PackedVector2Array([Vector2(sz.x * 0.50 + skew, 0), Vector2(sz.x, 0), Vector2(sz.x, area_h), Vector2(sz.x * 0.50 - skew, area_h)]),
		_Theme.CHARCOAL, "Sasuke", Rect2(sz.x * 0.42, 14.0, sz.x * 0.58, area_h), true)
	_add_vs_emblem(Vector2(sz.x * 0.50, area_h * 0.48), 64)
	_add_corner_stamp(Strings.t("mode.1v1.tag", "RIVAL DUEL"), Vector2(22.0, 20.0), _Theme.VERMILION, _Theme.PAPER)
	_add_preview_ribbon(sz, Strings.t("mode.1v1.preview", "1 VS 1 DUEL"), badge, _Theme.VERMILION)

func _preview_3v3(sz: Vector2, badge: String) -> void:
	var area_h: float = sz.y - 92.0
	var bg := ColorRect.new()
	bg.color = _Theme.INK
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(bg)

	var heroes := ["Naruto", "Sasuke", "Kakashi"]
	var fills := [_Theme.VERMILION, _Theme.PAPER, _Theme.CHARCOAL]
	var strip_w: float = sz.x / 3.0
	var slant: float = 34.0
	for i in 3:
		var x0: float = i * strip_w
		var x1: float = (i + 1) * strip_w
		var pts := PackedVector2Array([
			Vector2(x0 + (slant * 0.5 if i > 0 else 0.0), 0.0),
			Vector2(x1 + (slant * 0.5 if i < 2 else 0.0), 0.0),
			Vector2(x1 - (slant * 0.5 if i < 2 else 0.0), area_h),
			Vector2(x0 - (slant * 0.5 if i > 0 else 0.0), area_h),
		])
		_add_slanted_strip(pts, fills[i], heroes[i], Rect2(x0 - 20.0, 12.0, strip_w + 40.0, area_h))
	_add_corner_stamp(Strings.t("mode.3v3.tag", "SHINOBI SQUAD"), Vector2(22.0, 20.0), _Theme.OCHRE, _Theme.INK)
	_add_preview_ribbon(sz, Strings.t("mode.3v3.preview", "3 VS 3 TEAM BATTLE"), badge, _Theme.VERMILION)

func _preview_4v4(sz: Vector2, badge: String) -> void:
	var area_h: float = sz.y - 92.0
	var bg := ColorRect.new()
	bg.color = _Theme.INK
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(bg)

	var heroes := ["Naruto", "Sasuke", "Kakashi", "Minato"]
	var fills := [_Theme.VERMILION, _Theme.PAPER, _Theme.CHARCOAL, _Theme.OCHRE]
	var strip_w: float = sz.x / 4.0
	var slant: float = 26.0
	for i in 4:
		var x0: float = i * strip_w
		var x1: float = (i + 1) * strip_w
		var pts := PackedVector2Array([
			Vector2(x0 + (slant * 0.5 if i > 0 else 0.0), 0.0),
			Vector2(x1 + (slant * 0.5 if i < 3 else 0.0), 0.0),
			Vector2(x1 - (slant * 0.5 if i < 3 else 0.0), area_h),
			Vector2(x0 - (slant * 0.5 if i > 0 else 0.0), area_h),
		])
		_add_slanted_strip(pts, fills[i], heroes[i], Rect2(x0 - 24.0, 10.0, strip_w + 48.0, area_h))
	_add_corner_stamp(Strings.t("mode.4v4.tag", "GREAT NINJA WAR"), Vector2(22.0, 20.0), _Theme.VERMILION, _Theme.PAPER)
	_add_preview_ribbon(sz, Strings.t("mode.4v4.preview", "4 VS 4 ARENA WAR"), badge, _Theme.OCHRE)

func _preview_difficulty(sz: Vector2, def: Dictionary) -> void:
	var accent: Color = def.get("accent", _Theme.VERMILION)
	var rank_name: String = str(def.get("tag", "CHUNIN"))
	var diff_title: String = str(def.get("title", "NORMAL"))
	var coin_bonus: String = str(def.get("coin", "1.0x COINS"))
	var blurb: String = str(def.get("blurb", ""))
	var hero: String = str(def.get("hero", "Kakashi"))
	var stats: Array = def.get("stats", [0.5, 0.5, 0.5, 0.5])

	_add_stage_bg(sz, _Theme.INK, _Theme.CHARCOAL, accent, 0.56)
	var area_h: float = sz.y - 92.0

	# Right-side character portrait
	_add_hero_cutout(hero, Rect2(sz.x * 0.44, 18.0, sz.x * 0.54, area_h * 0.96), true, false, _Theme.INK, accent)

	# Huge rank watermark / dossier header
	var rank_lbl := Label.new()
	rank_lbl.text = rank_name
	rank_lbl.position = Vector2(26.0, 22.0)
	rank_lbl.size = Vector2(sz.x * 0.56, 78.0)
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(rank_lbl, 62, accent, true, 5, _Theme.INK)
	_preview_content.add_child(rank_lbl)

	var coin_fg: Color = _Theme.INK if accent == COLOR_HARD else _Theme.PAPER
	var coin_badge := _Theme.make_badge(Strings.t("mode.reward_fmt", "REWARD: %s", [coin_bonus]), accent, coin_fg, _Theme.INK, 14, Vector2(4.0, 4.0))
	coin_badge.position = Vector2(28.0, 102.0)
	coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_content.add_child(coin_badge)

	# 4 tactical AI rating bars
	var bar_names := [
		Strings.t("mode.stat_reaction", "AI REACTION"),
		Strings.t("mode.stat_tactics", "TACTICS"),
		Strings.t("mode.stat_enemy", "ENEMY STATS"),
		Strings.t("mode.stat_coin", "COIN BONUS"),
	]
	var bar_y: float = 166.0
	var bar_w: float = sz.x * 0.42
	for i in 4:
		var lbl := Label.new()
		lbl.text = bar_names[i]
		lbl.position = Vector2(28.0, bar_y + i * 44.0)
		lbl.size = Vector2(bar_w, 18.0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(lbl, 11, _Theme.PAPER, false, 0, _Theme.INK, true)
		_preview_content.add_child(lbl)

		var track := ColorRect.new()
		track.color = _Theme.INK
		track.position = Vector2(28.0, bar_y + 18.0 + i * 44.0)
		track.size = Vector2(bar_w, 16.0)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_preview_content.add_child(track)

		var fill := ColorRect.new()
		fill.color = accent
		fill.position = Vector2(3.0, 3.0)
		fill.size = Vector2(maxf(8.0, (bar_w - 6.0) * float(stats[i])), 10.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)

	# AI intelligence summary box
	var desc_box := Panel.new()
	desc_box.position = Vector2(28.0, bar_y + 190.0)
	desc_box.size = Vector2(sz.x * 0.50, maxf(68.0, area_h - (bar_y + 206.0)))
	desc_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 3, accent, Vector2(5.0, 5.0)))
	_preview_content.add_child(desc_box)

	var desc_lbl := Label.new()
	desc_lbl.text = blurb
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.position = Vector2(14.0, 10.0)
	desc_lbl.size = desc_box.size - Vector2(28.0, 20.0)
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(desc_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
	desc_box.add_child(desc_lbl)

	_add_preview_ribbon(sz, "%s  •  %s" % [diff_title, rank_name], coin_bonus, accent)

# ---------------------------------------------------------------------------
# Coming Soon Manga Modal
# ---------------------------------------------------------------------------

func _show_coming_soon(title_text: String, desc_text: String) -> void:
	if _coming_soon_overlay != null:
		return
	_state = MenuState.COMING_SOON
	_input_lock = STATE_INPUT_LOCK
	var vp: Vector2 = _vp()
	_coming_soon_overlay = Control.new()
	_coming_soon_overlay.name = "ComingSoonModal"
	_coming_soon_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_coming_soon_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_coming_soon_overlay)

	var scrim := ColorRect.new()
	scrim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.84)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(func(ev: InputEvent) -> void:
		if _input_lock <= 0.0 and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_close_coming_soon())
	_coming_soon_overlay.add_child(scrim)

	var pw: float = minf(560.0, vp.x - 48.0)
	var ph: float = 264.0
	var box := Panel.new()
	box.size = Vector2(pw, ph)
	box.position = (vp - box.size) * 0.5
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(9.0, 9.0)))
	_coming_soon_overlay.add_child(box)

	var header := ColorRect.new()
	header.color = _Theme.VERMILION
	header.position = Vector2(4.0, 4.0)
	header.size = Vector2(pw - 8.0, 36.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(header)

	var tag_lbl := Label.new()
	tag_lbl.text = Strings.t("mode.under_dev", "UNDER DEVELOPMENT")
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_lbl.size = header.size
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(tag_lbl, 13, _Theme.PAPER, false, 0, _Theme.INK, true)
	header.add_child(tag_lbl)

	var ttl := Label.new()
	ttl.text = title_text
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.position = Vector2(20.0, 56.0)
	ttl.size = Vector2(pw - 40.0, 46.0)
	ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(ttl, 26, _Theme.INK, true, 0, _Theme.INK)
	box.add_child(ttl)

	var desc := Label.new()
	desc.text = desc_text
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(36.0, 112.0)
	desc.size = Vector2(pw - 72.0, 62.0)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(desc, 16, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	box.add_child(desc)

	var ok_btn := _make_comic_button(Strings.t("mode.ok_back", "OK / BACK"), Vector2(200.0, 48.0), _Theme.INK, _Theme.PAPER, _Theme.VERMILION, _Theme.PAPER, 16)
	ok_btn.position = Vector2((pw - 200.0) * 0.5, ph - 72.0)
	ok_btn.pressed.connect(_close_coming_soon)
	box.add_child(ok_btn)

	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.86, 0.86)
	var tw := create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close_coming_soon() -> void:
	if _input_lock > 0.0:
		return
	_play(SFX_CANCEL)
	if _coming_soon_overlay != null and is_instance_valid(_coming_soon_overlay):
		_coming_soon_overlay.queue_free()
	_coming_soon_overlay = null
	_state = MenuState.ROOT
	_input_lock = STATE_INPUT_LOCK

# ---------------------------------------------------------------------------
# Keyboard, Mouse Wheel, & Touch Swipe Input
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _leaving or _input_lock > 0.0 or _state == MenuState.COMING_SOON:
		return
	if event is InputEventMouseButton and event.pressed and _wheel_cd <= 0.0:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_wheel_cd = 0.08
			_change_focus(_current_focus() - 1, true)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_wheel_cd = 0.08
			_change_focus(_current_focus() + 1, true)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_active = true
			_touch_start_y = event.position.y
			_touch_accum_y = 0.0
		else:
			_touch_active = false
	elif event is InputEventScreenDrag and _touch_active:
		_touch_accum_y += event.position.y - _touch_start_y
		_touch_start_y = event.position.y
		if _touch_accum_y <= -48.0:
			_touch_accum_y = 0.0
			_change_focus(_current_focus() + 1, true)
		elif _touch_accum_y >= 48.0:
			_touch_accum_y = 0.0
			_change_focus(_current_focus() - 1, true)

func _unhandled_input(event: InputEvent) -> void:
	if _leaving or _input_lock > 0.0:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
		return
	if _state == MenuState.COMING_SOON:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
				get_viewport().set_input_as_handled()
				_close_coming_soon()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				get_viewport().set_input_as_handled()
				_change_focus(_current_focus() - 1, true)
			KEY_DOWN, KEY_S:
				get_viewport().set_input_as_handled()
				_change_focus(_current_focus() + 1, true)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()
				_activate_index(_current_focus())

# ---------------------------------------------------------------------------
# Audio Helpers
# ---------------------------------------------------------------------------

func _ensure_menu_bgm() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", BGM_MENU)

func _play(path: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path, vol_db, pitch)
