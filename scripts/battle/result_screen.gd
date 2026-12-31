class_name ResultScreen
extends CanvasLayer

signal closed

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const LOAD_SCENE := "res://scenes/load.tscn"
const START_SCENE := "res://scenes/start_menu.tscn"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"

var _root: Control = null
var _data: Dictionary = {}
var _leaving: bool = false

func setup(data: Dictionary) -> void:
	_data = data
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build()
	_play_sting()
	_set_frozen(true)

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _build() -> void:
	for c in get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	var won: bool = bool(_data.get("won", false))
	var accent: Color = _Theme.OCHRE if won else _Theme.VERMILION

	_root = Control.new()
	_root.name = "ResultRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Halftone Comic Backdrop
	var bg := ColorRect.new()
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("ink_color", _Theme.INK)
		mat.set_shader_parameter("charcoal_color", _Theme.CHARCOAL if won else Color("#241112"))
		mat.set_shader_parameter("paper_color", _Theme.PAPER if won else Color("#2E1517"))
		mat.set_shader_parameter("accent_color", accent)
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 0.34)
		mat.set_shader_parameter("split_slope", -0.14)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.24)
		bg.material = mat
	else:
		bg.color = _Theme.INK
	_root.add_child(bg)

	var scrim := ColorRect.new()
	scrim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.56 if won else 0.72)
	scrim.size = vp
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)

	# Top Slanted Result Banner
	_build_banner(vp, won, accent)

	# Main Content Split (Left: Hero + Rewards, Right: Team Scoreboard)
	var content_y: float = 122.0
	var content_h: float = vp.y - content_y - 94.0
	var left_w: float = clampf(vp.x * 0.29, 320.0, 390.0)
	_build_left_card(Rect2(28.0, content_y, left_w, content_h), won, accent)

	var right_x: float = 28.0 + left_w + 22.0
	var right_w: float = vp.x - right_x - 28.0
	_build_scoreboard(Rect2(right_x, content_y, right_w, content_h), won)

	# Bottom Action Bar
	_build_footer(vp)

func _build_banner(vp: Vector2, won: bool, accent: Color) -> void:
	var bar_h: float = 104.0
	var bar := ColorRect.new()
	bar.color = _Theme.INK
	bar.size = Vector2(vp.x, bar_h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)

	var line := ColorRect.new()
	line.color = accent
	line.position = Vector2(0.0, bar_h - 5.0)
	line.size = Vector2(vp.x, 5.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(line)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("result.victory", "VICTORY") if won else Strings.t("result.defeat", "DEFEAT")
	title_lbl.position = Vector2(32.0, 8.0)
	title_lbl.size = Vector2(540.0, 62.0)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 56, accent if won else _Theme.VERMILION, true, 4, _Theme.INK)
	title_lbl.add_theme_color_override("font_shadow_color", _Theme.VERMILION if won else _Theme.INK)
	title_lbl.add_theme_constant_override("shadow_offset_x", 4)
	title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	bar.add_child(title_lbl)

	var mode_id: String = str(_data.get("mode_id", "1v1"))
	var sub_text: String = GameModes.title(mode_id).to_upper()
	if bool(_data.get("has_difficulty", false)):
		var d_id: String = str(_data.get("difficulty", "normal"))
		sub_text += "   •   %s" % Strings.t("diff.%s.title" % d_id, GameModes.difficulty_label(d_id).to_upper())
	var sub_lbl := Label.new()
	sub_text = sub_text.strip_edges()
	sub_lbl.text = sub_text
	sub_lbl.position = Vector2(36.0, 72.0)
	sub_lbl.size = Vector2(520.0, 22.0)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(sub_lbl, 13, _Theme.PAPER, false, 0, _Theme.INK, true)
	bar.add_child(sub_lbl)

	# Duration pill
	var dur_badge := _Theme.make_badge(Strings.t("result.match_time_fmt", "TIME  %s", [_format_time(int(_data.get("seconds", 0)))]),
		_Theme.CHARCOAL, _Theme.PAPER, _Theme.OCHRE, 15, Vector2(3.0, 3.0))
	dur_badge.position = Vector2(vp.x - 368.0, 28.0)
	dur_badge.custom_minimum_size = Vector2(154.0, 44.0)
	dur_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(dur_badge)

	# Big Rank Stamp
	var rank_str: String = str(_data.get("rank", "Defeat")).to_upper()
	var rank_box := Panel.new()
	rank_box.position = Vector2(vp.x - 196.0, 14.0)
	rank_box.size = Vector2(166.0, 74.0)
	rank_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_box.add_theme_stylebox_override("panel", _Theme.make_box(
		accent, _Theme.PAPER, 3, _Theme.VERMILION if won else _Theme.INK, Vector2(4.0, 4.0)))
	bar.add_child(rank_box)

	var rk_sub := Label.new()
	rk_sub.text = Strings.t("result.match_rank", "MATCH RANK")
	rk_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rk_sub.position = Vector2(0.0, 6.0)
	rk_sub.size = Vector2(166.0, 16.0)
	rk_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(rk_sub, 10, _Theme.INK if won else _Theme.PAPER, false, 0, _Theme.INK, true)
	rank_box.add_child(rk_sub)

	var rk_lbl := Label.new()
	rk_lbl.text = rank_str
	rk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rk_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rk_lbl.position = Vector2(0.0, 20.0)
	rk_lbl.size = Vector2(166.0, 50.0)
	rk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(rk_lbl, 34 if rank_str.length() <= 4 else 24, _Theme.INK if won else _Theme.PAPER, true, 0, _Theme.INK)
	rank_box.add_child(rk_lbl)

func _build_left_card(area: Rect2, won: bool, accent: Color) -> void:
	var reward_h: float = 204.0
	var port_h: float = area.size.y - reward_h - 16.0

	# Hero Portrait Showcase
	var p_frame := Panel.new()
	p_frame.position = area.position
	p_frame.size = Vector2(area.size.x, port_h)
	p_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 4, accent, Vector2(6.0, 6.0)))
	_root.add_child(p_frame)

	var clip := Control.new()
	clip.position = Vector2(4.0, 4.0)
	clip.size = p_frame.size - Vector2(8.0, 8.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_child(clip)

	var player: BattleCharacter = _data.get("player") as BattleCharacter
	var h_name: String = player.unit_name if player != null else "Naruto"
	var ptex: Texture2D = _half_texture(h_name)
	if ptex != null:
		var sil := TextureRect.new()
		sil.texture = ptex
		sil.position = Vector2(10.0, 12.0)
		sil.size = Vector2(clip.size.x - 12.0, clip.size.y - 38.0)
		sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sil.material = _Theme.make_silhouette_material(accent)
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(sil)

		var tr := TextureRect.new()
		tr.texture = ptex
		tr.position = Vector2(0.0, 6.0)
		tr.size = Vector2(clip.size.x, clip.size.y - 38.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(tr)

	var plate := ColorRect.new()
	plate.color = _Theme.INK
	plate.position = Vector2(0.0, clip.size.y - 40.0)
	plate.size = Vector2(clip.size.x, 40.0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(plate)

	var nm := Label.new()
	nm.text = h_name.to_upper()
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.size = plate.size
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(nm, 22, _Theme.PAPER, true, 0, _Theme.INK)
	plate.add_child(nm)

	# Rewards Summary Card
	var r_panel := Panel.new()
	r_panel.position = Vector2(area.position.x, area.position.y + port_h + 16.0)
	r_panel.size = Vector2(area.size.x, reward_h)
	r_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.INK, Vector2(6.0, 6.0)))
	_root.add_child(r_panel)

	var r_head := ColorRect.new()
	r_head.color = _Theme.INK
	r_head.position = Vector2(4.0, 4.0)
	r_head.size = Vector2(area.size.x - 8.0, 32.0)
	r_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_panel.add_child(r_head)

	var rh_lbl := Label.new()
	rh_lbl.text = Strings.t("result.battle_rewards", "BATTLE REWARDS")
	rh_lbl.position = Vector2(14.0, 0.0)
	rh_lbl.size = Vector2(area.size.x - 28.0, 32.0)
	rh_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rh_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(rh_lbl, 13, _Theme.OCHRE, false, 0, _Theme.INK, true)
	r_head.add_child(rh_lbl)

	var reward: Dictionary = _data.get("reward", {})
	var base_r: int = int(reward.get("reward", 0))
	var bonus_r: int = int(reward.get("extra", 0))
	var earned: int = base_r + bonus_r
	var mult: float = float(_data.get("coin_mult", 1.0))

	_reward_row(r_panel, 46.0, area.size.x, Strings.t("result.match_reward", "MATCH REWARD"), "+%d" % base_r, _Theme.INK)
	_reward_row(r_panel, 76.0, area.size.x, Strings.t("result.victory_bonus", "VICTORY BONUS"), "+%d" % bonus_r, _Theme.INK)
	_reward_row(r_panel, 106.0, area.size.x, Strings.t("result.diff_mult", "DIFFICULTY MULT"), ("%.2fx" % mult) if not is_equal_approx(mult, roundf(mult)) else ("%.1fx" % mult), _Theme.VERMILION if won and mult > 1.0 else _Theme.CHARCOAL)

	var div := ColorRect.new()
	div.color = _Theme.INK
	div.position = Vector2(16.0, 140.0)
	div.size = Vector2(area.size.x - 32.0, 2.0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_panel.add_child(div)

	var tot_lbl := Label.new()
	tot_lbl.text = Strings.t("result.total_earned", "TOTAL EARNED")
	tot_lbl.position = Vector2(16.0, 150.0)
	tot_lbl.size = Vector2(160.0, 34.0)
	tot_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(tot_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
	r_panel.add_child(tot_lbl)

	var tot_val := Label.new()
	tot_val.text = "+%d G" % earned
	tot_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tot_val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tot_val.position = Vector2(area.size.x - 166.0, 148.0)
	tot_val.size = Vector2(150.0, 38.0)
	tot_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(tot_val, 24, _Theme.VERMILION, true, 0, _Theme.INK)
	r_panel.add_child(tot_val)

	if bool(reward.get("new_best", false)):
		var nb := ColorRect.new()
		nb.color = _Theme.OCHRE
		nb.position = Vector2(area.size.x - 126.0, 8.0)
		nb.size = Vector2(114.0, 22.0)
		nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r_panel.add_child(nb)
		var nb_l := Label.new()
		nb_l.text = Strings.t("result.best_time", "NEW BEST TIME!")
		nb_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nb_l.size = nb.size
		nb_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(nb_l, 9, _Theme.INK, false, 0, _Theme.INK, true)
		nb.add_child(nb_l)

func _reward_row(parent: Control, y: float, w: float, label: String, value: String, v_col: Color) -> void:
	var l := Label.new()
	l.text = label
	l.position = Vector2(16.0, y)
	l.size = Vector2(w - 130.0, 26.0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(l, 12, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	parent.add_child(l)

	var v := Label.new()
	v.text = value
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.position = Vector2(w - 120.0, y)
	v.size = Vector2(104.0, 26.0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(v, 14, v_col, false, 0, _Theme.INK, true)
	parent.add_child(v)

func _build_scoreboard(area: Rect2, _won: bool) -> void:
	var p_team_id: int = int(_data.get("player_team", 1))
	var heroes: Array = _data.get("heroes", [])
	var my_team: Array = []
	var enemy_team: Array = []
	var mvp_hero: BattleCharacter = null
	var mvp_score: float = -99999.0

	for raw in heroes:
		if raw == null or not is_instance_valid(raw):
			continue
		var h := raw as BattleCharacter
		if h == null or (h.role != "Hero" and h.role != "Clone"):
			continue
		if h.role == "Hero":
			var sc: float = float(h.kill_num) * 3.0 - float(h.dead_num) + float(h.tower_kills) * 2.0 + float(h.total_damage) / 5000.0
			if sc > mvp_score:
				mvp_score = sc
				mvp_hero = h
		if h.team == p_team_id:
			my_team.append(h)
		else:
			enemy_team.append(h)

	var half_h: float = (area.size.y - 16.0) * 0.5
	_build_team_card(Rect2(area.position.x, area.position.y, area.size.x, half_h),
		Strings.t("result.team_ally", "YOUR TEAM"), my_team, _Theme.VERMILION, mvp_hero)
	_build_team_card(Rect2(area.position.x, area.position.y + half_h + 16.0, area.size.x, half_h),
		Strings.t("result.team_enemy", "ENEMY TEAM"), enemy_team, _Theme.CHARCOAL, mvp_hero)

func _build_team_card(area: Rect2, title: String, team: Array, header_col: Color, mvp_hero: BattleCharacter) -> void:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	_root.add_child(panel)

	var hdr := ColorRect.new()
	hdr.color = header_col
	hdr.position = Vector2(4.0, 4.0)
	hdr.size = Vector2(area.size.x - 8.0, 34.0)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hdr)

	var ht := Label.new()
	ht.text = title
	ht.position = Vector2(14.0, 0.0)
	ht.size = Vector2(220.0, 34.0)
	ht.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(ht, 15, _Theme.PAPER, true, 0, _Theme.INK)
	hdr.add_child(ht)

	# Column Headers
	var w: float = area.size.x
	_hdr_col(hdr, w - 340.0, 56.0, "K")
	_hdr_col(hdr, w - 284.0, 56.0, "D")
	_hdr_col(hdr, w - 228.0, 82.0, Strings.t("result.col_dmg_twr", "DMG / TWR"))
	_hdr_col(hdr, w - 134.0, 120.0, Strings.t("result.col_gear", "GEAR"))

	var row_area_y: float = 42.0
	var row_area_h: float = area.size.y - 48.0
	var row_count: int = maxi(1, team.size())
	var row_h: float = minf(56.0, (row_area_h - 6.0 * (row_count - 1)) / float(row_count))

	for i in team.size():
		var h: BattleCharacter = team[i]
		var ry: float = row_area_y + float(i) * (row_h + 6.0)
		var is_mvp: bool = (mvp_hero != null and h == mvp_hero)
		var is_p1: bool = h.is_player

		var row := ColorRect.new()
		row.color = Color("#EBE3D3") if i % 2 == 0 else _Theme.PAPER
		row.position = Vector2(8.0, ry)
		row.size = Vector2(w - 16.0, row_h)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(row)

		var thumb_sz: float = maxf(30.0, row_h - 8.0)
		var stex: Texture2D = _small_texture(h.unit_name)
		if stex != null:
			var tr := TextureRect.new()
			tr.texture = stex
			tr.position = Vector2(6.0, (row_h - thumb_sz) * 0.5)
			tr.size = Vector2(thumb_sz, thumb_sz)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(tr)

		var name_lbl := Label.new()
		name_lbl.text = h.unit_name.to_upper()
		name_lbl.position = Vector2(thumb_sz + 14.0, 0.0)
		name_lbl.size = Vector2(180.0, row_h)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(name_lbl, 13, _Theme.INK, false, 0, _Theme.INK, true)
		row.add_child(name_lbl)

		var stamp_x: float = thumb_sz + 14.0 + minf(150.0, float(h.unit_name.length()) * 9.5 + 10.0)
		if is_p1:
			_row_stamp(row, stamp_x, row_h, "P1", _Theme.VERMILION, _Theme.PAPER)
			stamp_x += 34.0
		if is_mvp:
			_row_stamp(row, stamp_x, row_h, "MVP", _Theme.OCHRE, _Theme.INK)

		_row_val(row, w - 348.0, 56.0, row_h, str(h.kill_num), _Theme.INK)
		_row_val(row, w - 292.0, 56.0, row_h, str(h.dead_num), _Theme.VERMILION)
		var dmg_txt: String = ("%0.1fk" % (float(h.total_damage) / 1000.0)) if h.total_damage >= 1000 else str(h.total_damage)
		_row_val(row, w - 236.0, 82.0, row_h, "%s / %d" % [dmg_txt, h.tower_kills], _Theme.CHARCOAL)

		var g_sz: float = clampf(row_h - 14.0, 26.0, 36.0)
		for g_idx in 3:
			var gx: float = w - 140.0 + float(g_idx) * (g_sz + 5.0)
			var g_box := ColorRect.new()
			g_box.color = _Theme.INK
			g_box.position = Vector2(gx, (row_h - g_sz) * 0.5)
			g_box.size = Vector2(g_sz, g_sz)
			g_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(g_box)
			if g_idx < h.gear_array.size():
				var g_tr := TextureRect.new()
				g_tr.texture = GearShop.gear_icon(int(h.gear_array[g_idx]))
				g_tr.position = Vector2(2.0, 2.0)
				g_tr.size = Vector2(g_sz - 4.0, g_sz - 4.0)
				g_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				g_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				g_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				g_box.add_child(g_tr)

func _hdr_col(parent: Control, x: float, w: float, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(x, 0.0)
	l.size = Vector2(w, 34.0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(l, 11, _Theme.OCHRE, false, 0, _Theme.INK, true)
	parent.add_child(l)

func _row_val(parent: Control, x: float, w: float, h: float, text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(x, 0.0)
	l.size = Vector2(w, h)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(l, 13, col, false, 0, _Theme.INK, true)
	parent.add_child(l)

func _row_stamp(parent: Control, x: float, row_h: float, text: String, bg: Color, fg: Color) -> void:
	var sw: float = 30.0 if text.length() <= 2 else 40.0
	var box := ColorRect.new()
	box.color = bg
	box.position = Vector2(x, (row_h - 18.0) * 0.5)
	box.size = Vector2(sw, 18.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = box.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(l, 9, fg, false, 0, _Theme.INK, true)
	box.add_child(l)

func _build_footer(vp: Vector2) -> void:
	var fy: float = vp.y - 74.0
	var menu_btn := _make_comic_button(Strings.t("result.main_menu", "MAIN MENU"), Vector2(240.0, 52.0), _Theme.CHARCOAL, _Theme.PAPER, _Theme.PAPER, _Theme.INK, 18)
	menu_btn.position = Vector2(28.0, fy)
	menu_btn.pressed.connect(_on_main_menu)
	_root.add_child(menu_btn)

	var rematch_btn := _make_comic_button(Strings.t("result.rematch", "PLAY AGAIN / REMATCH  ▸"), Vector2(360.0, 54.0), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 22)
	rematch_btn.position = Vector2(vp.x - 388.0, fy - 1.0)
	rematch_btn.add_theme_font_override("font", _Theme.get_display_font())
	rematch_btn.pressed.connect(_on_rematch)
	_root.add_child(rematch_btn)

func _half_texture(unit_name: String) -> Texture2D:
	var tex: Texture2D = UiAtlas.texture("Select", "%s_half.png" % unit_name)
	if tex != null:
		return tex
	var save: Node = get_node_or_null("/root/SaveGame")
	var canon: String = str(save.call("canonical_hero", unit_name)) if save != null else unit_name
	return UiAtlas.texture("Select", "%s_half.png" % canon)

func _small_texture(unit_name: String) -> Texture2D:
	var tex: Texture2D = UiAtlas.texture("Result", "%s_small.png" % unit_name)
	if tex != null:
		return tex
	var save: Node = get_node_or_null("/root/SaveGame")
	var canon: String = str(save.call("canonical_hero", unit_name)) if save != null else unit_name
	tex = UiAtlas.texture("Result", "%s_small.png" % canon)
	if tex != null:
		return tex
	return UiAtlas.texture("Result", "error_small.png")

func _play_sting() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	var path := "res://assets/audio/Menu/battle_over1.ogg" if bool(_data.get("hardcore", false)) else "res://assets/audio/Menu/battle_over.ogg"
	audio.call("play_sfx", path)

func _on_rematch() -> void:
	if _leaving:
		return
	_leaving = true
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", SFX_CONFIRM)
	_set_frozen(false)
	get_tree().paused = false
	closed.emit()
	ScreenFx.transition_to_scene(LOAD_SCENE, 0.35, _Theme.INK)

func _on_main_menu() -> void:
	if _leaving:
		return
	_leaving = true
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", SFX_CANCEL)
	_set_frozen(false)
	get_tree().paused = false
	closed.emit()
	ScreenFx.transition_to_scene(START_SCENE, 0.35, _Theme.INK)

func _set_frozen(frozen: bool) -> void:
	var world: Node = get_tree().current_scene
	if world != null and world.has_method("set_frozen"):
		world.call("set_frozen", frozen)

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

func _format_time(total: int) -> String:
	return "%02d:%02d" % [int(total / 60.0), total % 60]
