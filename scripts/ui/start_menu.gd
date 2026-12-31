extends Control

const _Theme := preload("res://scripts/ui/manga_theme.gd")
const _ParallaxRig := preload("res://scripts/ui/parallax_rig.gd")
const _IntroSplash := preload("res://scripts/ui/intro_splash.gd")

const HERO_HD_PATH := "res://assets/ui/menu/main_menu_naruto.png"
const SFX_SELECT := "res://assets/audio/Menu/select.ogg"
const SFX_CONFIRM := "res://assets/audio/Menu/confirm.ogg"
const SFX_CANCEL := "res://assets/audio/Menu/cancel.ogg"
const BGM_MENU := "res://assets/audio/Music/menu_music.ogg"

const PARALLAX_BG := Vector2(12.0, 8.0)
const PARALLAX_HERO := Vector2(28.0, 16.0)
const PARALLAX_PARTICLES := Vector2(42.0, 26.0)
const PARALLAX_UI := Vector2(6.0, 4.0)

const BG_OVERSCAN := 52.0

func _menu_defs() -> Array:
	return [
		{"id": "play", "title": Strings.t("menu.play", "PLAY"), "subtitle": Strings.t("menu.play_sub", "BATTLE MODES & TRAINING"), "primary": true},
		{"id": "settings", "title": Strings.t("menu.settings", "SETTINGS"), "subtitle": Strings.t("menu.settings_sub", "AUDIO, DISPLAY & CONTROLS"), "primary": false},
		{"id": "credits", "title": Strings.t("menu.credits", "CREDITS"), "subtitle": Strings.t("menu.credits_sub", "CREATORS & ACKNOWLEDGMENTS"), "primary": false},
		{"id": "exit", "title": Strings.t("menu.exit", "EXIT"), "subtitle": Strings.t("menu.exit_sub", "CLOSE GAME"), "primary": false},
	]

var _parallax: Node = null
var _bg_layer: Control = null
var _bg_rect: ColorRect = null
var _bg_mat: ShaderMaterial = null

var _hero_layer: Control = null
var _hero_stage: Control = null
var _hero_sil_red: TextureRect = null
var _hero_sil_ink: TextureRect = null
var _hero_tex: TextureRect = null

var _particle_layer: Control = null
var _particles_red: CPUParticles2D = null
var _particles_ink: CPUParticles2D = null

var _ui_layer: Control = null
var _coin_lbl: Label = null
var _btn_entries: Array = []
var _focused_idx: int = 0
var _confirm_overlay: Control = null

var _hero_base_pos: Vector2 = Vector2.ZERO
var _breath_t: float = 0.0
var _intro_active: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_play_music()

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

	var cfg: Node = get_node_or_null("/root/GameConfig")
	if cfg != null and not bool(cfg.get("has_played_intro")):
		cfg.set("has_played_intro", true)
		_spawn_intro()
	else:
		_set_focus(0, false)

func _bind_save_signals() -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null and save.has_signal("coin_changed"):
		if not save.is_connected("coin_changed", _on_coin_changed):
			save.connect("coin_changed", _on_coin_changed)

func _on_coin_changed(val: int) -> void:
	if is_instance_valid(_coin_lbl):
		_coin_lbl.text = Strings.t("common.coins_fmt", "%d COINS", [val])

func _on_language_changed(_lang: String) -> void:
	_build_all()

func _on_resized() -> void:
	_build_all()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _load_hero_texture() -> Texture2D:
	if ResourceLoader.exists(HERO_HD_PATH):
		var hd := load(HERO_HD_PATH) as Texture2D
		if hd != null:
			return hd
	var cutin: Texture2D = UiAtlas.texture("Ougis2", "RikudoNaruto_CutIn.png")
	if cutin != null:
		return cutin
	return UiAtlas.texture("Select", "RikudoNaruto_half.png")

func _build_all() -> void:
	_parallax.call("clear_layers")
	_btn_entries.clear()
	for child in get_children():
		if child == _parallax or child is _IntroSplash:
			continue
		child.queue_free()

	var vp: Vector2 = _vp()
	_build_bg_layer(vp)
	_build_hero_layer(vp)
	_build_particle_layer(vp)
	_build_ui_layer(vp)
	_set_focus(_focused_idx, false)

# ---------------------------------------------------------------------------
# Layer 0: Dynamic Comic Halftone & Speedline Background (±12 px parallax)
# ---------------------------------------------------------------------------

func _build_bg_layer(vp: Vector2) -> void:
	_bg_layer = Control.new()
	_bg_layer.name = "BgLayer"
	_bg_layer.position = Vector2(-BG_OVERSCAN, -BG_OVERSCAN)
	_bg_layer.size = vp + Vector2(BG_OVERSCAN * 2.0, BG_OVERSCAN * 2.0)
	_bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_layer)

	_bg_rect = ColorRect.new()
	_bg_rect.name = "HalftoneBg"
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = ht_shader
		_bg_mat.set_shader_parameter("viewport_size", _bg_layer.size)
		_bg_mat.set_shader_parameter("split_x", 0.44)
		_bg_mat.set_shader_parameter("split_slope", -0.17)
		_bg_mat.set_shader_parameter("dot_spacing", 13.0)
		_bg_mat.set_shader_parameter("speedline_strength", 0.22)
		_bg_rect.material = _bg_mat
	else:
		_bg_rect.color = _Theme.CHARCOAL
	_bg_layer.add_child(_bg_rect)

	var trim_top := ColorRect.new()
	trim_top.color = _Theme.INK
	trim_top.position = Vector2(0.0, BG_OVERSCAN - 4.0)
	trim_top.size = Vector2(_bg_layer.size.x, 10.0)
	trim_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_layer.add_child(trim_top)

	var trim_bot := ColorRect.new()
	trim_bot.color = _Theme.INK
	trim_bot.position = Vector2(0.0, BG_OVERSCAN + vp.y - 6.0)
	trim_bot.size = Vector2(_bg_layer.size.x, 12.0)
	trim_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_layer.add_child(trim_bot)

	var tick_bot := ColorRect.new()
	tick_bot.color = _Theme.OCHRE
	tick_bot.position = Vector2(BG_OVERSCAN, BG_OVERSCAN + vp.y - 10.0)
	tick_bot.size = Vector2(vp.x * 0.42, 4.0)
	tick_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_layer.add_child(tick_bot)

	_parallax.call("register_layer", _bg_layer, PARALLAX_BG, _bg_layer.position)

# ---------------------------------------------------------------------------
# Layer 1: Single Heroic HD Naruto Showcase (±28 px parallax)
# ---------------------------------------------------------------------------

func _build_hero_layer(vp: Vector2) -> void:
	_hero_layer = Control.new()
	_hero_layer.name = "HeroLayer"
	_hero_layer.position = Vector2.ZERO
	_hero_layer.size = vp
	_hero_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero_layer)

	# Sharp angled comic panel frame behind Naruto
	var backing_w: float = clampf(vp.y * 0.62, 300.0, 480.0)
	var center_x: float = vp.x * 0.765
	var center_y: float = vp.y * 0.50

	var backing := ColorRect.new()
	backing.color = _Theme.INK
	backing.size = Vector2(backing_w, backing_w)
	backing.pivot_offset = backing.size * 0.5
	backing.position = Vector2(center_x - backing_w * 0.5 + 10.0, center_y - backing_w * 0.5 + 10.0)
	backing.rotation_degrees = -12.0
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_layer.add_child(backing)

	var backing_inner := ColorRect.new()
	backing_inner.color = _Theme.VERMILION
	backing_inner.size = Vector2(backing_w, backing_w)
	backing_inner.pivot_offset = backing_inner.size * 0.5
	backing_inner.position = Vector2(center_x - backing_w * 0.5, center_y - backing_w * 0.5)
	backing_inner.rotation_degrees = -12.0
	backing_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_layer.add_child(backing_inner)

	var backing_paper := ColorRect.new()
	backing_paper.color = _Theme.PAPER
	backing_paper.size = Vector2(backing_w - 22.0, backing_w - 22.0)
	backing_paper.pivot_offset = backing_paper.size * 0.5
	backing_paper.position = Vector2(center_x - backing_paper.size.x * 0.5, center_y - backing_paper.size.y * 0.5)
	backing_paper.rotation_degrees = -12.0
	backing_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_layer.add_child(backing_paper)

	# Waist / mid-thigh up hero stage (1.625x scale) with pop-out twin silhouettes
	var hero_tex: Texture2D = _load_hero_texture()
	var stage_h: float = vp.y * 1.56
	var stage_w: float = stage_h * 0.76
	_hero_stage = Control.new()
	_hero_stage.name = "HeroStage"
	_hero_stage.size = Vector2(stage_w, stage_h)
	_hero_stage.pivot_offset = Vector2(stage_w * 0.5, vp.y * 0.95)
	_hero_base_pos = Vector2(center_x - stage_w * 0.5, vp.y * 0.03)
	_hero_stage.position = _hero_base_pos
	_hero_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_layer.add_child(_hero_stage)

	_hero_sil_red = _make_portrait_rect("SilRed", Vector2(20.0, 12.0), hero_tex)
	_hero_sil_red.material = _Theme.make_silhouette_material(_Theme.VERMILION)
	_hero_stage.add_child(_hero_sil_red)

	_hero_sil_ink = _make_portrait_rect("SilInk", Vector2(9.0, 6.0), hero_tex)
	_hero_sil_ink.material = _Theme.make_silhouette_material(_Theme.INK)
	_hero_stage.add_child(_hero_sil_ink)

	_hero_tex = _make_portrait_rect("Portrait", Vector2.ZERO, hero_tex)
	_hero_stage.add_child(_hero_tex)

	_parallax.call("register_layer", _hero_layer, PARALLAX_HERO, _hero_layer.position)

func _make_portrait_rect(node_name: String, offset: Vector2, tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.name = node_name
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = offset.x
	tr.offset_right = offset.x
	tr.offset_top = offset.y
	tr.offset_bottom = offset.y
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

# ---------------------------------------------------------------------------
# Layer 2: Lightweight Paper / Ink Shard Particles (±42 px parallax)
# ---------------------------------------------------------------------------

func _build_particle_layer(vp: Vector2) -> void:
	_particle_layer = Control.new()
	_particle_layer.name = "ParticleLayer"
	_particle_layer.position = Vector2.ZERO
	_particle_layer.size = vp
	_particle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_particle_layer)

	var shard_tex: ImageTexture = _make_shard_texture()
	_particles_ink = _make_particles("InkShards", vp, shard_tex, _Theme.INK, 24, 1.0)
	_particle_layer.add_child(_particles_ink)

	_particles_red = _make_particles("RedShards", vp, shard_tex, _Theme.VERMILION, 14, 1.25)
	_particle_layer.add_child(_particles_red)

	_parallax.call("register_layer", _particle_layer, PARALLAX_PARTICLES, _particle_layer.position)

func _make_shard_texture() -> ImageTexture:
	var img := Image.create(14, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)

func _make_particles(node_name: String, vp: Vector2, tex: Texture2D,
		col: Color, amount: int, speed_mult: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = node_name
	p.texture = tex
	p.amount = amount
	p.lifetime = 5.5
	p.preprocess = 3.0
	p.position = Vector2(vp.x * 0.55, vp.y * 0.5)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vp.x * 0.65, vp.y * 0.60)
	p.direction = Vector2(-1.0, 0.38).normalized()
	p.spread = 18.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 65.0 * speed_mult
	p.initial_velocity_max = 140.0 * speed_mult
	p.angular_velocity_min = -95.0
	p.angular_velocity_max = 95.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.65
	p.color = col
	return p

# ---------------------------------------------------------------------------
# Layer 3: Navigation & Info UI (±6 px micro-parallax)
# ---------------------------------------------------------------------------

func _build_ui_layer(vp: Vector2) -> void:
	_ui_layer = Control.new()
	_ui_layer.name = "UiLayer"
	_ui_layer.position = Vector2.ZERO
	_ui_layer.size = vp
	_ui_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_ui_layer)

	var left_margin: float = clampf(vp.x * 0.045, 36.0, 72.0)

	# --- Top-Left Title Block ---
	var title_box := Control.new()
	title_box.name = "TitleBlock"
	title_box.position = Vector2(left_margin, clampf(vp.y * 0.055, 28.0, 56.0))
	title_box.size = Vector2(560.0, 175.0)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(title_box)

	var title_shadow := Label.new()
	title_shadow.text = "NARUTO\nSENKI"
	_Theme.style_label(title_shadow, 68, _Theme.VERMILION, true, 8, _Theme.INK)
	title_shadow.add_theme_font_override("font", _Theme.display_font())
	title_shadow.position = Vector2(6.0, 6.0)
	title_shadow.add_theme_constant_override("line_spacing", -14)
	title_shadow.rotation_degrees = -2.5
	title_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(title_shadow)

	var title_main := Label.new()
	title_main.text = "NARUTO\nSENKI"
	_Theme.style_label(title_main, 68, _Theme.PAPER, true, 7, _Theme.INK)
	title_main.add_theme_font_override("font", _Theme.display_font())
	title_main.add_theme_constant_override("line_spacing", -14)
	title_main.rotation_degrees = -2.5
	title_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(title_main)

	var sub_badge := _Theme.make_badge(Strings.t("menu.subtitle", "SHINOBI BATTLE ARENA"), _Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, 12, Vector2(4.0, 4.0))
	sub_badge.position = Vector2(6.0, 146.0)
	sub_badge.rotation_degrees = -2.0
	sub_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(sub_badge)

	# Version & Coins badges row
	var info_row := HBoxContainer.new()
	info_row.position = Vector2(left_margin + 4.0, title_box.position.y + 190.0)
	info_row.add_theme_constant_override("separation", 12)
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(info_row)

	var ver_badge := _Theme.make_badge(GameData.VERSION_CODE, _Theme.PAPER, _Theme.INK, _Theme.INK, 12, Vector2(4.0, 4.0))
	info_row.add_child(ver_badge)

	var coin_val: int = 0
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null and save.has_method("read_coin"):
		coin_val = int(save.call("read_coin"))
	var coin_badge := _Theme.make_badge(Strings.t("common.coins_fmt", "%d COINS", [coin_val]), _Theme.OCHRE, _Theme.INK, _Theme.INK, 12, Vector2(4.0, 4.0))
	_coin_lbl = coin_badge.find_child("Text", true, false) as Label
	info_row.add_child(coin_badge)

	# --- Left-Center / Bottom Skewed Comic Menu Buttons ---
	var menu_y: float = clampf(vp.y * 0.44, 275.0, vp.y - 310.0)
	var btn_w: float = clampf(vp.x * 0.30, 310.0, 400.0)
	var gap_y: float = 14.0
	var cur_y: float = menu_y

	var defs: Array = _menu_defs()
	for i in defs.size():
		var def: Dictionary = defs[i]
		var is_primary: bool = bool(def["primary"])
		var btn_h: float = 70.0 if is_primary else 56.0
		var entry := _create_skew_button(def, Vector2(left_margin, cur_y), Vector2(btn_w, btn_h), i)
		_btn_entries.append(entry)
		cur_y += btn_h + gap_y

	_parallax.call("register_layer", _ui_layer, PARALLAX_UI, _ui_layer.position)

func _create_skew_button(def: Dictionary, pos: Vector2, sz: Vector2, index: int) -> Dictionary:
	var is_primary: bool = bool(def["primary"])
	var id: String = str(def["id"])
	var holder := Control.new()
	holder.name = "Btn_" + id
	holder.position = pos
	holder.size = sz + Vector2(20.0, 10.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(holder)

	var shadow := ColorRect.new()
	shadow.position = Vector2(6.0, 6.0)
	shadow.size = sz
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow_mat: ShaderMaterial = _Theme.make_skew_material(
		_Theme.VERMILION if is_primary else _Theme.INK,
		_Theme.VERMILION if is_primary else _Theme.INK,
		_Theme.INK,
		_Theme.VERMILION if is_primary else _Theme.INK,
		sz, 20.0, 3.0, 0.0)
	shadow.material = shadow_mat
	holder.add_child(shadow)

	var body := ColorRect.new()
	body.size = sz
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_col: Color = _Theme.PAPER if is_primary else _Theme.CHARCOAL
	var hover_col: Color = _Theme.VERMILION
	var stripe_col: Color = _Theme.VERMILION if is_primary else _Theme.OCHRE
	var body_mat: ShaderMaterial = _Theme.make_skew_material(
		base_col, hover_col, _Theme.INK, stripe_col, sz, 20.0, 3.0, 10.0)
	body.material = body_mat
	holder.add_child(body)

	var arrow := Label.new()
	arrow.text = "▸"
	_Theme.style_label(arrow, 28 if is_primary else 22, _Theme.OCHRE, false, 3, _Theme.INK, true)
	arrow.position = Vector2(26.0, 0.0)
	arrow.size = Vector2(28.0, sz.y)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.visible = false
	body.add_child(arrow)

	var text_col := VBoxContainer.new()
	text_col.position = Vector2(36.0, 0.0)
	text_col.size = Vector2(sz.x - 56.0, sz.y)
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", -2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(text_col)

	var title_lbl := Label.new()
	title_lbl.text = str(def["title"])
	_Theme.style_label(title_lbl, 30 if is_primary else 22, _Theme.INK if is_primary else _Theme.PAPER, false, 0, _Theme.INK, true)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = str(def["subtitle"])
	_Theme.style_label(sub_lbl, 11, _Theme.INK if is_primary else _Theme.OCHRE, false, 0, _Theme.INK, true)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(sub_lbl)

	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = Vector2.ZERO
	hit.size = sz
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.mouse_entered.connect(func() -> void: _set_focus(index, true))
	hit.pressed.connect(func() -> void: _activate(id))
	holder.add_child(hit)

	return {
		"id": id,
		"primary": is_primary,
		"holder": holder,
		"body": body,
		"body_mat": body_mat,
		"shadow": shadow,
		"shadow_mat": shadow_mat,
		"arrow": arrow,
		"text_col": text_col,
		"title": title_lbl,
		"sub": sub_lbl,
		"base_x": pos.x,
		"tween": null,
	}

func _set_focus(idx: int, play_sfx: bool) -> void:
	if _btn_entries.is_empty():
		return
	var clamped: int = posmod(idx, _btn_entries.size())
	var changed: bool = clamped != _focused_idx
	_focused_idx = clamped
	if play_sfx and changed:
		_play(SFX_SELECT, -4.0)

	for i in _btn_entries.size():
		var e: Dictionary = _btn_entries[i]
		var focused: bool = i == _focused_idx
		var holder: Control = e["holder"]
		var body_mat: ShaderMaterial = e["body_mat"]
		var shadow_mat: ShaderMaterial = e["shadow_mat"]
		var arrow: Label = e["arrow"]
		var text_col: VBoxContainer = e["text_col"]
		var title_lbl: Label = e["title"]
		var sub_lbl: Label = e["sub"]
		var is_primary: bool = bool(e["primary"])

		arrow.visible = focused
		text_col.position.x = 54.0 if focused else 36.0
		if focused:
			title_lbl.add_theme_color_override("font_color", _Theme.PAPER)
			sub_lbl.add_theme_color_override("font_color", _Theme.OCHRE)
			shadow_mat.set_shader_parameter("base_color", _Theme.INK)
			shadow_mat.set_shader_parameter("hover_color", _Theme.INK)
			shadow_mat.set_shader_parameter("stripe_color", _Theme.INK)
		else:
			title_lbl.add_theme_color_override("font_color", _Theme.INK if is_primary else _Theme.PAPER)
			sub_lbl.add_theme_color_override("font_color", _Theme.INK if is_primary else _Theme.OCHRE)
			var sc: Color = _Theme.VERMILION if is_primary else _Theme.INK
			shadow_mat.set_shader_parameter("base_color", sc)
			shadow_mat.set_shader_parameter("hover_color", sc)
			shadow_mat.set_shader_parameter("stripe_color", sc)

		var prev_tw: Variant = e.get("tween")
		if prev_tw is Tween and (prev_tw as Tween).is_valid():
			(prev_tw as Tween).kill()
		var tw := create_tween()
		tw.set_parallel(true)
		var target_x: float = float(e["base_x"]) + (14.0 if focused else 0.0)
		tw.tween_property(holder, "position:x", target_x, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_method(
			func(v: float) -> void: body_mat.set_shader_parameter("hover_progress", v),
			float(body_mat.get_shader_parameter("hover_progress")),
			1.0 if focused else 0.0,
			0.16)
		e["tween"] = tw

func _activate(id: String) -> void:
	if _intro_active or _confirm_overlay != null:
		return
	_play(SFX_CONFIRM)
	match id:
		"play":
			ScreenFx.transition_to_scene("res://scenes/mode_select.tscn", 0.55, _Theme.INK)
		"settings":
			ScreenFx.transition_to_scene("res://scenes/settings.tscn", 0.55, _Theme.INK)
		"credits":
			ScreenFx.transition_to_scene("res://scenes/credits.tscn", 0.55, _Theme.INK)
		"exit":
			if OS.has_feature("mobile"):
				_open_exit_confirm()
			else:
				get_tree().quit()

func _open_exit_confirm() -> void:
	if _confirm_overlay != null:
		return
	var vp: Vector2 = _vp()
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "ExitConfirm"
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.078, 0.082, 0.094, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(dim)

	var pw: float = 420.0
	var ph: float = 190.0
	var box := Panel.new()
	box.size = Vector2(pw, ph)
	box.position = (vp - box.size) * 0.5
	box.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(8.0, 8.0)))
	_confirm_overlay.add_child(box)

	var title := Label.new()
	title.text = Strings.t("menu.exit_title", "EXIT GAME?")
	_Theme.style_label(title, 28, _Theme.INK, true, 0, _Theme.INK)
	title.position = Vector2(24.0, 26.0)
	title.size = Vector2(pw - 48.0, 42.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub := Label.new()
	sub.text = Strings.t("menu.exit_body", "Are you sure you want to quit Naruto Senki?")
	_Theme.style_label(sub, 14, _Theme.CHARCOAL, false, 0, _Theme.INK, true)
	sub.position = Vector2(24.0, 74.0)
	sub.size = Vector2(pw - 48.0, 28.0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var yes_btn := Button.new()
	yes_btn.text = Strings.t("common.quit", "QUIT")
	yes_btn.size = Vector2(150.0, 44.0)
	yes_btn.position = Vector2(46.0, 122.0)
	yes_btn.focus_mode = Control.FOCUS_NONE
	yes_btn.clip_text = true
	yes_btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	yes_btn.add_theme_font_size_override("font_size", 16)
	yes_btn.add_theme_color_override("font_color", _Theme.PAPER)
	yes_btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.VERMILION, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	yes_btn.add_theme_stylebox_override("hover", _Theme.make_box(_Theme.INK, _Theme.VERMILION, 3, _Theme.VERMILION, Vector2(4.0, 4.0)))
	yes_btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.OCHRE, 3, _Theme.INK, Vector2(2.0, 2.0)))
	yes_btn.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(yes_btn)

	var no_btn := Button.new()
	no_btn.text = Strings.t("common.cancel", "CANCEL")
	no_btn.size = Vector2(150.0, 44.0)
	no_btn.position = Vector2(pw - 196.0, 122.0)
	no_btn.focus_mode = Control.FOCUS_NONE
	no_btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	no_btn.add_theme_font_size_override("font_size", 16)
	no_btn.add_theme_color_override("font_color", _Theme.INK)
	no_btn.add_theme_stylebox_override("normal", _Theme.make_box(_Theme.PAPER, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	no_btn.add_theme_stylebox_override("hover", _Theme.make_box(_Theme.OCHRE, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	no_btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.PAPER, 3, _Theme.INK, Vector2(2.0, 2.0)))
	no_btn.pressed.connect(_close_exit_confirm)
	box.add_child(no_btn)

func _close_exit_confirm() -> void:
	_play(SFX_CANCEL)
	if _confirm_overlay != null and is_instance_valid(_confirm_overlay):
		_confirm_overlay.queue_free()
	_confirm_overlay = null

# ---------------------------------------------------------------------------
# Intro Splash, Input & Loop
# ---------------------------------------------------------------------------

func _spawn_intro() -> void:
	_intro_active = true
	var intro := _IntroSplash.new()
	intro.name = "IntroSplash"
	add_child(intro)
	intro.finished.connect(func() -> void:
		_intro_active = false
		if is_instance_valid(_parallax):
			_parallax.call("recalibrate_gyro")
		_set_focus(0, false))

func _unhandled_input(event: InputEvent) -> void:
	if _intro_active:
		return
	if _confirm_overlay != null:
		if event.is_action_pressed("pause"):
			_close_exit_confirm()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_set_focus(_focused_idx - 1, true)
				get_viewport().set_input_as_handled()
			KEY_DOWN, KEY_S:
				_set_focus(_focused_idx + 1, true)
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if _focused_idx >= 0 and _focused_idx < _btn_entries.size():
					_activate(str(_btn_entries[_focused_idx]["id"]))
					get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_breath_t += delta
	if is_instance_valid(_hero_stage):
		var breath_y: float = sin(_breath_t * 2.1) * 5.0
		var breath_sy: float = 1.0 + sin(_breath_t * 2.1) * 0.012
		var breath_sx: float = 1.0 - sin(_breath_t * 2.1) * 0.004
		_hero_stage.position = _hero_base_pos + Vector2(0.0, breath_y)
		_hero_stage.scale = Vector2(breath_sx, breath_sy)

func _play_music() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("preload_group", "Menu")
		audio.call("play_bgm", BGM_MENU)

func _play(path: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path, vol_db, pitch)
