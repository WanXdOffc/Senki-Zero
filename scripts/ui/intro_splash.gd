class_name IntroSplash
extends CanvasLayer

## Full-screen cinematic manga opening intro (~2.8s).
## Pure Tween + Shader + Polygon2D curtain split (zero video files).
## Skippable at any moment via click, touch, or keyboard.

signal finished

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const HERO_HD_PATH := "res://assets/ui/menu/main_menu_naruto.png"
const SLASH_SFX := "res://assets/audio/Menu/confirm.ogg"
const SLAM_SFX := "res://assets/audio/Menu/training.ogg"

var _root: Control
var _curtain_tl: Polygon2D
var _curtain_br: Polygon2D
var _halftone_bg: ColorRect
var _embers: CPUParticles2D
var _ink_shards: CPUParticles2D
var _slash_red: ColorRect
var _slash_paper: ColorRect
var _sil_flash: TextureRect
var _sil_gold: TextureRect
var _title_wrap: Control
var _stamp: PanelContainer
var _skip_lbl: Label
var _active_tween: Tween = null
var _done := false

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_play_choreography()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _load_hero_tex() -> Texture2D:
	if ResourceLoader.exists(HERO_HD_PATH):
		var hd := load(HERO_HD_PATH) as Texture2D
		if hd != null:
			return hd
	return UiAtlas.texture("Ougis2", "RikudoNaruto_CutIn.png")

func _build() -> void:
	var vp: Vector2 = _vp()
	var diag_len: float = vp.length() * 1.45

	_root = Control.new()
	_root.name = "IntroRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Full-screen diagonal curtain halves (split along a -24 deg diagonal)
	var half_y_left: float = vp.y * 0.72
	var half_y_right: float = vp.y * 0.28
	var pad: float = 160.0

	_curtain_tl = Polygon2D.new()
	_curtain_tl.color = _Theme.INK
	_curtain_tl.polygon = PackedVector2Array([
		Vector2(-pad, -pad),
		Vector2(vp.x + pad, -pad),
		Vector2(vp.x + pad, half_y_right - pad * 0.44),
		Vector2(-pad, half_y_left + pad * 0.44),
	])
	_root.add_child(_curtain_tl)

	_curtain_br = Polygon2D.new()
	_curtain_br.color = _Theme.INK
	_curtain_br.polygon = PackedVector2Array([
		Vector2(-pad, half_y_left + pad * 0.44),
		Vector2(vp.x + pad, half_y_right - pad * 0.44),
		Vector2(vp.x + pad, vp.y + pad),
		Vector2(-pad, vp.y + pad),
	])
	_root.add_child(_curtain_br)

	# Subtle red cut-line painted on top edge of bottom curtain for the split reveal
	var edge_cut := Line2D.new()
	edge_cut.width = 8.0
	edge_cut.default_color = _Theme.VERMILION
	edge_cut.points = PackedVector2Array([
		Vector2(-pad, half_y_left + pad * 0.44),
		Vector2(vp.x + pad, half_y_right - pad * 0.44),
	])
	_curtain_br.add_child(edge_cut)

	# Subtle dark halftone overlay visible during beats 1-3
	_halftone_bg = ColorRect.new()
	_halftone_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_halftone_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ht_shader: Shader = _Theme.halftone_shader()
	if ht_shader != null:
		var ht_mat := ShaderMaterial.new()
		ht_mat.shader = ht_shader
		ht_mat.set_shader_parameter("viewport_size", vp)
		ht_mat.set_shader_parameter("split_x", 1.35)
		ht_mat.set_shader_parameter("dot_spacing", 11.0)
		ht_mat.set_shader_parameter("speedline_strength", 0.30)
		ht_mat.set_shader_parameter("time_scale", 1.6)
		_halftone_bg.material = ht_mat
	else:
		_halftone_bg.color = _Theme.INK
	_halftone_bg.modulate.a = 0.28
	_root.add_child(_halftone_bg)

	# Rising ember & ink particles across full screen
	var shard_img := Image.create(12, 5, false, Image.FORMAT_RGBA8)
	shard_img.fill(Color.WHITE)
	var shard_tex := ImageTexture.create_from_image(shard_img)

	_embers = _make_particles("Embers", vp, shard_tex, _Theme.OCHRE, 26, 1.35)
	_root.add_child(_embers)

	_ink_shards = _make_particles("SlashShards", vp, shard_tex, _Theme.VERMILION, 20, 1.15)
	_root.add_child(_ink_shards)

	# Brief golden/vermilion silhouette flash of Naruto during slash beat
	var hero_tex: Texture2D = _load_hero_tex()
	_sil_gold = TextureRect.new()
	_sil_gold.texture = hero_tex
	_sil_gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sil_gold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sil_gold.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sil_gold.size = Vector2(vp.x * 0.52, vp.y * 1.05)
	_sil_gold.position = Vector2(vp.x * 0.5 - _sil_gold.size.x * 0.5 + 18.0, vp.y * 0.02 + 10.0)
	_sil_gold.material = _Theme.make_silhouette_material(_Theme.OCHRE)
	_sil_gold.modulate.a = 0.0
	_sil_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sil_gold)

	_sil_flash = TextureRect.new()
	_sil_flash.texture = hero_tex
	_sil_flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sil_flash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sil_flash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sil_flash.size = _sil_gold.size
	_sil_flash.position = Vector2(vp.x * 0.5 - _sil_flash.size.x * 0.5, vp.y * 0.02)
	_sil_flash.material = _Theme.make_silhouette_material(_Theme.VERMILION)
	_sil_flash.modulate.a = 0.0
	_sil_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sil_flash)

	# High-speed full-screen diagonal manga slash ribbons (-24 deg)
	_slash_red = ColorRect.new()
	_slash_red.color = _Theme.VERMILION
	_slash_red.size = Vector2(diag_len, 118.0)
	_slash_red.pivot_offset = _slash_red.size * 0.5
	_slash_red.position = vp * 0.5 - _slash_red.size * 0.5
	_slash_red.rotation_degrees = -24.0
	_slash_red.scale = Vector2(0.0, 1.0)
	_slash_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_slash_red)

	_slash_paper = ColorRect.new()
	_slash_paper.color = _Theme.PAPER
	_slash_paper.size = Vector2(diag_len, 38.0)
	_slash_paper.pivot_offset = _slash_paper.size * 0.5
	_slash_paper.position = vp * 0.5 - _slash_paper.size * 0.5
	_slash_paper.rotation_degrees = -24.0
	_slash_paper.scale = Vector2(0.0, 1.0)
	_slash_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_slash_paper)

	# Massive centered NARUTO SENKI logo slam
	_title_wrap = Control.new()
	_title_wrap.size = Vector2(vp.x, 220.0)
	_title_wrap.pivot_offset = _title_wrap.size * 0.5
	_title_wrap.position = Vector2(0.0, vp.y * 0.5 - 110.0)
	_title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_wrap.scale = Vector2(2.4, 2.4)
	_title_wrap.modulate.a = 0.0
	_root.add_child(_title_wrap)

	var title_shadow := Label.new()
	title_shadow.text = "NARUTO SENKI"
	_Theme.style_label(title_shadow, 102, _Theme.VERMILION, true, 12, _Theme.INK)
	title_shadow.add_theme_font_override("font", _Theme.display_font())
	title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_shadow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_shadow.position = Vector2(8.0, 8.0)
	title_shadow.size = Vector2(vp.x, 134.0)
	title_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_wrap.add_child(title_shadow)

	var title_main := Label.new()
	title_main.text = "NARUTO SENKI"
	_Theme.style_label(title_main, 102, _Theme.PAPER, true, 10, _Theme.INK)
	title_main.add_theme_font_override("font", _Theme.display_font())
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_main.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_main.position = Vector2.ZERO
	title_main.size = Vector2(vp.x, 134.0)
	title_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_wrap.add_child(title_main)

	_stamp = _Theme.make_badge(Strings.t("intro.subtitle", "SHINOBI ARENA"), _Theme.OCHRE, _Theme.INK, _Theme.VERMILION, 18, Vector2(5.0, 5.0))
	_stamp.position = Vector2(vp.x * 0.5 - 115.0, 154.0)
	_stamp.modulate.a = 0.0
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_wrap.add_child(_stamp)

	_skip_lbl = Label.new()
	_skip_lbl.text = Strings.t("intro.skip", "TAP / ANY KEY TO SKIP")
	_Theme.style_label(_skip_lbl, 11, _Theme.PAPER, false, 2, _Theme.INK, true)
	_skip_lbl.anchor_left = 1.0
	_skip_lbl.anchor_right = 1.0
	_skip_lbl.anchor_top = 1.0
	_skip_lbl.anchor_bottom = 1.0
	_skip_lbl.offset_left = -220.0
	_skip_lbl.offset_right = -24.0
	_skip_lbl.offset_top = -32.0
	_skip_lbl.offset_bottom = -12.0
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_skip_lbl)

func _make_particles(node_name: String, vp: Vector2, tex: Texture2D,
		col: Color, amount: int, speed_mult: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = node_name
	p.texture = tex
	p.amount = amount
	p.lifetime = 2.6
	p.preprocess = 0.8
	p.position = vp * 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = vp * 0.6
	p.direction = Vector2(0.82, -0.57).normalized()
	p.spread = 22.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 90.0 * speed_mult
	p.initial_velocity_max = 220.0 * speed_mult
	p.angular_velocity_min = -140.0
	p.angular_velocity_max = 140.0
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.75
	p.color = col
	return p

func _play_choreography() -> void:
	var vp: Vector2 = _vp()
	var tw := create_tween()
	_active_tween = tw

	# Beat 1 (0.00 - 0.42s): Halftone & embers fade up from pure Sumi Ink
	tw.tween_property(_halftone_bg, "modulate:a", 0.55, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Beat 2 (0.42 - 0.96s): Full-screen diagonal manga slash + golden/vermilion silhouette flash
	tw.tween_callback(func() -> void: _play_sfx(SLASH_SFX, -2.0, 1.18))
	tw.tween_property(_slash_red, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_slash_paper, "scale:x", 1.0, 0.11).set_delay(0.03).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_sil_gold, "modulate:a", 0.90, 0.08)
	tw.parallel().tween_property(_sil_flash, "modulate:a", 0.95, 0.10).set_delay(0.02)

	tw.tween_property(_slash_paper, "scale:y", 0.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_slash_red, "scale:y", 0.0, 0.22).set_delay(0.04).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_sil_gold, "modulate:a", 0.0, 0.28)
	tw.parallel().tween_property(_sil_flash, "modulate:a", 0.0, 0.24).set_delay(0.04)

	# Beat 3 (0.96 - 2.15s): Huge NARUTO SENKI logo slam + shake + SHINOBI ARENA stamp
	tw.tween_callback(func() -> void: _play_sfx(SLAM_SFX, -1.5, 1.0))
	tw.tween_property(_title_wrap, "modulate:a", 1.0, 0.05)
	tw.parallel().tween_property(_title_wrap, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_impact_shake)
	tw.tween_property(_stamp, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(_stamp, "position:y", 142.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.78)

	# Beat 4 (2.15 - 2.80s): Full-screen diagonal curtain split revealing Live Main Menu
	tw.tween_property(_title_wrap, "modulate:a", 0.0, 0.16)
	tw.parallel().tween_property(_title_wrap, "scale", Vector2(1.14, 1.14), 0.16)
	tw.parallel().tween_property(_skip_lbl, "modulate:a", 0.0, 0.10)
	tw.parallel().tween_property(_halftone_bg, "modulate:a", 0.0, 0.18)
	tw.parallel().tween_property(_embers, "modulate:a", 0.0, 0.22)
	tw.parallel().tween_property(_ink_shards, "modulate:a", 0.0, 0.22)
	tw.parallel().tween_property(_curtain_tl, "position", Vector2(-vp.x * 0.48, -vp.y * 0.98), 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_curtain_br, "position", Vector2(vp.x * 0.48, vp.y * 0.98), 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_finish)

func _impact_shake() -> void:
	var fx: Node = get_node_or_null("/root/ScreenFx")
	if fx != null and fx.has_method("shake_node") and is_instance_valid(_title_wrap):
		fx.call("shake_node", _title_wrap, 8.0, 0.20, 6.0)
	if fx != null and fx.has_method("flash"):
		fx.call("flash", _Theme.PAPER, 0.12, 0.34)

func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip := false
	if event is InputEventMouseButton and event.pressed:
		skip = true
	elif event is InputEventScreenTouch and event.pressed:
		skip = true
	elif event is InputEventKey and event.pressed and not event.echo:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	finished.emit()
	queue_free()

func _play_sfx(path: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", path, vol_db, pitch)
