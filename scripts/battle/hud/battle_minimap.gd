class_name BattleMinimap
extends RefCounted

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const UPDATE_INTERVAL := 1.0 / 12.0
const ALLY_DOT := Color("#38BDF8")
const ENEMY_DOT := Color("#EF4444")
const PLAYER_GOLD := Color("#F2A900")

class _TacticalMinimap extends Control:
	var owner_mm: BattleMinimap = null
	var ui_s: float = 1.0

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 4.0 or h <= 4.0:
			return
		# Hard offset shadow
		draw_rect(Rect2(4.0 * ui_s, 4.0 * ui_s, w, h), Color(0.078, 0.082, 0.094, 0.85), true)
		# Dark tactical background
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.078, 0.082, 0.094, 0.88), true)

		var pad_x: float = 10.0 * ui_s
		var pad_y: float = 10.0 * ui_s
		var iw: float = w - pad_x * 2.0
		var ih: float = h - pad_y * 2.0

		# Base territory zones (left ally, right enemy)
		draw_rect(Rect2(pad_x, pad_y, iw * 0.16, ih), Color(0.118, 0.533, 0.898, 0.22), true)
		draw_rect(Rect2(pad_x + iw * 0.84, pad_y, iw * 0.16, ih), Color(0.851, 0.169, 0.169, 0.22), true)

		# Center divider line
		draw_line(Vector2(pad_x + iw * 0.5, pad_y + 2.0), Vector2(pad_x + iw * 0.5, pad_y + ih - 2.0), Color(0.957, 0.937, 0.902, 0.18), 1.0)

		# High-contrast lane track
		var lane_y: float = pad_y + ih * 0.58
		draw_rect(Rect2(pad_x, lane_y - 8.0 * ui_s, iw, 16.0 * ui_s), Color(0.957, 0.937, 0.902, 0.10), true)
		draw_line(Vector2(pad_x, lane_y), Vector2(pad_x + iw, lane_y), Color(0.957, 0.937, 0.902, 0.42), maxf(1.0, 1.5 * ui_s))

		# Outer tactical border
		draw_rect(Rect2(0.0, 0.0, w, h), _Theme.PAPER, false, maxf(1.0, 2.0 * ui_s))
		# Small top-left accent notch
		draw_rect(Rect2(0.0, 0.0, 18.0 * ui_s, 3.0 * ui_s), _Theme.VERMILION, true)

		if owner_mm == null:
			return

		var battle: Node = BattleContext.battle()
		var map_size: Vector2 = battle.get("_map_size") if battle != null else Vector2(3072.0, 320.0)
		var mw: float = maxf(1.0, map_size.x)
		var mh: float = maxf(1.0, map_size.y)
		var p_team: int = int(battle.get("_player_team")) if battle != null else 1

		# 1. Draw Towers first
		for entry in owner_mm._units:
			if str(entry.get("kind", "")) != "tower":
				continue
			var unit_ref: Variant = entry.get("unit")
			var world_pos: Vector2 = entry.get("world_pos", Vector2.ZERO)
			var destroyed: bool = bool(entry.get("destroyed", false))
			var t_team: int = int(entry.get("team", 1))
			if is_instance_valid(unit_ref):
				world_pos = (unit_ref as Node2D).global_position
				destroyed = bool(unit_ref.is_dead)
			var px: float = pad_x + clampf(world_pos.x / mw, 0.0, 1.0) * iw
			var py: float = lane_y - 2.0 * ui_s
			var sz: float = 8.0 * ui_s
			var rect := Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz)
			if destroyed:
				draw_rect(rect, Color(0.22, 0.23, 0.26, 0.72), true)
				draw_line(rect.position, rect.position + rect.size, _Theme.VERMILION, maxf(1.0, 1.6 * ui_s))
				draw_line(Vector2(rect.position.x + rect.size.x, rect.position.y), Vector2(rect.position.x, rect.position.y + rect.size.y), _Theme.VERMILION, maxf(1.0, 1.6 * ui_s))
			else:
				var col: Color = ALLY_DOT if t_team == p_team else ENEMY_DOT
				draw_rect(rect, col, true)
				draw_rect(rect, _Theme.PAPER, false, maxf(1.0, 1.2 * ui_s))

		# 2. Draw non-player units (allies, enemies, guardians)
		var player_entry: Dictionary = {}
		for entry in owner_mm._units:
			if str(entry.get("kind", "")) == "tower":
				continue
			var unit: Node2D = BattleMinimap._valid_node(entry.get("unit"))
			if unit == null or bool(unit.is_dead) or not bool(unit.is_shown):
				continue
			if bool(unit.is_player):
				player_entry = entry
				continue
			var pos: Vector2 = unit.global_position
			var px: float = pad_x + clampf(pos.x / mw, 0.0, 1.0) * iw
			var y_norm: float = clampf((pos.y - mh * 0.45) / maxf(1.0, mh * 0.55), 0.0, 1.0)
			var py: float = pad_y + ih * (0.28 + y_norm * 0.58)
			var rad: float = 3.8 * ui_s if str(entry.get("kind", "")) != "guardian" else 5.0 * ui_s
			var col: Color = ALLY_DOT if int(unit.team) == p_team else ENEMY_DOT
			draw_circle(Vector2(px, py), rad + 1.0 * ui_s, _Theme.INK)
			draw_circle(Vector2(px, py), rad, col)

		# 3. Draw Player marker on top (gold + white ring + facing arrow)
		if not player_entry.is_empty():
			var pu: Node2D = BattleMinimap._valid_node(player_entry.get("unit"))
			if pu != null and not bool(pu.is_dead):
				var pos: Vector2 = pu.global_position
				var px: float = pad_x + clampf(pos.x / mw, 0.0, 1.0) * iw
				var y_norm: float = clampf((pos.y - mh * 0.45) / maxf(1.0, mh * 0.55), 0.0, 1.0)
				var py: float = pad_y + ih * (0.28 + y_norm * 0.58)
				var c := Vector2(px, py)
				var facing_dir: float = -1.0 if int(pu.facing) < 0 else 1.0
				var r: float = 5.4 * ui_s
				draw_circle(c, r + 1.8 * ui_s, _Theme.INK)
				draw_circle(c, r, _Theme.PAPER)
				draw_circle(c, r - 1.6 * ui_s, PLAYER_GOLD)
				var tip := c + Vector2(facing_dir * (r + 4.5 * ui_s), 0.0)
				var b1 := c + Vector2(facing_dir * (r - 0.5 * ui_s), -3.2 * ui_s)
				var b2 := c + Vector2(facing_dir * (r - 0.5 * ui_s), 3.2 * ui_s)
				draw_colored_polygon(PackedVector2Array([tip, b1, b2]), _Theme.PAPER)

var _canvas: _TacticalMinimap = null
var _units: Array = []
var _rect: Rect2 = Rect2()
var _accum: float = 0.0

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

func clear_ui() -> void:
	_canvas = null

func attach(root: Control, vp: Vector2, ui_s: float) -> Rect2:
	_accum = 0.0
	var mw: float = 236.0 * ui_s
	var mh: float = 74.0 * ui_s
	var pos := Vector2(vp.x - mw - 14.0 * ui_s, 12.0 * ui_s)
	_rect = Rect2(pos, Vector2(mw, mh))
	if root == null or not is_instance_valid(root):
		return _rect
	_canvas = _TacticalMinimap.new()
	_canvas.name = "TacticalMinimap"
	_canvas.owner_mm = self
	_canvas.ui_s = ui_s
	_canvas.position = pos
	_canvas.size = Vector2(mw, mh)
	_canvas.z_index = 120
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_canvas)
	_canvas.queue_redraw()
	return _rect

func rect() -> Rect2:
	return _rect

func track(unit: Node2D, kind: String) -> void:
	if not is_instance_valid(unit):
		return
	for entry in _units:
		if _valid_node(entry.get("unit")) == unit:
			return
	_units.append({
		"unit": unit,
		"kind": kind,
		"team": int(unit.team),
		"world_pos": unit.global_position,
		"destroyed": false,
	})
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()

func mark_tower_destroyed(tower: Node2D) -> void:
	for entry in _units:
		if _valid_node(entry.get("unit")) == tower:
			entry["world_pos"] = tower.global_position
			entry["destroyed"] = true
			entry["unit"] = null
			if _canvas != null and is_instance_valid(_canvas):
				_canvas.queue_redraw()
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
		if bool(entry.get("destroyed", false)):
			continue
		var u_ref: Variant = entry.get("unit")
		if u_ref == null or not is_instance_valid(u_ref):
			if str(entry.get("kind", "")) == "tower":
				entry["destroyed"] = true
				entry["unit"] = null
			else:
				_units.remove_at(i)
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()
