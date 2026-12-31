class_name HeroBehavior
extends RefCounted

## Base Strategy class for modular hero overrides.
## Register subclasses via HeroRegistry.register(unit_name, MyHeroBehavior)
## so new heroes do not need to be added to override_*.gd.

func get_gear_prefs() -> Array:
	return []

func hero_priority(_owner: Node2D, _sp: Vector2, _delta: float) -> int:
	return 0

func hero_fallback(_owner: Node2D, _delta: float) -> int:
	return 0

func on_damage_reduction(_owner: Node2D) -> float:
	return 0.0

func on_hurt_immune(_owner: Node2D) -> bool:
	return false

func on_accept_attack(_owner: Node2D, _attacker: Node2D) -> bool:
	return true

func on_hit(_owner: Node2D, _attacker: Node2D) -> bool:
	return true

func on_bullet_hit(_owner: Node2D, _attacker: Node2D) -> bool:
	return true

func on_c_hit(_owner: Node2D, _attacker: Node2D) -> void:
	pass

func on_kill(_victim: Node2D, _slayer: Node2D) -> void:
	pass

func on_lethal(_owner: Node2D) -> bool:
	return false

func on_death(_owner: Node2D) -> void:
	pass

func on_restore_tick(_owner: Node2D) -> void:
	pass

func apply_char_stats(_owner: Node2D) -> void:
	pass

func on_change_action(_owner: Node2D) -> void:
	pass

func change_action_special(_owner: Node2D, _buff: int) -> Dictionary:
	return {}

func on_resume(_owner: Node2D, _buff: int) -> void:
	pass

func on_transform(_owner: Node2D) -> String:
	return ""

func on_set_trap(_owner: Node2D, _trap_name: String) -> bool:
	return false

func on_mon_attack(_owner: Node2D, _skill_num: int) -> bool:
	return false

func on_mon_dealloc(_master: Node2D, _monster: Node2D) -> void:
	pass

func on_counter(_owner: Node2D) -> void:
	pass

func skill_locked(_owner: Node2D, _idx: int, _is_ougi: bool) -> bool:
	return false

func ougi2_target_ok(_owner: Node2D, _target: Node2D) -> bool:
	return true

func on_tick(_owner: Node2D, _delta: float) -> void:
	pass
