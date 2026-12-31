extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const MODE_SELECT_SCENE := "res://scenes/mode_select.tscn"
const SKILL_SCENE := "res://scenes/skill.tscn"
const LOAD_SCENE := "res://scenes/load.tscn"

const SELECT_MUSIC := "res://assets/audio/Music/select_music.ogg"
const SFX_SELECT := "res://assets/audio/Menu/select.ogg"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CONFIRM2 := "res://assets/audio/Menu/confirm2.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

const AKATSUKI := ["Itachi", "Kisame", "Pain", "Konan", "Deidara", "Hidan", "Kakuzu", "Tobi"]
const SAND_TAKA := ["Gaara", "Kankuro", "Chiyo", "Sasuke", "Karin", "Suigetsu", "Jugo", "Orochimaru", "Kimimaro"]

const GRID_COLS := 6
const HEADER_H := 68.0
const FOOTER_H := 76.0

var _root: Control = null
var _showcase_content: Control = null
var _showcase_flash: ColorRect = null
var _target_lbl: Label = null
var _select_btn: Button = null
var _team_container: Control = null
var _card_refs: Dictionary = {}

var _preview: String = "Naruto"
var _target: String = "player"
var _slots: Dictionary = {"player": 0, "enemy": 0}
var _leaving: bool = false
var _map_overlay: Control = null
var _map_preview_box: Control = null
var _map_card_refs: Dictionary = {}
var _selected_map_id: int = 0
var _showcase_tw: Tween = null
var _flash_tw: Tween = null

func _ready() -> void:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	var mode_id: String = str(cfg.get("mode")) if cfg != null else "1v1"
	if bool(GameModes.get_mode(mode_id).get("no_pick", false)):
		if cfg != null:
			cfg.call("randomize_map")
		ScreenFx.transition_to_scene(LOAD_SCENE, 0.35, _Theme.INK)
		return

	set_anchors_preset(Control.PRESET_FULL_RECT)
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", SELECT_MUSIC)

	if cfg != null:
		cfg.call("resize_rosters", mode_id)
		_slots["player"] = maxi(0, int(cfg.call("first_empty_slot", "player")))
		_slots["enemy"] = maxi(0, int(cfg.call("first_empty_slot", "enemy")))
		if not _side_needs_pick(_target) and _side_needs_pick("enemy"):
			_target = "enemy"
		var view_h: String = str(cfg.get("view_name"))
		var p1_h: String = str(cfg.get("player_name"))
		if _known_hero(view_h):
			_preview = view_h
		elif _known_hero(p1_h):
			_preview = p1_h
		else:
			_preview = "Naruto"

	_root = Control.new()
	_root.name = "SelectRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(_build)
	_build()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _known_hero(hero: String) -> bool:
	return GameModes.HEROES.has(hero)

func _mode_id() -> String:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	return str(cfg.get("mode")) if cfg != null else "1v1"

func _roster(side: String) -> Array:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		return cfg.call("roster", side)
	return [""]

func _side_needs_pick(side: String) -> bool:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		return int(cfg.call("first_empty_slot", side)) != -1
	return false

func _faction_info(hero: String) -> Dictionary:
	if AKATSUKI.has(hero):
		return {"name": Strings.t("select.faction_akatsuki", "AKATSUKI"), "color": _Theme.VERMILION, "bg": _Theme.CHARCOAL}
	if SAND_TAKA.has(hero):
		return {"name": Strings.t("select.faction_shinobi", "SHINOBI"), "color": _Theme.OCHRE, "bg": _Theme.CHARCOAL}
	return {"name": Strings.t("select.faction_konoha", "KONOHA"), "color": _Theme.VERMILION, "bg": _Theme.PAPER}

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

func _assigned_map() -> Dictionary:
	var out: Dictionary = {}
	for side in ["player", "enemy"]:
		var team: Array = _roster(side)
		for i in team.size():
			var h: String = str(team[i])
			if h != "" and not out.has(h):
				out[h] = {"side": side, "index": i}
	return out

func _role_tag(side: String, index: int) -> String:
	if side == "player":
		return Strings.t("select.role_p1", "P1") if index == 0 else Strings.t("select.role_ally_fmt", "ALLY %d", [index])
	if _mode_id() == "training":
		return Strings.t("select.role_dummy", "DUMMY")
	return Strings.t("select.role_com_fmt", "COM %d", [index + 1])

# ---------------------------------------------------------------------------
# Full Scene Layout (1280x720 Responsive Sumi-Manga)
# ---------------------------------------------------------------------------

func _build() -> void:
	_card_refs.clear()
	for c in _root.get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	_build_bg(vp)
	_build_header(vp)

	var left_w: float = clampf(vp.x * 0.35, 360.0, 470.0)
	var content_top: float = HEADER_H + 14.0
	var content_h: float = vp.y - content_top - 18.0
	_build_left_panel(Rect2(24.0, content_top, left_w, content_h))

	var right_x: float = 24.0 + left_w + 20.0
	var right_w: float = vp.x - right_x - 24.0
	_build_right_panel(Rect2(right_x, content_top, right_w, content_h))

	_refresh_showcase(false)
	_refresh_team_slots()
	_refresh_cards()

func _build_bg(vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 0.385)
		mat.set_shader_parameter("split_slope", -0.10)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.20)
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
	title_lbl.text = Strings.t("select.header", "SELECT SHINOBI")
	title_lbl.position = Vector2(168.0, 10.0)
	title_lbl.size = Vector2(460.0, 46.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 34, _Theme.PAPER, true, 4, _Theme.INK)
	title_lbl.add_theme_color_override("font_shadow_color", _Theme.VERMILION)
	title_lbl.add_theme_constant_override("shadow_offset_x", 3)
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_root.add_child(title_lbl)

	var cfg: Node = get_node_or_null("/root/GameConfig")
	var m_id: String = _mode_id()
	var mode_text: String = GameModes.title(m_id).to_upper()
	if GameModes.has_difficulty(m_id) and cfg != null:
		var d_id: String = str(cfg.get("difficulty"))
		var d_label: String = Strings.t("diff.%s.title" % d_id, GameModes.difficulty_label(d_id).to_upper())
		mode_text = "%s  •  %s" % [mode_text, d_label]
	elif m_id == "training":
		mode_text = Strings.t("select.training_badge", "TRAINING MODE")
	var mode_badge := _Theme.make_badge(mode_text, _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, 13, Vector2(4.0, 4.0))
	mode_badge.position = Vector2(vp.x - 320.0, 15.0)
	mode_badge.custom_minimum_size = Vector2(292.0, 36.0)
	mode_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(mode_badge)
	var mb_txt := mode_badge.find_child("Text", true, false)
	if mb_txt is Label:
		(mb_txt as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(mb_txt as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# ---------------------------------------------------------------------------
# Left Panel: Hero Showcase & Team Slots
# ---------------------------------------------------------------------------

func _build_left_panel(area: Rect2) -> void:
	var showcase_h: float = area.size.y * 0.56
	var frame := Panel.new()
	frame.position = area.position
	frame.size = Vector2(area.size.x, showcase_h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 4, _Theme.VERMILION, Vector2(6.0, 6.0)))
	_root.add_child(frame)

	var clip := Control.new()
	clip.position = Vector2(4.0, 4.0)
	clip.size = frame.size - Vector2(8.0, 8.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	_showcase_content = Control.new()
	_showcase_content.name = "ShowcaseContent"
	_showcase_content.size = clip.size
	_showcase_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_showcase_content)

	_showcase_flash = ColorRect.new()
	_showcase_flash.color = Color(_Theme.PAPER.r, _Theme.PAPER.g, _Theme.PAPER.b, 0.0)
	_showcase_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_showcase_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_showcase_flash)

	# Team Slots Container underneath showcase
	var slots_y: float = area.position.y + showcase_h + 16.0
	var slots_h: float = area.size.y - showcase_h - 16.0
	var slots_panel := Panel.new()
	slots_panel.position = Vector2(area.position.x, slots_y)
	slots_panel.size = Vector2(area.size.x, slots_h)
	slots_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	_root.add_child(slots_panel)

	_team_container = Control.new()
	_team_container.position = Vector2(10.0, 8.0)
	_team_container.size = slots_panel.size - Vector2(20.0, 16.0)
	_team_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_child(_team_container)

func _refresh_showcase(animate: bool) -> void:
	if not is_instance_valid(_showcase_content):
		return
	for c in _showcase_content.get_children():
		c.queue_free()

	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		cfg.set("view_name", _preview)

	var sz: Vector2 = _showcase_content.size
	var faction: Dictionary = _faction_info(_preview)
	var accent: Color = faction["color"]
	var bg_col: Color = faction["bg"]

	var bg := ColorRect.new()
	bg.color = bg_col
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_content.add_child(bg)

	# Diagonal accent slash behind portrait
	var slash := Polygon2D.new()
	slash.color = accent
	slash.polygon = PackedVector2Array([
		Vector2(sz.x * 0.56, 0.0),
		Vector2(sz.x, 0.0),
		Vector2(sz.x, sz.y * 0.72),
		Vector2(sz.x * 0.28, sz.y * 0.72),
	])
	_showcase_content.add_child(slash)

	var cap_h: float = 84.0
	var tex: Texture2D = UiAtlas.texture("Select", "%s_half.png" % _preview)
	if tex != null:
		var sil := TextureRect.new()
		sil.texture = tex
		sil.position = Vector2(10.0, 12.0)
		sil.size = Vector2(sz.x, sz.y - cap_h + 12.0)
		sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sil.material = _Theme.make_silhouette_material(_Theme.INK if accent != _Theme.INK else _Theme.VERMILION)
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_showcase_content.add_child(sil)

		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = Vector2(0.0, 6.0)
		tr.size = Vector2(sz.x, sz.y - cap_h + 12.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_showcase_content.add_child(tr)

	# Top-left faction badge
	var f_badge := _Theme.make_badge(str(faction["name"]), _Theme.INK, _Theme.PAPER, accent, 11, Vector2(3.0, 3.0))
	f_badge.position = Vector2(12.0, 12.0)
	f_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_content.add_child(f_badge)

	# Bottom caption strip
	var strip := ColorRect.new()
	strip.color = _Theme.INK
	strip.position = Vector2(0.0, sz.y - cap_h)
	strip.size = Vector2(sz.x, cap_h)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_content.add_child(strip)

	var line := ColorRect.new()
	line.color = accent
	line.position = Vector2(0.0, sz.y - cap_h)
	line.size = Vector2(sz.x, 4.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_content.add_child(line)

	var name_lbl := Label.new()
	name_lbl.text = _preview.to_upper()
	name_lbl.position = Vector2(14.0, sz.y - cap_h + 10.0)
	name_lbl.size = Vector2(sz.x - 160.0, 36.0)
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(name_lbl, 26, _Theme.PAPER, true, 2, _Theme.INK)
	_showcase_content.add_child(name_lbl)

	var wins: int = 0
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		var canon: String = str(save.call("canonical_hero", _preview))
		wins = int(save.call("read_wins", canon))
	var rk: Dictionary = _rank_for_wins(wins)

	var rank_box := ColorRect.new()
	rank_box.color = rk["color"]
	rank_box.position = Vector2(14.0, sz.y - 28.0)
	rank_box.size = Vector2(46.0, 20.0)
	rank_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_content.add_child(rank_box)

	var rank_lbl := Label.new()
	rank_lbl.text = str(rk["label"])
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.size = rank_box.size
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(rank_lbl, 11, _Theme.INK if rk["color"] == _Theme.OCHRE else _Theme.PAPER, false, 0, _Theme.INK, true)
	rank_box.add_child(rank_lbl)

	var wins_lbl := Label.new()
	wins_lbl.text = Strings.t("common.wins_fmt", "%d WINS", [wins])
	wins_lbl.position = Vector2(68.0, sz.y - 29.0)
	wins_lbl.size = Vector2(140.0, 22.0)
	wins_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wins_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(wins_lbl, 12, _Theme.OCHRE, false, 0, _Theme.INK, true)
	_showcase_content.add_child(wins_lbl)

	var skill_btn := _make_comic_button(Strings.t("select.skill_info", "SKILL INFO"), Vector2(130.0, 42.0), _Theme.OCHRE, _Theme.INK, _Theme.PAPER, _Theme.INK, 13)
	skill_btn.position = Vector2(sz.x - 144.0, sz.y - cap_h + 24.0)
	skill_btn.pressed.connect(_on_skill_info)
	_showcase_content.add_child(skill_btn)

	if animate:
		if _showcase_tw != null and _showcase_tw.is_valid():
			_showcase_tw.kill()
		_showcase_content.position = Vector2(-24.0, 0.0)
		_showcase_content.modulate.a = 0.5
		_showcase_tw = create_tween().set_parallel(true)
		_showcase_tw.tween_property(_showcase_content, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_showcase_tw.tween_property(_showcase_content, "modulate:a", 1.0, 0.14)

		if _flash_tw != null and _flash_tw.is_valid():
			_flash_tw.kill()
		_showcase_flash.color = Color(accent.r, accent.g, accent.b, 0.45)
		_flash_tw = create_tween()
		_flash_tw.tween_property(_showcase_flash, "color:a", 0.0, 0.14)
	else:
		_showcase_content.position = Vector2.ZERO
		_showcase_content.modulate.a = 1.0

func _refresh_team_slots() -> void:
	if not is_instance_valid(_team_container):
		return
	for c in _team_container.get_children():
		c.queue_free()

	var sz: Vector2 = _team_container.size
	var half_h: float = (sz.y - 10.0) * 0.5
	_build_team_row("player", Strings.t("select.player_team", "PLAYER TEAM"), Rect2(0.0, 0.0, sz.x, half_h), _Theme.VERMILION)
	var enemy_title: String = Strings.t("select.dummy_team", "TRAINING DUMMY") if _mode_id() == "training" else Strings.t("select.enemy_team", "ENEMY TEAM")
	_build_team_row("enemy", enemy_title, Rect2(0.0, half_h + 10.0, sz.x, half_h), _Theme.OCHRE)
	_update_target_prompt()

func _build_team_row(side: String, heading: String, area: Rect2, accent: Color) -> void:
	var h_lbl := Label.new()
	h_lbl.text = heading
	h_lbl.position = area.position
	h_lbl.size = Vector2(area.size.x, 20.0)
	h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(h_lbl, 11, accent, false, 0, _Theme.INK, true)
	_team_container.add_child(h_lbl)

	var team: Array = _roster(side)
	var count: int = maxi(1, team.size())
	var gap: float = 8.0
	var slot_w: float = (area.size.x - gap * (count - 1)) / float(count)
	var slot_h: float = maxf(64.0, area.size.y - 24.0)
	var slot_y: float = area.position.y + 22.0

	for i in count:
		var hero: String = str(team[i]) if i < team.size() else ""
		var is_active: bool = (_target == side and int(_slots[side]) == i)
		var border_col: Color = _Theme.OCHRE if is_active else (_Theme.VERMILION if hero != "" and side == "player" else _Theme.INK)
		var bg_col: Color = _Theme.INK if hero == "" else _Theme.PAPER
		if is_active and hero == "":
			bg_col = Color("#341B1B") if side == "player" else Color("#2F2A1A")

		var slot_btn := Panel.new()
		slot_btn.position = Vector2(area.position.x + i * (slot_w + gap), slot_y)
		slot_btn.size = Vector2(slot_w, slot_h)
		slot_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		slot_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot_btn.add_theme_stylebox_override("panel", _Theme.make_box(bg_col, border_col, 3 if is_active else 2, _Theme.INK, Vector2(2.0, 2.0)))
		_team_container.add_child(slot_btn)

		if hero != "":
			var small: Texture2D = UiAtlas.texture("Result", "%s_small.png" % hero)
			if small == null:
				small = UiAtlas.texture("Select", "%s_half.png" % hero)
			if small != null:
				var tr := TextureRect.new()
				tr.texture = small
				tr.position = Vector2(3.0, 16.0)
				tr.size = Vector2(slot_w - 6.0, slot_h - 32.0)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot_btn.add_child(tr)

			var n_lbl := Label.new()
			n_lbl.text = hero.to_upper()
			n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			n_lbl.position = Vector2(2.0, slot_h - 18.0)
			n_lbl.size = Vector2(slot_w - 4.0, 16.0)
			n_lbl.clip_text = true
			n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(n_lbl, 9 if count >= 4 else 10, _Theme.INK, false, 0, _Theme.INK, true)
			slot_btn.add_child(n_lbl)
		else:
			var empty_lbl := Label.new()
			empty_lbl.text = Strings.t("select.picking", "PICKING") if is_active else Strings.t("select.empty", "EMPTY")
			empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty_lbl.position = Vector2(2.0, 20.0)
			empty_lbl.size = Vector2(slot_w - 4.0, slot_h - 24.0)
			empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(empty_lbl, 10 if count >= 4 else 12, _Theme.OCHRE if is_active else Color("#8C929C"), false, 0, _Theme.INK, true)
			slot_btn.add_child(empty_lbl)

		# Role stamp at top of slot
		var tag_bar := ColorRect.new()
		tag_bar.color = _Theme.OCHRE if is_active else (accent if hero != "" else Color("#34373E"))
		tag_bar.position = Vector2(2.0, 2.0)
		tag_bar.size = Vector2(slot_w - 4.0, 14.0)
		tag_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(tag_bar)

		var tag_lbl := Label.new()
		tag_lbl.text = _role_tag(side, i)
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag_lbl.size = tag_bar.size
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag_fg: Color = _Theme.INK if (is_active or tag_bar.color == _Theme.OCHRE) else _Theme.PAPER
		_Theme.style_label(tag_lbl, 9, tag_fg, false, 0, _Theme.INK, true)
		tag_bar.add_child(tag_lbl)

		var slot_idx: int = i
		slot_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if _leaving:
				return
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_on_slot_clicked(side, slot_idx))

# ---------------------------------------------------------------------------
# Right Panel: Clean 36-Hero Grid & Action Footer
# ---------------------------------------------------------------------------

func _build_right_panel(area: Rect2) -> void:
	# Header strip above grid
	var head_h: float = 38.0
	var roster_lbl := Label.new()
	roster_lbl.text = Strings.t("select.roster_fmt", "ROSTER  •  %d SHINOBI", [GameModes.HEROES.size()])
	roster_lbl.position = area.position
	roster_lbl.size = Vector2(area.size.x * 0.55, head_h)
	roster_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	roster_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(roster_lbl, 16, _Theme.INK, false, 0, _Theme.INK, true)
	_root.add_child(roster_lbl)

	_target_lbl = Label.new()
	_target_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_target_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_target_lbl.position = Vector2(area.position.x + area.size.x * 0.45, area.position.y)
	_target_lbl.size = Vector2(area.size.x * 0.55, head_h)
	_target_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_target_lbl, 13, _Theme.VERMILION, false, 0, _Theme.INK, true)
	_root.add_child(_target_lbl)

	# Framed ScrollContainer for 36-hero grid
	var grid_y: float = area.position.y + head_h + 6.0
	var grid_h: float = area.size.y - head_h - FOOTER_H - 14.0
	var frame := Panel.new()
	frame.position = Vector2(area.position.x, grid_y)
	frame.size = Vector2(area.size.x, grid_h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	_root.add_child(frame)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8.0, 8.0)
	scroll.size = frame.size - Vector2(16.0, 16.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = GRID_COLS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var usable_w: float = scroll.size.x - 16.0
	var card_w: float = floorf((usable_w - 8.0 * (GRID_COLS - 1)) / float(GRID_COLS))
	var card_h: float = clampf(card_w * 1.06, 98.0, 126.0)

	for hero in GameModes.HEROES:
		var h_name: String = str(hero)
		var card := Panel.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.CHARCOAL, 2, _Theme.INK, Vector2.ZERO))
		grid.add_child(card)

		var clip := Control.new()
		clip.position = Vector2(3.0, 3.0)
		clip.size = Vector2(card_w - 6.0, card_h - 26.0)
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(clip)

		var ptex: Texture2D = UiAtlas.texture("Select", "%s_half.png" % h_name)
		if ptex != null:
			var tr := TextureRect.new()
			tr.texture = ptex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(tr)

		var plate := ColorRect.new()
		plate.color = _Theme.INK
		plate.position = Vector2(2.0, card_h - 23.0)
		plate.size = Vector2(card_w - 4.0, 21.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(plate)

		var lbl := Label.new()
		lbl.text = h_name.to_upper()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size = plate.size
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(lbl, 10, _Theme.PAPER, false, 0, _Theme.INK, true)
		plate.add_child(lbl)

		var stamp_box := ColorRect.new()
		stamp_box.color = _Theme.VERMILION
		stamp_box.position = Vector2(4.0, 4.0)
		stamp_box.size = Vector2(46.0, 17.0)
		stamp_box.visible = false
		stamp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stamp_box)

		var stamp_lbl := Label.new()
		stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stamp_lbl.size = stamp_box.size
		stamp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(stamp_lbl, 9, _Theme.PAPER, false, 0, _Theme.INK, true)
		stamp_box.add_child(stamp_lbl)

		card.gui_input.connect(func(ev: InputEvent) -> void:
			if _leaving:
				return
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_on_hero_card_clicked(h_name))

		_card_refs[h_name] = {
			"panel": card,
			"plate": plate,
			"lbl": lbl,
			"stamp_box": stamp_box,
			"stamp_lbl": stamp_lbl,
		}

	# Footer Action Bar
	var foot_y: float = grid_y + grid_h + 14.0
	_select_btn = _make_comic_button(Strings.t("select.btn_select", "SELECT  ▸"), Vector2(160.0, 52.0), _Theme.PAPER, _Theme.INK, _Theme.OCHRE, _Theme.INK, 16)
	_select_btn.position = Vector2(area.position.x, foot_y)
	_select_btn.pressed.connect(func() -> void: _assign_hero(_preview))
	_root.add_child(_select_btn)

	var rand_btn := _make_comic_button(Strings.t("select.random_fill", "RANDOM FILL"), Vector2(174.0, 52.0), _Theme.OCHRE, _Theme.INK, _Theme.PAPER, _Theme.INK, 15)
	rand_btn.position = Vector2(area.position.x + 174.0, foot_y)
	rand_btn.pressed.connect(_on_random_fill)
	_root.add_child(rand_btn)

	var start_w: float = maxf(240.0, area.size.x - 368.0)
	var start_btn := _make_comic_button(Strings.t("select.start_battle", "START BATTLE  ▸"), Vector2(start_w, 54.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 22)
	start_btn.position = Vector2(area.position.x + area.size.x - start_w, foot_y - 1.0)
	start_btn.add_theme_font_override("font", _Theme.get_display_font())
	start_btn.pressed.connect(_on_start_battle)
	_root.add_child(start_btn)

func _update_target_prompt() -> void:
	if not is_instance_valid(_target_lbl):
		return
	if _side_needs_pick("player") or _side_needs_pick("enemy"):
		_target_lbl.text = Strings.t("select.picking_for_fmt", "PICKING FOR:  %s   •   TAP TWICE TO ASSIGN", [_role_tag(_target, int(_slots[_target]))])
	else:
		_target_lbl.text = Strings.t("select.all_ready", "ALL SLOTS READY   •   CLICK SLOT TO CHANGE")

func _refresh_cards() -> void:
	var assigned: Dictionary = _assigned_map()
	for h_name in _card_refs:
		var r: Dictionary = _card_refs[h_name]
		var panel: Panel = r["panel"]
		var plate: ColorRect = r["plate"]
		var lbl: Label = r["lbl"]
		var stamp_box: ColorRect = r["stamp_box"]
		var stamp_lbl: Label = r["stamp_lbl"]
		var is_prev: bool = (h_name == _preview)
		var is_taken: bool = assigned.has(h_name)

		if is_prev:
			panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.OCHRE, 4, _Theme.VERMILION, Vector2.ZERO))
			plate.color = _Theme.VERMILION
			lbl.add_theme_color_override("font_color", _Theme.PAPER)
		elif is_taken:
			var side_t: String = str(assigned[h_name]["side"])
			var bcol: Color = _Theme.VERMILION if side_t == "player" else _Theme.OCHRE
			panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, bcol, 3, _Theme.INK, Vector2.ZERO))
			plate.color = _Theme.INK
			lbl.add_theme_color_override("font_color", Color("#C9CED6"))
		else:
			panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.CHARCOAL, 2, _Theme.INK, Vector2.ZERO))
			plate.color = _Theme.INK
			lbl.add_theme_color_override("font_color", _Theme.PAPER)

		if is_taken:
			var info: Dictionary = assigned[h_name]
			var is_p: bool = (str(info["side"]) == "player")
			stamp_box.visible = true
			stamp_box.color = _Theme.VERMILION if is_p else _Theme.OCHRE
			stamp_lbl.text = _role_tag(str(info["side"]), int(info["index"]))
			stamp_lbl.add_theme_color_override("font_color", _Theme.PAPER if is_p else _Theme.INK)
			panel.modulate = Color(0.86, 0.86, 0.88, 1.0) if not is_prev else Color.WHITE
		else:
			stamp_box.visible = false
			panel.modulate = Color.WHITE

	if is_instance_valid(_select_btn):
		var taken: bool = assigned.has(_preview)
		_select_btn.disabled = taken
		_select_btn.text = Strings.t("select.assigned", "ASSIGNED") if taken else Strings.t("select.btn_select", "SELECT  ▸")

# ---------------------------------------------------------------------------
# Interactions
# ---------------------------------------------------------------------------

func _on_hero_card_clicked(hero: String) -> void:
	if hero == _preview:
		_assign_hero(hero)
		return
	_preview = hero
	_play_sfx(SFX_SELECT)
	_play_voice("Audio/Intro/%s.ogg" % hero)
	_refresh_showcase(true)
	_refresh_cards()

func _assign_hero(hero: String) -> void:
	if _leaving or hero == "" or _assigned_map().has(hero):
		return
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg == null:
		return
	var side: String = _target
	var idx: int = int(_slots[side])
	cfg.call("set_slot", side, idx, hero)
	_play_sfx(SFX_CONFIRM2)
	_advance_slot(side)
	_refresh_team_slots()
	_refresh_cards()

func _advance_slot(side: String) -> void:
	var next: int = _empty_from(side, int(_slots[side]) + 1)
	if next != -1:
		_slots[side] = next
		return
	var other: String = "enemy" if side == "player" else "player"
	var other_next: int = _empty_from(other, 0)
	if other_next != -1:
		_target = other
		_slots[other] = other_next

func _empty_from(side: String, start: int) -> int:
	var team: Array = _roster(side)
	for i in range(start, team.size()):
		if str(team[i]) == "":
			return i
	for i in range(0, mini(start, team.size())):
		if str(team[i]) == "":
			return i
	return -1

func _on_slot_clicked(side: String, index: int) -> void:
	var team: Array = _roster(side)
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if _target == side and int(_slots[side]) == index and index < team.size() and str(team[index]) != "":
		if cfg != null:
			cfg.call("clear_slot", side, index)
		_play_sfx(SFX_CANCEL)
	else:
		_target = side
		_slots[side] = index
		_play_sfx(SFX_SELECT)
		if index < team.size() and str(team[index]) != "":
			_preview = str(team[index])
			_refresh_showcase(true)
	_refresh_team_slots()
	_refresh_cards()

func _fill_empty_slots_randomly() -> void:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg == null:
		return
	var used: Dictionary = _assigned_map()
	var pool: Array = []
	for h in GameModes.HEROES:
		if not used.has(str(h)):
			pool.append(str(h))
	pool.shuffle()

	for side in ["player", "enemy"]:
		var team: Array = _roster(side)
		for i in team.size():
			if str(team[i]) == "":
				var pick: String = ""
				if side == "player" and i == 0 and not used.has(_preview):
					pick = _preview
					pool.erase(pick)
				elif not pool.is_empty():
					pick = str(pool.pop_back())
				else:
					pick = str(GameModes.HEROES[randi() % GameModes.HEROES.size()])
				used[pick] = {"side": side, "index": i}
				cfg.call("set_slot", side, i, pick)

func _on_random_fill() -> void:
	if _leaving:
		return
	_fill_empty_slots_randomly()
	_play_sfx(SFX_CONFIRM)
	_refresh_team_slots()
	_refresh_cards()

func _on_start_battle() -> void:
	if _leaving:
		return
	_play_sfx(SFX_CONFIRM)
	_open_map_select()

func _open_map_select() -> void:
	if _map_overlay != null and is_instance_valid(_map_overlay):
		return
	_map_card_refs.clear()
	var vp: Vector2 = _vp()
	_map_overlay = Control.new()
	_map_overlay.name = "MapSelectOverlay"
	_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_map_overlay)

	var scrim := ColorRect.new()
	scrim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.86)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_overlay.add_child(scrim)

	var pw: float = minf(980.0, vp.x - 48.0)
	var ph: float = minf(566.0, vp.y - 44.0)
	var win := Panel.new()
	win.size = Vector2(pw, ph)
	win.position = (vp - win.size) * 0.5
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(8.0, 8.0)))
	_map_overlay.add_child(win)

	# Header
	var header := ColorRect.new()
	header.color = _Theme.INK
	header.position = Vector2(4.0, 4.0)
	header.size = Vector2(pw - 8.0, 62.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(header)

	var h_line := ColorRect.new()
	h_line.color = _Theme.OCHRE
	h_line.position = Vector2(0.0, 58.0)
	h_line.size = Vector2(header.size.x, 4.0)
	h_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(h_line)

	var ttl := Label.new()
	ttl.text = Strings.t("arena.header", "SELECT ARENA")
	ttl.position = Vector2(22.0, 8.0)
	ttl.size = Vector2(360.0, 44.0)
	ttl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(ttl, 32, _Theme.PAPER, true, 2, _Theme.VERMILION)
	header.add_child(ttl)

	var close_btn := _make_comic_button(Strings.t("common.back", "◂  BACK"), Vector2(124.0, 38.0), _Theme.PAPER, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 13)
	close_btn.position = Vector2(header.size.x - 138.0, 11.0)
	close_btn.pressed.connect(_close_map_select)
	header.add_child(close_btn)

	# Large Arena Preview Stage
	var prev_h: float = ph - 274.0
	var prev_frame := Panel.new()
	prev_frame.position = Vector2(22.0, 82.0)
	prev_frame.size = Vector2(pw - 44.0, prev_h)
	prev_frame.clip_contents = true
	prev_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	win.add_child(prev_frame)

	_map_preview_box = Control.new()
	_map_preview_box.position = Vector2(4.0, 4.0)
	_map_preview_box.size = prev_frame.size - Vector2(8.0, 8.0)
	_map_preview_box.clip_contents = true
	_map_preview_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_frame.add_child(_map_preview_box)

	# Horizontal ScrollContainer of Map Cards (Random + 5 Arenas, cleanly clipped)
	var cfg: Node = get_node_or_null("/root/GameConfig")
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var preset: String = str(gm.get("preset")) if gm != null else "hd"
	var maps_list: Array = cfg.MAPS if cfg != null else []
	var visible_slots: int = 6
	var gap: float = 10.0
	var strip_w: float = pw - 44.0
	var card_w: float = floorf((strip_w - gap * float(visible_slots - 1)) / float(visible_slots))
	var card_y: float = 82.0 + prev_h + 14.0
	var card_h: float = 92.0

	var card_scroll := ScrollContainer.new()
	card_scroll.name = "MapCardScroll"
	card_scroll.position = Vector2(22.0, card_y)
	card_scroll.size = Vector2(strip_w, card_h + 12.0)
	card_scroll.clip_contents = true
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	card_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	win.add_child(card_scroll)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", int(gap))
	hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	card_scroll.add_child(hbox)

	for i in maps_list.size():
		var m: Dictionary = maps_list[i]
		var m_id: int = int(m["id"])
		var m_name: String = Strings.t("map.%d.name" % m_id, str(m["name"]))
		var m_bg: String = str(m.get("bg", ""))
		if m_id > 0:
			var tier_bg: String = MapLoader.backdrop_path(m_id, preset)
			if ResourceLoader.exists(tier_bg):
				m_bg = tier_bg

		var card := Panel.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.size = Vector2(card_w, card_h)
		card.clip_contents = true
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 3, _Theme.INK, Vector2.ZERO))
		hbox.add_child(card)

		var img_clip := Control.new()
		img_clip.position = Vector2(3.0, 3.0)
		img_clip.size = Vector2(card_w - 6.0, card_h - 30.0)
		img_clip.clip_contents = true
		img_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(img_clip)

		if m_bg != "" and ResourceLoader.exists(m_bg):
			var tr := TextureRect.new()
			tr.texture = load(m_bg) as Texture2D
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.clip_contents = true
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			img_clip.add_child(tr)
		else:
			var r_bg := ColorRect.new()
			r_bg.color = _Theme.VERMILION
			r_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			r_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			img_clip.add_child(r_bg)
			var q := Label.new()
			q.text = "?"
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			q.set_anchors_preset(Control.PRESET_FULL_RECT)
			q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(q, 38, _Theme.OCHRE, true, 3, _Theme.INK)
			r_bg.add_child(q)

		var plate := ColorRect.new()
		plate.color = _Theme.INK
		plate.position = Vector2(2.0, card_h - 26.0)
		plate.size = Vector2(card_w - 4.0, 24.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(plate)

		var lbl := Label.new()
		lbl.text = m_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size = plate.size
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(lbl, 9, _Theme.PAPER, false, 0, _Theme.INK, true)
		plate.add_child(lbl)

		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_selected_map_id = m_id
				_play_sfx(SFX_SELECT)
				_refresh_map_select())

		_map_card_refs[m_id] = {"panel": card, "plate": plate}

	# Bottom Actions
	var back_heroes_btn := _make_comic_button(Strings.t("arena.back_heroes", "◂  BACK TO HEROES"), Vector2(220.0, 50.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 14)
	back_heroes_btn.position = Vector2(22.0, ph - 66.0)
	back_heroes_btn.pressed.connect(_close_map_select)
	win.add_child(back_heroes_btn)

	var fight_btn := _make_comic_button(Strings.t("arena.fight", "FIGHT!  ▸"), Vector2(260.0, 52.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 24)
	fight_btn.position = Vector2(pw - 282.0, ph - 67.0)
	fight_btn.add_theme_font_override("font", _Theme.get_display_font())
	fight_btn.pressed.connect(_confirm_map_and_launch)
	win.add_child(fight_btn)

	_refresh_map_select()

func _refresh_map_select() -> void:
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg == null or not is_instance_valid(_map_preview_box):
		return
	for c in _map_preview_box.get_children():
		c.queue_free()

	var info: Dictionary = cfg.call("get_map_info", _selected_map_id)
	var sz: Vector2 = _map_preview_box.size
	var bg_path: String = str(info.get("bg", ""))

	if bg_path != "" and ResourceLoader.exists(bg_path):
		var tr := TextureRect.new()
		tr.texture = load(bg_path) as Texture2D
		tr.size = sz
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_preview_box.add_child(tr)
	else:
		# 5-arena diagonal collage for Random Map
		var strip_w: float = sz.x / 5.0
		for i in 5:
			var p: String = "res://assets/maps/map_bg%d.png" % (i + 1)
			if ResourceLoader.exists(p):
				var str_tr := TextureRect.new()
				str_tr.texture = load(p) as Texture2D
				str_tr.position = Vector2(i * strip_w, 0.0)
				str_tr.size = Vector2(strip_w + 2.0, sz.y)
				str_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				str_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				str_tr.modulate = Color(0.75, 0.72, 0.70, 1.0)
				str_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_map_preview_box.add_child(str_tr)
		var q := Label.new()
		q.text = "?"
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.size = Vector2(sz.x, sz.y - 68.0)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(q, 110, _Theme.OCHRE, true, 6, _Theme.INK)
		_map_preview_box.add_child(q)

	var strip := ColorRect.new()
	strip.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.90)
	strip.position = Vector2(0.0, sz.y - 68.0)
	strip.size = Vector2(sz.x, 68.0)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_preview_box.add_child(strip)

	var top_acc := ColorRect.new()
	top_acc.color = _Theme.VERMILION if _selected_map_id == 0 else _Theme.OCHRE
	top_acc.size = Vector2(sz.x, 4.0)
	top_acc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(top_acc)

	var n_lbl := Label.new()
	n_lbl.text = Strings.t("map.%d.name" % _selected_map_id, str(info.get("name", "RANDOM MAP")))
	n_lbl.position = Vector2(20.0, 10.0)
	n_lbl.size = Vector2(sz.x - 40.0, 30.0)
	n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(n_lbl, 24, _Theme.PAPER, true, 2, _Theme.INK)
	strip.add_child(n_lbl)

	var s_lbl := Label.new()
	s_lbl.text = Strings.t("map.%d.sub" % _selected_map_id, str(info.get("sub", "")))
	s_lbl.position = Vector2(22.0, 40.0)
	s_lbl.size = Vector2(sz.x - 44.0, 22.0)
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(s_lbl, 13, _Theme.OCHRE, false, 0, _Theme.INK, true)
	strip.add_child(s_lbl)

	for m_id in _map_card_refs:
		var ref: Dictionary = _map_card_refs[m_id]
		var panel: Panel = ref["panel"]
		var plate: ColorRect = ref["plate"]
		var is_sel: bool = (int(m_id) == _selected_map_id)
		panel.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.VERMILION if is_sel else _Theme.CHARCOAL,
			_Theme.OCHRE if is_sel else _Theme.INK,
			4 if is_sel else 2, _Theme.VERMILION if is_sel else _Theme.INK, Vector2.ZERO))
		plate.color = _Theme.VERMILION if is_sel else _Theme.INK

func _close_map_select() -> void:
	_play_sfx(SFX_CANCEL)
	if _map_overlay != null and is_instance_valid(_map_overlay):
		_map_overlay.queue_free()
	_map_overlay = null
	_map_card_refs.clear()

func _confirm_map_and_launch() -> void:
	if _leaving:
		return
	_leaving = true
	_fill_empty_slots_randomly()
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		cfg.call("set_map_selection", _selected_map_id)
	_play_sfx(SFX_CONFIRM2)
	ScreenFx.transition_to_scene(LOAD_SCENE, 0.35, _Theme.INK)

func _on_skill_info() -> void:
	if _leaving:
		return
	_leaving = true
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		cfg.set("view_name", _preview)
	_play_sfx(SFX_CONFIRM)
	ScreenFx.transition_to_scene(SKILL_SCENE, 0.28, _Theme.INK)

func _on_back() -> void:
	if _leaving:
		return
	_leaving = true
	_play_sfx(SFX_CANCEL)
	ScreenFx.transition_to_scene(MODE_SELECT_SCENE, 0.28, _Theme.INK)

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _map_overlay != null and is_instance_valid(_map_overlay):
			_close_map_select()
		else:
			_on_back()

# ---------------------------------------------------------------------------
# Widget & Audio Helpers
# ---------------------------------------------------------------------------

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
	btn.add_theme_color_override("font_disabled_color", Color("#6B7280"))
	btn.add_theme_stylebox_override("normal", _Theme.make_box(bg, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	btn.add_theme_stylebox_override("hover", _Theme.make_box(hover_bg, _Theme.INK, 3, _Theme.INK, Vector2(5.0, 5.0)))
	btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.OCHRE, 3, _Theme.INK, Vector2(2.0, 2.0)))
	btn.add_theme_stylebox_override("disabled", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 2, _Theme.INK, Vector2.ZERO))
	return btn

func _play_sfx(path: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path)

func _play_voice(path: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_voice", path)
