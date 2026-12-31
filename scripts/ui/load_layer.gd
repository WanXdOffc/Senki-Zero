extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const BATTLE_SCENE := "res://scenes/battle.tscn"
const LOADING_MUSIC := "res://assets/audio/Music/loading_music.ogg"
const MIN_SECONDS := 1.5
const MAX_SECONDS := 4.0

const TIPS := [
	"Chain basic attacks repeatedly to launch enemies and open skill windows.",
	"Keep an eye on your CKR gauge — land combos to build chakra for your Ougi.",
	"Spend coins in the Gear Shop early for movement speed and cooldown reduction.",
	"Destroy every enemy tower along the lane to expose the enemy base center.",
	"Use Substitution Log right as a combo starts to escape lethal bursts.",
	"Align yourself on the same Y-axis before firing long-range jutsu.",
]

var _root: Control = null
var _bar_fill: ColorRect = null
var _bar_track_w: float = 600.0
var _bar_origin: Vector2 = Vector2.ZERO
var _pct_lbl: Label = null
var _avatar: AnimatedSprite2D = null
var _elapsed: float = 0.0
var _display_progress: float = 0.0
var _finished: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_bgm", LOADING_MUSIC)
	_start_preload()

	_root = Control.new()
	_root.name = "LoadRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(_build)
	_build()

func _start_preload() -> void:
	if ResourceLoader.exists(BATTLE_SCENE):
		ResourceLoader.load_threaded_request(BATTLE_SCENE)
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null:
		var sides: Array = cfg.SIDES
		for side in sides:
			var team: Array = cfg.call("roster", str(side))
			for hero in team:
				if str(hero) != "":
					UnitLoader.resolve(str(hero))

func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta

	var load_prog: float = 0.0
	var status: int = ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	if ResourceLoader.exists(BATTLE_SCENE):
		var progress_arr: Array = []
		status = ResourceLoader.load_threaded_get_status(BATTLE_SCENE, progress_arr)
		if not progress_arr.is_empty():
			load_prog = float(progress_arr[0])
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			load_prog = 1.0

	var time_prog: float = clampf(_elapsed / MIN_SECONDS, 0.0, 1.0)
	var target_prog: float = minf(time_prog, maxf(0.12, load_prog))
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		target_prog = time_prog
	_display_progress = lerpf(_display_progress, target_prog, clampf(delta * 10.0, 0.0, 1.0))
	if _elapsed >= MIN_SECONDS and status == ResourceLoader.THREAD_LOAD_LOADED:
		_display_progress = 1.0

	_update_progress_visuals()

	if _elapsed >= MAX_SECONDS:
		_finish()
		return
	if _elapsed < MIN_SECONDS:
		return
	if not ResourceLoader.exists(BATTLE_SCENE):
		_finish()
		return
	if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_finish()

func _finish() -> void:
	if _finished:
		return
	_finished = true
	_display_progress = 1.0
	_update_progress_visuals()
	if ResourceLoader.exists(BATTLE_SCENE):
		var status: int = ResourceLoader.load_threaded_get_status(BATTLE_SCENE)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(BATTLE_SCENE)
	ScreenFx.transition_to_scene(BATTLE_SCENE, 0.35, _Theme.INK)

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _update_progress_visuals() -> void:
	if is_instance_valid(_bar_fill):
		var fill_w: float = maxf(6.0, (_bar_track_w - 6.0) * clampf(_display_progress, 0.0, 1.0))
		_bar_fill.size.x = fill_w
	if is_instance_valid(_pct_lbl):
		_pct_lbl.text = Strings.t("load.loading_fmt", "LOADING  %d%%", [int(round(clampf(_display_progress, 0.0, 1.0) * 100.0))])
	if is_instance_valid(_avatar):
		var lead_x: float = _bar_origin.x + 12.0 + (_bar_track_w - 24.0) * clampf(_display_progress, 0.0, 1.0)
		_avatar.position = Vector2(lead_x, _bar_origin.y - 22.0)

# ---------------------------------------------------------------------------
# Full-Screen Sumi-Manga VS Loading Layout
# ---------------------------------------------------------------------------

func _build() -> void:
	for c in _root.get_children():
		c.queue_free()

	var vp: Vector2 = _vp()
	var cfg: Node = get_node_or_null("/root/GameConfig")
	var mode_id: String = str(cfg.get("mode")) if cfg != null else "1v1"
	var diff_id: String = str(cfg.get("difficulty")) if cfg != null else "normal"
	var map_id: int = int(cfg.get("map_id")) if cfg != null else 1
	var player_group: String = str(cfg.get("player_group")) if cfg != null else "Konoha"
	if player_group == "":
		player_group = "Konoha"
	var enemy_group: String = "Akatsuki" if player_group == "Konoha" else "Konoha"
	if mode_id == "training":
		enemy_group = Strings.t("load.dummy_target", "DUMMY TARGET")

	var p_roster: Array = cfg.call("roster", "player") if cfg != null else ["Naruto"]
	var e_roster: Array = cfg.call("roster", "enemy") if cfg != null else ["Sasuke"]
	if p_roster.is_empty():
		p_roster = [""]
	if e_roster.is_empty():
		e_roster = [""]

	_build_bg(vp)
	_build_header(vp, mode_id, diff_id, map_id)
	_build_vs_banner(vp, mode_id, player_group, enemy_group, p_roster, e_roster)
	_build_bottom_strip(vp, p_roster)
	_update_progress_visuals()

func _build_bg(vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.size = vp
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = ht_shader
		mat.set_shader_parameter("ink_color", _Theme.INK)
		mat.set_shader_parameter("charcoal_color", _Theme.CHARCOAL)
		mat.set_shader_parameter("paper_color", _Theme.PAPER)
		mat.set_shader_parameter("accent_color", _Theme.VERMILION)
		mat.set_shader_parameter("viewport_size", vp)
		mat.set_shader_parameter("split_x", 0.50)
		mat.set_shader_parameter("split_slope", -0.22)
		mat.set_shader_parameter("dot_spacing", 13.0)
		mat.set_shader_parameter("speedline_strength", 0.25)
		bg.material = mat
	else:
		bg.color = _Theme.CHARCOAL
	_root.add_child(bg)

func _build_header(vp: Vector2, mode_id: String, diff_id: String, map_id: int) -> void:
	var header_h: float = 72.0
	var bar := ColorRect.new()
	bar.color = _Theme.INK
	bar.size = Vector2(vp.x, header_h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)

	var line := ColorRect.new()
	line.color = _Theme.VERMILION
	line.position = Vector2(0.0, header_h - 5.0)
	line.size = Vector2(vp.x, 5.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(line)

	var header_text: String = GameModes.title(mode_id).to_upper()
	if GameModes.has_difficulty(mode_id):
		var d_label: String = Strings.t("diff.%s.title" % diff_id, GameModes.difficulty_label(diff_id).to_upper())
		header_text = "%s   •   %s" % [header_text, d_label]
	elif mode_id == "training":
		header_text = Strings.t("load.training_header", "TRAINING MODE   •   COMBO LAB")
	elif mode_id == "deathmatch":
		header_text = Strings.t("load.dm_header", "DEATHMATCH   •   15 KILLS")

	var title_lbl := Label.new()
	title_lbl.text = header_text
	title_lbl.position = Vector2(30.0, 12.0)
	title_lbl.size = Vector2(vp.x - 240.0, 48.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 30, _Theme.PAPER, true, 3, _Theme.INK)
	_root.add_child(title_lbl)

	var map_name: String = Strings.t("load.stage_fmt", "STAGE 0%d", [map_id])
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null and cfg.has_method("get_map_info"):
		var m_info: Dictionary = cfg.call("get_map_info", map_id)
		map_name = Strings.t("map.%d.name" % map_id, str(m_info.get("name", map_name)))
	var stage_badge := _Theme.make_badge(map_name, _Theme.OCHRE, _Theme.INK, _Theme.INK, 13, Vector2(4.0, 4.0))
	stage_badge.position = Vector2(vp.x - 256.0, 18.0)
	stage_badge.custom_minimum_size = Vector2(226.0, 36.0)
	stage_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(stage_badge)
	var sb_txt := stage_badge.find_child("Text", true, false)
	if sb_txt is Label:
		(sb_txt as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(sb_txt as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _build_vs_banner(vp: Vector2, mode_id: String, player_group: String, enemy_group: String,
		p_roster: Array, e_roster: Array) -> void:
	var area_top: float = 92.0
	var area_h: float = vp.y - area_top - 152.0
	var half_w: float = (vp.x - 148.0) * 0.5

	# Team header tags
	var p_badge := _Theme.make_badge(Strings.t("load.player_grp_fmt", "PLAYER  •  %s", [player_group.to_upper()]), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, 13, Vector2(4.0, 4.0))
	p_badge.position = Vector2(32.0, area_top)
	p_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(p_badge)

	var e_label: String = enemy_group.to_upper() if mode_id == "training" else Strings.t("load.enemy_grp_fmt", "ENEMY  •  %s", [enemy_group.to_upper()])
	var e_badge := _Theme.make_badge(e_label, _Theme.INK, _Theme.PAPER, _Theme.VERMILION, 13, Vector2(4.0, 4.0))
	e_badge.position = Vector2(vp.x - 246.0, area_top)
	e_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(e_badge)

	# Build player cards (left side) & enemy cards (right side)
	var row_top: float = area_top + 48.0
	var row_h: float = maxf(210.0, area_h - 56.0)
	_build_team_cards(p_roster, Rect2(32.0, row_top, half_w, row_h), true, true)
	_build_team_cards(e_roster, Rect2(vp.x - 32.0 - half_w, row_top, half_w, row_h), false, false)

	# Center bold tilted VS emblem
	var vs_center := Vector2(vp.x * 0.5, row_top + row_h * 0.5)
	var sq: float = 112.0

	var vs_holder := Control.new()
	vs_holder.size = Vector2(sq + 40.0, sq + 40.0)
	vs_holder.pivot_offset = vs_holder.size * 0.5
	vs_holder.position = vs_center - vs_holder.size * 0.5
	vs_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vs_holder)

	var sh := ColorRect.new()
	sh.color = _Theme.INK
	sh.size = Vector2(sq, sq)
	sh.pivot_offset = sh.size * 0.5
	sh.position = (vs_holder.size - sh.size) * 0.5 + Vector2(7.0, 7.0)
	sh.rotation_degrees = -14.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_holder.add_child(sh)

	var box := ColorRect.new()
	box.color = _Theme.VERMILION
	box.size = Vector2(sq, sq)
	box.pivot_offset = box.size * 0.5
	box.position = (vs_holder.size - box.size) * 0.5
	box.rotation_degrees = -14.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_holder.add_child(box)

	var inner := ColorRect.new()
	inner.color = _Theme.INK
	inner.size = Vector2(sq - 12.0, sq - 12.0)
	inner.position = Vector2(6.0, 6.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)

	var inner_red := ColorRect.new()
	inner_red.color = _Theme.VERMILION
	inner_red.size = Vector2(sq - 20.0, sq - 20.0)
	inner_red.position = Vector2(10.0, 10.0)
	inner_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner_red)

	var vs_lbl := Label.new()
	vs_lbl.text = "VS"
	vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_lbl.size = vs_holder.size
	vs_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(vs_lbl, 68, _Theme.PAPER, true, 6, _Theme.INK)
	vs_holder.add_child(vs_lbl)

	vs_holder.scale = Vector2(2.2, 2.2)
	vs_holder.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(vs_holder, "scale", Vector2.ONE, 0.28).set_delay(0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(vs_holder, "modulate:a", 1.0, 0.14).set_delay(0.18)

func _build_team_cards(roster: Array, area: Rect2, is_left: bool, mark_p1: bool) -> void:
	var count: int = roster.size()
	var gap: float = 12.0
	var max_card_w: float = 290.0 if count == 1 else (168.0 if count == 3 else 130.0)
	var card_w: float = minf(max_card_w, (area.size.x - gap * (count - 1)) / maxf(1.0, float(count)))
	var total_w: float = count * card_w + (count - 1) * gap
	var start_x: float = area.position.x + (area.size.x - total_w) * 0.5
	var card_h: float = minf(area.size.y, 380.0)
	var card_y: float = area.position.y + (area.size.y - card_h) * 0.5

	for i in count:
		var hero: String = str(roster[i])
		var card_bg: Color = _Theme.PAPER if is_left else _Theme.CHARCOAL
		var accent: Color = _Theme.VERMILION if is_left else _Theme.OCHRE

		var card := Panel.new()
		var target_pos := Vector2(start_x + i * (card_w + gap), card_y)
		card.size = Vector2(card_w, card_h)
		card.position = target_pos + Vector2(-96.0 if is_left else 96.0, 0.0)
		card.modulate.a = 0.0
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", _Theme.make_box(card_bg, _Theme.INK, 4, _Theme.INK if is_left else _Theme.VERMILION, Vector2(5.0, 6.0)))
		_root.add_child(card)

		var clip := Control.new()
		clip.position = Vector2(4.0, 4.0)
		clip.size = Vector2(card_w - 8.0, card_h - 46.0)
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(clip)

		# Top accent strip
		var top_accent := ColorRect.new()
		top_accent.color = accent
		top_accent.size = Vector2(clip.size.x, 6.0)
		top_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(top_accent)

		var tex: Texture2D = UiAtlas.texture("Select", "%s_half.png" % hero) if hero != "" else null
		if tex != null:
			var sil := TextureRect.new()
			sil.texture = tex
			sil.position = Vector2(6.0, 10.0)
			sil.size = clip.size + Vector2(0.0, -4.0)
			sil.flip_h = not is_left
			sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			sil.material = _Theme.make_silhouette_material(_Theme.VERMILION if is_left else _Theme.INK)
			sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(sil)

			var tr := TextureRect.new()
			tr.texture = tex
			tr.position = Vector2(0.0, 6.0)
			tr.size = clip.size + Vector2(0.0, -4.0)
			tr.flip_h = not is_left
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(tr)
		else:
			# Random / mystery hero card (safe fallback for Deathmatch)
			var fallback_tex: Texture2D = UiAtlas.texture("Select", "Naruto_half.png")
			if fallback_tex != null:
				var ftr := TextureRect.new()
				ftr.texture = fallback_tex
				ftr.position = Vector2(0.0, 6.0)
				ftr.size = clip.size + Vector2(0.0, -4.0)
				ftr.flip_h = not is_left
				ftr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ftr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				ftr.material = _Theme.make_silhouette_material(_Theme.INK if is_left else Color("#0B0C0E"))
				ftr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				clip.add_child(ftr)

			var q := Label.new()
			q.text = "?"
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			q.size = clip.size
			q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(q, 84 if count == 1 else 62, _Theme.OCHRE, true, 5, _Theme.INK)
			clip.add_child(q)

		# P1 stamp on first player card
		if mark_p1 and i == 0:
			var p1_box := ColorRect.new()
			p1_box.color = _Theme.OCHRE
			p1_box.position = Vector2(8.0, 14.0)
			p1_box.size = Vector2(40.0, 22.0)
			p1_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(p1_box)
			var p1_lbl := Label.new()
			p1_lbl.text = "P1"
			p1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			p1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			p1_lbl.size = p1_box.size
			p1_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(p1_lbl, 12, _Theme.INK, false, 0, _Theme.INK, true)
			p1_box.add_child(p1_lbl)

		# Nameplate
		var plate := ColorRect.new()
		plate.color = _Theme.INK
		plate.position = Vector2(4.0, card_h - 42.0)
		plate.size = Vector2(card_w - 8.0, 38.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(plate)

		var name_lbl := Label.new()
		name_lbl.text = hero.to_upper() if hero != "" else Strings.t("load.random", "RANDOM")
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.size = plate.size
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_px: int = 20 if count == 1 else (14 if count == 3 else 11)
		_Theme.style_label(name_lbl, name_px, _Theme.PAPER, true if count == 1 else false, 0, _Theme.INK, true)
		plate.add_child(name_lbl)

		# Staggered slide-in entrance
		var delay: float = float(i) * 0.055
		var tw := create_tween().set_parallel(true)
		tw.tween_property(card, "position:x", target_pos.x, 0.28).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.18).set_delay(delay)

func _build_bottom_strip(vp: Vector2, p_roster: Array) -> void:
	var strip_h: float = 128.0
	var strip_y: float = vp.y - strip_h

	var bg := ColorRect.new()
	bg.color = _Theme.INK
	bg.position = Vector2(0.0, strip_y)
	bg.size = Vector2(vp.x, strip_h)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	var top_line := ColorRect.new()
	top_line.color = _Theme.OCHRE
	top_line.position = Vector2(0.0, strip_y)
	top_line.size = Vector2(vp.x, 4.0)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_line)

	# Combat Tip comic strip
	var tip_tag := _Theme.make_badge(Strings.t("load.tip_tag", "TIP"), _Theme.OCHRE, _Theme.INK, _Theme.INK, 12, Vector2(3.0, 3.0))
	tip_tag.position = Vector2(32.0, strip_y + 18.0)
	tip_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tip_tag)

	var tip_idx: int = randi() % TIPS.size()
	var tip_lbl := Label.new()
	tip_lbl.text = Strings.t("load.tip.%d" % tip_idx, TIPS[tip_idx])
	tip_lbl.position = Vector2(106.0, strip_y + 16.0)
	tip_lbl.size = Vector2(vp.x - 140.0, 34.0)
	tip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(tip_lbl, 15, _Theme.PAPER, false, 0, _Theme.INK, true)
	_root.add_child(tip_lbl)

	# Skewed Progress Bar Track
	_bar_track_w = vp.x - 246.0
	_bar_origin = Vector2(32.0, strip_y + 72.0)

	var track_bg := Panel.new()
	track_bg.position = _bar_origin
	track_bg.size = Vector2(_bar_track_w, 28.0)
	track_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_bg.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.PAPER, 3, _Theme.VERMILION, Vector2(4.0, 4.0)))
	_root.add_child(track_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = _Theme.VERMILION
	_bar_fill.position = Vector2(3.0, 3.0)
	_bar_fill.size = Vector2(6.0, 22.0)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_bg.add_child(_bar_fill)

	var shine := ColorRect.new()
	shine.color = _Theme.OCHRE
	shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shine.offset_bottom = 5.0
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(shine)

	# Percentage label right of track
	_pct_lbl = Label.new()
	_pct_lbl.text = Strings.t("load.loading_fmt", "LOADING  %d%%", [0])
	_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pct_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pct_lbl.position = Vector2(vp.x - 202.0, strip_y + 68.0)
	_pct_lbl.size = Vector2(170.0, 34.0)
	_pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_pct_lbl, 20, _Theme.OCHRE, true, 2, _Theme.INK)
	_root.add_child(_pct_lbl)

	# Walking hero sprite anchored above progress tip
	_build_avatar(p_roster)

func _build_avatar(p_roster: Array) -> void:
	var hero: String = _avatar_hero(p_roster)
	var resolved: Dictionary = UnitLoader.resolve(hero)
	var frames: SpriteFrames = resolved.get("frames")
	if frames == null or not frames.has_animation("Walk"):
		return
	_avatar = AnimatedSprite2D.new()
	_avatar.sprite_frames = frames
	_avatar.animation = "Walk"
	_avatar.flip_h = false
	_avatar.scale = Vector2(1.4, 1.4)
	_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_avatar.position = Vector2(_bar_origin.x + 12.0, _bar_origin.y - 22.0)
	_root.add_child(_avatar)
	_avatar.play()

func _avatar_hero(p_roster: Array) -> String:
	for h in p_roster:
		if str(h) != "":
			return str(h)
	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null and str(cfg.get("view_name")) != "":
		return str(cfg.get("view_name"))
	return "Naruto"
