class_name BattleMinimap
extends RefCounted

const DESIGN_H := 320.0
const MAP := "Map"
const UPDATE_INTERVAL := 1.0 / 12.0

var _layer: Node2D = null
var _units: Array = []
var _scale_s: float = 1.0
var _accum: float = 0.0

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

func clear_ui() -> void:
	_layer = null
	for entry in _units:
		entry["sprite"] = null

func attach(root: Control, design_w: float, scale_s: float) -> void:
	_scale_s = scale_s
	_accum = 0.0
	if root == null or not is_instance_valid(root):
		return
	_layer = Node2D.new()
	_layer.name = "MiniIcons"
	_layer.position = Vector2((design_w - 112.0) * scale_s, (DESIGN_H - (320.0 - 38.0)) * scale_s)
	_layer.z_index = 500
	root.add_child(_layer)
	for entry in _units:
		_spawn_icon(entry)

func track(unit: Node2D, kind: String) -> void:
	if not is_instance_valid(unit):
		return
	for entry in _units:
		if _valid_node(entry.get("unit")) == unit:
			return
	var entry := {"unit": unit, "kind": kind, "sprite": null, "frame": "", "pos": Vector2.ZERO}
	_units.append(entry)
	if _layer != null and is_instance_valid(_layer):
		_spawn_icon(entry)

func mark_tower_destroyed(tower: Node2D) -> void:
	for entry in _units:
		if _valid_node(entry.get("unit")) == tower:
			entry["unit"] = null
			entry["frame"] = "tower_icon3.png"
			var sp := entry.get("sprite") as Sprite2D
			if sp != null and is_instance_valid(sp):
				sp.texture = UiAtlas.texture(MAP, "tower_icon3.png")
				sp.visible = true
			return

func tick(delta: float) -> void:
	if delta > 0.0:
		_accum += delta
		if _accum < UPDATE_INTERVAL:
			return
		_accum = fmod(_accum, UPDATE_INTERVAL)
	update_now()

func update_now() -> void:
	for i in range(_units.size() - 1, -1, -1):
		var entry: Dictionary = _units[i]
		var unit_ref: Variant = entry.get("unit")
		if unit_ref == null:
			continue
		if not is_instance_valid(unit_ref):
			var dead_sprite := entry.get("sprite") as Sprite2D
			if dead_sprite != null and is_instance_valid(dead_sprite):
				dead_sprite.queue_free()
			_units.remove_at(i)
			continue
		_update_icon(entry)

func _spawn_icon(entry: Dictionary) -> void:
	if _layer == null or not is_instance_valid(_layer):
		return
	var sp := Sprite2D.new()
	var frame: String = _mini_frame(entry)
	sp.texture = UiAtlas.texture(MAP, frame)
	sp.scale = Vector2(_scale_s, _scale_s)
	sp.z_index = 500
	if str(entry["kind"]) == "tower":
		sp.centered = true
	else:
		sp.centered = false
		if sp.texture != null:
			sp.offset = Vector2(-float(sp.texture.get_width()) * 0.5, -float(sp.texture.get_height()))
	_layer.add_child(sp)
	entry["sprite"] = sp
	entry["frame"] = frame
	if _valid_node(entry.get("unit")) == null:
		sp.position = entry.get("pos", Vector2.ZERO)
	else:
		_update_icon(entry)

func _update_icon(entry: Dictionary) -> void:
	var sp := entry.get("sprite") as Sprite2D
	var unit: Node2D = _valid_node(entry.get("unit"))
	if sp == null or not is_instance_valid(sp) or unit == null:
		return
	var frame: String = _mini_frame(entry)
	if frame != str(entry["frame"]):
		entry["frame"] = frame
		sp.texture = UiAtlas.texture(MAP, frame)
	if str(entry["kind"]) == "tower":
		sp.visible = true
	else:
		sp.visible = not bool(unit.is_dead) and bool(unit.is_shown)
	if sp.visible:
		var next_pos: Vector2 = _mini_pos(unit)
		sp.position = next_pos
		entry["pos"] = next_pos

func _mini_pos(unit: Node2D) -> Vector2:
	var battle: Node = BattleContext.battle()
	var map_size: Vector2 = battle.get("_map_size") if battle != null else Vector2(3072.0, 320.0)
	var map_h: float = map_size.y
	var map_w: float = map_size.x
	var x_scale: float = 96.0 / maxf(1.0, map_w / 32.0)
	var pos: Vector2 = unit.global_position
	var source_y: float = map_h - pos.y
	var tile_x: float = floorf(pos.x / 32.0)
	var tile_y: float = floorf(source_y / 32.0)
	return Vector2(tile_x * x_scale, -tile_y * 5.0) * _scale_s

func _mini_frame(entry: Dictionary) -> String:
	var unit: Node2D = _valid_node(entry.get("unit"))
	var kind: String = str(entry["kind"])
	if kind == "tower":
		if unit == null or bool(unit.is_dead):
			return "tower_icon3.png"
		return "tower_icon1.png" if int(unit.team) == _player_team() else "tower_icon2.png"
	if kind == "guardian":
		return "guardian_icon.png"
	if unit == null:
		return "enemy_icon.png"
	if bool(unit.is_player):
		return "player_icon.png"
	return "com_icon.png" if int(unit.team) == _player_team() else "enemy_icon.png"

func _player_team() -> int:
	var battle: Node = BattleContext.battle()
	return int(battle.get("_player_team")) if battle != null else 1
