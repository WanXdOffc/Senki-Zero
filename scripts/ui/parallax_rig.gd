class_name ParallaxRig
extends Node

## Reusable camera/UI parallax rig:
## - Mobile (Android): auto-calibrated accelerometer tilt with smooth lerp & clamp.
## - Desktop (Linux/Windows): viewport mouse cursor offset relative to center.

@export var smoothing: float = 9.0
@export var accel_sensitivity: float = 3.2
@export var enabled: bool = true

var _layers: Array = []
var _input_smooth: Vector2 = Vector2.ZERO
var _accel_zero: Vector2 = Vector2.ZERO
var _accel_calibrated: bool = false
var _is_mobile: bool = false

func _ready() -> void:
	_is_mobile = OS.has_feature("mobile")

func register_layer(node: Control, max_offset: Vector2, base_pos: Variant = null) -> void:
	if node == null or not is_instance_valid(node):
		return
	var base: Vector2 = base_pos if base_pos is Vector2 else node.position
	for entry in _layers:
		if entry.get("node") == node:
			entry["max_offset"] = max_offset
			entry["base"] = base
			return
	_layers.append({
		"node": node,
		"max_offset": max_offset,
		"base": base,
		"last_offset": Vector2.ZERO,
	})

func clear_layers() -> void:
	_layers.clear()

func recalibrate_gyro() -> void:
	_accel_calibrated = false

func sync_base_positions() -> void:
	for entry in _layers:
		var node: Variant = entry.get("node")
		if is_instance_valid(node):
			var ctrl := node as Control
			var off: Vector2 = entry.get("last_offset", Vector2.ZERO)
			entry["base"] = ctrl.position - off

func _process(delta: float) -> void:
	if not enabled or _layers.is_empty():
		return
	var target: Vector2 = _sample_mobile() if _is_mobile else _sample_desktop()
	var weight: float = 1.0 - exp(-smoothing * clampf(delta, 0.0, 0.1))
	_input_smooth = _input_smooth.lerp(target, weight)

	for i in range(_layers.size() - 1, -1, -1):
		var entry: Dictionary = _layers[i]
		var node: Variant = entry.get("node")
		if not is_instance_valid(node):
			_layers.remove_at(i)
			continue
		var ctrl := node as Control
		var max_off: Vector2 = entry["max_offset"]
		var base: Vector2 = entry["base"]
		var offset := Vector2(-_input_smooth.x * max_off.x, -_input_smooth.y * max_off.y)
		entry["last_offset"] = offset
		ctrl.position = base + offset

func _sample_desktop() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2.ZERO
	var sz := vp.get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2.ZERO
	var m := vp.get_mouse_position()
	var nx := clampf((m.x / sz.x - 0.5) * 2.0, -1.0, 1.0)
	var ny := clampf((m.y / sz.y - 0.5) * 2.0, -1.0, 1.0)
	return Vector2(nx, ny)

func _sample_mobile() -> Vector2:
	var acc := Input.get_accelerometer()
	if acc.length_squared() < 0.001:
		return Vector2.ZERO
	var planar := Vector2(acc.x, acc.y)
	if not _accel_calibrated:
		_accel_zero = planar
		_accel_calibrated = true
	var d := (planar - _accel_zero) / maxf(0.5, accel_sensitivity)
	return Vector2(clampf(d.x, -1.0, 1.0), clampf(-d.y, -1.0, 1.0))
