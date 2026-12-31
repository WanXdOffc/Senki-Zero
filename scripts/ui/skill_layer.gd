extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const SELECT_SCENE := "res://scenes/select.tscn"
const SELECT_MUSIC := "res://assets/audio/Music/select_music.ogg"
const SFX_CHANGE := "res://assets/audio/Menu/chang_btn.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

const HEADER_H := 68.0

const FORM_CHAINS := {
	"Naruto": ["Naruto", "SageNaruto", "RikudoNaruto"],
	"Sasuke": ["Sasuke", "ImmortalSasuke"],
	"Pain": ["Pain", "Nagato"],
	"Jiraiya": ["Jiraiya", "SageJiraiya"],
	"Lee": ["Lee", "RockLee"],
}

const DISPLAY_NAMES := {
	"SageNaruto": "SAGE NARUTO",
	"RikudoNaruto": "RIKUDO NARUTO",
	"ImmortalSasuke": "IMMORTAL SASUKE",
	"SageJiraiya": "SAGE JIRAIYA",
	"RockLee": "EIGHT GATES LEE",
}

const FULL2 := ["Hinata", "Sakura", "Ino", "Tsunade", "Tenten", "Konan", "Karin"]

var _root: Control = null
var _base_hero: String = "Naruto"
var _forms: Array = ["Naruto"]
var _form_idx: int = 0
var _leaving: bool = false
var _portrait_flash: ColorRect = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", SELECT_MUSIC)

	var cfg: Node = get_node_or_null("/root/GameConfig")
	var raw_hero: String = ""
	if cfg != null:
		raw_hero = str(cfg.get("view_name"))
		if raw_hero == "":
			raw_hero = str(cfg.get("player_name"))
	if raw_hero == "":
		raw_hero = "Naruto"

	var save: Node = get_node_or_null("/root/SaveGame")
	_base_hero = str(save.call("canonical_hero", raw_hero)) if save != null else raw_hero
	if FORM_CHAINS.has(_base_hero):
		_forms = FORM_CHAINS[_base_hero]
		var existing_idx: int = _forms.find(raw_hero)
		_form_idx = existing_idx if existing_idx >= 0 else 0
	else:
		_forms = [_base_hero]
		_form_idx = 0

	_root = Control.new()
	_root.name = "SkillRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(_build)
	_build()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _current_hero() -> String:
	return str(_forms[_form_idx])

func _display_name(hero: String) -> String:
	if DISPLAY_NAMES.has(hero):
		return str(DISPLAY_NAMES[hero])
	return hero.to_upper()

func _rank_for_wins(wins: int) -> Dictionary:
	if wins >= 300:
		return {"label": "SSS", "color": _Theme.OCHRE}
	if wins >= 200:
		return {"label": "SS", "color": _Theme.OCHRE}
	if wins >= 100:
		return {"label": "S", "color": _Theme.VERMILION}
	if wins >= 50:
		return {"label": "A", "color": _Theme.VERMILION}
	if wins >= 25:
		return {"label": "B", "color": Color("#3B82C4")}
	return {"label": "C", "color": Color("#6B7280")}

func _time_text(seconds: int) -> String:
	if seconds <= 0:
		return "--:--:--"
	return "%02d:%02d:%02d" % [int(seconds / 3600.0), int(seconds / 60.0) % 60, seconds % 60]

func _build() -> void:
	for c in _root.get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	_build_bg(vp)
	_build_header(vp)

	var left_w: float = clampf(vp.x * 0.36, 370.0, 480.0)
	var content_top: float = HEADER_H + 18.0
	var content_h: float = vp.y - content_top - 22.0
	_build_left_column(Rect2(28.0, content_top, left_w, content_h))

	var right_x: float = 28.0 + left_w + 26.0
	var right_w: float = vp.x - right_x - 28.0
	_build_right_column(Rect2(right_x, content_top, right_w, content_h))

func _build_bg(vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 0.40)
		mat.set_shader_parameter("split_slope", -0.11)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.18)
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

	var accent := ColorRect.new()
	accent.color = _Theme.VERMILION
	accent.position = Vector2(0.0, HEADER_H - 4.0)
	accent.size = Vector2(vp.x, 4.0)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(accent)

	var back_btn := _make_comic_button(Strings.t("common.back", "◂  BACK"), Vector2(124.0, 42.0), _Theme.PAPER, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 14)
	back_btn.position = Vector2(24.0, 12.0)
	back_btn.pressed.connect(_on_back)
	_root.add_child(back_btn)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("skill.header", "SKILL INFO")
	title_lbl.position = Vector2(168.0, 10.0)
	title_lbl.size = Vector2(380.0, 46.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 34, _Theme.PAPER, true, 4, _Theme.INK)
	title_lbl.add_theme_color_override("font_shadow_color", _Theme.VERMILION)
	title_lbl.add_theme_constant_override("shadow_offset_x", 3)
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_root.add_child(title_lbl)

	var hero: String = _current_hero()
	var tag_txt: String = _display_name(hero)
	if _forms.size() > 1:
		tag_txt += "  •  " + Strings.t("skill.form_fmt", "FORM %d/%d", [_form_idx + 1, _forms.size()])
	var badge := _Theme.make_badge(tag_txt, _Theme.OCHRE if _form_idx > 0 else _Theme.VERMILION,
		_Theme.INK if _form_idx > 0 else _Theme.PAPER, _Theme.INK, 13, Vector2(4.0, 4.0))
	badge.position = Vector2(vp.x - 328.0, 15.0)
	badge.custom_minimum_size = Vector2(300.0, 36.0)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(badge)
	var txt := badge.find_child("Text", true, false)
	if txt is Label:
		(txt as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(txt as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _build_left_column(area: Rect2) -> void:
	var hero: String = _current_hero()
	var wins: int = 0
	var best: int = 0
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		wins = int(save.call("read_wins", _base_hero))
		best = int(save.call("read_best_time", _base_hero))
	var rk: Dictionary = _rank_for_wins(wins)

	var has_forms: bool = _forms.size() > 1
	var btn_space: float = 64.0 if has_forms else 0.0
	var stats_h: float = 104.0
	var portrait_h: float = area.size.y - stats_h - btn_space - 16.0 - (12.0 if has_forms else 0.0)

	# Portrait frame
	var frame := Panel.new()
	frame.position = area.position
	frame.size = Vector2(area.size.x, portrait_h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 4, _Theme.VERMILION, Vector2(6.0, 6.0)))
	_root.add_child(frame)

	var clip := Control.new()
	clip.position = Vector2(4.0, 4.0)
	clip.size = frame.size - Vector2(8.0, 8.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	# Diagonal accent slash
	var slash := Polygon2D.new()
	slash.color = _Theme.OCHRE if _form_idx > 0 else _Theme.VERMILION
	slash.polygon = PackedVector2Array([
		Vector2(clip.size.x * 0.48, 0.0),
		Vector2(clip.size.x, 0.0),
		Vector2(clip.size.x, clip.size.y * 0.72),
		Vector2(clip.size.x * 0.22, clip.size.y * 0.72),
	])
	clip.add_child(slash)

	# Full portrait with safe fallback to Select half portrait (covers RockLee)
	var ptex: Texture2D = null
	if FULL2.has(hero) and wins >= 100:
		ptex = UiAtlas.texture("Record", "%s_full2.png" % hero)
	if ptex == null:
		ptex = UiAtlas.texture("Record", "%s_full.png" % hero)
	if ptex == null:
		ptex = UiAtlas.texture("Select", "%s_half.png" % hero)
	if ptex == null:
		ptex = UiAtlas.texture("Select", "%s_half.png" % _base_hero)

	if ptex != null:
		var sil := TextureRect.new()
		sil.texture = ptex
		sil.position = Vector2(12.0, 14.0)
		sil.size = Vector2(clip.size.x - 16.0, clip.size.y - 68.0)
		sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sil.material = _Theme.make_silhouette_material(_Theme.INK)
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(sil)

		var tr := TextureRect.new()
		tr.texture = ptex
		tr.position = Vector2(4.0, 8.0)
		tr.size = Vector2(clip.size.x - 8.0, clip.size.y - 68.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(tr)

	# Bottom nameplate inside portrait frame
	var plate := ColorRect.new()
	plate.color = _Theme.INK
	plate.position = Vector2(0.0, clip.size.y - 54.0)
	plate.size = Vector2(clip.size.x, 54.0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(plate)

	var line := ColorRect.new()
	line.color = _Theme.OCHRE if _form_idx > 0 else _Theme.VERMILION
	line.position = Vector2(0.0, clip.size.y - 54.0)
	line.size = Vector2(clip.size.x, 4.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(line)

	var name_lbl := Label.new()
	name_lbl.text = _display_name(hero)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.position = Vector2(8.0, clip.size.y - 48.0)
	name_lbl.size = Vector2(clip.size.x - 16.0, 44.0)
	name_lbl.clip_text = true
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(name_lbl, 26, _Theme.PAPER, true, 2, _Theme.INK)
	clip.add_child(name_lbl)

	_portrait_flash = ColorRect.new()
	_portrait_flash.color = Color(_Theme.OCHRE.r, _Theme.OCHRE.g, _Theme.OCHRE.b, 0.0)
	_portrait_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_portrait_flash)

	# Stats Card (Rank, Wins, Best Time)
	var stats_y: float = area.position.y + portrait_h + 16.0
	var stats := Panel.new()
	stats.position = Vector2(area.position.x, stats_y)
	stats.size = Vector2(area.size.x, stats_h)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	_root.add_child(stats)

	var col_w: float = (stats.size.x - 24.0) / 3.0
	_add_stat_cell(stats, Rect2(12.0, 12.0, col_w - 6.0, stats_h - 24.0), Strings.t("skill.mastery", "MASTERY"), str(rk["label"]), rk["color"], _Theme.INK if rk["color"] == _Theme.OCHRE else _Theme.PAPER)
	_add_stat_cell(stats, Rect2(12.0 + col_w, 12.0, col_w - 6.0, stats_h - 24.0), Strings.t("skill.victories", "VICTORIES"), str(wins), _Theme.INK, _Theme.PAPER)
	_add_stat_cell(stats, Rect2(12.0 + col_w * 2.0, 12.0, col_w, stats_h - 24.0), Strings.t("skill.best_time", "BEST TIME"), _time_text(best), _Theme.INK, _Theme.OCHRE)

	if has_forms:
		var form_btn := _make_comic_button(Strings.t("skill.preview_form_fmt", "PREVIEW FORM  ▸   (%d / %d)", [_form_idx + 1, _forms.size()]),
			Vector2(area.size.x, 52.0), _Theme.OCHRE, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 16)
		form_btn.position = Vector2(area.position.x, stats_y + stats_h + 14.0)
		form_btn.pressed.connect(_on_preview_form)
		_root.add_child(form_btn)

func _add_stat_cell(parent: Control, rect: Rect2, title: String, value: String, bg: Color, fg: Color) -> void:
	var box := ColorRect.new()
	box.color = bg
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.position = Vector2(2.0, 8.0)
	t_lbl.size = Vector2(rect.size.x - 4.0, 18.0)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(t_lbl, 10, fg, false, 0, _Theme.INK, true)
	t_lbl.modulate.a = 0.82
	box.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = value
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v_lbl.position = Vector2(2.0, 26.0)
	v_lbl.size = Vector2(rect.size.x - 4.0, rect.size.y - 32.0)
	v_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(v_lbl, 24 if value.length() <= 4 else 18, fg, true if value.length() <= 4 else false, 0, _Theme.INK, true)
	box.add_child(v_lbl)

func _build_right_column(area: Rect2) -> void:
	var hero: String = _current_hero()
	var gap: float = 12.0
	var card_h: float = (area.size.y - gap * 4.0) / 5.0

	for i in 5:
		var idx: int = i + 1
		var is_ougi1: bool = (idx == 4)
		var is_ougi2: bool = (idx == 5)
		var pill_text: String = Strings.t("skill.ougi_fmt", "OUGI %d", [2]) if is_ougi2 else (Strings.t("skill.ougi_fmt", "OUGI %d", [1]) if is_ougi1 else Strings.t("skill.slot_fmt", "SKILL %d", [idx]))
		var pill_bg: Color = _Theme.OCHRE if is_ougi2 else (_Theme.VERMILION if is_ougi1 else _Theme.CHARCOAL)
		var pill_fg: Color = _Theme.INK if is_ougi2 else _Theme.PAPER
		var accent: Color = _Theme.OCHRE if is_ougi2 else (_Theme.VERMILION if is_ougi1 else _Theme.INK)

		var card := Panel.new()
		card.position = Vector2(area.position.x, area.position.y + i * (card_h + gap))
		card.size = Vector2(area.size.x, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 3, accent, Vector2(5.0, 5.0)))
		_root.add_child(card)

		# Left icon frame
		var icon_sz: float = clampf(card_h - 24.0, 62.0, 84.0)
		var icon_bg := ColorRect.new()
		icon_bg.color = _Theme.INK
		icon_bg.position = Vector2(12.0, (card_h - icon_sz) * 0.5)
		icon_bg.size = Vector2(icon_sz, icon_sz)
		icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon_bg)

		var icon_tex: Texture2D = UiAtlas.texture("UI", "%s_skill%d.png" % [hero, idx])
		if icon_tex == null:
			icon_tex = UiAtlas.texture("UI", "%s_skill%d.png" % [_base_hero, idx])
		if icon_tex != null:
			var tr := TextureRect.new()
			tr.texture = icon_tex
			tr.position = Vector2(3.0, 3.0)
			tr.size = Vector2(icon_sz - 6.0, icon_sz - 6.0)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_bg.add_child(tr)

		# Parse title & description from SkillLabels
		var raw: String = SkillLabels.get_text(hero, idx)
		if raw == "":
			raw = SkillLabels.get_text(_base_hero, idx)
		var s_title: String = Strings.t("skill.jutsu_fmt", "JUTSU %d", [idx])
		var s_desc: String = Strings.t("skill.no_desc", "No skill description available.")
		if raw != "":
			var sep: int = raw.find(":")
			if sep != -1:
				s_title = raw.substr(0, sep).strip_edges()
				s_desc = raw.substr(sep + 1).strip_edges()
			else:
				s_title = pill_text
				s_desc = raw

		var text_x: float = icon_sz + 26.0
		var text_w: float = area.size.x - text_x - 16.0

		var pill := ColorRect.new()
		pill.color = pill_bg
		pill.position = Vector2(text_x, 12.0)
		pill.size = Vector2(74.0, 22.0)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pill)

		var p_lbl := Label.new()
		p_lbl.text = pill_text
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p_lbl.size = pill.size
		p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(p_lbl, 11, pill_fg, false, 0, _Theme.INK, true)
		pill.add_child(p_lbl)

		var name_lbl := Label.new()
		name_lbl.text = s_title.to_upper()
		name_lbl.position = Vector2(text_x + 84.0, 9.0)
		name_lbl.size = Vector2(text_w - 84.0, 28.0)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(name_lbl, 15, _Theme.INK, false, 0, _Theme.INK, true)
		card.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = s_desc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.position = Vector2(text_x, 38.0)
		desc_lbl.size = Vector2(text_w, maxf(34.0, card_h - 46.0))
		desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(desc_lbl, 13, _Theme.CHARCOAL, false, 0, _Theme.INK, false)
		card.add_child(desc_lbl)

func _on_preview_form() -> void:
	if _leaving or _forms.size() <= 1:
		return
	_form_idx = (_form_idx + 1) % _forms.size()
	_play(SFX_CHANGE)
	_build()
	if is_instance_valid(_portrait_flash):
		_portrait_flash.color = Color(_Theme.OCHRE.r, _Theme.OCHRE.g, _Theme.OCHRE.b, 0.6)
		var tw := create_tween()
		tw.tween_property(_portrait_flash, "color:a", 0.0, 0.18)

func _on_back() -> void:
	if _leaving:
		return
	_leaving = true
	_play(SFX_CANCEL)
	ScreenFx.transition_to_scene(SELECT_SCENE, 0.28, _Theme.INK)

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("pause"):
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
