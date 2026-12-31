class_name BattleAtmosphere
extends RefCounted

const _ATMO_SHADER := preload("res://assets/shaders/battle/arena_atmosphere.gdshader")

const PROFILES := {
	# 1: Konoha Forest (sunlit green forest & hills)
	1: {
		"tint_color": Color("#DDF4C8"),
		"tint_strength": 0.055,
		"vignette_color": Color("#1A2616"),
		"vignette_strength": 0.22,
		"fog_color": Color("#E6F5D6"),
		"fog_strength": 0.04,
		"beam_color": Color("#FFF4C2"),
		"beam_alpha": 0.075,
		"beam_count": 3,
		"particle_color": Color("#77C94A"),
		"particle_alt_color": Color("#C9D65A"),
		"particle_hd": 26,
		"particle_med": 10,
		"particle_dir": Vector2(0.35, 1.0),
		"particle_spread": 28.0,
		"particle_gravity": Vector2(8.0, 12.0),
		"particle_vel_min": 14.0,
		"particle_vel_max": 30.0,
		"particle_scale_min": 2.0,
		"particle_scale_max": 4.2,
		"particle_life": 4.2,
		"particle_shape": "leaf",
		"fg_color": Color("#0D170E"),
		"fg_alpha": 0.72,
		"fg_style": "foliage",
		"rim_color": Color("#FFF2B8"),
		"rim_strength": 0.32,
		"rim_dir": Vector2(-0.55, -0.83),
	},
	# 2: Hidden Rain (dark teal pillared water bridge)
	2: {
		"tint_color": Color("#7EA9CC"),
		"tint_strength": 0.085,
		"vignette_color": Color("#0A1620"),
		"vignette_strength": 0.30,
		"fog_color": Color("#B8D4EA"),
		"fog_strength": 0.08,
		"beam_color": Color("#B5D8F2"),
		"beam_alpha": 0.045,
		"beam_count": 2,
		"particle_color": Color("#B8DEFA"),
		"particle_alt_color": Color("#83B4D9"),
		"particle_hd": 48,
		"particle_med": 18,
		"particle_dir": Vector2(-0.22, 1.0),
		"particle_spread": 6.0,
		"particle_gravity": Vector2(-18.0, 160.0),
		"particle_vel_min": 170.0,
		"particle_vel_max": 260.0,
		"particle_scale_min": 1.0,
		"particle_scale_max": 1.6,
		"particle_life": 1.6,
		"particle_shape": "rain",
		"fg_color": Color("#090F15"),
		"fg_alpha": 0.78,
		"fg_style": "industrial",
		"rim_color": Color("#A8D4F5"),
		"rim_strength": 0.36,
		"rim_dir": Vector2(0.15, -0.98),
	},
	# 3: Sunagakure Canyon (bright desert sandstone cliffs & blue sky)
	3: {
		"tint_color": Color("#F6CE8E"),
		"tint_strength": 0.070,
		"vignette_color": Color("#2E1D0C"),
		"vignette_strength": 0.22,
		"fog_color": Color("#F7DFB2"),
		"fog_strength": 0.05,
		"beam_color": Color("#FFE5A3"),
		"beam_alpha": 0.080,
		"beam_count": 3,
		"particle_color": Color("#F2D29B"),
		"particle_alt_color": Color("#D9A866"),
		"particle_hd": 34,
		"particle_med": 14,
		"particle_dir": Vector2(1.0, 0.14),
		"particle_spread": 14.0,
		"particle_gravity": Vector2(22.0, 6.0),
		"particle_vel_min": 38.0,
		"particle_vel_max": 78.0,
		"particle_scale_min": 1.6,
		"particle_scale_max": 3.4,
		"particle_life": 3.0,
		"particle_shape": "dust",
		"fg_color": Color("#1C130A"),
		"fg_alpha": 0.70,
		"fg_style": "cliff",
		"rim_color": Color("#FFE099"),
		"rim_strength": 0.38,
		"rim_dir": Vector2(0.60, -0.80),
	},
	# 4: Akatsuki Hideout (dark crimson cavern with glowing amber torches)
	4: {
		"tint_color": Color("#E85A34"),
		"tint_strength": 0.080,
		"vignette_color": Color("#170606"),
		"vignette_strength": 0.34,
		"fog_color": Color("#3B120C"),
		"fog_strength": 0.06,
		"beam_color": Color("#FF9B52"),
		"beam_alpha": 0.060,
		"beam_count": 2,
		"particle_color": Color("#FF8A2B"),
		"particle_alt_color": Color("#FFD166"),
		"particle_hd": 32,
		"particle_med": 12,
		"particle_dir": Vector2(0.18, -1.0),
		"particle_spread": 22.0,
		"particle_gravity": Vector2(6.0, -14.0),
		"particle_vel_min": 16.0,
		"particle_vel_max": 42.0,
		"particle_scale_min": 1.5,
		"particle_scale_max": 3.2,
		"particle_life": 2.9,
		"particle_shape": "ember",
		"fg_color": Color("#130808"),
		"fg_alpha": 0.80,
		"fg_style": "cavern",
		"rim_color": Color("#FF8E47"),
		"rim_strength": 0.42,
		"rim_dir": Vector2(-0.70, -0.71),
	},
	# 5: Land of Iron (snowy pass with brown rock & stuck swords)
	5: {
		"tint_color": Color("#C2E0F5"),
		"tint_strength": 0.070,
		"vignette_color": Color("#121D28"),
		"vignette_strength": 0.25,
		"fog_color": Color("#E4F2FC"),
		"fog_strength": 0.09,
		"beam_color": Color("#E6F4FF"),
		"beam_alpha": 0.060,
		"beam_count": 2,
		"particle_color": Color("#F4F9FF"),
		"particle_alt_color": Color("#CEE5F7"),
		"particle_hd": 40,
		"particle_med": 16,
		"particle_dir": Vector2(-0.26, 1.0),
		"particle_spread": 18.0,
		"particle_gravity": Vector2(-6.0, 10.0),
		"particle_vel_min": 16.0,
		"particle_vel_max": 34.0,
		"particle_scale_min": 1.6,
		"particle_scale_max": 3.4,
		"particle_life": 4.4,
		"particle_shape": "snow",
		"fg_color": Color("#0E151C"),
		"fg_alpha": 0.72,
		"fg_style": "snow",
		"rim_color": Color("#D8EEFF"),
		"rim_strength": 0.36,
		"rim_dir": Vector2(0.35, -0.93),
	},
}

const _FG_TILE_W := 640.0

var _battle: Node2D = null
var _map_id: int = 1
var _profile: Dictionary = PROFILES[1]

var _layer: CanvasLayer = null
var _grade_rect: ColorRect = null
var _grade_mat: ShaderMaterial = null
var _beams_root: Node2D = null
var _beams: Array[Dictionary] = []
var _fg_root: Node2D = null
var _fg_tiles: Array[Polygon2D] = []
var _particles: CPUParticles2D = null
var _particle_tex: Texture2D = null

var _time: float = 0.0
var _last_vp: Vector2 = Vector2.ZERO
var _gm: Node = null
var _mode_level: String = "off"
var _fx_fg: bool = false

static func rim_light_for_map(map_id: int) -> Dictionary:
	var p: Dictionary = PROFILES.get(clampi(map_id, 1, 5), PROFILES[1])
	return {
		"color": p.get("rim_color", Color("#FFF2B8")),
		"strength": float(p.get("rim_strength", 0.32)),
		"dir": p.get("rim_dir", Vector2(-0.55, -0.83)),
	}

func setup(battle: Node2D, map_id: int) -> void:
	cleanup()
	if battle == null or not is_instance_valid(battle):
		return
	_battle = battle
	_map_id = clampi(map_id, 1, 5)
	_profile = PROFILES.get(_map_id, PROFILES[1])

	_layer = CanvasLayer.new()
	_layer.name = "BattleAtmosphere"
	_layer.layer = 5
	_battle.add_child(_layer)

	_build_grade_overlay()
	_build_sunbeams()
	_build_foreground_parallax()
	_build_particles()

	_gm = _battle.get_node_or_null("/root/GraphicsManager")
	if _gm != null and _gm.has_signal("graphics_changed"):
		if not _gm.graphics_changed.is_connected(_on_graphics_changed):
			_gm.graphics_changed.connect(_on_graphics_changed)

	apply_graphics()

func _on_graphics_changed() -> void:
	apply_graphics()

func apply_graphics() -> void:
	if _battle == null or not is_instance_valid(_battle):
		return
	var level := "light"
	var fg_on := false
	var cg_style := "natural"
	var bright := 1.0
	if _gm != null and is_instance_valid(_gm):
		level = str(_gm.get("map_atmosphere_level"))
		fg_on = bool(_gm.get("foreground_parallax"))
		cg_style = str(_gm.get("color_grading"))
		bright = clampf(float(_gm.get("brightness")), 0.70, 1.30)
	_mode_level = level
	_fx_fg = fg_on and level == "full"

	var active: bool = level != "off"
	var is_hd: bool = level == "full"
	var gmode: int = 0
	match cg_style:
		"vivid":
			gmode = 1
		"cinematic":
			gmode = 2
		"manga_ink":
			gmode = 3
		_:
			gmode = 0

	var grade_active: bool = (gmode != 0) or absf(bright - 1.0) >= 0.005

	if _layer != null and is_instance_valid(_layer):
		_layer.visible = active or grade_active

	if _grade_rect != null and is_instance_valid(_grade_rect):
		_grade_rect.visible = grade_active
		if _grade_mat != null:
			_grade_mat.set_shader_parameter("grading_mode", gmode)
			_grade_mat.set_shader_parameter("brightness", bright)
			_grade_mat.set_shader_parameter("tint_color", _profile["tint_color"])
			_grade_mat.set_shader_parameter("tint_strength", float(_profile["tint_strength"]))
			_grade_mat.set_shader_parameter("vignette_color", _profile["vignette_color"])
			_grade_mat.set_shader_parameter("vignette_strength", float(_profile["vignette_strength"]))
			_grade_mat.set_shader_parameter("fog_color", _profile["fog_color"])
			_grade_mat.set_shader_parameter("fog_strength", float(_profile["fog_strength"]))

	if _beams_root != null and is_instance_valid(_beams_root):
		_beams_root.visible = is_hd

	if _fg_root != null and is_instance_valid(_fg_root):
		_fg_root.visible = _fx_fg

	if _particles != null and is_instance_valid(_particles):
		if not active:
			_particles.emitting = false
			_particles.visible = false
		else:
			var count: int = int(_profile["particle_hd"]) if is_hd else int(_profile["particle_med"])
			_particles.amount = maxi(4, count)
			_particles.visible = true
			_particles.emitting = true

	var vp := _battle.get_viewport().get_visible_rect().size
	if vp.x > 1.0 and vp.y > 1.0:
		_layout_for_viewport(vp)

func tick(delta: float, cam_pos: Vector2, vp: Vector2) -> void:
	if _mode_level == "off" or _layer == null or not is_instance_valid(_layer):
		return
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	_time += delta
	if vp != _last_vp:
		_layout_for_viewport(vp)

	if _particles != null and is_instance_valid(_particles) and _particles.visible:
		var shape: String = str(_profile.get("particle_shape", "dust"))
		var y_off: float = -120.0
		if shape == "ember":
			y_off = 90.0
		elif shape == "dust":
			y_off = -10.0
		elif shape == "rain" or shape == "snow":
			y_off = -140.0
		_particles.global_position = Vector2(cam_pos.x, cam_pos.y + y_off)

	if _mode_level == "full" and _beams_root != null and is_instance_valid(_beams_root):
		for entry in _beams:
			var poly: Polygon2D = entry["poly"] as Polygon2D
			if poly == null or not is_instance_valid(poly):
				continue
			var base_x: float = float(entry["base_x"])
			var drift: float = float(entry["drift"])
			var phase: float = float(entry["phase"])
			var base_a: float = float(entry["base_alpha"])
			var px: float = wrapf(base_x - cam_pos.x * 0.14 + sin(_time * 0.35 + phase) * 18.0, -240.0, vp.x + 240.0)
			poly.position.x = px
			var pulse: float = 0.82 + 0.18 * sin(_time * 0.65 + phase * drift)
			poly.color.a = base_a * pulse

	if _fx_fg and _fg_root != null and is_instance_valid(_fg_root):
		var span: float = _FG_TILE_W * float(_fg_tiles.size())
		var scroll_x: float = cam_pos.x * 1.2
		for i in range(_fg_tiles.size()):
			var tile: Polygon2D = _fg_tiles[i]
			if tile == null or not is_instance_valid(tile):
				continue
			var x: float = fposmod(float(i) * _FG_TILE_W - scroll_x, span) - _FG_TILE_W
			tile.position = Vector2(x, vp.y)

func cleanup() -> void:
	if _gm != null and is_instance_valid(_gm) and _gm.has_signal("graphics_changed"):
		if _gm.graphics_changed.is_connected(_on_graphics_changed):
			_gm.graphics_changed.disconnect(_on_graphics_changed)
	_gm = null
	if _particles != null and is_instance_valid(_particles):
		_particles.queue_free()
	_particles = null
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	_grade_rect = null
	_grade_mat = null
	_beams_root = null
	_beams.clear()
	_fg_root = null
	_fg_tiles.clear()
	_battle = null

func _build_grade_overlay() -> void:
	_grade_rect = ColorRect.new()
	_grade_rect.name = "AtmosphereGrade"
	_grade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade_mat = ShaderMaterial.new()
	_grade_mat.shader = _ATMO_SHADER
	_grade_rect.material = _grade_mat
	_layer.add_child(_grade_rect)

func _build_sunbeams() -> void:
	_beams_root = Node2D.new()
	_beams_root.name = "AtmosphereBeams"
	_layer.add_child(_beams_root)
	_beams.clear()

	var count: int = int(_profile.get("beam_count", 2))
	var base_col: Color = _profile.get("beam_color", Color.WHITE)
	var base_a: float = float(_profile.get("beam_alpha", 0.06))
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for i in range(count):
		var poly := Polygon2D.new()
		poly.material = mat
		poly.color = Color(base_col.r, base_col.g, base_col.b, base_a)
		_beams_root.add_child(poly)
		_beams.append({
			"poly": poly,
			"base_x": 180.0 + float(i) * 430.0,
			"width": 110.0 + float(i % 2) * 58.0,
			"phase": float(i) * 1.9,
			"drift": 0.9 + float(i) * 0.25,
			"base_alpha": base_a * (0.88 if i % 2 == 1 else 1.0),
		})

func _build_foreground_parallax() -> void:
	_fg_root = Node2D.new()
	_fg_root.name = "ForegroundParallax"
	_layer.add_child(_fg_root)
	_fg_tiles.clear()

	var fg_col: Color = _profile.get("fg_color", Color("#0E0E10"))
	fg_col.a = float(_profile.get("fg_alpha", 0.72))
	var style: String = str(_profile.get("fg_style", "foliage"))

	for i in range(4):
		var poly := Polygon2D.new()
		poly.color = fg_col
		poly.set_meta("style", style)
		poly.set_meta("seed", i)
		_fg_root.add_child(poly)
		_fg_tiles.append(poly)

func _build_particles() -> void:
	_particles = CPUParticles2D.new()
	_particles.name = "AtmosphereParticles"
	_particles.z_index = 250
	_particles.local_coords = false
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(360.0, 28.0)

	var shape: String = str(_profile.get("particle_shape", "dust"))
	_particle_tex = _make_particle_texture(shape)
	_particles.texture = _particle_tex
	_particles.lifetime = float(_profile.get("particle_life", 3.0))
	_particles.preprocess = 1.0
	_particles.direction = _profile.get("particle_dir", Vector2(0.0, 1.0))
	_particles.spread = float(_profile.get("particle_spread", 20.0))
	_particles.gravity = _profile.get("particle_gravity", Vector2(0.0, 12.0))
	_particles.initial_velocity_min = float(_profile.get("particle_vel_min", 14.0))
	_particles.initial_velocity_max = float(_profile.get("particle_vel_max", 30.0))
	_particles.scale_amount_min = float(_profile.get("particle_scale_min", 1.5))
	_particles.scale_amount_max = float(_profile.get("particle_scale_max", 3.0))
	if shape == "rain":
		_particles.angle_min = -12.0
		_particles.angle_max = -12.0
	elif shape == "leaf":
		_particles.angular_velocity_min = -70.0
		_particles.angular_velocity_max = 70.0

	var grad := Gradient.new()
	var c1: Color = _profile.get("particle_color", Color.WHITE)
	var c2: Color = _profile.get("particle_alt_color", c1)
	grad.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	grad.colors = PackedColorArray([
		Color(c1.r, c1.g, c1.b, 0.0),
		Color(c1.r, c1.g, c1.b, 0.85),
		Color(c2.r, c2.g, c2.b, 0.72),
		Color(c2.r, c2.g, c2.b, 0.0),
	])
	_particles.color_ramp = grad
	_battle.add_child(_particles)

func _layout_for_viewport(vp: Vector2) -> void:
	_last_vp = vp
	var max_fg_h: float = vp.y * 0.065
	var slant: float = vp.y * 0.34
	for entry in _beams:
		var poly: Polygon2D = entry["poly"] as Polygon2D
		if poly == null or not is_instance_valid(poly):
			continue
		var w: float = float(entry["width"])
		poly.polygon = PackedVector2Array([
			Vector2(0.0, -20.0),
			Vector2(w, -20.0),
			Vector2(w + slant, vp.y * 0.88),
			Vector2(slant * 0.55, vp.y * 0.88),
		])

	for tile in _fg_tiles:
		if tile == null or not is_instance_valid(tile):
			continue
		var style: String = str(tile.get_meta("style", "foliage"))
		var s: int = int(tile.get_meta("seed", 0))
		tile.polygon = _make_fg_polygon(style, _FG_TILE_W, max_fg_h, s)
		tile.position.y = vp.y

func _make_fg_polygon(style: String, w: float, max_h: float, seed_idx: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(-2.0, 6.0))
	var steps := 12
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var x: float = t * (w + 4.0) - 2.0
		var phase: float = t * TAU + float(seed_idx) * 1.7
		var h: float = max_h * 0.35
		match style:
			"industrial":
				var block: float = fmod(float(i + seed_idx), 3.0)
				h = max_h * (0.28 + (0.62 if block < 1.0 else (0.18 if block < 2.0 else 0.44)))
			"cliff":
				h = max_h * (0.24 + 0.68 * absf(sin(phase * 1.35 + cos(phase * 0.5))))
			"cavern":
				h = max_h * (0.20 + 0.72 * pow(absf(sin(phase * 1.6)), 0.7))
			"snow":
				h = max_h * (0.26 + 0.52 * (0.5 + 0.5 * sin(phase * 1.1)))
			_:
				h = max_h * (0.26 + 0.62 * absf(sin(phase * 2.2) * cos(phase * 0.7)))
		pts.append(Vector2(x, -minf(h, max_h)))
	pts.append(Vector2(w + 2.0, 6.0))
	return pts

func _make_particle_texture(shape: String) -> Texture2D:
	var img: Image
	match shape:
		"rain":
			img = Image.create(2, 12, false, Image.FORMAT_RGBA8)
			img.fill(Color(1.0, 1.0, 1.0, 0.85))
		"leaf":
			img = Image.create(6, 4, false, Image.FORMAT_RGBA8)
			img.fill(Color(1.0, 1.0, 1.0, 0.0))
			for y in range(4):
				for x in range(6):
					var dx: float = (float(x) - 2.5) / 2.6
					var dy: float = (float(y) - 1.5) / 1.6
					if dx * dx + dy * dy <= 1.0:
						img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.95))
		_:
			img = Image.create(5, 5, false, Image.FORMAT_RGBA8)
			img.fill(Color(1.0, 1.0, 1.0, 0.0))
			for y in range(5):
				for x in range(5):
					var d: float = Vector2(float(x) - 2.0, float(y) - 2.0).length() / 2.2
					var a: float = clampf(1.0 - d, 0.0, 1.0)
					if a > 0.0:
						img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(img)
