extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const START_SCENE := "res://scenes/start_menu.tscn"
const MENU_MUSIC := "res://assets/audio/Music/menu_music.ogg"
const SFX_SELECT := "res://assets/audio/Menu/select.ogg"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CHANGE := "res://assets/audio/Menu/chang_btn.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

const HEADER_H := 68.0

enum TabId { SOUND, CONTROL, GRAPHICS, LANGUAGE }

func _tab_defs() -> Array:
	return [
		{"id": TabId.SOUND, "title": Strings.t("settings.tab.sound", "SOUND"), "sub": Strings.t("settings.tab.sound_sub", "AUDIO & VOICE")},
		{"id": TabId.CONTROL, "title": Strings.t("settings.tab.control", "CONTROL"), "sub": Strings.t("settings.tab.control_sub", "HUD & KEYBOARD")},
		{"id": TabId.GRAPHICS, "title": Strings.t("settings.tab.graphics", "GRAPHICS"), "sub": Strings.t("settings.tab.graphics_sub", "PRESET & FPS")},
		{"id": TabId.LANGUAGE, "title": Strings.t("settings.tab.language", "LANGUAGE"), "sub": Strings.t("settings.tab.language_sub", "EN • ID • 中文")},
	]

func _lang_defs() -> Array:
	return [
		{"code": "en", "title": "ENGLISH", "native": "English", "desc": Strings.t("settings.lang.en_desc", "Default international interface.")},
		{"code": "id", "title": "BAHASA INDONESIA", "native": "Indonesia", "desc": Strings.t("settings.lang.id_desc", "Bahasa Indonesia interface across menus, HUD, shop, and battle banners.")},
		{"code": "zh", "title": "中文 (CHINESE)", "native": "简体中文", "desc": Strings.t("settings.lang.zh_desc", "Simplified Chinese interface with automatic CJK font support.")},
	]

var _root: Control = null
var _content_box: Control = null
var _tab_entries: Array = []
var _active_tab: int = TabId.SOUND
var _editor_open: bool = false
var _confirm_overlay: Control = null
var _leaving: bool = false

# Live preview nodes in Control tab
var _preview_atk: TextureRect = null
var _preview_sk: TextureRect = null
var _content_tw: Tween = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", MENU_MUSIC)
	_root = Control.new()
	_root.name = "SettingsRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)
	get_viewport().size_changed.connect(_build)
	_build()

func _on_language_changed(_lang: String) -> void:
	_build()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _get_setting(key: String, fallback: Variant) -> Variant:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		return save.call("get_setting", key, fallback)
	return fallback

func _set_setting(key: String, value: Variant) -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", key, value)

func _build() -> void:
	_tab_entries.clear()
	_confirm_overlay = null
	_preview_atk = null
	_preview_sk = null
	for c in _root.get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	_build_bg(vp)
	_build_header(vp)

	var side_w: float = clampf(vp.x * 0.25, 250.0, 320.0)
	var top_y: float = HEADER_H + 24.0
	var area_h: float = vp.y - top_y - 28.0
	_build_sidebar(Rect2(28.0, top_y, side_w, area_h))

	var content_x: float = 28.0 + side_w + 34.0
	var content_w: float = vp.x - content_x - 32.0
	var frame := Panel.new()
	frame.position = Vector2(content_x, top_y)
	frame.size = Vector2(content_w, area_h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(7.0, 7.0)))
	_root.add_child(frame)

	_content_box = Control.new()
	_content_box.name = "TabContent"
	_content_box.position = Vector2(4.0, 4.0)
	_content_box.size = frame.size - Vector2(8.0, 8.0)
	_content_box.clip_contents = true
	_content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_content_box)

	_refresh_tabs(false)
	_rebuild_tab_content(false)

func _build_bg(vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 0.275)
		mat.set_shader_parameter("split_slope", -0.09)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.16)
		bg.material = mat
	else:
		bg.color = _Theme.CHARCOAL
	_root.add_child(bg)

func _build_header(vp: Vector2) -> void:
	var bar := ColorRect.new()
	bar.color = _Theme.INK
	bar.size = Vector2(vp.x, HEADER_H)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)

	var line := ColorRect.new()
	line.color = _Theme.VERMILION
	line.position = Vector2(0.0, HEADER_H - 4.0)
	line.size = Vector2(vp.x, 4.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(line)

	var back_btn := _make_comic_button(Strings.t("common.back", "◂  BACK"), Vector2(124.0, 42.0), _Theme.PAPER, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 14)
	back_btn.position = Vector2(24.0, 12.0)
	back_btn.pressed.connect(_on_back)
	_root.add_child(back_btn)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("settings.header", "SETTINGS")
	title_lbl.position = Vector2(168.0, 10.0)
	title_lbl.size = Vector2(360.0, 46.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 34, _Theme.PAPER, true, 4, _Theme.INK)
	title_lbl.add_theme_color_override("font_shadow_color", _Theme.VERMILION)
	title_lbl.add_theme_constant_override("shadow_offset_x", 3)
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_root.add_child(title_lbl)

	var ver_badge := _Theme.make_badge(Strings.t("settings.build_fmt", "BUILD %s", [GameData.VERSION_CODE]), _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, 12, Vector2(3.0, 3.0))
	ver_badge.position = Vector2(vp.x - 180.0, 17.0)
	ver_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(ver_badge)

func _build_sidebar(area: Rect2) -> void:
	var btn_h: float = 78.0
	var gap: float = 16.0
	var tabs: Array = _tab_defs()
	for i in tabs.size():
		var def: Dictionary = tabs[i]
		var tab_id: int = int(def["id"])
		var base_pos := Vector2(area.position.x, area.position.y + i * (btn_h + gap))

		var holder := Control.new()
		holder.position = base_pos
		holder.size = Vector2(area.size.x - 12.0, btn_h)
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_root.add_child(holder)

		var shadow := ColorRect.new()
		shadow.color = _Theme.INK
		shadow.position = Vector2(7.0, 6.0)
		shadow.size = Vector2(holder.size.x - 14.0, btn_h)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(shadow)

		var panel := ColorRect.new()
		panel.size = holder.size
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat: ShaderMaterial = _Theme.make_skew_material(
			_Theme.CHARCOAL, _Theme.VERMILION, _Theme.INK, _Theme.OCHRE, holder.size, 16.0, 3.0, 9.0)
		panel.material = mat
		holder.add_child(panel)

		var arrow := Label.new()
		arrow.text = "▸"
		arrow.position = Vector2(20.0, 18.0)
		arrow.size = Vector2(24.0, 38.0)
		arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(arrow, 20, _Theme.PAPER, false, 2, _Theme.INK, true)
		holder.add_child(arrow)

		var title_lbl := Label.new()
		title_lbl.text = str(def["title"])
		title_lbl.position = Vector2(42.0, 12.0)
		title_lbl.size = Vector2(holder.size.x - 62.0, 34.0)
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(title_lbl, 22, _Theme.PAPER, true, 2, _Theme.INK)
		holder.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = str(def["sub"])
		sub_lbl.position = Vector2(44.0, 46.0)
		sub_lbl.size = Vector2(holder.size.x - 66.0, 18.0)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(sub_lbl, 11, _Theme.OCHRE, false, 0, _Theme.INK, true)
		holder.add_child(sub_lbl)

		holder.gui_input.connect(func(ev: InputEvent) -> void:
			if _leaving or _editor_open or _confirm_overlay != null:
				return
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				if _active_tab != tab_id:
					_active_tab = tab_id
					_play(SFX_SELECT)
					_refresh_tabs(true)
					_rebuild_tab_content(true))

		_tab_entries.append({
			"id": tab_id,
			"holder": holder,
			"base_pos": base_pos,
			"mat": mat,
			"arrow": arrow,
			"sub": sub_lbl,
		})

func _refresh_tabs(animate: bool) -> void:
	for e in _tab_entries:
		var is_active: bool = (int(e["id"]) == _active_tab)
		var holder: Control = e["holder"]
		var mat: ShaderMaterial = e["mat"]
		var base_pos: Vector2 = e["base_pos"]
		var target_pos: Vector2 = base_pos + Vector2(14.0 if is_active else 0.0, 0.0)
		(e["arrow"] as Label).visible = is_active
		(e["sub"] as Label).add_theme_color_override("font_color", _Theme.PAPER if is_active else _Theme.OCHRE)

		if animate:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(holder, "position", target_pos, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("hover_progress", v),
				float(mat.get_shader_parameter("hover_progress")), 1.0 if is_active else 0.0, 0.14)
		else:
			holder.position = target_pos
			mat.set_shader_parameter("hover_progress", 1.0 if is_active else 0.0)

func _rebuild_tab_content(animate: bool) -> void:
	if not is_instance_valid(_content_box):
		return
	_preview_atk = null
	_preview_sk = null
	for c in _content_box.get_children():
		c.queue_free()

	var sz: Vector2 = _content_box.size
	match _active_tab:
		TabId.SOUND:
			_build_sound_tab(sz)
		TabId.CONTROL:
			_build_control_tab(sz)
		TabId.GRAPHICS:
			_build_graphics_tab(sz)
		TabId.LANGUAGE:
			_build_language_tab(sz)

	if animate:
		if _content_tw != null and _content_tw.is_valid():
			_content_tw.kill()
		_content_box.modulate.a = 0.25
		_content_tw = create_tween()
		_content_tw.tween_property(_content_box, "modulate:a", 1.0, 0.16)

func _add_tab_header(sz: Vector2, title: String, subtitle: String) -> float:
	var bar := ColorRect.new()
	bar.color = _Theme.INK
	bar.size = Vector2(sz.x, 66.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(bar)

	var line := ColorRect.new()
	line.color = _Theme.OCHRE
	line.position = Vector2(0.0, 62.0)
	line.size = Vector2(sz.x, 4.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(line)

	var ttl := Label.new()
	ttl.text = title
	ttl.position = Vector2(26.0, 8.0)
	ttl.size = Vector2(sz.x - 52.0, 34.0)
	ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(ttl, 26, _Theme.PAPER, true, 0, _Theme.INK)
	bar.add_child(ttl)

	var sub := Label.new()
	sub.text = subtitle
	sub.position = Vector2(28.0, 40.0)
	sub.size = Vector2(sz.x - 56.0, 20.0)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sub, 12, _Theme.OCHRE, false, 0, _Theme.INK, true)
	bar.add_child(sub)
	return 86.0

# ---------------------------------------------------------------------------
# Tab 1: SOUND
# ---------------------------------------------------------------------------

func _build_sound_tab(sz: Vector2) -> void:
	var y: float = _add_tab_header(sz, Strings.t("settings.sound.header", "SOUND & AUDIO"), Strings.t("settings.sound.sub", "Adjust music, combat effects, voice lines, and audio caching."))
	var pad_x: float = 28.0
	var row_w: float = sz.x - pad_x * 2.0

	y = _add_slider_row(Rect2(pad_x, y, row_w, 72.0), Strings.t("settings.sound.bgm", "BGM VOLUME"), Strings.t("settings.sound.bgm_desc", "Background music volume"),
		float(_get_setting("bgm_volume", 0.8)), 0.0, 1.0, 0.05,
		func(v: float) -> void:
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("preview_volume", "Music", v),
		func(v: float) -> void:
			_set_setting("bgm_volume", v)
			_play(SFX_CHANGE))

	y = _add_slider_row(Rect2(pad_x, y + 10.0, row_w, 72.0), Strings.t("settings.sound.sfx", "SFX VOLUME"), Strings.t("settings.sound.sfx_desc", "Hit impacts, jutsu, and menu sounds"),
		float(_get_setting("sfx_volume", 0.8)), 0.0, 1.0, 0.05,
		func(v: float) -> void:
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("preview_volume", "SFX", v)
				audio.call("preview_volume", "Voice", v),
		func(v: float) -> void:
			_set_setting("sfx_volume", v)
			_play(SFX_CHANGE))

	y = _add_toggle_row(Rect2(pad_x, y + 10.0, row_w, 66.0), Strings.t("settings.sound.voice", "CHARACTER VOICE"), Strings.t("settings.sound.voice_desc", "Intro quotes, jutsu callouts, and battle cries"),
		bool(_get_setting("voice", true)),
		func(on: bool) -> void:
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("set_voice_enabled", on)
			else:
				_set_setting("voice", on)
			_play(SFX_CHANGE))

	y = _add_toggle_row(Rect2(pad_x, y + 10.0, row_w, 66.0), Strings.t("settings.sound.mute", "MUTE ALL AUDIO"), Strings.t("settings.sound.mute_desc", "Silence music, SFX, and voices instantly"),
		bool(_get_setting("muted", false)),
		func(on: bool) -> void:
			_set_setting("muted", on)
			_play(SFX_CHANGE))

	_add_toggle_row(Rect2(pad_x, y + 10.0, row_w, 66.0), Strings.t("settings.sound.preload", "AUDIO PRELOAD"), Strings.t("settings.sound.preload_desc", "Disable to reduce RAM usage on low-spec devices"),
		bool(_get_setting("preload", true)),
		func(on: bool) -> void:
			_set_setting("preload", on)
			_play(SFX_CHANGE))

func _add_slider_row(rect: Rect2, label: String, desc: String, init_val: float,
		min_v: float, max_v: float, step_v: float, on_live: Callable, on_commit: Callable) -> float:
	var card := Panel.new()
	card.position = rect.position
	card.size = rect.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _Theme.make_box(Color("#EBE3D3"), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	_content_box.add_child(card)

	var lbl := Label.new()
	lbl.text = label
	lbl.position = Vector2(18.0, 10.0)
	lbl.size = Vector2(280.0, 24.0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(lbl, 15, _Theme.INK, false, 0, _Theme.INK, true)
	card.add_child(lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc
	d_lbl.position = Vector2(18.0, 36.0)
	d_lbl.size = Vector2(320.0, 22.0)
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(d_lbl, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	card.add_child(d_lbl)

	var slider_w: float = clampf(rect.size.x * 0.42, 180.0, 340.0)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = init_val
	slider.position = Vector2(rect.size.x - slider_w - 92.0, 22.0)
	slider.size = Vector2(slider_w, 28.0)
	slider.focus_mode = Control.FOCUS_NONE
	card.add_child(slider)

	var pct := Label.new()
	pct.text = "%d%%" % roundi(init_val * 100.0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.position = Vector2(rect.size.x - 80.0, 20.0)
	pct.size = Vector2(64.0, 32.0)
	pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(pct, 16, _Theme.VERMILION, false, 0, _Theme.INK, true)
	card.add_child(pct)

	slider.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100.0)
		on_live.call(v))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			on_commit.call(slider.value))
	return rect.position.y + rect.size.y

func _add_toggle_row(rect: Rect2, label: String, desc: String, init_on: bool, on_toggle: Callable) -> float:
	var card := Panel.new()
	card.position = rect.position
	card.size = rect.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _Theme.make_box(Color("#EBE3D3"), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	_content_box.add_child(card)

	var lbl := Label.new()
	lbl.text = label
	lbl.position = Vector2(18.0, 9.0)
	lbl.size = Vector2(rect.size.x - 160.0, 24.0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(lbl, 15, _Theme.INK, false, 0, _Theme.INK, true)
	card.add_child(lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc
	d_lbl.position = Vector2(18.0, 33.0)
	d_lbl.size = Vector2(rect.size.x - 160.0, 22.0)
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(d_lbl, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	card.add_child(d_lbl)

	var state := [init_on]
	var btn := _make_comic_button(Strings.t("common.on", "ON") if init_on else Strings.t("common.off", "OFF"), Vector2(106.0, 38.0),
		_Theme.VERMILION if init_on else _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 14)
	btn.position = Vector2(rect.size.x - 124.0, (rect.size.y - 38.0) * 0.5)
	btn.pressed.connect(func() -> void:
		state[0] = not bool(state[0])
		var on: bool = bool(state[0])
		btn.text = Strings.t("common.on", "ON") if on else Strings.t("common.off", "OFF")
		btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.VERMILION if on else _Theme.CHARCOAL, _Theme.INK, 3, _Theme.INK, Vector2(3.0, 3.0)))
		on_toggle.call(on))
	card.add_child(btn)
	return rect.position.y + rect.size.y

# ---------------------------------------------------------------------------
# Tab 2: CONTROL
# ---------------------------------------------------------------------------

func _build_control_tab(sz: Vector2) -> void:
	var y: float = _add_tab_header(sz, Strings.t("settings.ctrl.header", "CONTROLS & LAYOUT"), Strings.t("settings.ctrl.sub", "Customize touch button sizes, positions, and check PC keybinds."))
	var pad_x: float = 28.0
	var row_w: float = sz.x - pad_x * 2.0

	var cur_scale: float = HudLayout.button_scale()
	# Scale slider + live button size preview box
	var sc_card := Panel.new()
	sc_card.position = Vector2(pad_x, y)
	sc_card.size = Vector2(row_w, 128.0)
	sc_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_card.add_theme_stylebox_override("panel", _Theme.make_box(Color("#EBE3D3"), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	_content_box.add_child(sc_card)

	var sc_lbl := Label.new()
	sc_lbl.text = Strings.t("settings.ctrl.scale", "HUD BUTTON SCALE")
	sc_lbl.position = Vector2(18.0, 14.0)
	sc_lbl.size = Vector2(260.0, 24.0)
	sc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sc_lbl, 15, _Theme.INK, false, 0, _Theme.INK, true)
	sc_card.add_child(sc_lbl)

	var sc_desc := Label.new()
	sc_desc.text = Strings.t("settings.ctrl.scale_desc", "Live preview of virtual attack & skill buttons")
	sc_desc.position = Vector2(18.0, 38.0)
	sc_desc.size = Vector2(300.0, 20.0)
	sc_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sc_desc, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	sc_card.add_child(sc_desc)

	var slider := HSlider.new()
	slider.min_value = HudLayout.SCALE_MIN
	slider.max_value = HudLayout.SCALE_MAX
	slider.step = HudLayout.SCALE_STEP
	slider.value = cur_scale
	slider.position = Vector2(18.0, 76.0)
	slider.size = Vector2(maxf(200.0, row_w - 330.0), 28.0)
	slider.focus_mode = Control.FOCUS_NONE
	sc_card.add_child(slider)

	var pct := Label.new()
	pct.text = "%d%%" % roundi(cur_scale * 100.0)
	pct.position = Vector2(slider.position.x + slider.size.x + 12.0, 74.0)
	pct.size = Vector2(64.0, 30.0)
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(pct, 16, _Theme.VERMILION, false, 0, _Theme.INK, true)
	sc_card.add_child(pct)

	# Live preview well on right of card
	var well := ColorRect.new()
	well.color = _Theme.INK
	well.position = Vector2(row_w - 216.0, 12.0)
	well.size = Vector2(200.0, 104.0)
	well.clip_contents = true
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_card.add_child(well)

	_preview_atk = TextureRect.new()
	_preview_atk.texture = UiAtlas.texture("UI", "n_attack.png")
	_preview_atk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_atk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_atk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(_preview_atk)

	_preview_sk = TextureRect.new()
	_preview_sk.texture = UiAtlas.texture("UI", "Naruto_skill1.png")
	_preview_sk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_sk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_sk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(_preview_sk)
	_update_scale_preview(cur_scale)

	slider.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100.0)
		_update_scale_preview(v))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			HudLayout.set_button_scale(slider.value)
			_play(SFX_CHANGE))

	# Action buttons row
	y += 144.0
	var edit_w: float = (row_w - 16.0) * 0.56
	var edit_btn := _make_comic_button(Strings.t("settings.ctrl.edit_layout", "EDIT CONTROL LAYOUT  ▸"), Vector2(edit_w, 54.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 17)
	edit_btn.position = Vector2(pad_x, y)
	edit_btn.pressed.connect(_open_layout_editor)
	_content_box.add_child(edit_btn)

	var reset_btn := _make_comic_button(Strings.t("settings.ctrl.reset_btn", "RESET TO DEFAULT"), Vector2(row_w - edit_w - 16.0, 54.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 14)
	reset_btn.position = Vector2(pad_x + edit_w + 16.0, y)
	reset_btn.pressed.connect(_show_reset_confirm)
	_content_box.add_child(reset_btn)

	# PC Keyboard guide card
	y += 72.0
	var kb_h: float = maxf(130.0, sz.y - y - 22.0)
	var kb_card := Panel.new()
	kb_card.position = Vector2(pad_x, y)
	kb_card.size = Vector2(row_w, kb_h)
	kb_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kb_card.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 3, _Theme.OCHRE, Vector2(4.0, 4.0)))
	_content_box.add_child(kb_card)

	var kb_title := Label.new()
	kb_title.text = Strings.t("settings.ctrl.kb_title", "PC KEYBOARD CONTROLS")
	kb_title.position = Vector2(18.0, 12.0)
	kb_title.size = Vector2(row_w - 36.0, 22.0)
	kb_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(kb_title, 13, _Theme.OCHRE, false, 0, _Theme.INK, true)
	kb_card.add_child(kb_title)

	var bindings := [
		["WASD / ARROWS", Strings.t("settings.ctrl.kb_move", "Move Character")],
		["J", Strings.t("settings.ctrl.kb_atk", "Basic Attack / Combo")],
		["U  /  I  /  O", Strings.t("settings.ctrl.kb_sk", "Skill 1  /  Skill 2  /  Skill 3")],
		["K  /  H", Strings.t("settings.ctrl.kb_ougi", "Ougi 1  /  Ougi 2")],
		["L", Strings.t("settings.ctrl.kb_ramen", "Use Ramen (Heal)")],
		["1  /  2  /  3", Strings.t("settings.ctrl.kb_gear", "Active Gear Slots")],
		["B", Strings.t("settings.ctrl.kb_shop", "Open Gear Shop")],
		["ESC", Strings.t("settings.ctrl.kb_pause", "Pause / Back")],
	]
	var col_w: float = (row_w - 40.0) * 0.5
	for i in bindings.size():
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var bx: float = 18.0 + col * (col_w + 8.0)
		var by: float = 42.0 + row * 28.0
		var key_lbl := Label.new()
		key_lbl.text = str(bindings[i][0])
		key_lbl.position = Vector2(bx, by)
		key_lbl.size = Vector2(138.0, 24.0)
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(key_lbl, 12, _Theme.VERMILION, false, 0, _Theme.INK, true)
		kb_card.add_child(key_lbl)

		var act_lbl := Label.new()
		act_lbl.text = str(bindings[i][1])
		act_lbl.position = Vector2(bx + 140.0, by)
		act_lbl.size = Vector2(col_w - 144.0, 24.0)
		act_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(act_lbl, 12, _Theme.PAPER, false, 0, _Theme.INK, false)
		kb_card.add_child(act_lbl)

func _update_scale_preview(scale_val: float) -> void:
	if is_instance_valid(_preview_atk):
		var s1: float = 52.0 * scale_val
		_preview_atk.size = Vector2(s1, s1)
		_preview_atk.position = Vector2(136.0 - s1 * 0.5, 52.0 - s1 * 0.5)
	if is_instance_valid(_preview_sk):
		var s2: float = 42.0 * scale_val
		_preview_sk.size = Vector2(s2, s2)
		_preview_sk.position = Vector2(56.0 - s2 * 0.5, 52.0 - s2 * 0.5)

func _open_layout_editor() -> void:
	if _editor_open or _leaving:
		return
	_editor_open = true
	_play(SFX_CONFIRM)
	var editor := LayoutEditor.new()
	editor.name = "LayoutEditor"
	add_child(editor)
	editor.closed.connect(func(_saved: bool) -> void:
		_editor_open = false
		_rebuild_tab_content(false))
	editor.open(null)

func _show_reset_confirm() -> void:
	if _confirm_overlay != null:
		return
	_play(SFX_SELECT)
	var vp: Vector2 = _vp()
	_confirm_overlay = Control.new()
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_overlay)

	var scrim := ColorRect.new()
	scrim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.82)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.add_child(scrim)

	var pw: float = 460.0
	var ph: float = 210.0
	var box := Panel.new()
	box.size = Vector2(pw, ph)
	box.position = (vp - box.size) * 0.5
	box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(7.0, 7.0)))
	_confirm_overlay.add_child(box)

	var ttl := Label.new()
	ttl.text = Strings.t("settings.ctrl.reset_title", "RESET CONTROLS TO DEFAULT?")
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.position = Vector2(18.0, 32.0)
	ttl.size = Vector2(pw - 36.0, 38.0)
	_Theme.style_label(ttl, 22, _Theme.INK, true, 0, _Theme.INK)
	box.add_child(ttl)

	var desc := Label.new()
	desc.text = Strings.t("settings.ctrl.reset_body", "All button positions and HUD scale will return to default.")
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.position = Vector2(24.0, 78.0)
	desc.size = Vector2(pw - 48.0, 30.0)
	_Theme.style_label(desc, 13, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	box.add_child(desc)

	var yes_btn := _make_comic_button(Strings.t("settings.ctrl.reset_yes", "YES, RESET"), Vector2(160.0, 44.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 14)
	yes_btn.position = Vector2(48.0, 136.0)
	yes_btn.pressed.connect(func() -> void:
		HudLayout.reset_all()
		_play(SFX_CONFIRM)
		_close_reset_confirm()
		_rebuild_tab_content(false))
	box.add_child(yes_btn)

	var no_btn := _make_comic_button(Strings.t("common.cancel", "CANCEL"), Vector2(160.0, 44.0), _Theme.PAPER, _Theme.INK, _Theme.CHARCOAL, _Theme.PAPER, 14)
	no_btn.position = Vector2(pw - 208.0, 136.0)
	no_btn.pressed.connect(_close_reset_confirm)
	box.add_child(no_btn)

func _close_reset_confirm() -> void:
	_play(SFX_CANCEL)
	if _confirm_overlay != null and is_instance_valid(_confirm_overlay):
		_confirm_overlay.queue_free()
	_confirm_overlay = null

# ---------------------------------------------------------------------------
# Tab 3: GRAPHICS (Preset, Color Grading, Brightness, FPS, Smooth Motion)
# ---------------------------------------------------------------------------

func _build_graphics_tab(sz: Vector2) -> void:
	var header_y: float = _add_tab_header(sz, Strings.t("settings.gfx.header", "GRAPHICS & PERFORMANCE"), Strings.t("settings.gfx.sub", "Tune visual quality, color grading, brightness, and frame rate cap."))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0.0, header_y)
	scroll.size = Vector2(sz.x, sz.y - header_y - 10.0)
	scroll.clip_contents = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_content_box.add_child(scroll)

	var body := Control.new()
	var pad_x: float = 28.0
	var row_w: float = sz.x - pad_x * 2.0 - 14.0
	body.custom_minimum_size = Vector2(sz.x - 14.0, 690.0)
	body.size = body.custom_minimum_size
	scroll.add_child(body)

	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var cur_preset: String = str(gm.get("preset")) if gm != null else "hd"
	var cur_cg: String = str(gm.get("color_grading")) if gm != null else "natural"
	var cur_bright: float = clampf(float(gm.get("brightness")), 0.70, 1.30) if gm != null else 1.0
	var cur_fps: int = int(gm.get("target_fps")) if gm != null else 60
	var cur_smooth: bool = bool(gm.get("smooth_motion")) if gm != null else true
	var cur_show_fps: bool = bool(gm.get("show_fps")) if gm != null else false

	var y: float = 4.0

	# Section 1: Quality Preset (LOW / MEDIUM / HD)
	var p_lbl := Label.new()
	p_lbl.text = Strings.t("settings.gfx.preset_label", "QUALITY PRESET")
	p_lbl.position = Vector2(pad_x, y)
	p_lbl.size = Vector2(row_w, 22.0)
	p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(p_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
	body.add_child(p_lbl)

	var preset_defs := [
		{"id": "low", "title": Strings.t("settings.gfx.low", "LOW"), "sub": Strings.t("settings.gfx.low_sub", "BATTERY SAVER")},
		{"id": "medium", "title": Strings.t("settings.gfx.med", "MEDIUM"), "sub": Strings.t("settings.gfx.med_sub", "BALANCED")},
		{"id": "hd", "title": Strings.t("settings.gfx.hd", "HD"), "sub": Strings.t("settings.gfx.hd_sub", "FULL VISUALS")},
	]
	var p_gap: float = 12.0
	var p_w: float = (row_w - p_gap * 2.0) / 3.0
	var p_h: float = 64.0
	y += 24.0
	for i in preset_defs.size():
		var pd: Dictionary = preset_defs[i]
		var pid: String = str(pd["id"])
		var is_sel: bool = (pid == cur_preset)
		var card := Panel.new()
		card.position = Vector2(pad_x + float(i) * (p_w + p_gap), y)
		card.size = Vector2(p_w, p_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.VERMILION if is_sel else Color("#EBE3D3"),
			_Theme.INK, 3, _Theme.INK, Vector2(3.0, 3.0)))
		body.add_child(card)

		var bar := ColorRect.new()
		bar.color = _Theme.OCHRE if is_sel else _Theme.INK
		bar.position = Vector2(3.0, 3.0)
		bar.size = Vector2(8.0, p_h - 6.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(bar)

		var t_lbl := Label.new()
		t_lbl.text = str(pd["title"])
		t_lbl.position = Vector2(20.0, 8.0)
		t_lbl.size = Vector2(p_w - 28.0, 26.0)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(t_lbl, 20, _Theme.PAPER if is_sel else _Theme.INK, true, 0, _Theme.INK)
		card.add_child(t_lbl)

		var s_lbl := Label.new()
		s_lbl.text = str(pd["sub"])
		s_lbl.position = Vector2(20.0, 36.0)
		s_lbl.size = Vector2(p_w - 28.0, 18.0)
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(s_lbl, 10, _Theme.OCHRE if is_sel else _Theme.CHARCOAL, false, 0, _Theme.INK, true)
		card.add_child(s_lbl)

		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				if gm != null:
					gm.call("set_preset", pid)
				_play(SFX_CONFIRM)
				_rebuild_tab_content(false))

	y += p_h + 8.0
	var info_box := Panel.new()
	info_box.position = Vector2(pad_x, y)
	info_box.size = Vector2(row_w, 46.0)
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 2, _Theme.OCHRE, Vector2(3.0, 3.0)))
	body.add_child(info_box)

	var sum_lbl := Label.new()
	sum_lbl.text = str(gm.call("preset_summary", cur_preset)) if gm != null else ""
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sum_lbl.position = Vector2(12.0, 2.0)
	sum_lbl.size = Vector2(row_w - 24.0, 42.0)
	sum_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sum_lbl, 11, _Theme.PAPER, false, 0, _Theme.INK, false)
	info_box.add_child(sum_lbl)

	# Section 2: 4 Color Grading Styles (arena only)
	y += 60.0
	var cg_lbl := Label.new()
	cg_lbl.text = Strings.t("settings.gfx.cg_label", "COLOR GRADING  (ARENA ONLY)")
	cg_lbl.position = Vector2(pad_x, y)
	cg_lbl.size = Vector2(row_w, 22.0)
	cg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(cg_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
	body.add_child(cg_lbl)

	var cg_defs := [
		{"id": "natural", "title": Strings.t("settings.gfx.cg_natural", "NATURAL"), "sub": Strings.t("settings.gfx.cg_natural_sub", "DEFAULT")},
		{"id": "vivid", "title": Strings.t("settings.gfx.cg_vivid", "ANIME VIVID"), "sub": Strings.t("settings.gfx.cg_vivid_sub", "FRESH")},
		{"id": "cinematic", "title": Strings.t("settings.gfx.cg_cinematic", "CINEMATIC"), "sub": Strings.t("settings.gfx.cg_cinematic_sub", "PER MAP")},
		{"id": "manga_ink", "title": Strings.t("settings.gfx.cg_manga", "MANGA INK"), "sub": Strings.t("settings.gfx.cg_manga_sub", "DRAMATIC")},
	]
	y += 24.0
	var cg_gap: float = 10.0
	var cg_w: float = (row_w - cg_gap * 3.0) / 4.0
	var cg_h: float = 60.0
	for i in cg_defs.size():
		var cd: Dictionary = cg_defs[i]
		var cid: String = str(cd["id"])
		var is_sel: bool = (cid == cur_cg)
		var card := Panel.new()
		card.position = Vector2(pad_x + float(i) * (cg_w + cg_gap), y)
		card.size = Vector2(cg_w, cg_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.VERMILION if is_sel else Color("#EBE3D3"),
			_Theme.INK, 3, _Theme.OCHRE if is_sel else _Theme.INK, Vector2(3.0, 3.0)))
		body.add_child(card)

		var t_lbl := Label.new()
		t_lbl.text = str(cd["title"])
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.position = Vector2(4.0, 10.0)
		t_lbl.size = Vector2(cg_w - 8.0, 22.0)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(t_lbl, 12, _Theme.PAPER if is_sel else _Theme.INK, false, 0, _Theme.INK, true)
		card.add_child(t_lbl)

		var s_lbl := Label.new()
		s_lbl.text = str(cd["sub"])
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.position = Vector2(4.0, 34.0)
		s_lbl.size = Vector2(cg_w - 8.0, 16.0)
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(s_lbl, 9, _Theme.OCHRE if is_sel else _Theme.CHARCOAL, false, 0, _Theme.INK, true)
		card.add_child(s_lbl)

		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				if gm != null:
					gm.call("set_color_grading", cid)
				_play(SFX_CHANGE)
				_rebuild_tab_content(false))

	y += cg_h + 6.0
	var cg_desc := Label.new()
	cg_desc.text = str(gm.call("color_grading_summary", cur_cg)) if gm != null else ""
	cg_desc.position = Vector2(pad_x + 4.0, y)
	cg_desc.size = Vector2(row_w - 8.0, 20.0)
	cg_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(cg_desc, 11, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	body.add_child(cg_desc)

	# Section 3: Brightness Slider (70% - 130%, step 5%, Reset 100%)
	y += 28.0
	var br_card := Panel.new()
	br_card.position = Vector2(pad_x, y)
	br_card.size = Vector2(row_w, 72.0)
	br_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_card.add_theme_stylebox_override("panel", _Theme.make_box(Color("#EBE3D3"), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	body.add_child(br_card)

	var br_lbl := Label.new()
	br_lbl.text = Strings.t("settings.gfx.brightness", "BRIGHTNESS  (ARENA ONLY)")
	br_lbl.position = Vector2(18.0, 10.0)
	br_lbl.size = Vector2(260.0, 22.0)
	br_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(br_lbl, 14, _Theme.INK, false, 0, _Theme.INK, true)
	br_card.add_child(br_lbl)

	var br_desc := Label.new()
	br_desc.text = Strings.t("settings.gfx.brightness_desc", "Adjusts arena exposure (70%–130%) without affecting HUD or text.")
	br_desc.position = Vector2(18.0, 36.0)
	br_desc.size = Vector2(360.0, 20.0)
	br_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(br_desc, 11, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	br_card.add_child(br_desc)

	var br_slider_w: float = clampf(row_w * 0.30, 150.0, 240.0)
	var br_slider := HSlider.new()
	br_slider.min_value = 0.70
	br_slider.max_value = 1.30
	br_slider.step = 0.05
	br_slider.value = cur_bright
	br_slider.position = Vector2(row_w - br_slider_w - 178.0, 22.0)
	br_slider.size = Vector2(br_slider_w, 28.0)
	br_slider.focus_mode = Control.FOCUS_NONE
	br_card.add_child(br_slider)

	var br_pct := Label.new()
	br_pct.text = "%d%%" % roundi(cur_bright * 100.0)
	br_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	br_pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	br_pct.position = Vector2(row_w - 170.0, 20.0)
	br_pct.size = Vector2(62.0, 32.0)
	br_pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(br_pct, 15, _Theme.VERMILION, false, 0, _Theme.INK, true)
	br_card.add_child(br_pct)

	var br_reset := _make_comic_button(Strings.t("common.reset", "RESET"), Vector2(88.0, 34.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 11)
	br_reset.position = Vector2(row_w - 102.0, 19.0)
	br_reset.pressed.connect(func() -> void:
		br_slider.value = 1.0
		br_pct.text = "100%"
		if gm != null:
			gm.call("set_brightness", 1.0)
		_play(SFX_CHANGE))
	br_card.add_child(br_reset)

	br_slider.value_changed.connect(func(v: float) -> void:
		br_pct.text = "%d%%" % roundi(v * 100.0))
	br_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			if gm != null:
				gm.call("set_brightness", br_slider.value)
			_play(SFX_CHANGE))

	# Section 4: Target FPS (30 / 60 / 120 / MAX)
	y += 88.0
	var f_lbl := Label.new()
	f_lbl.text = Strings.t("settings.gfx.target_fps", "TARGET FPS")
	f_lbl.position = Vector2(pad_x, y)
	f_lbl.size = Vector2(row_w, 22.0)
	f_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(f_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
	body.add_child(f_lbl)

	y += 24.0
	var fps_defs := [
		{"val": 30, "label": "30 FPS"},
		{"val": 60, "label": "60 FPS"},
		{"val": 120, "label": "120 FPS"},
		{"val": 0, "label": Strings.t("settings.gfx.fps_max", "MAX")},
	]
	var f_gap: float = 12.0
	var f_w: float = (row_w - f_gap * 3.0) / 4.0
	for i in fps_defs.size():
		var fd: Dictionary = fps_defs[i]
		var f_val: int = int(fd["val"])
		var is_sel: bool = (f_val == cur_fps)
		var btn := _make_comic_button(str(fd["label"]), Vector2(f_w, 44.0),
			_Theme.VERMILION if is_sel else Color("#EBE3D3"),
			_Theme.PAPER if is_sel else _Theme.INK,
			_Theme.OCHRE, _Theme.INK, 14)
		btn.position = Vector2(pad_x + float(i) * (f_w + f_gap), y)
		btn.pressed.connect(func() -> void:
			if gm != null:
				gm.call("set_target_fps", f_val)
			_play(SFX_CHANGE)
			_rebuild_tab_content(false))
		body.add_child(btn)

	# Section 5 & 6: Smooth Motion & Show FPS Counter (mounted into scrollable body)
	y += 58.0
	y = _add_toggle_row_to(body, Rect2(pad_x, y, row_w, 64.0), Strings.t("settings.gfx.smooth", "SMOOTH MOTION"),
		Strings.t("settings.gfx.smooth_desc", "2D physics interpolation for smoother character & camera movement on 60–120Hz displays."),
		cur_smooth,
		func(on: bool) -> void:
			if gm != null:
				gm.call("set_smooth_motion", on)
			_play(SFX_CHANGE))

	y = _add_toggle_row_to(body, Rect2(pad_x, y + 10.0, row_w, 64.0), Strings.t("settings.gfx.show_fps", "SHOW FPS COUNTER"),
		Strings.t("settings.gfx.show_fps_desc", "Display a compact live FPS badge next to the minimap."),
		cur_show_fps,
		func(on: bool) -> void:
			if gm != null:
				gm.call("set_show_fps", on)
			_play(SFX_CHANGE))

	body.custom_minimum_size = Vector2(sz.x - 14.0, y + 20.0)
	body.size = body.custom_minimum_size

func _add_toggle_row_to(parent: Control, rect: Rect2, label: String, desc: String, init_on: bool, on_toggle: Callable) -> float:
	var card := Panel.new()
	card.position = rect.position
	card.size = rect.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _Theme.make_box(Color("#EBE3D3"), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	parent.add_child(card)

	var lbl := Label.new()
	lbl.text = label
	lbl.position = Vector2(18.0, 9.0)
	lbl.size = Vector2(rect.size.x - 160.0, 24.0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(lbl, 15, _Theme.INK, false, 0, _Theme.INK, true)
	card.add_child(lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc
	d_lbl.position = Vector2(18.0, 33.0)
	d_lbl.size = Vector2(rect.size.x - 160.0, 22.0)
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(d_lbl, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
	card.add_child(d_lbl)

	var state := [init_on]
	var btn := _make_comic_button(Strings.t("common.on", "ON") if init_on else Strings.t("common.off", "OFF"), Vector2(106.0, 38.0),
		_Theme.VERMILION if init_on else _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 14)
	btn.position = Vector2(rect.size.x - 124.0, (rect.size.y - 38.0) * 0.5)
	btn.pressed.connect(func() -> void:
		state[0] = not bool(state[0])
		var on: bool = bool(state[0])
		btn.text = Strings.t("common.on", "ON") if on else Strings.t("common.off", "OFF")
		btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.VERMILION if on else _Theme.CHARCOAL, _Theme.INK, 3, _Theme.INK, Vector2(3.0, 3.0)))
		on_toggle.call(on))
	card.add_child(btn)
	return rect.position.y + rect.size.y

# ---------------------------------------------------------------------------
# Tab 4: LANGUAGE
# ---------------------------------------------------------------------------

func _build_language_tab(sz: Vector2) -> void:
	var y: float = _add_tab_header(sz, Strings.t("settings.lang.header", "LANGUAGE"), Strings.t("settings.lang.sub", "Choose your preferred interface language. Untranslated keys fall back safely to English."))
	var current_lang: String = str(_get_setting("language", "en"))
	var pad_x: float = 28.0
	var card_w: float = sz.x - pad_x * 2.0
	var card_h: float = 104.0
	var gap: float = 18.0
	var langs: Array = _lang_defs()

	for i in langs.size():
		var lang: Dictionary = langs[i]
		var code: String = str(lang["code"])
		var is_active: bool = (code == current_lang)

		var card := Panel.new()
		card.position = Vector2(pad_x, y + 10.0 + i * (card_h + gap))
		card.size = Vector2(card_w, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.VERMILION if is_active else Color("#EBE3D3"),
			_Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
		_content_box.add_child(card)

		var accent_bar := ColorRect.new()
		accent_bar.color = _Theme.OCHRE if is_active else _Theme.INK
		accent_bar.position = Vector2(3.0, 3.0)
		accent_bar.size = Vector2(10.0, card_h - 6.0)
		accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(accent_bar)

		var title_lbl := Label.new()
		title_lbl.text = str(lang["title"])
		title_lbl.position = Vector2(30.0, 18.0)
		title_lbl.size = Vector2(card_w - 200.0, 34.0)
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(title_lbl, 22, _Theme.PAPER if is_active else _Theme.INK, true, 0, _Theme.INK)
		card.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(lang["desc"])
		desc_lbl.position = Vector2(30.0, 56.0)
		desc_lbl.size = Vector2(card_w - 200.0, 32.0)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(desc_lbl, 13, _Theme.PAPER if is_active else _Theme.CHARCOAL, false, 0, _Theme.INK, false)
		card.add_child(desc_lbl)

		var pill := ColorRect.new()
		pill.color = _Theme.OCHRE if is_active else _Theme.INK
		pill.position = Vector2(card_w - 134.0, (card_h - 36.0) * 0.5)
		pill.size = Vector2(112.0, 36.0)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pill)

		var p_lbl := Label.new()
		p_lbl.text = Strings.t("common.active", "ACTIVE") if is_active else Strings.t("common.select", "SELECT")
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p_lbl.size = pill.size
		p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(p_lbl, 13, _Theme.INK if is_active else _Theme.PAPER, false, 0, _Theme.INK, true)
		pill.add_child(p_lbl)

		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_select_language(code))

func _select_language(code: String) -> void:
	_set_setting("language", code)
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null:
		strings.call("set_language", code)
	else:
		TranslationServer.set_locale(code)
	_play(SFX_CONFIRM)
	_build()

# ---------------------------------------------------------------------------
# Navigation & Helpers
# ---------------------------------------------------------------------------

func _on_back() -> void:
	if _leaving or _editor_open:
		return
	if _confirm_overlay != null:
		_close_reset_confirm()
		return
	_leaving = true
	_play(SFX_CANCEL)
	ScreenFx.transition_to_scene(START_SCENE, 0.28, _Theme.INK)

func _unhandled_input(event: InputEvent) -> void:
	if _editor_open or _leaving:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()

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

func _play(path: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path)
