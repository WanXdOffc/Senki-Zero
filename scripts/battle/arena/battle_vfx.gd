class_name BattleVfx
extends RefCounted

const MAX_AFTERIMAGES := 20
const MAX_IMPACT_GLOWS := 16

var b: Node2D
var _active_afterimages: int = 0
var _active_glows: int = 0
static var _glow_tex: Texture2D = null
static var _glow_mat: CanvasItemMaterial = null
var _ougi_layer: CanvasLayer = null
var _ougi_blend: Polygon2D = null
var _ougi_caster: Node2D = null
var _ougi_caster_z: int = 0
var _ougi_caster_zrel: bool = true
var _ougi_hidden_fx: Array[Node] = []

func _init(battle: Node2D) -> void:
	b = battle

func spawn_damage_text(pos: Vector2, value: int, critical: int, incoming: bool = false) -> void:
	var label := Label.new()
	label.text = ("-%d" % value) if incoming else str(value)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color",
		Color(1.0, 0.42, 0.36) if incoming else _crit_color(critical))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.position = pos + Vector2(-8.0, -18.0)
	label.z_index = 200
	b.add_child(label)
	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 22.0, 0.5)
	tw.tween_property(label, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(label.queue_free)

func spawn_heal_text(pos: Vector2, amount: int) -> void:
	if amount <= 0:
		return
	var label := Label.new()
	label.text = "+%d" % amount
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.position = pos + Vector2(-10.0, -18.0)
	label.z_index = 200
	b.add_child(label)
	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 18.0, 0.55)
	tw.tween_property(label, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(label.queue_free)

func spawn_status_text(pos: Vector2, text: String, color: Color) -> void:
	if text == "":
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#141518"))
	label.add_theme_constant_override("outline_size", 3)
	label.position = pos + Vector2(-24.0, -20.0)
	label.z_index = 210
	b.add_child(label)
	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 20.0, 0.65)
	tw.tween_property(label, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(label.queue_free)

func spawn_coin_display(pos: Vector2, amount: int) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = 200
	b.add_child(holder)
	var coin := Sprite2D.new()
	coin.texture = UiAtlas.texture("Effects/DamageEffect", "coin")
	if coin.texture != null:
		var ck: float = HdAssets.atlas_scale("Effects/DamageEffect")
		coin.scale = Vector2.ONE / ck
		coin.texture_filter = HdAssets.desired_filter(b.get_node_or_null("/root/GraphicsManager"), true)
		coin.position = Vector2(14.0, 0.0)
		holder.add_child(coin)
	var label := Label.new()
	label.text = "+%d" % amount
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.size = Vector2(40.0, 12.0)
	label.position = Vector2(-20.0, -6.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(label)
	var tw: Tween = holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "position:y", holder.position.y - 12.0, 0.5)
	tw.tween_property(holder, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(holder.queue_free)

func spawn_afterimage_ghost(unit: Node2D, tint: Color) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var gm: Node = b.get_node_or_null("/root/GraphicsManager")
	if gm != null and not bool(gm.get("afterimage")):
		return
	if _active_afterimages >= MAX_AFTERIMAGES:
		return
	var spr: AnimatedSprite2D = unit.get("sprite") as AnimatedSprite2D
	if spr == null or spr.sprite_frames == null:
		return
	var anim: StringName = spr.animation
	if not spr.sprite_frames.has_animation(anim):
		return
	var count: int = spr.sprite_frames.get_frame_count(anim)
	if count <= 0:
		return
	var tex: Texture2D = spr.sprite_frames.get_frame_texture(anim, clampi(spr.frame, 0, count - 1))
	if tex == null:
		return

	_active_afterimages += 1
	var ghost := Sprite2D.new()
	ghost.name = "AfterimageGhost"
	ghost.texture = tex
	ghost.centered = false
	ghost.offset = spr.offset
	ghost.flip_h = spr.flip_h
	ghost.scale = spr.scale
	ghost.texture_filter = spr.texture_filter
	ghost.global_position = unit.global_position
	ghost.modulate = Color(tint.r, tint.g, tint.b, 0.52)
	ghost.z_index = unit.z_index - 1
	ghost.add_to_group("vfx")
	b.add_child(ghost)

	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		_active_afterimages = maxi(0, _active_afterimages - 1)
		if is_instance_valid(ghost):
			ghost.queue_free())

static func _get_impact_glow_assets() -> void:
	if _glow_tex == null:
		var size := 48
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		var center := float(size - 1) * 0.5
		for y in range(size):
			for x in range(size):
				var d: float = Vector2(float(x) - center, float(y) - center).length() / center
				if d >= 1.0:
					img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
					continue
				var core: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.4)
				var ring: float = exp(-pow((d - 0.62) / 0.13, 2.0)) * 0.72
				var a: float = clampf(core + ring, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_glow_tex = ImageTexture.create_from_image(img)
	if _glow_mat == null:
		_glow_mat = CanvasItemMaterial.new()
		_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

func spawn_impact_glow(pos: Vector2, color: Color, big: bool = false) -> void:
	var gm: Node = b.get_node_or_null("/root/GraphicsManager")
	if gm == null or str(gm.get("preset")) != "hd":
		return
	if _active_glows >= MAX_IMPACT_GLOWS:
		return
	_get_impact_glow_assets()
	_active_glows += 1
	var glow := Sprite2D.new()
	glow.name = "ImpactGlow"
	glow.texture = _glow_tex
	glow.material = _glow_mat
	glow.global_position = pos
	glow.scale = Vector2.ONE * 0.35
	glow.modulate = Color(color.r, color.g, color.b, 0.85)
	glow.z_index = 215
	glow.add_to_group("vfx")
	b.add_child(glow)
	if _ougi_layer != null:
		glow.visible = false
		_ougi_hidden_fx.append(glow)
	var end_scale: float = 1.75 if big else 1.25
	var tw: Tween = glow.create_tween()
	tw.set_parallel(true)
	tw.tween_property(glow, "scale", Vector2.ONE * end_scale, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(glow, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(func() -> void:
		_active_glows = maxi(0, _active_glows - 1)
		if is_instance_valid(glow):
			glow.queue_free())

func spawn_effect(effect_type: String, source: Node2D) -> void:
	var spec: Dictionary = EffectDefs.resolve(effect_type)
	if spec.is_empty():
		return
	var fx := Effect.new()
	fx.name = "Fx_" + effect_type
	b.add_child(fx)
	if _ougi_layer != null:
		fx.visible = false
		_ougi_hidden_fx.append(fx)
	var off := Vector2(float(spec.get("offset_x", 0.0)), float(spec.get("offset_y", 0.0)))
	var valid_src: bool = is_instance_valid(source)
	if valid_src and bool(spec.get("on_body", false)):
		off.y -= float(source.body_h) * float(spec.get("body_y", 0.5))
	fx.global_position = (source.global_position if valid_src else Vector2.ZERO) + off
	fx.apply(spec)

func play_ougi_cutin(unit_name: String, unit_team: int, play_voice: bool = true,
		caster: Node2D = null) -> void:
	if not bool(b.cutin_enabled):
		OugiCutIn.play_voice_static(unit_name, play_voice, b)
		return
	if _ougi_layer != null or bool(b._finished):
		return
	if UiAtlas.texture("Ougis2", "%s_CutIn.png" % unit_name) == null:
		return
	ScreenFx.flash(Color.WHITE, 0.25, 0.5)
	b.call("focus_camera_on_caster", caster)
	_build_ougi_blend(caster)
	_ougi_layer = CanvasLayer.new()
	_ougi_layer.name = "OugiLayer"
	_ougi_layer.layer = 9
	_ougi_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	b.add_child(_ougi_layer)
	var cut := OugiCutIn.new()
	cut.name = "OugiCutIn"
	_ougi_layer.add_child(cut)
	cut.setup(unit_name, unit_team, int(b._player_team), play_voice)
	cut.finished.connect(_on_ougi_finished)
	_set_world_fx_visible(false)
	b.get_tree().paused = true

func _crit_color(critical: int) -> Color:
	if critical <= 20:
		return Color.WHITE
	elif critical <= 40:
		return Color(1.0, 0.9, 0.2)
	return Color(1.0, 0.3, 0.2)

func _set_world_fx_visible(show_fx: bool) -> void:
	if show_fx:
		for n in _ougi_hidden_fx:
			if is_instance_valid(n):
				n.visible = true
		_ougi_hidden_fx.clear()
		return
	_ougi_hidden_fx.clear()
	for n in b.get_tree().get_nodes_in_group("vfx"):
		if is_instance_valid(n) and n.visible:
			n.visible = false
			_ougi_hidden_fx.append(n)

func _build_ougi_blend(caster: Node2D) -> void:
	_ougi_caster = caster if is_instance_valid(caster) else null
	var center := Vector2.ZERO
	var cam_ref: Variant = b.get("_camera")
	if _ougi_caster != null:
		center = _ougi_caster.global_position
	elif is_instance_valid(cam_ref):
		center = (cam_ref as Camera2D).get_screen_center_position()
	var half := Vector2(4000.0, 4000.0)
	var poly := Polygon2D.new()
	poly.name = "OugiBlend"
	poly.polygon = PackedVector2Array([
		center + Vector2(-half.x, -half.y),
		center + Vector2(half.x, -half.y),
		center + Vector2(half.x, half.y),
		center + Vector2(-half.x, half.y)])
	poly.color = Color(0.0, 0.0, 0.0, 200.0 / 255.0)
	poly.z_as_relative = false
	poly.z_index = 1000
	b.add_child(poly)
	_ougi_blend = poly
	if _ougi_caster != null:
		_ougi_caster_z = _ougi_caster.z_index
		_ougi_caster_zrel = _ougi_caster.z_as_relative
		_ougi_caster.z_as_relative = false
		_ougi_caster.z_index = 2000

func _on_ougi_finished() -> void:
	b.get_tree().paused = false
	_set_world_fx_visible(true)
	b.call("_restore_camera_focus")
	if _ougi_blend != null and is_instance_valid(_ougi_blend):
		_ougi_blend.queue_free()
	_ougi_blend = null
	if _ougi_caster != null and is_instance_valid(_ougi_caster):
		_ougi_caster.z_index = _ougi_caster_z
		_ougi_caster.z_as_relative = _ougi_caster_zrel
	_ougi_caster = null
	if _ougi_layer != null and is_instance_valid(_ougi_layer):
		_ougi_layer.queue_free()
	_ougi_layer = null
