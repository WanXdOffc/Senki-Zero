class_name PauseLayer
extends CanvasLayer

signal resumed

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const START_SCENE := "res://scenes/start_menu.tscn"
const SFX_SELECT := "res://assets/audio/Menu/select.ogg"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CHANGE := "res://assets/audio/Menu/chang_btn.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

var _root: Control = null
var _confirm: Control = null
var _layout_editing: bool = false

func open() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)
	_build()
	_set_frozen(true)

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
	for c in get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	_root = Control.new()
	_root.name = "PauseRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Dark halftone-trimmed backdrop scrim
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.08, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var top_trim := ColorRect.new()
	top_trim.color = _Theme.VERMILION
	top_trim.position = Vector2.ZERO
	top_trim.size = Vector2(vp.x, 6.0)
	top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_trim)

	var bot_trim := ColorRect.new()
	bot_trim.color = _Theme.OCHRE
	bot_trim.position = Vector2(0.0, vp.y - 6.0)
	bot_trim.size = Vector2(vp.x, 6.0)
	bot_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_trim)

	# Centered Sumi-Manga Pause Panel
	var pw: float = minf(510.0, vp.x - 48.0)
	var ph: float = 472.0
	var box := Panel.new()
	box.size = Vector2(pw, ph)
	box.position = (vp - box.size) * 0.5
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(9.0, 9.0)))
	_root.add_child(box)

	# Header Banner
	var header := ColorRect.new()
	header.color = _Theme.INK
	header.position = Vector2(4.0, 4.0)
	header.size = Vector2(pw - 8.0, 94.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(header)

	var h_line := ColorRect.new()
	h_line.color = _Theme.VERMILION
	h_line.position = Vector2(0.0, 90.0)
	h_line.size = Vector2(header.size.x, 4.0)
	h_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(h_line)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("pause.header", "PAUSED")
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.position = Vector2(12.0, 12.0)
	title_lbl.size = Vector2(header.size.x - 24.0, 46.0)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 40, _Theme.PAPER, true, 3, _Theme.VERMILION)
	header.add_child(title_lbl)

	var mode_info: String = _mode_subtitle()
	var sub_lbl := Label.new()
	sub_lbl.text = mode_info
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.position = Vector2(12.0, 58.0)
	sub_lbl.size = Vector2(header.size.x - 24.0, 24.0)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sub_lbl, 13, _Theme.OCHRE, false, 0, _Theme.INK, true)
	header.add_child(sub_lbl)

	# Main Action Buttons
	var btn_w: float = pw - 72.0
	var bx: float = 36.0
	var resume_btn := _make_comic_button(Strings.t("pause.resume", "RESUME  ▸"), Vector2(btn_w, 58.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 24)
	resume_btn.position = Vector2(bx, 122.0)
	resume_btn.add_theme_font_override("font", _Theme.get_display_font())
	resume_btn.pressed.connect(_on_resume)
	box.add_child(resume_btn)

	var layout_btn := _make_comic_button(Strings.t("pause.edit_layout", "EDIT CONTROL LAYOUT"), Vector2(btn_w, 50.0), _Theme.OCHRE, _Theme.INK, _Theme.INK, _Theme.PAPER, 16)
	layout_btn.position = Vector2(bx, 196.0)
	layout_btn.pressed.connect(_on_layout)
	box.add_child(layout_btn)

	# Quick Audio Toggles Row
	var qa_lbl := Label.new()
	qa_lbl.text = Strings.t("pause.settings_title", "QUICK AUDIO")
	qa_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qa_lbl.position = Vector2(bx, 266.0)
	qa_lbl.size = Vector2(btn_w, 20.0)
	qa_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(qa_lbl, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	box.add_child(qa_lbl)

	var t_gap: float = 12.0
	var tw_w: float = (btn_w - t_gap * 2.0) / 3.0
	_add_quick_toggle(box, Rect2(bx, 292.0, tw_w, 46.0), Strings.t("pause.bgm", "BGM"), bool(_get_setting("bgm", true)),
		func(on: bool) -> void:
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("set_bgm_enabled", on)
			else:
				_set_setting("bgm", on)
			_play(SFX_CHANGE), false)

	_add_quick_toggle(box, Rect2(bx + tw_w + t_gap, 292.0, tw_w, 46.0), Strings.t("pause.voice", "VOICE"), bool(_get_setting("voice", true)),
		func(on: bool) -> void:
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("set_voice_enabled", on)
			else:
				_set_setting("voice", on)
			_play(SFX_CHANGE), false)

	_add_quick_toggle(box, Rect2(bx + (tw_w + t_gap) * 2.0, 292.0, tw_w, 46.0), Strings.t("pause.mute", "MUTE"), bool(_get_setting("muted", false)),
		func(on: bool) -> void:
			_set_setting("muted", on)
			_play(SFX_CHANGE), true)

	# Divider
	var div := ColorRect.new()
	div.color = Color(0.08, 0.08, 0.09, 0.25)
	div.position = Vector2(bx, 358.0)
	div.size = Vector2(btn_w, 2.0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(div)

	var btm_btn := _make_comic_button(Strings.t("pause.exit", "BACK TO MENU"), Vector2(btn_w, 52.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.INK, _Theme.VERMILION, 16)
	btm_btn.position = Vector2(bx, 380.0)
	btm_btn.pressed.connect(_show_confirm)
	box.add_child(btm_btn)

	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.90, 0.90)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(box, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _mode_subtitle() -> String:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg == null:
		return Strings.t("mode.battle.title", "BATTLE")
	var m_id: String = str(cfg.get("mode"))
	var text: String = GameModes.title(m_id).to_upper()
	if GameModes.has_difficulty(m_id):
		var d_id: String = str(cfg.get("difficulty"))
		text += "   •   %s" % Strings.t("diff.%s.title" % d_id, GameModes.difficulty_label(d_id).to_upper())
	elif m_id == "training":
		text = Strings.t("load.training_header", "TRAINING MODE   •   COMBO LAB")
	elif m_id == "deathmatch":
		text = Strings.t("load.dm_header", "DEATHMATCH   •   15 KILLS")
	return text

func _add_quick_toggle(parent: Control, rect: Rect2, label: String, init_on: bool, cb: Callable, is_mute: bool = false) -> void:
	var state := [init_on]
	var bg_col: Color = _Theme.VERMILION if (is_mute and init_on) else (_Theme.INK if not init_on else Color("#2E9E5B"))
	var btn := _make_comic_button("%s: %s" % [label, Strings.t("common.on", "ON") if init_on else Strings.t("common.off", "OFF")], rect.size, bg_col, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 12)
	btn.position = rect.position
	btn.pressed.connect(func() -> void:
		state[0] = not bool(state[0])
		var on: bool = bool(state[0])
		btn.text = "%s: %s" % [label, Strings.t("common.on", "ON") if on else Strings.t("common.off", "OFF")]
		var next_bg: Color = _Theme.VERMILION if (is_mute and on) else (_Theme.INK if not on else Color("#2E9E5B"))
		btn.add_theme_stylebox_override("normal", _Theme.make_box(next_bg, _Theme.INK, 3, _Theme.INK, Vector2(3.0, 3.0)))
		cb.call(on))
	parent.add_child(btn)

func _on_layout() -> void:
	if _layout_editing:
		return
	_play(SFX_SELECT)
	var hud: Node = get_parent()
	if hud != null and hud.has_method("open_layout_editor"):
		_layout_editing = true
		if is_instance_valid(_root):
			_root.visible = false
		var editor: LayoutEditor = hud.call("open_layout_editor")
		if editor != null:
			editor.closed.connect(func(_saved: bool) -> void:
				_layout_editing = false
				if is_instance_valid(_root):
					_root.visible = true)
		else:
			_layout_editing = false
			if is_instance_valid(_root):
				_root.visible = true

func _on_resume() -> void:
	_play(SFX_SELECT)
	_set_frozen(false)
	queue_free()
	resumed.emit()

func _set_frozen(frozen: bool) -> void:
	var world: Node = get_tree().current_scene
	if world != null and world.has_method("set_frozen"):
		world.call("set_frozen", frozen)

func _show_confirm() -> void:
	if _confirm != null and is_instance_valid(_confirm):
		return
	_play(SFX_SELECT)
	var vp: Vector2 = _vp()
	_confirm = Control.new()
	_confirm.name = "ConfirmRoot"
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_confirm)

	var dim := ColorRect.new()
	dim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.add_child(dim)

	var pw: float = minf(500.0, vp.x - 48.0)
	var ph: float = 236.0
	var box := Panel.new()
	box.size = Vector2(pw, ph)
	box.position = (vp - box.size) * 0.5
	box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(8.0, 8.0)))
	_confirm.add_child(box)

	var header := ColorRect.new()
	header.color = _Theme.VERMILION
	header.position = Vector2(4.0, 4.0)
	header.size = Vector2(pw - 8.0, 34.0)
	box.add_child(header)

	var h_lbl := Label.new()
	h_lbl.text = Strings.t("pause.confirm_exit", "CONFIRM EXIT")
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_lbl.size = header.size
	_Theme.style_label(h_lbl, 13, _Theme.PAPER, false, 0, _Theme.INK, true)
	header.add_child(h_lbl)

	var ttl := Label.new()
	ttl.text = Strings.t("pause.exit_title", "SURRENDER / RETURN TO MAIN MENU?")
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.position = Vector2(18.0, 56.0)
	ttl.size = Vector2(pw - 36.0, 42.0)
	_Theme.style_label(ttl, 21, _Theme.INK, true, 0, _Theme.INK)
	box.add_child(ttl)

	var desc := Label.new()
	desc.text = Strings.t("pause.exit_body", "Current match progress will be lost.")
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.position = Vector2(24.0, 102.0)
	desc.size = Vector2(pw - 48.0, 28.0)
	_Theme.style_label(desc, 14, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	box.add_child(desc)

	var yes_btn := _make_comic_button(Strings.t("pause.exit_yes", "YES"), Vector2(160.0, 48.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 16)
	yes_btn.position = Vector2(56.0, 152.0)
	yes_btn.pressed.connect(_on_yes)
	box.add_child(yes_btn)

	var no_btn := _make_comic_button(Strings.t("common.cancel", "CANCEL"), Vector2(160.0, 48.0), _Theme.PAPER, _Theme.INK, _Theme.CHARCOAL, _Theme.PAPER, 16)
	no_btn.position = Vector2(pw - 216.0, 152.0)
	no_btn.pressed.connect(_on_no)
	box.add_child(no_btn)

func _on_yes() -> void:
	_play(SFX_CONFIRM)
	get_tree().paused = false
	ScreenFx.transition_to_scene(START_SCENE, 0.35, _Theme.INK)

func _on_no() -> void:
	_play(SFX_CANCEL)
	if _confirm != null and is_instance_valid(_confirm):
		_confirm.queue_free()
	_confirm = null

func _unhandled_input(event: InputEvent) -> void:
	if _layout_editing:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _confirm != null and is_instance_valid(_confirm):
			_on_no()
		else:
			_on_resume()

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
