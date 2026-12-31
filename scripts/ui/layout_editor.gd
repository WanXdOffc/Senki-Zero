class_name LayoutEditor
extends CanvasLayer

signal closed(saved: bool)

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const TOOLBAR_H := 62.0
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"
const SFX_CHANGE := "res://assets/audio/Menu/chang_btn.ogg"

class _GridOverlay extends Control:
	var grid_step := 40.0
	var top_margin := 62.0

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var line_col := Color(0.957, 0.937, 0.902, 0.08)
		var center_col := Color(0.949, 0.663, 0.0, 0.24)
		var safe_col := Color(0.851, 0.169, 0.169, 0.34)

		var x: float = grid_step
		while x < w:
			draw_line(Vector2(x, top_margin), Vector2(x, h), line_col, 1.0)
			x += grid_step
		var y: float = top_margin + grid_step
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), line_col, 1.0)
			y += grid_step

		draw_line(Vector2(w * 0.5, top_margin), Vector2(w * 0.5, h), center_col, 1.5)
		draw_line(Vector2(0.0, top_margin + (h - top_margin) * 0.5), Vector2(w, top_margin + (h - top_margin) * 0.5), center_col, 1.5)
		draw_rect(Rect2(14.0, top_margin + 12.0, w - 28.0, h - top_margin - 24.0), safe_col, false, 1.5)

var hud: BattleHUD = null
var _hud_scale: float = 1.0
var _design_w: float = 570.0
var _root: Control = null
var _scale_lbl: Label = null
var _coord_pill: PanelContainer = null
var _coord_lbl: Label = null
var _handles: Array = []

var _centers: Dictionary = {}
var _backup_centers: Dictionary = {}
var _edit_scale: float = 1.0
var _backup_scale: float = 1.0

var _drag_id: String = ""
var _grab: Vector2 = Vector2.ZERO
var _closing: bool = false

func open(for_hud: BattleHUD = null) -> void:
	hud = for_hud
	_closing = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 55
	visible = true

	var vp: Vector2 = _vp()
	_hud_scale = vp.y / HudLayout.DESIGN_H
	_design_w = vp.x / _hud_scale

	_edit_scale = HudLayout.button_scale()
	_backup_scale = _edit_scale

	_centers.clear()
	_backup_centers.clear()
	for id in _active_ids():
		var c: Vector2 = _initial_center(str(id))
		_centers[id] = c
		_backup_centers[id] = c

	if not get_viewport().size_changed.is_connected(_on_resized):
		get_viewport().size_changed.connect(_on_resized)
	_build()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _active_ids() -> Array:
	if hud != null and is_instance_valid(hud):
		return hud.layout_ids()
	return HudLayout.order()

func _initial_center(id: String) -> Vector2:
	if hud != null and is_instance_valid(hud):
		return _to_design(hud.layout_center_px(id))
	return HudLayout.center(id, HudLayout.default_center(id, _design_w), _design_w)

func _handle_size_px(id: String) -> Vector2:
	if hud != null and is_instance_valid(hud):
		return hud.layout_size_px(id)
	return HudLayout.default_size_design(id, _edit_scale) * _hud_scale

func _to_design(px: Vector2) -> Vector2:
	return Vector2(px.x / _hud_scale, HudLayout.DESIGN_H - px.y / _hud_scale)

func _to_px(design: Vector2) -> Vector2:
	return Vector2(design.x * _hud_scale, (HudLayout.DESIGN_H - design.y) * _hud_scale)

func _on_resized() -> void:
	if not is_inside_tree() or _closing:
		return
	var vp: Vector2 = _vp()
	_hud_scale = vp.y / HudLayout.DESIGN_H
	_design_w = vp.x / _hud_scale
	_build()

func _build() -> void:
	if not is_inside_tree():
		return
	var vp: Vector2 = _vp()
	_hud_scale = vp.y / HudLayout.DESIGN_H
	_design_w = vp.x / _hud_scale

	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_handles.clear()

	_root = Control.new()
	_root.name = "LayoutRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Dark overlay scrim (denser in standalone Settings mockup mode)
	var scrim := ColorRect.new()
	scrim.color = Color(0.06, 0.07, 0.09, 0.88 if hud == null else 0.54)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(scrim)

	# Thin alignment grid & center guide lines
	var grid := _GridOverlay.new()
	grid.size = vp
	grid.top_margin = TOOLBAR_H
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(grid)

	if hud == null:
		_build_standalone_hud_ghosts(vp)

	_build_handles()
	_build_coord_pill()
	_build_toolbar(vp)

func _build_standalone_hud_ghosts(vp: Vector2) -> void:
	# Subtle top-left status bar ghost & top-right minimap ghost for framing reference
	var status_ghost := Panel.new()
	status_ghost.position = Vector2(18.0, TOOLBAR_H + 14.0)
	status_ghost.size = Vector2(280.0, 62.0)
	status_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_ghost.add_theme_stylebox_override("panel", _Theme.make_box(Color(0.14, 0.15, 0.17, 0.45), Color(0.95, 0.94, 0.90, 0.25), 2, _Theme.INK, Vector2.ZERO))
	_root.add_child(status_ghost)

	var st_lbl := Label.new()
	st_lbl.text = Strings.t("editor.ghost_status", "HP / CKR STATUS AREA")
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	st_lbl.size = status_ghost.size
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(st_lbl, 11, Color(0.95, 0.94, 0.90, 0.40), false, 0, _Theme.INK, true)
	status_ghost.add_child(st_lbl)

	var mini_ghost := Panel.new()
	mini_ghost.position = Vector2(vp.x - 246.0, TOOLBAR_H + 14.0)
	mini_ghost.size = Vector2(228.0, 114.0)
	mini_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_ghost.add_theme_stylebox_override("panel", _Theme.make_box(Color(0.14, 0.15, 0.17, 0.45), Color(0.95, 0.94, 0.90, 0.25), 2, _Theme.INK, Vector2.ZERO))
	_root.add_child(mini_ghost)

	var mm_lbl := Label.new()
	mm_lbl.text = Strings.t("editor.ghost_minimap", "MINIMAP / PAUSE")
	mm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mm_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mm_lbl.size = mini_ghost.size
	mm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(mm_lbl, 11, Color(0.95, 0.94, 0.90, 0.40), false, 0, _Theme.INK, true)
	mini_ghost.add_child(mm_lbl)

func _build_toolbar(vp: Vector2) -> void:
	var bar := ColorRect.new()
	bar.color = _Theme.INK
	bar.position = Vector2.ZERO
	bar.size = Vector2(vp.x, TOOLBAR_H)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bar)

	var line := ColorRect.new()
	line.color = _Theme.VERMILION
	line.position = Vector2(0.0, TOOLBAR_H - 3.0)
	line.size = Vector2(vp.x, 3.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(line)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("editor.title", "LAYOUT EDITOR")
	title_lbl.position = Vector2(20.0, 6.0)
	title_lbl.size = Vector2(260.0, 30.0)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 22, _Theme.PAPER, true, 2, _Theme.INK)
	bar.add_child(title_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = Strings.t("editor.hint_sub", "DRAG CONTROLS TO REPOSITION")
	hint_lbl.position = Vector2(22.0, 36.0)
	hint_lbl.size = Vector2(280.0, 18.0)
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(hint_lbl, 10, _Theme.OCHRE, false, 0, _Theme.INK, true)
	bar.add_child(hint_lbl)

	# Center Scale Slider
	var scale_x: float = clampf(vp.x * 0.28, 300.0, 420.0)
	var sc_title := Label.new()
	sc_title.text = Strings.t("editor.scale", "SCALE")
	sc_title.position = Vector2(scale_x, 18.0)
	sc_title.size = Vector2(58.0, 24.0)
	sc_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sc_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sc_title, 12, _Theme.PAPER, false, 0, _Theme.INK, true)
	bar.add_child(sc_title)

	var slider := HSlider.new()
	slider.min_value = HudLayout.SCALE_MIN
	slider.max_value = HudLayout.SCALE_MAX
	slider.step = HudLayout.SCALE_STEP
	slider.value = _edit_scale
	slider.position = Vector2(scale_x + 58.0, 16.0)
	slider.size = Vector2(180.0, 28.0)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_on_scale_slider)
	bar.add_child(slider)

	_scale_lbl = Label.new()
	_scale_lbl.text = "%d%%" % roundi(_edit_scale * 100.0)
	_scale_lbl.position = Vector2(scale_x + 244.0, 18.0)
	_scale_lbl.size = Vector2(56.0, 24.0)
	_scale_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scale_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_scale_lbl, 14, _Theme.OCHRE, false, 0, _Theme.INK, true)
	bar.add_child(_scale_lbl)

	# Right Toolbar Action Buttons
	var save_btn := _toolbar_btn(Strings.t("editor.save", "SAVE & EXIT"), Vector2(154.0, 40.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK)
	save_btn.position = Vector2(vp.x - 168.0, 10.0)
	save_btn.pressed.connect(_on_save)
	bar.add_child(save_btn)

	var cancel_btn := _toolbar_btn(Strings.t("editor.cancel", "CANCEL"), Vector2(114.0, 40.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.PAPER, _Theme.INK)
	cancel_btn.position = Vector2(vp.x - 294.0, 10.0)
	cancel_btn.pressed.connect(_on_cancel)
	bar.add_child(cancel_btn)

	var reset_btn := _toolbar_btn(Strings.t("editor.reset", "RESET DEFAULT"), Vector2(154.0, 40.0), _Theme.OCHRE, _Theme.INK, _Theme.PAPER, _Theme.INK)
	reset_btn.position = Vector2(vp.x - 460.0, 10.0)
	reset_btn.pressed.connect(_on_reset)
	bar.add_child(reset_btn)

func _toolbar_btn(text: String, sz: Vector2, bg: Color, fg: Color, hover_bg: Color, hover_fg: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", hover_fg)
	btn.add_theme_color_override("font_pressed_color", _Theme.PAPER)
	btn.add_theme_stylebox_override("normal", _Theme.make_box(bg, _Theme.PAPER, 2, _Theme.INK, Vector2(3.0, 3.0)))
	btn.add_theme_stylebox_override("hover", _Theme.make_box(hover_bg, _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0)))
	btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.OCHRE, 2, _Theme.INK, Vector2(1.0, 1.0)))
	return btn

func _build_handles() -> void:
	_handles.clear()
	for raw_id in _active_ids():
		var id: String = str(raw_id)
		var center: Vector2 = _to_px(_centers.get(id, HudLayout.default_center(id, _design_w)))
		var sz: Vector2 = _handle_size_px(id)
		var rect := Rect2(center - sz * 0.5, sz)

		var panel := Panel.new()
		panel.position = rect.position
		panel.size = rect.size
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _handle_style(_Theme.OCHRE, 0.14, 2))
		_root.add_child(panel)

		# Show actual sprite preview inside handle when in standalone Settings mode
		var preview: TextureRect = null
		if hud == null:
			var tex: Texture2D = UiAtlas.texture("UI", HudLayout.mockup_frame(id))
			if tex != null:
				preview = TextureRect.new()
				preview.texture = tex
				preview.position = Vector2(2.0, 2.0)
				preview.size = Vector2(maxf(8.0, sz.x - 4.0), maxf(8.0, sz.y - 4.0))
				preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				preview.modulate = Color(1.0, 1.0, 1.0, 0.88)
				preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
				panel.add_child(preview)

		# Compact label pill anchored neatly at top edge
		var pill := PanelContainer.new()
		var psb := _Theme.make_box(_Theme.INK, _Theme.OCHRE, 2, _Theme.INK, Vector2.ZERO)
		psb.content_margin_left = 6.0
		psb.content_margin_right = 6.0
		psb.content_margin_top = 1.0
		psb.content_margin_bottom = 1.0
		pill.add_theme_stylebox_override("panel", psb)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(pill)

		var lbl := Label.new()
		lbl.text = HudLayout.short_label(id)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(lbl, 10, _Theme.PAPER, false, 0, _Theme.INK, true)
		pill.add_child(lbl)
		pill.position = Vector2(rect.position.x + rect.size.x * 0.5 - 26.0, maxf(TOOLBAR_H + 4.0, rect.position.y - 20.0))

		_handles.append({
			"id": id,
			"rect": rect,
			"panel": panel,
			"preview": preview,
			"pill": pill,
			"lbl": lbl,
		})

func _build_coord_pill() -> void:
	_coord_pill = PanelContainer.new()
	var sb := _Theme.make_box(_Theme.VERMILION, _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0))
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	_coord_pill.add_theme_stylebox_override("panel", sb)
	_coord_pill.visible = false
	_coord_pill.z_index = 20
	_coord_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_coord_pill)

	_coord_lbl = Label.new()
	_coord_lbl.text = "X: 0%  Y: 0%"
	_coord_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_coord_lbl, 11, _Theme.PAPER, false, 0, _Theme.INK, true)
	_coord_pill.add_child(_coord_lbl)

func _handle_style(border_col: Color, fill_alpha: float, border_w: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(border_col.r, border_col.g, border_col.b, fill_alpha)
	st.border_color = border_col
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(0)
	st.anti_aliasing = false
	return st

func _on_scale_slider(value: float) -> void:
	_edit_scale = clampf(value, HudLayout.SCALE_MIN, HudLayout.SCALE_MAX)
	if is_instance_valid(_scale_lbl):
		_scale_lbl.text = "%d%%" % roundi(_edit_scale * 100.0)
	if hud != null and is_instance_valid(hud):
		hud.set_button_scale(_edit_scale)
		for id in _centers:
			hud.set_layout_center_px(str(id), _to_px(_centers[id]))
	_resize_all_handles()

func _resize_all_handles() -> void:
	for h in _handles:
		var id: String = str(h["id"])
		var center: Vector2 = _to_px(_centers.get(id, HudLayout.default_center(id, _design_w)))
		var sz: Vector2 = _handle_size_px(id)
		var rect := Rect2(center - sz * 0.5, sz)
		h["rect"] = rect
		var panel: Panel = h["panel"]
		panel.position = rect.position
		panel.size = rect.size
		var preview: TextureRect = h["preview"]
		if preview != null and is_instance_valid(preview):
			preview.size = Vector2(maxf(8.0, sz.x - 4.0), maxf(8.0, sz.y - 4.0))
		var pill: PanelContainer = h["pill"]
		pill.position = Vector2(rect.position.x + rect.size.x * 0.5 - pill.size.x * 0.5, maxf(TOOLBAR_H + 4.0, rect.position.y - 22.0))

func _input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_cancel()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.y > TOOLBAR_H:
				_begin_drag(event.position)
				if _drag_id != "":
					get_viewport().set_input_as_handled()
		else:
			if _drag_id != "":
				_end_drag()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _drag_id != "":
			_move_drag(event.position)
			get_viewport().set_input_as_handled()

func _begin_drag(pos: Vector2) -> void:
	_drag_id = ""
	for i in range(_handles.size() - 1, -1, -1):
		var h: Dictionary = _handles[i]
		if (h["rect"] as Rect2).has_point(pos):
			_drag_id = str(h["id"])
			var center_px: Vector2 = _to_px(_centers[_drag_id])
			_grab = pos - center_px
			_set_handle_active(_drag_id, true)
			_update_coord_pill(_drag_id, center_px)
			return

func _move_drag(pos: Vector2) -> void:
	var sz: Vector2 = _handle_size_px(_drag_id)
	var center: Vector2 = _clamp_center(pos - _grab, sz)
	_centers[_drag_id] = _to_design(center)
	if hud != null and is_instance_valid(hud):
		hud.set_layout_center_px(_drag_id, center)
	_move_handle(_drag_id, center)
	_update_coord_pill(_drag_id, center)

func _end_drag() -> void:
	if _drag_id != "":
		_set_handle_active(_drag_id, false)
	if is_instance_valid(_coord_pill):
		_coord_pill.visible = false
	_drag_id = ""

func _update_coord_pill(id: String, center_px: Vector2) -> void:
	if not is_instance_valid(_coord_pill) or not is_instance_valid(_coord_lbl):
		return
	var vp: Vector2 = _vp()
	var nx: int = roundi(center_px.x / maxf(1.0, vp.x) * 100.0)
	var ny: int = roundi(center_px.y / maxf(1.0, vp.y) * 100.0)
	_coord_lbl.text = "%s   X:%d%%  Y:%d%%" % [HudLayout.short_label(id), nx, ny]
	_coord_pill.visible = true
	var sz: Vector2 = _handle_size_px(id)
	var px: float = clampf(center_px.x - 66.0, 12.0, vp.x - 160.0)
	var py: float = center_px.y + sz.y * 0.5 + 8.0
	if py + 28.0 > vp.y - 8.0:
		py = maxf(TOOLBAR_H + 6.0, center_px.y - sz.y * 0.5 - 48.0)
	_coord_pill.position = Vector2(px, py)

func _clamp_center(center: Vector2, sz: Vector2) -> Vector2:
	var vp: Vector2 = _vp()
	var half: Vector2 = sz * 0.5
	var min_x: float = minf(half.x + 4.0, vp.x * 0.5)
	var min_y: float = minf(TOOLBAR_H + half.y + 4.0, vp.y * 0.5)
	return Vector2(
		clampf(center.x, min_x, maxf(min_x, vp.x - half.x - 4.0)),
		clampf(center.y, min_y, maxf(min_y, vp.y - half.y - 4.0)))

func _move_handle(id: String, center: Vector2) -> void:
	for h in _handles:
		if str(h["id"]) != id:
			continue
		var sz: Vector2 = (h["rect"] as Rect2).size
		var rect := Rect2(center - sz * 0.5, sz)
		h["rect"] = rect
		var panel: Control = h["panel"]
		var pill: Control = h["pill"]
		panel.position = rect.position
		pill.position = Vector2(rect.position.x + rect.size.x * 0.5 - pill.size.x * 0.5, maxf(TOOLBAR_H + 4.0, rect.position.y - 22.0))
		return

func _set_handle_active(id: String, active: bool) -> void:
	for h in _handles:
		if str(h["id"]) != id:
			continue
		var panel: Panel = h["panel"]
		if is_instance_valid(panel):
			panel.add_theme_stylebox_override("panel",
				_handle_style(_Theme.VERMILION if active else _Theme.OCHRE, 0.28 if active else 0.14, 3 if active else 2))
		var lbl: Label = h["lbl"]
		if is_instance_valid(lbl):
			lbl.add_theme_color_override("font_color", _Theme.OCHRE if active else _Theme.PAPER)
		return

func _on_reset() -> void:
	_play(SFX_CHANGE)
	_edit_scale = 1.0
	if is_instance_valid(_scale_lbl):
		_scale_lbl.text = "100%"
	for id in _active_ids():
		var d: Vector2 = HudLayout.default_center(str(id), _design_w)
		_centers[id] = d
		if hud != null and is_instance_valid(hud):
			hud.set_layout_center_px(str(id), _to_px(d))
	if hud != null and is_instance_valid(hud):
		hud.set_button_scale(1.0)
	_build()

func _on_save() -> void:
	if _closing:
		return
	_closing = true
	HudLayout.set_button_scale(_edit_scale)
	HudLayout.save_centers(_centers, _design_w)
	if hud != null and is_instance_valid(hud):
		hud.set_button_scale(_edit_scale)
		for id in _centers:
			hud.set_layout_center_px(str(id), _to_px(_centers[id]))
	_play(SFX_CONFIRM)
	closed.emit(true)
	_close()

func _on_cancel() -> void:
	if _closing:
		return
	_closing = true
	if hud != null and is_instance_valid(hud):
		HudLayout.set_button_scale(_backup_scale)
		hud.set_button_scale(_backup_scale)
		for id in _backup_centers:
			hud.set_layout_center_px(str(id), _to_px(_backup_centers[id]))
	_play(SFX_CANCEL)
	closed.emit(false)
	_close()

func _close() -> void:
	visible = false
	queue_free()

func _play(path: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path)
