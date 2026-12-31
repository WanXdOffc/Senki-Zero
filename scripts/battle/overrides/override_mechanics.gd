class_name OverrideMechanics
extends RefCounted

const _Tables := preload("res://scripts/battle/overrides/override_tables.gd")

const ATTACK_RANGE := 288.0

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

static func create_clone(owner: Node2D, clone_time: int) -> Node2D:
	if owner == null:
		return null
	var unit: Node2D = null
	var summon_spec: Dictionary = _Tables.clone_summon_spec(owner)
	var stat_spec: Dictionary = summon_spec
	var is_summon: bool = not summon_spec.is_empty()
	var is_cycle: bool = false

	if _Tables.CLONE_CYCLE.has(owner.unit_name):
		var cyc: Dictionary = _Tables.CLONE_CYCLE[owner.unit_name]
		if owner.hearts <= 0:
			return null
		var cycle_names: Array = cyc["names"]
		var mask_name := ""
		for nm in cycle_names:
			if not owner._has_mon(String(nm)):
				mask_name = String(nm)
				break
		if mask_name == "":
			return null
		unit = owner._spawn(mask_name, cyc["kind"], "Clone")
		if unit == null:
			unit = owner._spawn(mask_name, "Mon", "Clone")
		if unit == null:
			return null
		unit.is_armored = true
		stat_spec = cyc
		is_summon = true
		is_cycle = true
		owner.hearts -= 1
	elif _Tables.CLONE_BY_INDEX.has(owner.unit_name):
		var by_index: Dictionary = _Tables.CLONE_BY_INDEX[owner.unit_name]
		var names: Array = by_index["names"]
		var idx: int = clone_time if clone_time >= 0 else -clone_time
		idx = clampi(idx, 0, names.size() - 1)
		unit = owner._spawn(names[idx], by_index["kind"], "Clone")
		if unit == null:
			unit = owner._spawn(names[idx], "Mon", "Clone")
		if unit == null:
			return null
		unit.is_armored = true
		stat_spec = by_index
	elif not summon_spec.is_empty():
		unit = owner._spawn(summon_spec["name"], summon_spec["kind"], "Clone")
		if unit == null:
			unit = owner._spawn(summon_spec["name"], "Mon", "Clone")
		if unit == null:
			return null
		unit.is_armored = true
	else:
		if not (owner.unit_name in _Tables.GENERIC_CLONES):
			return null
		unit = owner._spawn(owner.unit_name, "Ninja", "Clone")
		if unit == null:
			return null
		unit.max_hp = owner.max_hp
		unit.hp = owner.hp
		unit._update_hp_bar()
		unit.n_attack = owner.n_attack.duplicate()
		if owner.unit_name == "SageNaruto":
			unit.skill_action[1] = "skill10"

	var offset := 56.0 if is_summon and not is_cycle else 32.0
	unit.team = owner.team
	unit.master_unit = owner
	unit.ai_enabled = true
	unit.allow_skills = false
	if not stat_spec.is_empty():
		if stat_spec.has("defense"):
			unit.defense = int(stat_spec["defense"])
		if stat_spec.has("walk_speed"):
			unit.walk_speed = float(stat_spec["walk_speed"])
		if bool(stat_spec.get("armor_broken", false)):
			unit.has_armor_broken = true
		if stat_spec.has("nattack_value"):
			unit.n_attack.value = int(stat_spec["nattack_value"])
		if bool(stat_spec.get("nattack_from_master", false)):
			unit.n_attack.value = int(owner.n_attack.value)
		if bool(stat_spec.get("hp_from_master_max", false)):
			unit.max_hp = owner.max_hp
			unit.hp = owner.max_hp
			unit._update_hp_bar()
		if bool(stat_spec.get("defense_from_master", false)):
			unit.defense = owner.defense
		if bool(stat_spec.get("level_from_master", false)):
			unit.level = owner.level
		if stat_spec.has("hp_bar_y") and unit._hp_bar != null:
			unit._hp_bar.position.y = float(stat_spec["hp_bar_y"])
	if stat_spec.has("anchor_y"):
		unit.sprite_anchor_y = float(stat_spec["anchor_y"])
		unit._sync_sprite_offset()
	unit._set_facing(owner.facing)
	unit.global_position = Vector2(
		clampf(owner.global_position.x + (offset if owner.facing > 0 else -offset), owner.arena_min_x, owner.arena_max_x),
		owner.global_position.y)
	unit._spawn_effect("smk")
	if clone_time > 0 and not bool(stat_spec.get("persistent", false)):
		var tw: Tween = unit.create_tween()
		tw.tween_interval(float(clone_time))
		tw.tween_callback(func() -> void:
			if not unit.is_dead:
				unit._die())
	return unit


static func shikamaru_catch_master(unit: Node2D) -> Node2D:
	var m: Node2D = _valid_node(unit.master_unit) if is_instance_valid(unit) else null
	while m != null and is_instance_valid(m):
		if m.unit_name == "Shikamaru":
			return m
		m = m.master_unit
	return null

static func start_lost_blood(victim: Node2D, master: Node2D, duration: float) -> void:
	if victim == null or master == null or not is_instance_valid(victim):
		return
	var ticks := int(duration)
	if ticks <= 0:
		return
	var tw: Tween = victim.create_tween()
	for _i in ticks:
		tw.tween_callback(func() -> void:
			if is_instance_valid(victim) and not victim.is_dead \
					and is_instance_valid(master) and not master.is_dead:
				victim.apply_damage(master, 400, "c_hit"))
		tw.tween_interval(1.0)


static func on_hit(owner: Node2D, attacker: Node2D) -> bool:
	if owner == null or attacker == null:
		return true
	if owner.unit_name == "Kakuzu":
		if owner._skill_change_buff >= 0:
			if attacker.master_unit == null and not attacker.is_dead:
				attacker.apply_damage(owner, int(attacker._cur_atk.value / 2.0), str(attacker._cur_atk.type))
	elif owner.unit_name == "Hidan":
		return _hidan_counter(owner, attacker, false)
	return true

static func on_bullet_hit(owner: Node2D, attacker: Node2D) -> bool:
	if owner == null or attacker == null:
		return true
	if owner.unit_name == "Hidan":
		return _hidan_counter(owner, attacker, true)
	return true

static func on_set_trap(owner: Node2D, trap_name: String) -> bool:
	if owner == null:
		return false
	match owner.unit_name:
		"Shikamaru":
			return _shikamaru_trap(owner, trap_name)
		"Karin":
			return _karin_trap(owner, trap_name)
		"Itachi":
			return _itachi_trap(owner, trap_name)
		"ImmortalSasuke":
			return _immortal_sasuke_trap(owner, trap_name)
	return false

static func on_mon_attack(owner: Node2D, skill_num: int) -> bool:
	if owner == null:
		return false
	match owner.unit_name:
		"Kankuro":
			for mo in owner.monster_array:
				if not is_instance_valid(mo) or bool(mo.is_dead) or mo.role == "Trap":
					continue
				if mo.unit_name == "Karasu" and skill_num == 2:
					mo.cast_skill(2)
			return true
		"Kiba":
			for mo in owner.monster_array:
				if is_instance_valid(mo) and not bool(mo.is_dead) and mo.role != "Trap":
					mo.cast_skill(1)
			return true
		"Chiyo":
			for mo in owner.monster_array:
				if not is_instance_valid(mo) or bool(mo.is_dead) or mo.role == "Trap" or mo.unit_name != "Parents":
					continue
				if skill_num == 1 and mo._skill_change_buff == 0:
					mo.cast_skill(1)
				elif skill_num == 2:
					mo.cast_skill(2)
			return true
		"Itachi", "ImmortalSasuke":
			if owner.state != St.NATTACK:
				return false
			for mo in owner.monster_array:
				if is_instance_valid(mo) and not bool(mo.is_dead) and mo.role != "Trap":
					mo.start_attack(0)
			return true
	return false

static func on_restore_tick(owner: Node2D) -> void:
	if owner == null or owner.is_dead:
		return
	if owner.unit_name in ["Lee", "RockLee"]:
		var lv: int = owner.hachimon
		var drain: int = int(0)
		if lv >= 5:
			drain = 200
		elif lv >= 4:
			drain = 150
		elif lv >= 3:
			drain = 100
		if drain > 0:
			owner.set_hp(owner.hp - drain if owner.hp > drain else 100)

static func on_death(owner: Node2D) -> void:
	if owner == null:
		return
	if owner.unit_name in ["Lee", "RockLee"]:
		_hachimon_death(owner)

static func apply_char_stats(owner: Node2D) -> void:
	if owner == null:
		return
	if owner.unit_name in ["Lee", "RockLee"]:
		_apply_hachimon_stats(owner)

static func change_action_special(owner: Node2D, buff: int) -> Dictionary:
	if owner == null:
		return {}
	if owner.unit_name in ["Lee", "RockLee"]:
		return _hachimon_up(owner)
	if owner.unit_name == "Kiba":
		return _kiba_change_action(owner, buff)
	return {}

static func _kiba_change_action(owner: Node2D, buff: int) -> Dictionary:
	if buff != 17:
		return {}
	owner._set_slot("idle", "skill10")
	owner._set_slot("walk", "skill11")
	owner._set_slot("nattack", "skill12")
	owner.is_armored = false
	if owner._hp_bar != null:
		owner._hp_bar.position.y = -65.0
	owner._skill_change_buff = 0
	return {"auto_resume": false}


static func ougi2_target_ok(owner: Node2D, target: Node2D) -> bool:
	if owner == null or target == null:
		return true
	if owner.unit_name == "Hiruzen":
		return target.hp < 10000 and not target.can_gear06
	return true


static func skill_locked(owner: Node2D, idx: int, is_ougi: bool) -> bool:
	if owner == null:
		return false
	if owner.unit_name in ["Lee", "RockLee"]:
		if is_ougi:
			if idx == 1:
				return owner.hachimon < 1
			if idx == 2:
				return owner.hachimon < 3
		elif idx == 3:
			return owner.hachimon < 3
	elif owner.unit_name == "Kakuzu":
		if is_ougi and idx == 1:
			var masks: int = int(0)
			for mo in owner.monster_array:
				if is_instance_valid(mo) and not bool(mo.is_dead) \
						and mo.unit_name in ["MaskRaiton", "MaskFuton", "MaskKaton"]:
					masks += 1
			return owner.hearts <= 0 or masks >= 3
		if is_ougi and idx == 2:
			return true
	elif owner.unit_name == "Kankuro":
		if is_ougi:
			return owner._has_mon("Sanshouuo") if idx == 1 else owner._has_mon("Saso")
		if owner._skill_change_buff != 0:
			return idx == 1
		return idx == 2
	elif owner.unit_name == "Nagato":
		if is_ougi and idx == 2:
			return owner._has_mon("NarakaPath")
	elif owner.unit_name == "Chiyo":
		if is_ougi:
			return false
		if owner._skill_change_buff != 0:
			return idx == 1 or (idx == 2 and chiyo_puppet_holding(owner))
		return idx == 2 or idx == 3
	elif owner.unit_name == "Kiba":
		if is_ougi:
			return false
		if owner.is_armored:
			return idx == 2 or idx == 3
		return idx == 1
	elif owner.unit_name == "Hidan":
		if is_ougi:
			return false
		if owner._skill_change_buff != 0:
			return true
		if idx == 1:
			return _hidan_has_mark(owner)
		return false
	return false

static func _hidan_has_mark(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and not mo.is_dead and mo.unit_name == "CircleMark":
			return true
	return false

static func on_accept_attack(owner: Node2D, _attacker: Node2D) -> bool:
	if owner == null:
		return true
	if owner.unit_name == "Tobi":
		if owner._skill_change_buff != 0 and owner.state in [
				St.IDLE, St.WALK, St.NATTACK]:
			owner.modulate.a = 150.0 / 255.0
			owner._phase_t = 0.2
			return false
	return true

static func damage_reduction(owner: Node2D) -> float:
	if owner == null:
		return 0.0
	var extra := 0.0
	if owner.unit_name == "Kakuzu":
		if owner._skill_change_buff != 0:
			extra += 0.25
	elif owner.unit_name == "Chiyo":
		for mo in owner.monster_array:
			if not is_instance_valid(mo) or bool(mo.is_dead):
				continue
			var idle_parents: bool = mo.unit_name == "Parents" and mo._skill_change_buff == 0 and mo.state != St.SATTACK
			if idle_parents:
				if mo.global_position.x - owner.global_position.x <= 48.0:
					extra += 0.25
					break
	return extra

static func hurt_immune(owner: Node2D) -> bool:
	if owner == null:
		return false
	if owner.role != "Hero" and owner.role != "Clone":
		return false
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero.is_dead or hero.team != owner.team:
			continue
		if hero.unit_name == "Chiyo" and hero._buff_start_time > 0.0:
			if absf(hero.global_position.x - owner.global_position.x) <= ATTACK_RANGE:
				return true
	if owner.unit_name == "Chiyo":
		for mo in owner.monster_array:
			if not is_instance_valid(mo) or bool(mo.is_dead):
				continue
			var idle_parents: bool = mo.unit_name == "Parents" and mo._skill_change_buff == 0 and mo.state != St.SATTACK
			if idle_parents:
				if mo.global_position.x - owner.global_position.x <= 48.0:
					return true
	return false

static func on_c_hit(owner: Node2D, attacker: Node2D) -> void:
	if owner == null or attacker == null:
		return
	if owner.role != "Hero" and owner.role != "Clone":
		return
	var st: Node2D = _valid_node(owner.sticker)
	if st == null or st.is_dead:
		return
	if attacker.unit_name == "Kakuzu":
		if st.unit_name == "Kakuzu" and st.hearts <= 4:
			_gain_heart(attacker)
	elif attacker.unit_name == "Nagato":
		if st.unit_name == "Nagato" and st.hearts <= 2:
			_gain_heart(attacker)

static func on_kill(victim: Node2D, slayer: Node2D) -> void:
	if victim == null or slayer == null or slayer.is_dead:
		return
	if victim.role != "Hero":
		return
	if slayer.unit_name == "Kakuzu" and slayer.hearts <= 4:
		_gain_heart(slayer)

static func on_lethal(owner: Node2D) -> bool:
	if owner == null or owner.unit_name != "Kakuzu":
		return false
	if not owner._ougi2_game_enabled():
		return false
	if not owner.ougi2_unlocked:
		return false
	if owner.hearts <= 0:
		return false
	if owner.state == St.O2ATTACK:
		return false
	if owner.is_invincible:
		return false
	owner.is_sticking = false
	if owner.state in [St.FLOAT, St.AIRHURT]:
		owner.global_position.y = owner.origin_y
		owner.origin_y = 0.0
	owner.hearts -= 1
	owner.set_hp(1)
	owner.state = St.IDLE
	owner.cast_ougi(2, true)
	return true

static func on_mon_dealloc(master: Node2D, monster: Node2D) -> void:
	if master == null or monster == null:
		return
	if monster.unit_name == "Parents":
		if master.unit_name == "Chiyo":
			master.resume_action()
	elif monster.unit_name == "Karasu":
		if master.unit_name == "Kankuro":
			master.resume_action()
	elif monster.unit_name == "Kage":
		master._summon_lock_release()
	elif monster.unit_name == "Akamaru" and master.unit_name == "Kiba":
		master.resume_action()
		master._ca_timer = 0.0
		master._set_slot("idle", "Idle")
		master._set_slot("walk", "Walk")
		master._set_slot("nattack", "nAttack")
		master.is_armored = true
		if master._hp_bar != null:
			master._hp_bar.position.y = -master.body_h - 14.0
		master._skill_change_buff = 0
	elif monster.unit_name == "HiraishinMark" and master.unit_name == "Minato":
		master.resume_action()
		master._can[1] = false
		master._cd[1] = master._cd_max[1]
		for mo in master.monster_array.duplicate():
			if mo != null and is_instance_valid(mo) and not mo.is_dead \
					and mo.unit_name == "HiraishinMark":
				mo._die()
	elif monster.unit_name == "HiraishinKunai" and master.unit_name == "Minato" \
			and not master.is_dead:
		if master.state == St.SATTACK:
			master.state = St.NATTACK
			master.mark_point = Vector2(
				monster.global_position.x, monster._bullet_ground_y)
			master._minato_rasengan_begin()
			master._can[2] = true
			master._cd[2] = 0.0
			master.cast_skill(2)

static func on_change_action(owner: Node2D) -> void:
	if owner == null:
		return
	if owner.unit_name == "Tobi" or owner.unit_name == "Kakashi" \
			or (owner.unit_name in ["Sasuke", "ImmortalSasuke"] and owner._skill_change_buff == 17):
		_reveal_invisible(owner)
	if owner.unit_name == "Kiba" and owner._skill_change_buff == 18:
		for mo in owner.monster_array:
			if is_instance_valid(mo) and not bool(mo.is_dead) and mo.unit_name == "Akamaru":
				mo.cast_skill(2)

static func _reveal_invisible(owner: Node2D) -> void:
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero.team == owner.team or hero.is_dead:
			continue
		if absf(hero.global_position.x - owner.global_position.x) >= ATTACK_RANGE:
			continue
		if not hero.is_shown:
			hero._invis_t = 0.0
			hero._set_visible(true)

static func on_resume(owner: Node2D, buff: int) -> void:
	if owner == null:
		return
	if owner.unit_name == "ImmortalSasuke" and buff == 18:
		for mo in owner.monster_array:
			if mo != null and is_instance_valid(mo):
				mo.queue_free()
		owner.monster_array.clear()
	if owner.unit_name == "Itachi" and buff == 17:
		for mo in owner.monster_array:
			if mo != null and is_instance_valid(mo):
				mo.queue_free()
		owner.monster_array.clear()
	if owner.unit_name == "Hidan" and buff == 18:
		owner._cleanup_monsters()

static func _gain_heart(hero: Node2D) -> void:
	hero.hearts += 1

static func _hidan_counter(owner: Node2D, attacker: Node2D, bullet: bool) -> bool:
	if owner._skill_change_buff <= 0:
		return true
	if not _hidan_ready(owner):
		return true
	if not bullet and attacker.is_guardian():
		return true
	var atk_type: String = str(attacker._cur_atk.type)
	var value: int = int(attacker._cur_atk.value)
	if _valid_node(attacker.master_unit) != null:
		var _am: Node2D = _valid_node(attacker.master_unit)
		if _am != null and not bool(_am.is_dead):
			_am.apply_damage(owner, value, atk_type)
	elif not bullet and not attacker.is_dead:
		attacker.apply_damage(owner, value, atk_type)
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero.is_dead or hero.team == owner.team:
			continue
		if hero.role != "Hero" and hero.role != "Clone":
			continue
		hero.apply_damage(owner, int(value / 2.0), atk_type)
	return false

static func _hidan_ready(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if not is_instance_valid(mo) or bool(mo.is_dead) or mo.unit_name != "CircleMark":
			continue
		var d: Vector2 = mo.global_position - owner.global_position
		if absf(d.x) < 40.0 and absf(d.y) < 15.0:
			return true
	return false

static func on_counter(owner: Node2D) -> void:
	if owner == null:
		return
	if owner.unit_name != "Hidan":
		return
	for mo in owner.monster_array.duplicate():
		if mo != null and is_instance_valid(mo) and mo.unit_name == "CircleMark":
			mo.despawn()
	if owner._skill_change_buff != 0:
		owner._ca_timer = 0.01

static func _shikamaru_trap(owner: Node2D, trap_name: String) -> bool:
	if trap_name != "KageBom":
		return false
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero.is_dead or hero.team == owner.team:
			continue
		if hero.role != "Hero" and hero.role != "Clone":
			continue
		if not hero.is_shown or hero.is_sticking:
			continue
		if absf(hero.global_position.x - owner.global_position.x) > ATTACK_RANGE:
			continue
		var trap: Node2D = owner.spawn_mon_at("KageBom", hero.global_position)
		if trap != null:
			trap.start_attack(0)
	return true

static func _karin_trap(owner: Node2D, trap_name: String) -> bool:
	if trap_name != "Kusuri":
		return false
	var f: int = owner.facing
	var base: Vector2 = owner.global_position
	var offsets := [
		Vector2(24.0 if f > 0 else -24.0, 24.0),
		Vector2(-24.0 if f > 0 else 24.0, 24.0),
		Vector2(0.0, -24.0),
	]
	for off in offsets:
		var trap: Node2D = owner.spawn_trap_at("Kusuri", base + off, "Mon")
		if trap != null:
			trap.is_invincible = true
			trap.start_attack(0)
	return true

static func _amaterasu_field(trap: Node2D, life: float) -> void:
	if trap == null:
		return
	trap._bullet_life = life
	trap._bullet_hit_once = false
	trap._bullet_tick_interval = 0.3
	trap._bullet_tick_t = 0.0
	trap._cur_hit = "a_hit"
	trap._cur_atk = trap.n_attack.duplicate()
	trap._play_loop("nAttack")

static func _itachi_trap(owner: Node2D, trap_name: String) -> bool:
	if trap_name != "Amaterasu":
		return false
	_reveal_invisible(owner)
	var sign_x: float = 1.0 if int(owner.facing) > 0 else -1.0
	var base: Vector2 = owner.global_position
	var offsets := [
		Vector2(112.0, -48.0), Vector2(112.0, -24.0), Vector2(112.0, 0.0),
		Vector2(80.0, -32.0), Vector2(80.0, -8.0),
		Vector2(48.0, -22.0),
	]
	for off in offsets:
		var trap: Node2D = owner.spawn_trap_at(
			"Amaterasu", base + Vector2(sign_x * off.x, off.y))
		_amaterasu_field(trap, 2.5)
	return true

static func _immortal_sasuke_trap(owner: Node2D, trap_name: String) -> bool:
	if trap_name != "Amaterasu":
		return false
	_reveal_invisible(owner)
	var base: Vector2 = owner.global_position
	var target: Node2D = _valid_node(owner.main_target)
	if target != null and is_instance_valid(target) and not target.is_dead:
		base = target.global_position
	var offsets := [
		Vector2(0.0, -32.0),
		Vector2(-60.0, 0.0), Vector2(0.0, 0.0), Vector2(60.0, 0.0),
		Vector2(0.0, 32.0),
	]
	for off in offsets:
		var trap: Node2D = owner.spawn_trap_at("Amaterasu", base + off)
		_amaterasu_field(trap, 4.0)
	return true

static func _hachimon_up(owner: Node2D) -> Dictionary:
	if owner.hachimon >= 5:
		return {"auto_resume": false}
	owner.hachimon += 1
	owner._sync_bamen_avatar()
	if owner.hachimon == 3:
		if owner.unit_name == "Lee":
			owner.transform_form()
		if owner._buff_aura == null or not is_instance_valid(owner._buff_aura):
			owner._attach_buff_aura("bmBuff")
	else:
		owner._reapply_level()
	return {"auto_resume": false}

static func _hachimon_death(owner: Node2D) -> void:
	if owner.hachimon <= 0:
		return
	var was: int = owner.hachimon
	owner.hachimon -= 1
	if was == 3 and owner.unit_name == "RockLee":
		owner.transform_form(false)
	else:
		owner._reapply_level()
	owner._sync_bamen_avatar()
	if owner.hachimon < 3:
		owner._remove_buff_aura()

static func _apply_hachimon_stats(owner: Node2D) -> void:
	var lv: int = owner.hachimon
	owner.walk_speed = owner._base_walk_speed
	owner.walk_action = "Walk"
	if lv <= 0:
		return
	var na: int = int(0)
	if lv >= 1:
		na += 30
	if lv >= 5:
		na += 60
	owner.n_attack.value = int(owner.n_attack.value) + na
	var s2: int = int(0)
	if lv >= 2:
		s2 += 100
	if lv >= 4:
		s2 += 100
	if lv >= 5:
		s2 += 100
	if owner.skills.has(2):
		owner.skills[2].value = int(owner.skills[2].value) + s2
	var s3: int = int(0)
	if lv >= 4:
		s3 += 100
	if lv >= 5:
		s3 += 100
	if owner.skills.has(3):
		owner.skills[3].value = int(owner.skills[3].value) + s3
	if lv >= 5:
		owner.walk_speed = 320.0
		owner.walk_action = "skill10"


static func chiyo_puppet_holding(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if mo == null or not is_instance_valid(mo) or mo.is_dead:
			continue
		if mo.unit_name != "Parents":
			continue
		for node in owner.get_tree().get_nodes_in_group("characters"):
			var victim := node as Node2D
			if victim != null and victim.is_sticking and victim.sticker == mo:
				return true
	return false
