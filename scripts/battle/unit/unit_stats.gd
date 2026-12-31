class_name UnitStats
extends RefCounted

const DEFAULT_BODY_W := 64
const DEFAULT_BODY_H := 64
const LEVEL_UP := [
	{"exp": 500, "maxhp": 500, "attack": 9, "reborn": 1},
	{"exp": 1000, "maxhp": 1000, "attack": 18, "reborn": 2},
	{"exp": 1500, "maxhp": 2000, "attack": 27, "reborn": 3},
	{"exp": 2000, "maxhp": 2500, "attack": 36, "reborn": 4},
	{"exp": 2500, "maxhp": 3000, "attack": 45, "reborn": 5},
]
const MAX_LEVEL := 6

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

var u: Node2D

func _init(unit: Node2D) -> void:
	u = unit

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

static func atk(value: int, type: String, rx: float, ry: float) -> Dictionary:
	return {"value": value, "type": type, "rx": rx, "ry": ry}

static func to_int(v, fallback: int) -> int:
	if v == null or str(v) == "":
		return fallback
	if v is int:
		return v
	if v is float:
		return int(v)
	var s := str(v)
	return int(s) if s.is_valid_int() else fallback

static func gear_cost(gear_type: int) -> int:
	if gear_type == 9:
		return 1000
	return 500 if gear_type % 3 == 0 else 1000

static func gear_name(gear_type: int) -> String:
	return "Gear%02d" % gear_type

func parse_stats() -> void:
	if u.unit_data == null:
		push_warning("BattleCharacter '%s' has no unit_data" % u.name)
		return
	u.unit_name = str(u.unit_data.id)
	u.display_name = str(u.unit_data.id)
	for a in u.unit_data.actions:
		u.actions[a.name] = a

	var idle: Dictionary = u.actions.get("Idle", {})
	var d: Dictionary = idle.get("data", {})
	if not d.is_empty():
		u.max_hp = maxi(1, to_int(d.get("attackValue"), 5500))
		u.body_w = float(to_int(d.get("attackRangeX"), DEFAULT_BODY_W))
		u.body_h = float(to_int(d.get("attackRangeY"), DEFAULT_BODY_H))
		u.walk_speed = float(to_int(d.get("cd"), 224))
		u.combat_point = to_int(d.get("combatPoint"), 0)
		u.display_name = str(d.get("attackType", u.unit_data.id))

	if str(u.unit_name) in BattleOverrides.BASE_ARMOR:
		u.is_armored = true

	var hp_mult: float = diff_float("enemy_hp_mult", 1.0)
	if str(u.role) == "Hero" and not is_equal_approx(hp_mult, 1.0):
		u.max_hp = maxi(1, int(round(float(u.max_hp) * hp_mult)))

	u.n_attack = read_atk(u.actions.get("nAttack"), 60, "nAttack", 16, 48)
	u.skills[1] = read_atk(u.actions.get("skill01"), 0, "aAttack", 32, 48)
	u.skills[2] = read_atk(u.actions.get("skill02"), 0, "aAttack", 32, 48)
	u.skills[3] = read_atk(u.actions.get("skill03"), 0, "aAttack", 32, 48)
	u.skills[4] = read_atk(u.actions.get("skill04"), 0, "aAttack", 32, 48)
	u.skills[5] = read_atk(u.actions.get("skill05"), 0, "aAttack", 32, 48)
	u.spc_skills[1] = read_atk(u.actions.get("skill10"), 0, "aAttack", 32, 48)
	u.spc_skills[2] = read_atk(u.actions.get("skill11"), 0, "aAttack", 32, 48)
	u.spc_skills[3] = read_atk(u.actions.get("skill12"), 0, "aAttack", 32, 48)
	for i in range(1, 6):
		var sk: Variant = u.actions.get("skill%02d" % i)
		if sk is Dictionary:
			u.s_atk_cp[i] = to_int((sk as Dictionary).get("data", {}).get("combatPoint"), 0)
	var cd_mult: float = diff_float("enemy_cd_mult", 1.0)
	u._cd_max[1] = maxf(1.0, float(to_int(u.actions.get("skill01", {}).get("data", {}).get("cd"), 10)) * cd_mult)
	u._cd_max[2] = maxf(1.0, float(to_int(u.actions.get("skill02", {}).get("data", {}).get("cd"), 10)) * cd_mult)
	u._cd_max[3] = maxf(1.0, float(to_int(u.actions.get("skill03", {}).get("data", {}).get("cd"), 10)) * cd_mult)
	u._cd[1] = 0.0
	u._cd[2] = 0.0
	u._cd[3] = 0.0
	u._can[1] = true
	u._can[2] = true
	u._can[3] = true

	u._base_max_hp = int(u.max_hp)
	u._base_attack = int(u.n_attack.value)
	u._base_attack2 = int(u.skills[2].value)
	u._base_attack3 = int(u.skills[3].value)
	u._base_walk_speed = float(u.walk_speed)
	var scroll_count: int = u.gear_array.count(9)
	u.max_chakra = 100.0 + 40.0 * float(scroll_count)
	u.chakra_regen_bonus = 4.5 * float(scroll_count)
	u.chakra = clampf(float(u.chakra), 0.0, float(u.max_chakra))
	sync_heart_avatar()
	sync_bamen_avatar()

func read_atk(action, fallback_value: int, fallback_type: String, rx: int, ry: int) -> Dictionary:
	if action == null:
		return atk(fallback_value, fallback_type, rx, ry)
	var d: Dictionary = action.get("data", {})
	if d.is_empty():
		return atk(fallback_value, fallback_type, rx, ry)
	return atk(
		to_int(d.get("attackValue"), fallback_value),
		str(d.get("attackType", fallback_type)),
		float(to_int(d.get("attackRangeX"), rx)),
		float(to_int(d.get("attackRangeY"), ry)))

func reapply_level() -> void:
	u.max_hp = int(u._base_max_hp)
	u.n_attack.value = int(u._base_attack)
	u.skills[2].value = int(u._base_attack2)
	u.skills[3].value = int(u._base_attack3)
	u.reborn_time = float(u._base_reborn)
	u.ougi1_unlocked = false
	u.ougi2_unlocked = false
	var steps: int = clampi(int(u.level) - 1, 0, LEVEL_UP.size())
	var hp_mult: float = diff_float("enemy_hp_mult", 1.0)
	for i in steps:
		var d: Dictionary = LEVEL_UP[i]
		u.max_hp = int(u.max_hp) + maxi(1, int(round(float(d.maxhp) * hp_mult)))
		u.n_attack.value = int(u.n_attack.value) + int(d.attack)
		if not bool(u.fixed_reborn):
			u.reborn_time = float(u.reborn_time) + float(d.reborn)
		if i + 2 == 2:
			u.ougi1_unlocked = true
		elif i + 2 == 4:
			u.ougi2_unlocked = true
	BattleOverrides.apply_char_stats(u)
	u.hp = mini(int(u.hp), int(u.max_hp))
	update_hp_bar()
	update_hp_bottom()

func add_experience(value: int) -> void:
	if value <= 0 or str(u.role) != "Hero":
		return
	u.experience = float(u.experience) + float(value)
	while int(u.level) < MAX_LEVEL and int(u.level) - 1 < LEVEL_UP.size():
		var d: Dictionary = LEVEL_UP[int(u.level) - 1]
		if float(u.experience) < float(d.exp):
			break
		level_up_once(d)

func set_experience(value: float) -> void:
	u.experience = maxf(0.0, value)
	reapply_level()
	while int(u.level) < MAX_LEVEL and int(u.level) - 1 < LEVEL_UP.size():
		var d: Dictionary = LEVEL_UP[int(u.level) - 1]
		if float(u.experience) < float(d.exp):
			break
		level_up_once(d)

func level_up_once(d: Dictionary) -> void:
	u.level = int(u.level) + 1
	var hp_mult: float = diff_float("enemy_hp_mult", 1.0)
	u.max_hp = int(u.max_hp) + maxi(1, int(round(float(d.maxhp) * hp_mult)))
	u.n_attack.value = int(u.n_attack.value) + int(d.attack)
	if not bool(u.fixed_reborn):
		u.reborn_time = float(u.reborn_time) + float(d.reborn)
	if int(u.level) == 2:
		u.ckr = mini(int(u.ckr) + 15000, 45000)
		u.ougi1_unlocked = true
	elif int(u.level) == 4:
		u.ckr2 = mini(int(u.ckr2) + 25000, 50000)
		u.ougi2_unlocked = true
	update_hp_bar()
	update_hp_bottom()
	u.health_changed.emit(int(u.hp), int(u.max_hp))

func set_difficulty_profile(cfg: Dictionary) -> void:
	u._diff_cfg = cfg.duplicate()
	if diff_bool("instant_buy_gear", false):
		u._gear_ai_t = 0.0

func reapply_difficulty_after_spawn() -> void:
	var cfg: Dictionary = u._diff_cfg
	if cfg.is_empty():
		return
	parse_stats()
	reapply_level()
	u.hp = int(u.max_hp)
	update_hp_bar()
	u.health_changed.emit(int(u.hp), int(u.max_hp))

func diff_float(key: String, fallback: float) -> float:
	var cfg: Dictionary = u._diff_cfg
	if cfg.is_empty():
		return fallback
	return float(cfg.get(key, fallback))

func diff_bool(key: String, fallback: bool) -> bool:
	var cfg: Dictionary = u._diff_cfg
	if cfg.is_empty():
		return fallback
	return bool(cfg.get(key, fallback))

func diff_int(key: String, fallback: int) -> int:
	var cfg: Dictionary = u._diff_cfg
	if cfg.is_empty():
		return fallback
	return int(cfg.get(key, fallback))

func cooldown_bypass() -> bool:
	var b := BattleContext.battle()
	return b != null and bool(b.get("training_no_cd"))

func chakra_bypass() -> bool:
	var b := BattleContext.battle()
	return b != null and bool(b.get("training_inf_chakra"))

func skill_chakra_cost(idx: int) -> float:
	if idx < 1 or idx > 3:
		return 0.0
	var sk_data: Dictionary = u.skills.get(idx, {})
	if int(sk_data.get("value", 0)) <= 0:
		var act_name: String = str(u.skill_action.get(idx, "skill%02d" % idx))
		var act: Dictionary = u.actions.get(act_name, {})
		var has_offense := false
		for step in act.get("steps", []):
			var stype: String = str(step.get("type", ""))
			if stype in ["setBullet", "setMon", "setClone", "setTrap", "setAttackBox"]:
				has_offense = true
				break
		if not has_offense:
			return 10.0
	match idx:
		1:
			return 18.0
		2:
			return 26.0
		3:
			return 34.0
	return 0.0

func has_enough_chakra(idx: int) -> bool:
	if chakra_bypass():
		return true
	return float(u.chakra) + 0.01 >= skill_chakra_cost(idx)

func spend_chakra(amount: float) -> bool:
	if chakra_bypass():
		return true
	if float(u.chakra) + 0.01 < amount:
		return false
	u.chakra = clampf(float(u.chakra) - amount, 0.0, float(u.max_chakra))
	u.chakra_changed.emit(float(u.chakra), float(u.max_chakra))
	return true

func restore_chakra(amount: float) -> void:
	if amount <= 0.0 or bool(u.is_dead):
		return
	var prev: float = float(u.chakra)
	u.chakra = clampf(prev + amount, 0.0, float(u.max_chakra))
	if not is_equal_approx(prev, float(u.chakra)):
		u.chakra_changed.emit(float(u.chakra), float(u.max_chakra))

func in_base_fountain() -> bool:
	if bool(u._in_own_base()):
		return true
	return absf(u.global_position.x - (u.spawn_point as Vector2).x) <= 220.0

func training_speed_on() -> bool:
	var b := BattleContext.battle()
	return b != null and bool(b.get("training_speed"))

func apply_training_speed(on: bool) -> void:
	if str(u.role) != "Hero":
		return
	if on:
		u.walk_speed = 320.0
	elif is_equal_approx(float(u.walk_speed), 320.0) and float(u._speed_buff_t) <= 0.0:
		u.walk_speed = 224.0

func tick_timers(delta: float) -> void:
	if float(u._ai_hesitate_t) > 0.0:
		u._ai_hesitate_t = maxf(0.0, float(u._ai_hesitate_t) - delta)
	if float(u._no_chakra_sfx_t) > 0.0:
		u._no_chakra_sfx_t = maxf(0.0, float(u._no_chakra_sfx_t) - delta)
	if float(u._base_fx_t) > 0.0:
		u._base_fx_t = maxf(0.0, float(u._base_fx_t) - delta)
	if float(u._ougi_roll_cd) > 0.0:
		u._ougi_roll_cd = maxf(0.0, float(u._ougi_roll_cd) - delta)
	if str(u.role) == "Hero" and not bool(u.is_dead) and not bool(u.is_guardian()):
		var b_node := BattleContext.battle()
		var m_id: String = str(b_node.get("mode_id")) if b_node != null else "1v1"
		var ckr_rate: float = 4.5 if m_id in ["1v1", "deathmatch"] else 2.5
		ckr_rate += float(u.chakra_regen_bonus)
		if in_base_fountain():
			ckr_rate += 24.0
			if (float(u.chakra) < float(u.max_chakra) or int(u.hp) < int(u.max_hp)) and float(u._base_fx_t) <= 0.0:
				u._base_fx_t = 0.9
				u._spawn_effect("hp_restore")
				if float(u.chakra) < float(u.max_chakra) and b_node != null and b_node.has_method("spawn_status_text"):
					b_node.call("spawn_status_text", u.global_position + Vector2(0.0, -float(u.body_h) * 0.65), "+CHAKRA", Color("#1E88E5"))
		if chakra_bypass():
			u.chakra = float(u.max_chakra)
		elif float(u.chakra) < float(u.max_chakra):
			restore_chakra(ckr_rate * delta)
	if cooldown_bypass():
		for k in u._cd.keys():
			u._cd[k] = 0.0
			u._can[k] = true
		u._item_cd = 0.0
		u._can_item = true
		for g in u._gear_cd.keys():
			u._gear_cd[g] = 0.0
		u.can_gear00 = 0 in u.gear_array
		u.can_gear03 = 3 in u.gear_array
		u.can_gear06 = 6 in u.gear_array
	for k in u._cd.keys():
		if float(u._cd[k]) > 0.0:
			u._cd[k] = maxf(0.0, float(u._cd[k]) - delta)
			if float(u._cd[k]) <= 0.0:
				u._can[k] = true
	if float(u._item_cd) > 0.0:
		u._item_cd = float(u._item_cd) - delta
		if float(u._item_cd) <= 0.0:
			u._can_item = true
	if float(u._ca_timer) > 0.0:
		u._ca_timer = float(u._ca_timer) - delta
		if float(u._ca_timer) <= 0.0:
			var expired_buff: int = int(u._skill_change_buff)
			u.resume_action()
			u._resume_transform(expired_buff)
			BattleOverrides.on_resume(u, expired_buff)
	if not u._mon_per.is_empty() and not bool(u.is_dead):
		u._mon_per_t = float(u._mon_per_t) + delta
		var interval: float = maxf(0.1, float(u._mon_per.get("interval", 0.5)))
		while float(u._mon_per_t) >= interval:
			u._mon_per_t = float(u._mon_per_t) - interval
			u._spawn_mon_per()
	u._can_ougi1 = bool(u.ougi1_unlocked) and int(u.ckr) >= 15000
	u._can_ougi2 = bool(u.ougi2_unlocked) and int(u.ckr2) >= 25000
	if float(u._invuln_t) > 0.0:
		u._invuln_t = float(u._invuln_t) - delta
		if float(u._invuln_t) <= 0.0:
			u.is_invincible = false
	if float(u._invis_t) > 0.0:
		u._invis_t = float(u._invis_t) - delta
		if float(u._invis_t) <= 0.0:
			u._set_visible(true)
	if float(u._phase_t) > 0.0:
		u._phase_t = float(u._phase_t) - delta
		if float(u._phase_t) <= 0.0 and u.modulate.a < 1.0:
			u.modulate.a = 1.0
	if float(u._speed_buff_t) > 0.0:
		u._speed_buff_t = float(u._speed_buff_t) - delta
		if float(u._speed_buff_t) <= 0.0:
			if is_equal_approx(float(u.walk_speed), 320.0):
				u.walk_speed = 224.0
			elif is_equal_approx(float(u.walk_speed), 112.0) \
					and not (str(u.unit_name) in ["Itachi", "ImmortalSasuke"] and bool(u.is_armored)):
				u.walk_speed = 224.0
	if str(u.role) == "Hero" and training_speed_on():
		u.walk_speed = 320.0
	if float(u._mc_left) > 0.0:
		u._mc_left = float(u._mc_left) - delta
		if float(u._mc_left) <= 0.0:
			u._release_mind_control()
	if float(u._hold_t) > 0.0:
		u._hold_t = float(u._hold_t) - delta
		if float(u._hold_t) <= 0.0 and int(u.state) == St.HURT and not bool(u.is_dead):
			u.is_sticking = false
			u.catch_one = false
			u.state = St.IDLE
			u._play_loop(str(u.idle_action))
	if int(u._buff_hp) > 0:
		u._heal_t = float(u._heal_t) + delta
		if float(u._heal_t) >= 1.0:
			u._heal_t = 0.0
			heal(800)
		u._buff_hp_t = float(u._buff_hp_t) - delta
		if float(u._buff_hp_t) <= 0.0:
			u._buff_hp = 0
			u._remove_buff_aura()
	if float(u._buff_start_time) > 0.0:
		u._buff_start_time = float(u._buff_start_time) - delta
		u._heal_buff_t = float(u._heal_buff_t) + delta
		if float(u._heal_buff_t) >= 1.0:
			u._heal_buff_t = float(u._heal_buff_t) - 1.0
			u._heal_buff_tick()
		if float(u._buff_start_time) <= 0.0:
			u._heal_buff_value = 0
	if float(u._buff_skill_t) > 0.0:
		u._buff_skill_t = float(u._buff_skill_t) - delta
		if float(u._buff_skill_t) <= 0.0 and int(u._buff_skill_up) != 0:
			var up: int = int(u._buff_skill_up)
			u.skills[1].value = maxi(0, int(u.skills[1].value) - up)
			u.skills[2].value = maxi(0, int(u.skills[2].value) - up)
			u.skills[3].value = maxi(0, int(u.skills[3].value) - up)
			u._buff_skill_up = 0
			u._remove_buff_aura()
			if str(u.unit_name) == "Neji":
				u.is_armored = false
	u._restore_t = float(u._restore_t) + delta
	if float(u._restore_t) >= 1.0:
		u._restore_t = float(u._restore_t) - 1.0
		BattleOverrides.on_restore_tick(u)
		base_restore_tick()
	for g in u._gear_cd.keys():
		if float(u._gear_cd[g]) > 0.0:
			u._gear_cd[g] = maxf(0.0, float(u._gear_cd[g]) - delta)
			if float(u._gear_cd[g]) <= 0.0:
				enable_gear(int(g))

func set_hp(value: int) -> void:
	u.hp = clampi(value, 0, int(u.max_hp))
	u.health_changed.emit(int(u.hp), int(u.max_hp))
	update_hp_bar()

func heal(amount: int) -> void:
	if bool(u.is_dead):
		return
	set_hp(int(u.hp) + amount)

func increase_ckr(value: int) -> void:
	if value <= 0:
		return
	var mult: float = diff_float("enemy_ckr_mult", 1.0)
	if not is_equal_approx(mult, 1.0):
		value = maxi(1, int(round(float(value) * mult)))
	u.ckr = mini(int(u.ckr) + value, 45000)
	u.ckr2 = mini(int(u.ckr2) + value, 50000)

func exp_bound() -> int:
	var b := BattleContext.battle()
	if b == null:
		return 25
	if int(u.team) == 1:
		return int(b.k_exp_bound)
	return int(b.a_exp_bound)

func update_healing_flag() -> void:
	if bool(u.is_dead) or str(u.role) != "Hero" or bool(u.is_guardian()) or bool(u.is_controlled):
		u.is_healing = false
		return
	u.is_healing = in_base_fountain() and (int(u.hp) < int(u.max_hp) or float(u.chakra) < float(u.max_chakra))

func base_restore_tick() -> void:
	if bool(u.is_dead) or str(u.role) != "Hero" or bool(u.is_guardian()):
		return
	if bool(u._in_enemy_base()):
		set_hp(int(u.hp) - 1000 if int(u.hp) > 1000 else 100)
	if int(u.state) == St.IDLE and int(u.hp) < int(u.max_hp):
		heal(300)
	if bool(u.is_healing) and int(u.hp) < int(u.max_hp):
		heal(800)
		u._spawn_effect("hp_restore")

func use_item() -> void:
	if bool(u.is_dead):
		return
	if not bool(u.is_free()) and not can_item_while_hurt():
		return
	if not cooldown_bypass():
		if not bool(u._can_item):
			return
		u._can_item = false
		u._item_cd = 3.0
	heal(3000 + int(u.gear_recover_value))
	restore_chakra(float(u.max_chakra) * 0.30)
	u._spawn_effect("hp_restore")
	if str(u.unit_name) in ["Kankuro", "Chiyo", "Kiba", "Kakuzu"]:
		for mo in u.monster_array:
			if is_instance_valid(mo) and not bool(mo.is_dead) and str(mo.role) != "Trap":
				mo._heal(3000 + int(mo.gear_recover_value))

func can_item_while_hurt() -> bool:
	if not bool(u.is_player) or bool(u.ai_enabled):
		return false
	return int(u.state) in [St.HURT, St.KNOCKDOWN, St.FLOAT, St.AIRHURT]

func set_gear(gear_type: int) -> bool:
	if not bool(u.gear_enabled) or gear_type < 0 or gear_type >= GameData.GEAR_INFO.size():
		return false
	if u.gear_array.size() > 2:
		return false
	var cost: int = gear_cost(gear_type)
	if int(u.coin) < cost:
		return false
	u.gear_array.append(gear_type)
	u.coin = int(u.coin) - cost
	apply_gear_passive(gear_type)
	return true

func apply_gear_passive(gear_type: int) -> void:
	match gear_type:
		0:
			u.can_gear00 = true
		1:
			u.gear_ckr_value = 25
		2:
			u.is_attack_gain_ckr = true
		3:
			u.can_gear03 = true
		4:
			u.n_attack.value = int(u.n_attack.value) + 160
			u.has_armor_broken = true
		5:
			u.is_gear_cd = true
			for i in [1, 2, 3]:
				u._cd_max[i] = maxf(1.0, float(u._cd_max[i]) - 5.0)
		6:
			u.can_gear06 = true
		7:
			u.gear_recover_value = 3000
		8:
			u.max_hp = int(u.max_hp) + 6000
			u.has_armor = true
			update_hp_bar()
			u.health_changed.emit(int(u.hp), int(u.max_hp))
		9:
			u.max_chakra = float(u.max_chakra) + 40.0
			u.chakra = minf(float(u.chakra) + 40.0, float(u.max_chakra))
			u.chakra_regen_bonus = float(u.chakra_regen_bonus) + 4.5
			u.chakra_changed.emit(float(u.chakra), float(u.max_chakra))

func try_buy_gear(g1: int, g2: int, g3: int) -> void:
	var max_gear: int = diff_int("max_ai_gear", 3)
	if int(u.coin) < 500 or u.gear_array.size() >= max_gear:
		return
	var pick := g1
	if u.gear_array.size() == 1:
		pick = g2
	elif u.gear_array.size() == 2:
		pick = g3
	set_gear(pick)

func try_use_gear6() -> void:
	if not bool(u.can_gear06) or bool(u.is_dead):
		return
	if not diff_bool("use_sub_log", true):
		return
	if int(u.state) not in [St.FLOAT, St.HURT, St.KNOCKDOWN, St.AIRHURT]:
		return
	var hp_thresh: float = 0.80 if diff_bool("sub_log_aggressive", false) else 0.50
	if float(u.hp) / maxf(1.0, float(u.max_hp)) >= hp_thresh:
		return
	if bool(u.is_armored) or bool(u.is_invincible):
		return
	use_gear(6)

func use_gear(gear_type: int) -> void:
	if bool(u.is_dead) or not bool(u.gear_enabled) or bool(u.is_controlled):
		return
	match gear_type:
		0:
			if not bool(u.can_gear00) or not is_equal_approx(float(u.walk_speed), 224.0):
				return
			if int(u.state) not in [St.IDLE, St.WALK, St.NATTACK]:
				return
			u.can_gear00 = false
			u._gear_cd[0] = 15.0
			u.walk_speed = 320.0
			u._speed_buff_t = 6.0
			cloak(3.0)
			u._play_sound("Audio/Effect/suzou_effect.ogg")
		3:
			if not bool(u.can_gear03):
				return
			u.can_gear03 = false
			u._gear_cd[3] = 15.0
			u.spawn_mon("Traps")
		6:
			if not bool(u.can_gear06):
				return
			u.can_gear06 = false
			u._gear_cd[6] = 15.0
			if bool(u.is_armored) or bool(u.is_invincible):
				return
			if int(u.state) not in [St.IDLE, St.WALK, St.FLOAT, St.AIRHURT, St.HURT, St.KNOCKDOWN]:
				return
			gear_escape()

func enable_gear(gear_type: int) -> void:
	match gear_type:
		0:
			u.can_gear00 = true
		3:
			u.can_gear03 = true
		6:
			u.can_gear06 = true

func gear_escape() -> void:
	u.is_sticking = false
	u.catch_one = false
	if int(u.state) in [St.FLOAT, St.AIRHURT, St.JUMP] and float(u.origin_y) != 0.0:
		u.global_position.y = float(u.origin_y)
		u.origin_y = 0.0
	u._arc_active = false
	u._hold_t = 0.0
	u.state = St.IDLE
	u._play_loop(str(u.idle_action))
	u._spawn_effect("tishen")
	u._play_sound("Audio/Effect/poof2.ogg")
	cloak(1.0)

func cloak(duration: float) -> void:
	u._invis_t = maxf(float(u._invis_t), duration)
	if int(u.team) == hp_player_team():
		u.is_shown = false
		if u.sprite != null:
			u.sprite.visible = true
			u.sprite.modulate.a = 0.5
		if is_instance_valid(u._hp_bar):
			u._hp_bar.visible = false
		if u._heart_effect != null and is_instance_valid(u._heart_effect):
			u._heart_effect.visible = false
		if u._bamen_effect != null and is_instance_valid(u._bamen_effect):
			u._bamen_effect.visible = false
		return
	u._set_visible(false)

func reveal_on_cast() -> void:
	if not bool(u.is_shown):
		u._invis_t = 0.0
		u._set_visible(true)

func is_gear_cooling(gear_type: int) -> bool:
	return float(u._gear_cd.get(gear_type, 0.0)) > 0.0

func reapply_gear_on_reborn() -> void:
	u.walk_speed = 224.0
	u._speed_buff_t = 0.0
	for g in [0, 3, 6]:
		u._gear_cd[g] = 0.0
	u.can_gear00 = 0 in u.gear_array
	u.can_gear03 = 3 in u.gear_array
	u.can_gear06 = 6 in u.gear_array
	if 4 in u.gear_array:
		u.has_armor_broken = true

func reapply_gear_passives() -> void:
	for g in u.gear_array:
		apply_gear_passive(int(g))

func build_hp_bar() -> void:
	if str(u.role) not in ["Hero", "Clone", "Tower", "Frog"]:
		return
	var is_frog: bool = str(u.role) == "Frog"
	var atlas := "UI/hpBar/frogBar" if is_frog else "UI/hpBar/hpBar"
	var bottom_frame := "frog_bar_buttom.png" if is_frog else "hp_bottom.png"
	var bar := Node2D.new()
	bar.name = "HpBar"
	bar.position = Vector2(0, -float(u.body_h) - 14.0)
	bar.z_index = 100
	u._hp_bar = bar

	var bottom := Sprite2D.new()
	bottom.texture = UiAtlas.texture(atlas, bottom_frame)
	bar.add_child(bottom)
	u._hp_bottom = bottom
	update_hp_bottom()

	var fill_frame: String
	if int(u.team) != hp_player_team():
		fill_frame = "frog_bar_r.png" if is_frog else "hp_bar_r.png"
	elif is_frog or hp_bar_friendly_green():
		fill_frame = "frog_bar.png" if is_frog else "hp_bar.png"
	else:
		fill_frame = "hp_bar_b.png"
	var fill := Sprite2D.new()
	fill.texture = UiAtlas.texture(atlas, fill_frame)
	fill.centered = false
	bar.add_child(fill)
	u._hp_fill = fill
	update_hp_bottom()
	update_hp_bar()

	u.add_child(bar)

func hp_player_team() -> int:
	var b := BattleContext.battle()
	return int(b._player_team) if b != null else 1

func hp_bar_friendly_green() -> bool:
	if bool(u.is_player) or str(u.role) == "Tower":
		return true
	if str(u.role) == "Mon" or str(u.role) == "Clone" or str(u.role) == "Kugutsu":
		var owning_hero: Node2D = _valid_node(u._kill_owner(u))
		return owning_hero != null and bool(owning_hero.is_player)
	return false

func update_hp_bar() -> void:
	if not is_instance_valid(u._hp_fill):
		return
	var pct: float = float(u.hp) / maxf(1.0, float(u.max_hp))
	u._hp_fill.scale.x = clampf(pct, 0.0, 1.0)

func update_hp_bottom() -> void:
	if not is_instance_valid(u._hp_bottom):
		return
	var is_frog: bool = str(u.role) == "Frog"
	if not is_frog and str(u.role) != "Tower":
		var lv: int = clampi(int(u.level), 1, MAX_LEVEL)
		var tex := UiAtlas.texture("UI/hpBar/hpBar", "hp_bottom%d.png" % lv)
		if tex != null:
			u._hp_bottom.texture = tex
	if not is_instance_valid(u._hp_fill):
		return
	var plate_w: float = float(u._hp_bottom.texture.get_width())
	var inset := 1.0 if (is_frog or str(u.role) == "Tower") else 15.0
	u._hp_fill.position = Vector2(-plate_w * 0.5 + inset, -2.5)

func sync_heart_avatar() -> void:
	if str(u.unit_name) != "Kakuzu":
		if u._heart_effect != null and is_instance_valid(u._heart_effect):
			u._heart_effect.queue_free()
		u._heart_effect = null
		return
	if u._heart_effect == null or not is_instance_valid(u._heart_effect):
		var sp := Sprite2D.new()
		sp.name = "HeartEffect"
		u.add_child(sp)
		sp.add_to_group("vfx")
		u._heart_effect = sp
	u._heart_effect.position = Vector2(-22.0 if int(u.facing) > 0 else 22.0, -70.0)
	sync_heart_effect()

func sync_heart_effect() -> void:
	if u._heart_effect == null or not is_instance_valid(u._heart_effect):
		return
	u._heart_effect.texture = UiAtlas.texture(
		"Unit/Ninja/Kakuzu/Kakuzu", "Heart_Effect_%02d" % clampi(int(u.hearts), 0, 5))
	u._heart_effect.visible = bool(u.is_shown)

func sync_bamen_avatar() -> void:
	if str(u.unit_name) not in ["Lee", "RockLee"] or int(u.hachimon) <= 0:
		if u._bamen_effect != null and is_instance_valid(u._bamen_effect):
			u._bamen_effect.queue_free()
		u._bamen_effect = null
		return
	if u._bamen_effect == null or not is_instance_valid(u._bamen_effect):
		var sp := Sprite2D.new()
		sp.name = "BamenEffect"
		u.add_child(sp)
		sp.add_to_group("vfx")
		u._bamen_effect = sp
		var fw: float = float(u.body_w)
		if u.sprite != null and u.sprite.sprite_frames != null \
				and u.sprite.sprite_frames.has_animation(u.sprite.animation):
			var tex: Texture2D = u.sprite.sprite_frames.get_frame_texture(u.sprite.animation, u.sprite.frame)
			if tex != null:
				fw = float(tex.get_width())
		fw = minf(fw, float(u.body_w))
		u._bamen_off = fw * 0.5 + 12.0
		u._bamen_effect.position = Vector2(-float(u._bamen_off) if int(u.facing) > 0 else float(u._bamen_off), -60.0)
	sync_bamen_effect()

func sync_bamen_effect() -> void:
	if u._bamen_effect == null or not is_instance_valid(u._bamen_effect):
		return
	u._bamen_effect.texture = UiAtlas.texture(
		"Unit/Ninja/Lee/Lee", "Bamen_Effect_%02d" % clampi(int(u.hachimon) - 1, 0, 4))
	u._bamen_effect.visible = bool(u.is_shown)
