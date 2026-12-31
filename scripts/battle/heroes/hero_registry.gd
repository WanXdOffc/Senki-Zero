class_name HeroRegistry
extends RefCounted

const _HeroBehavior := preload("res://scripts/battle/heroes/hero_behavior.gd")

static var _behaviors: Dictionary = {}

static func register(unit_name: String, behavior_or_script: Variant) -> void:
	if unit_name == "" or behavior_or_script == null:
		return
	var instance: _HeroBehavior = null
	if behavior_or_script is _HeroBehavior:
		instance = behavior_or_script as _HeroBehavior
	elif behavior_or_script is Script:
		var created: Variant = (behavior_or_script as Script).new()
		if created is _HeroBehavior:
			instance = created as _HeroBehavior
	if instance == null:
		push_warning("HeroRegistry: '%s' must be a HeroBehavior instance or script" % unit_name)
		return
	_behaviors[unit_name] = instance

static func unregister(unit_name: String) -> void:
	_behaviors.erase(unit_name)

static func has_behavior(unit_name: String) -> bool:
	return _behaviors.has(unit_name)

static func get_behavior(unit_name: String) -> _HeroBehavior:
	var b: Variant = _behaviors.get(unit_name, null)
	if b is _HeroBehavior:
		return b as _HeroBehavior
	return null

static func list_registered() -> Array:
	return _behaviors.keys()

static func clear() -> void:
	_behaviors.clear()
