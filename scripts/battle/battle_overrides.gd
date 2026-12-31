class_name BattleOverrides
extends RefCounted

## Thin facade over modular override subsystems + HeroRegistry strategy hook.
## External callers continue using BattleOverrides.<const/method> unchanged.

const _Tables := preload("res://scripts/battle/overrides/override_tables.gd")
const _HeroAI := preload("res://scripts/battle/overrides/override_hero_ai.gd")
const _SummonAI := preload("res://scripts/battle/overrides/override_summon_ai.gd")
const _Mechanics := preload("res://scripts/battle/overrides/override_mechanics.gd")
const _HeroBehavior := preload("res://scripts/battle/heroes/hero_behavior.gd")
const _HeroRegistry := preload("res://scripts/battle/heroes/hero_registry.gd")

# ---------------------------------------------------------------------------
# Re-exported Static Tables (OverrideTables)
# ---------------------------------------------------------------------------

const STATIC_MONS: Array = _Tables.STATIC_MONS
const BASE_ARMOR: Array = _Tables.BASE_ARMOR
const MON_SKIP_DEAD: Array = _Tables.MON_SKIP_DEAD
const MON_ANCHOR: Dictionary = _Tables.MON_ANCHOR
const MON_SPAWN: Dictionary = _Tables.MON_SPAWN
const CLONE_SUMMON: Dictionary = _Tables.CLONE_SUMMON
const CLONE_CYCLE: Dictionary = _Tables.CLONE_CYCLE
const CLONE_SUMMON_ON_ACTION: Dictionary = _Tables.CLONE_SUMMON_ON_ACTION
const CLONE_BY_INDEX: Dictionary = _Tables.CLONE_BY_INDEX
const SURVIVING_SUMMONS: Dictionary = _Tables.SURVIVING_SUMMONS
const GENERIC_CLONES: Array = _Tables.GENERIC_CLONES
const BUFF_AURA: Dictionary = _Tables.BUFF_AURA
const TRANSFORMS: Dictionary = _Tables.TRANSFORMS
const CHANGE_ACTIONS: Dictionary = _Tables.CHANGE_ACTIONS
const CHANGE_ACTIONS2: Dictionary = _Tables.CHANGE_ACTIONS2
const GEAR_BUY: Dictionary = _Tables.GEAR_BUY
const GEAR_BUY_DEFAULT: Array = _Tables.GEAR_BUY_DEFAULT
const OUGI_LOCK_CHANGE_ACTIONS: Array = _Tables.OUGI_LOCK_CHANGE_ACTIONS
const AUTO_OUGI2: Array = _Tables.AUTO_OUGI2

# ---------------------------------------------------------------------------
# Table Queries (with HeroRegistry hooks where applicable)
# ---------------------------------------------------------------------------

static func summon_survives_owner(owner_name: String, mon_name: String) -> bool:
	return _Tables.summon_survives_owner(owner_name, mon_name)

static func buff_aura(unit_name: String) -> String:
	return _Tables.buff_aura(unit_name)

static func gear_prefs(unit_name: String) -> Array:
	var beh: _HeroBehavior = _HeroRegistry.get_behavior(unit_name)
	if beh != null:
		var custom: Array = beh.get_gear_prefs()
		if not custom.is_empty():
			return custom
	return _Tables.gear_prefs(unit_name)

static func change_action(unit_name: String, buff: int) -> Dictionary:
	return _Tables.change_action(unit_name, buff)

static func change_action2(unit_name: String, buff: int) -> Dictionary:
	return _Tables.change_action2(unit_name, buff)

static func locks_ougis(unit_name: String, buff: int) -> bool:
	return _Tables.locks_ougis(unit_name, buff)

static func change_action_persists(unit_name: String, buff: int) -> bool:
	return _Tables.change_action_persists(unit_name, buff)

static func is_static_mon(mon_name: String) -> bool:
	return _Tables.is_static_mon(mon_name)

static func mon_spawn(mon_name: String) -> Dictionary:
	return _Tables.mon_spawn(mon_name)

static func mon_anchor(mon_name: String) -> float:
	return _Tables.mon_anchor(mon_name)

static func skip_dead_action(unit_name: String) -> bool:
	return _Tables.skip_dead_action(unit_name)

static func can_clone(unit_name: String) -> bool:
	return _Tables.can_clone(unit_name)

static func clone_summon_spec(owner: BattleCharacter) -> Dictionary:
	return _Tables.clone_summon_spec(owner)

static func transform_target(unit_name: String) -> String:
	var beh: _HeroBehavior = _HeroRegistry.get_behavior(unit_name)
	if beh != null:
		var custom: String = beh.on_transform(null)
		if custom != "":
			return custom
	return _Tables.transform_target(unit_name)

static func transform_resume_action(unit_name: String, buff: int) -> String:
	return _Tables.transform_resume_action(unit_name, buff)

static func ougi2_is_auto(unit_name: String) -> bool:
	return _Tables.ougi2_is_auto(unit_name)

# ---------------------------------------------------------------------------
# Summon / Clone / Mon AI (OverrideSummonAI)
# ---------------------------------------------------------------------------

static func mon_ai(owner: BattleCharacter, delta: float) -> bool:
	return _SummonAI.mon_ai(owner, delta)

static func summon_ai(owner: BattleCharacter, delta: float) -> bool:
	return _SummonAI.summon_ai(owner, delta)

static func clone_ai(owner: BattleCharacter, delta: float) -> bool:
	return _SummonAI.clone_ai(owner, delta)

# ---------------------------------------------------------------------------
# Hero & Guardian AI (HeroRegistry -> OverrideHeroAI)
# ---------------------------------------------------------------------------

static func hero_priority(owner: BattleCharacter, sp: Vector2, delta: float) -> int:
	if owner == null:
		return 0
	var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
	if beh != null:
		var res: int = beh.hero_priority(owner, sp, delta)
		if res != 0:
			return res
	return _HeroAI.hero_priority(owner, sp, delta)

static func hero_fallback(owner: BattleCharacter, delta: float) -> int:
	if owner == null:
		return 0
	var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
	if beh != null:
		var res: int = beh.hero_fallback(owner, delta)
		if res != 0:
			return res
	return _HeroAI.hero_fallback(owner, delta)

static func guardian_perform(owner: BattleCharacter, delta: float) -> void:
	_HeroAI.guardian_perform(owner, delta)

# ---------------------------------------------------------------------------
# Passives, Combat Mechanics & Special Actions (HeroRegistry -> OverrideMechanics)
# ---------------------------------------------------------------------------

static func create_clone(owner: BattleCharacter, clone_time: int) -> BattleCharacter:
	return _Mechanics.create_clone(owner, clone_time) as BattleCharacter

static func shikamaru_catch_master(unit: BattleCharacter) -> BattleCharacter:
	return _Mechanics.shikamaru_catch_master(unit) as BattleCharacter

static func start_lost_blood(victim: BattleCharacter, master: BattleCharacter, duration: float) -> void:
	_Mechanics.start_lost_blood(victim, master, duration)

static func on_hit(owner: BattleCharacter, attacker: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.on_hit(owner, attacker)
	return _Mechanics.on_hit(owner, attacker)

static func on_bullet_hit(owner: BattleCharacter, attacker: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.on_bullet_hit(owner, attacker)
	return _Mechanics.on_bullet_hit(owner, attacker)

static func on_set_trap(owner: BattleCharacter, trap_name: String) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null and beh.on_set_trap(owner, trap_name):
			return true
	return _Mechanics.on_set_trap(owner, trap_name)

static func on_mon_attack(owner: BattleCharacter, skill_num: int) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null and beh.on_mon_attack(owner, skill_num):
			return true
	return _Mechanics.on_mon_attack(owner, skill_num)

static func on_restore_tick(owner: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_restore_tick(owner)
			return
	_Mechanics.on_restore_tick(owner)

static func on_death(owner: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_death(owner)
			return
	_Mechanics.on_death(owner)

static func apply_char_stats(owner: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.apply_char_stats(owner)
			return
	_Mechanics.apply_char_stats(owner)

static func change_action_special(owner: BattleCharacter, buff: int) -> Dictionary:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			var custom: Dictionary = beh.change_action_special(owner, buff)
			if not custom.is_empty():
				return custom
	return _Mechanics.change_action_special(owner, buff)

static func ougi2_target_ok(owner: BattleCharacter, target: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.ougi2_target_ok(owner, target)
	return _Mechanics.ougi2_target_ok(owner, target)

static func skill_locked(owner: BattleCharacter, idx: int, is_ougi: bool) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.skill_locked(owner, idx, is_ougi)
	return _Mechanics.skill_locked(owner, idx, is_ougi)

static func on_accept_attack(owner: BattleCharacter, attacker: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.on_accept_attack(owner, attacker)
	return _Mechanics.on_accept_attack(owner, attacker)

static func damage_reduction(owner: BattleCharacter) -> float:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.on_damage_reduction(owner)
	return _Mechanics.damage_reduction(owner)

static func hurt_immune(owner: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			return beh.on_hurt_immune(owner)
	return _Mechanics.hurt_immune(owner)

static func on_c_hit(owner: BattleCharacter, attacker: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_c_hit(owner, attacker)
			return
	_Mechanics.on_c_hit(owner, attacker)

static func on_kill(victim: BattleCharacter, slayer: BattleCharacter) -> void:
	if slayer != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(slayer.unit_name)
		if beh != null:
			beh.on_kill(victim, slayer)
			return
	_Mechanics.on_kill(victim, slayer)

static func on_lethal(owner: BattleCharacter) -> bool:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null and beh.on_lethal(owner):
			return true
	return _Mechanics.on_lethal(owner)

static func on_mon_dealloc(master: BattleCharacter, monster: BattleCharacter) -> void:
	if master != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(master.unit_name)
		if beh != null:
			beh.on_mon_dealloc(master, monster)
			return
	_Mechanics.on_mon_dealloc(master, monster)

static func on_change_action(owner: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_change_action(owner)
			return
	_Mechanics.on_change_action(owner)

static func _reveal_invisible(owner: BattleCharacter) -> void:
	_Mechanics._reveal_invisible(owner)

static func on_resume(owner: BattleCharacter, buff: int) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_resume(owner, buff)
			return
	_Mechanics.on_resume(owner, buff)

static func on_counter(owner: BattleCharacter) -> void:
	if owner != null:
		var beh: _HeroBehavior = _HeroRegistry.get_behavior(owner.unit_name)
		if beh != null:
			beh.on_counter(owner)
			return
	_Mechanics.on_counter(owner)
