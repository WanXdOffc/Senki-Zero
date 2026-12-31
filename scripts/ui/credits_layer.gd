extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const MUSIC := "res://assets/audio/Music/credits_music.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"
const BASE_SCROLL_SPEED := 58.0
const FAST_MULT := 3.0
const END_HOLD_SECONDS := 2.4

func _credits_sections() -> Array:
	return [
		{
			"heading": Strings.t("credits.sec_lead", "LEAD DEVELOPER & REMAKE MAINTAINER"),
			"entries": [
				{"name": "WanXdOffc", "role": Strings.t("credits.role_wan", "Refactored Architecture, Modern UI/UX, Training Mode,\nAI Difficulty System, & Upcoming Story Mode")},
			],
		},
		{
			"heading": Strings.t("credits.sec_orig", "ORIGINAL GAME CREATORS"),
			"entries": [
				{"name": "Zakume", "role": Strings.t("credits.role_zakume", "Original Creator of Naruto Senki (Cocos2d-x)")},
				{"name": "RE (Real-RE)", "role": Strings.t("credits.role_re", "Unofficial Engine Additions & Naruto Senki V2 Enhancements")},
			],
		},
		{
			"heading": Strings.t("credits.sec_port", "GODOT PORT & PREVIOUS CONTRIBUTORS"),
			"entries": [
				{"name": "Cy", "role": Strings.t("credits.role_cy", "Original Godot 4.7 Port (Cysenki / Naruto Senki — Godot 4 Port)\n& Cocos2d-x Asset Conversion Pipeline")},
			],
		},
		{
			"heading": Strings.t("credits.sec_tools", "PLUGINS & TOOLS"),
			"entries": [
				{"name": "Roland Helmerichs", "role": Strings.t("credits.role_yati", "YATI (v1.7.1) — Tiled (.tmx) Map Importer Plugin for Godot")},
				{"name": "Godot Engine 4.7", "role": Strings.t("credits.role_godot", "Open-Source Cross-Platform Game Engine")},
			],
		},
	]

var _root: Control
var _scroll_clip: Control
var _reel: VBoxContainer
var _speed_badge_lbl: Label
var _thank_lbl: Label
var _scroll_y: float = 0.0
var _reel_height: float = 900.0
var _hold_mouse: bool = false
var _hold_touch: bool = false
var _hold_space: bool = false
var _end_hold_t: float = 0.0
var _holding_end: bool = false
var _returning: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", MUSIC)
	_build()
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)
	get_viewport().size_changed.connect(_build)

func _on_language_changed(_lang: String) -> void:
	_build()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var vp: Vector2 = _vp()

	_root = Control.new()
	_root.name = "CreditsRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)

	# Dark Sumi Ink halftone backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 1.35)
		mat.set_shader_parameter("dot_spacing", 14.0)
		mat.set_shader_parameter("speedline_strength", 0.14)
		mat.set_shader_parameter("time_scale", 0.22)
		bg.material = mat
	else:
		bg.color = _Theme.INK
	_root.add_child(bg)

	# Subtle rising ink/vermilion shard atmosphere
	var shard_img := Image.create(10, 4, false, Image.FORMAT_RGBA8)
	shard_img.fill(Color.WHITE)
	var shard_tex := ImageTexture.create_from_image(shard_img)
	var shards := CPUParticles2D.new()
	shards.texture = shard_tex
	shards.amount = 22
	shards.lifetime = 6.0
	shards.preprocess = 3.0
	shards.position = Vector2(vp.x * 0.5, vp.y * 0.5)
	shards.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	shards.emission_rect_extents = vp * 0.55
	shards.direction = Vector2(0.0, -1.0)
	shards.spread = 14.0
	shards.gravity = Vector2.ZERO
	shards.initial_velocity_min = 32.0
	shards.initial_velocity_max = 75.0
	shards.angular_velocity_min = -45.0
	shards.angular_velocity_max = 45.0
	shards.scale_amount_min = 0.6
	shards.scale_amount_max = 1.4
	shards.color = Color(_Theme.VERMILION.r, _Theme.VERMILION.g, _Theme.VERMILION.b, 0.45)
	_root.add_child(shards)

	# Crisp vertical vermilion & ochre comic rails on left/right edges
	_add_rail(22.0, 6.0, _Theme.VERMILION, vp.y)
	_add_rail(32.0, 2.0, _Theme.OCHRE, vp.y)
	_add_rail(vp.x - 28.0, 6.0, _Theme.VERMILION, vp.y)
	_add_rail(vp.x - 34.0, 2.0, _Theme.OCHRE, vp.y)

	# Clipped scrolling viewport
	var top_mask_h: float = 88.0
	var bot_mask_h: float = 64.0
	_scroll_clip = Control.new()
	_scroll_clip.name = "ScrollClip"
	_scroll_clip.position = Vector2(60.0, top_mask_h)
	_scroll_clip.size = Vector2(vp.x - 120.0, vp.y - top_mask_h - bot_mask_h)
	_scroll_clip.clip_contents = true
	_scroll_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_scroll_clip)

	_build_reel(_scroll_clip.size.x)

	# Crisp top & bottom ink header/footer bars
	var top_bar := ColorRect.new()
	top_bar.color = _Theme.INK
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(vp.x, top_mask_h)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bar)

	var top_line := ColorRect.new()
	top_line.color = _Theme.VERMILION
	top_line.position = Vector2(0.0, top_mask_h - 3.0)
	top_line.size = Vector2(vp.x, 3.0)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_line)

	var hdr := Label.new()
	hdr.text = Strings.t("credits.header", "CREDITS")
	_Theme.style_label(hdr, 34, _Theme.PAPER, true, 5, _Theme.VERMILION)
	hdr.size = Vector2(vp.x, top_mask_h - 4.0)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hdr)

	var bot_bar := ColorRect.new()
	bot_bar.color = _Theme.INK
	bot_bar.position = Vector2(0.0, vp.y - bot_mask_h)
	bot_bar.size = Vector2(vp.x, bot_mask_h)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_bar)

	var bot_line := ColorRect.new()
	bot_line.color = _Theme.VERMILION
	bot_line.position = Vector2(0.0, vp.y - bot_mask_h)
	bot_line.size = Vector2(vp.x, 3.0)
	bot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_line)

	# Comic BACK button (top-left)
	var back_btn := Button.new()
	back_btn.name = "BackBtn"
	back_btn.text = Strings.t("common.back", "◂  BACK")
	back_btn.clip_text = true
	back_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.size = Vector2(138.0, 44.0)
	back_btn.position = Vector2(46.0, 22.0)
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	back_btn.add_theme_font_size_override("font_size", 15)
	back_btn.add_theme_color_override("font_color", _Theme.INK)
	back_btn.add_theme_color_override("font_hover_color", _Theme.PAPER)
	back_btn.add_theme_color_override("font_pressed_color", _Theme.PAPER)
	back_btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.PAPER, _Theme.INK, 3, _Theme.VERMILION, Vector2(4.0, 4.0)))
	back_btn.add_theme_stylebox_override("hover", _Theme.make_box(_Theme.VERMILION, _Theme.PAPER, 3, _Theme.INK, Vector2(4.0, 4.0)))
	back_btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.CHARCOAL, _Theme.OCHRE, 3, _Theme.VERMILION, Vector2(2.0, 2.0)))
	back_btn.pressed.connect(_on_return)
	_root.add_child(back_btn)

	# Bottom-right speed indicator badge
	var speed_badge := _Theme.make_badge(Strings.t("credits.speed_idle", "HOLD CLICK / SPACE : 3X SPEED"), _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, 11, Vector2(3.0, 3.0))
	speed_badge.position = Vector2(vp.x - 300.0, vp.y - 48.0)
	speed_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(speed_badge)
	_speed_badge_lbl = speed_badge.find_child("Text", true, false) as Label

	# Reset scroll to start just below the bottom of the clip container
	_reset_reel_position()

func _add_rail(x: float, w: float, col: Color, h: float) -> void:
	var r := ColorRect.new()
	r.color = col
	r.position = Vector2(x, 0.0)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)

func _build_reel(clip_w: float) -> void:
	_reel = VBoxContainer.new()
	_reel.name = "CreditsReel"
	_reel.custom_minimum_size = Vector2(clip_w, 0.0)
	_reel.size = Vector2(clip_w, 0.0)
	_reel.add_theme_constant_override("separation", 18)
	_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_clip.add_child(_reel)

	# Opening Title Card
	var main_title := Label.new()
	main_title.text = "NARUTO SENKI"
	_Theme.style_label(main_title, 72, _Theme.PAPER, true, 8, _Theme.VERMILION)
	main_title.add_theme_font_override("font", _Theme.display_font())
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(main_title)

	var sub := Label.new()
	sub.text = Strings.t("credits.sub", "SHINOBI BATTLE ARENA  //  STAFF & CREDITS")
	_Theme.style_label(sub, 14, _Theme.OCHRE, false, 2, _Theme.INK, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(sub)

	_add_spacer(34.0)

	# Credit sections
	for sec in _credits_sections():
		_add_section_header(str(sec["heading"]))
		for entry in sec["entries"]:
			_add_credit_entry(str(entry["name"]), str(entry["role"]))
		_add_spacer(28.0)

	# Disclaimer Box
	_add_section_header(Strings.t("credits.sec_disclaimer", "DISCLAIMER"))
	var disc_wrap := CenterContainer.new()
	disc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(disc_wrap)

	var disc_panel := PanelContainer.new()
	disc_panel.custom_minimum_size = Vector2(minf(780.0, clip_w - 60.0), 0.0)
	var disc_sb := _Theme.make_box(_Theme.CHARCOAL, _Theme.VERMILION, 3, _Theme.INK, Vector2(6.0, 6.0))
	disc_sb.content_margin_left = 26.0
	disc_sb.content_margin_right = 26.0
	disc_sb.content_margin_top = 18.0
	disc_sb.content_margin_bottom = 18.0
	disc_panel.add_theme_stylebox_override("panel", disc_sb)
	disc_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc_wrap.add_child(disc_panel)

	var disc_lbl := Label.new()
	disc_lbl.text = Strings.t("credits.disclaimer", "Naruto Senki is an individual, independent fan game made using resources strictly for non-commercial, educational, and entertainment purposes. All characters, images, music, and designs belong to their respective owners — Bandai Namco and Masashi Kishimoto. Unofficial engine additions are credited to Zakume and RE (Real-RE). No copyright infringement is intended.")
	_Theme.style_label(disc_lbl, 15, _Theme.PAPER, false, 0, _Theme.INK, false)
	disc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	disc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc_panel.add_child(disc_lbl)

	_add_spacer(64.0)

	# Closing Banner
	_thank_lbl = Label.new()
	_thank_lbl.text = Strings.t("credits.thanks", "THANK YOU FOR PLAYING")
	_Theme.style_label(_thank_lbl, 52, _Theme.OCHRE, true, 8, _Theme.INK)
	_thank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(_thank_lbl)

	_add_spacer(40.0)

	# Compute height after layout
	_reel.call_deferred("reset_size")
	call_deferred("_cache_reel_height")

func _cache_reel_height() -> void:
	if is_instance_valid(_reel):
		_reel_height = maxf(600.0, _reel.get_combined_minimum_size().y)

func _reset_reel_position() -> void:
	_holding_end = false
	_end_hold_t = 0.0
	if is_instance_valid(_scroll_clip):
		_scroll_y = _scroll_clip.size.y + 24.0
	else:
		_scroll_y = 600.0
	if is_instance_valid(_reel):
		_reel.position = Vector2(0.0, _scroll_y)

func _add_section_header(text: String) -> void:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(wrap)

	var badge := _Theme.make_badge(text, _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, 16, Vector2(5.0, 5.0))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(badge)

func _add_credit_entry(person: String, role: String) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(col)

	var name_lbl := Label.new()
	name_lbl.text = person
	_Theme.style_label(name_lbl, 34, _Theme.PAPER, false, 4, _Theme.INK, true)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = role
	_Theme.style_label(role_lbl, 15, _Theme.PAPER.darkened(0.10), false, 0, _Theme.INK, false)
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(role_lbl)

func _add_spacer(h: float) -> void:
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0.0, h)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel.add_child(sp)

func _is_fast() -> bool:
	return _hold_mouse or _hold_touch or _hold_space

func _process(delta: float) -> void:
	if not is_instance_valid(_reel) or not is_instance_valid(_scroll_clip):
		return
	var fast: bool = _is_fast()
	if is_instance_valid(_speed_badge_lbl):
		var want_txt: String = Strings.t("credits.speed_fast", "FAST FORWARD 3X  ▸▸") if fast else Strings.t("credits.speed_idle", "HOLD CLICK / SPACE : 3X SPEED")
		if _speed_badge_lbl.text != want_txt:
			_speed_badge_lbl.text = want_txt
			_speed_badge_lbl.add_theme_color_override("font_color", _Theme.OCHRE if fast else _Theme.PAPER)

	_reel_height = maxf(_reel_height, _reel.get_combined_minimum_size().y)

	if _holding_end:
		_end_hold_t -= delta * (FAST_MULT if fast else 1.0)
		if _end_hold_t <= 0.0:
			_reset_reel_position()
		return

	var speed: float = BASE_SCROLL_SPEED * (FAST_MULT if fast else 1.0)
	_scroll_y -= speed * delta
	_reel.position.y = _scroll_y

	# Pause cleanly once "THANK YOU FOR PLAYING" reaches center of the clip viewport
	var thank_center_y: float = _scroll_y + _reel_height - 96.0
	var target_center_y: float = _scroll_clip.size.y * 0.5
	if thank_center_y <= target_center_y:
		_holding_end = true
		_end_hold_t = END_HOLD_SECONDS

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_hold_mouse = true
		else:
			_hold_mouse = false
	elif event is InputEventScreenTouch:
		_hold_touch = event.pressed
	elif event is InputEventKey:
		if event.keycode == KEY_SPACE:
			_hold_space = event.pressed
		elif event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.is_action_pressed("pause")):
			get_viewport().set_input_as_handled()
			_on_return()

func _on_return() -> void:
	if _returning:
		return
	_returning = true
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", SFX_CANCEL)
	ScreenFx.transition_to_scene("res://scenes/start_menu.tscn", 0.55, _Theme.INK)
