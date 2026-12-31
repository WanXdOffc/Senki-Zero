class_name UnitTimeline
extends RefCounted

const SPEED_SCALE := 0.375

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

var u: Node2D

func _init(unit: Node2D) -> void:
	u = unit

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

static func truthy(v) -> bool:
	var s := str(v).strip_edges().to_lower()
	return s != "" and s != "0" and s != "false"

func anim_info(action_name: String) -> Dictionary:
	match action_name:
		"Idle":
			return {"fps": 5.0, "loop": true, "to_idle": false}
		"Walk":
			return {"fps": 10.0, "loop": true, "to_idle": false}
		"KnockDown", "Hurt":
			return {"fps": 10.0, "loop": false, "to_idle": true}
		"AirHurt", "Float", "Dead":
			return {"fps": 10.0, "loop": false, "to_idle": false}
		_:
			return {"fps": 10.0, "loop": false, "to_idle": true}

func idle_clear() -> void:
	u.hit_one = false
	u.catch_one = false
	u.is_sticking = false
	u.sticker = null
	u.knock_length = 0
	u.knock_direction = false
	u.hurt_from_left = false
	u.hurt_from_right = false
	u.origin_y = 0.0

func play_loop(action_name: String) -> void:
	if not u.actions.has(action_name):
		return
	u._action = action_name
	u._looping = true
	u._timeline = []
	u._wait_t = 0.0
	if action_name == str(u.idle_action):
		u.state = St.IDLE
		idle_clear()
	elif action_name == str(u.walk_action):
		u.state = St.WALK
	var spr: AnimatedSprite2D = u.sprite
	if spr.sprite_frames and spr.sprite_frames.has_animation(action_name):
		spr.sprite_frames.set_animation_loop(action_name, true)
		if action_name == str(u.idle_action):
			spr.sprite_frames.set_animation_speed(action_name, 5.0)
		spr.play(action_name)
	elif spr.sprite_frames and spr.sprite_frames.has_animation("Idle"):
		spr.play("Idle")
	u._sync_sprite_offset()

func start_action(action_name: String, new_state: int = -1) -> void:
	if not u.actions.has(action_name):
		return
	u._action = action_name
	u._looping = false
	u._frame_t = 0.0
	u._wait_t = 0.0
	u._arc_freeze_t = 0.0
	u._ti = 0
	u._timeline = build_timeline(u.actions[action_name])
	if new_state >= 0:
		u.state = new_state
	var spr: AnimatedSprite2D = u.sprite
	spr.stop()
	if spr.sprite_frames and spr.sprite_frames.has_animation(action_name):
		spr.animation = action_name
	spr.frame = 0
	u._sync_sprite_offset()

func build_timeline(action: Dictionary) -> Array:
	var tl: Array = []
	var fi := 0
	for step in action.get("steps", []):
		if step.get("kind") == "frame":
			tl.append({"t": "frame", "i": fi})
			fi += 1
		else:
			tl.append({"t": "event", "type": step.get("type", ""), "value": step.get("value", "")})
	return tl

func drive_timeline(delta: float) -> void:
	if str(u._action) == "":
		return
	if bool(u._looping):
		return
	var info: Dictionary = anim_info(str(u._action))
	if bool(info.loop):
		return
	var fps: float = float(info.fps)
	var spr: AnimatedSprite2D = u.sprite
	if spr.sprite_frames and spr.sprite_frames.has_animation(str(u._action)):
		var sf_speed: float = spr.sprite_frames.get_animation_speed(str(u._action))
		if sf_speed > 0.0:
			fps = sf_speed
	var frame_time: float = 1.0 / maxf(fps, 0.001)
	if float(u._wait_t) > 0.0:
		u._wait_t = float(u._wait_t) - delta
		if float(u._wait_t) > 0.0:
			return
		delta = -float(u._wait_t)
		u._wait_t = 0.0
		u._ti = int(u._ti) + 1
	var action: String = str(u._action)
	var tl: Array = u._timeline
	var remaining: float = delta
	while true:
		if str(u._action) != action or not is_same(u._timeline, tl):
			return
		if int(u._ti) >= u._timeline.size():
			if float(u._hold_t) > 0.0:
				return
			finish_action()
			return
		var item: Dictionary = u._timeline[int(u._ti)]
		if item.t == "frame":
			if float(u._arc_freeze_t) > 0.0:
				return
			if spr.sprite_frames and spr.sprite_frames.has_animation(str(u._action)):
				if int(item.i) >= spr.sprite_frames.get_frame_count(str(u._action)):
					u._ti = int(u._ti) + 1
					continue
				spr.frame = int(item.i)
				u._sync_sprite_offset()
			u._frame_t = float(u._frame_t) + remaining
			remaining = 0.0
			if float(u._frame_t) < frame_time:
				return
			u._frame_t = float(u._frame_t) - frame_time
			u._ti = int(u._ti) + 1
			continue
		else:
			var wait: float = dispatch_event(str(item.type), str(item.value))
			if wait > 0.0:
				if wait > remaining:
					u._wait_t = wait - remaining
					return
				remaining -= wait
			u._ti = int(u._ti) + 1
			continue

func finish_action() -> void:
	match str(u._action):
		"Dead":
			u._finish_dead()
			return
		"Float":
			return
		"AirHurt":
			if bool(u._arc_active):
				return
	if bool(u.is_player) and not bool(u.is_dead) and bool(u.attack_held) \
			and int(u.state) in [St.NATTACK, St.SATTACK, St.OATTACK, St.O2ATTACK] \
			and not (str(u._action) == str(u.nattack_action) and bool(u._nattack_cut)):
		u.state = St.IDLE
		u.start_attack(0)
		return
	if bool(u.is_dead):
		return
	match str(u._action):
		"Hurt", "KnockDown", "AirHurt":
			u.state = St.IDLE
			play_loop(str(u.idle_action))
		_:
			if int(u.state) == St.WALK:
				play_loop(str(u.walk_action))
			else:
				u.state = St.IDLE
				play_loop(str(u.idle_action))

func dispatch_event(type: String, value: String) -> float:
	match type:
		"setSound":
			u._play_sound(value)
			return 0.0
		"setDSound":
			if bool(u.hit_one):
				u._play_sound(value, true)
			return 0.0
		"setDelay":
			return float(value) / 100.0
		"setMove":
			do_move(value)
			return 0.0
		"setCharge":
			u._charge_collide = true
			do_move(value, 0.1, true)
			return 0.0
		"setChargeB":
			do_move(value, 0.4 if int(u.state) == St.OATTACK or int(u.state) == St.O2ATTACK else 0.1, true)
			return 0.0
		"setAttackBox":
			var is_natk: bool = str(u._action) == str(u.nattack_action)
			var cut: bool = is_natk and not bool(u.only_skill_locked) \
				and (bool(u._nattack_cut) or bool(u._ai_nattack_unreachable()))
			if is_natk:
				u._nattack_hits = int(u._nattack_hits) + 1
			var force_hit: String = str(u.mon_force_hit)
			u._attack(value if force_hit == "" else force_hit)
			if cut:
				finish_action()
			return 0.0
		"setCommand":
			command(value)
			return 0.0
		"setBuff":
			u._apply_buff(int(float(value)))
			return 0.0
		"setJump":
			do_jump(truthy(value))
			return 0.0
		"stopJump":
			var stop_t: float = float(value) / 100.0
			if int(u.state) == St.JUMP:
				u._arc_freeze_t = stop_t
			return 0.0
		"setFlipped":
			u._set_facing(-int(u.facing))
			return 0.0
		"setClone":
			u.spawn_clone(int(float(value)))
			return 0.0
		"setMon":
			u.spawn_mon(value)
			return 0.0
		"setMonAttack":
			u._monster_attack(int(float(value)))
			return 0.0
		"setBullet":
			u.spawn_bullet(value)
			return 0.0
		"setTrap":
			u.spawn_trap(value)
			return 0.0
		"setSkillEffect":
			u._spawn_effect(value)
			return 0.0
		"setDetonation":
			u._detonate()
			return 0.0
		"setShadow":
			u._spawn_afterimage()
			return 0.0
		"setTransform":
			u.transform_form()
			u.is_invincible = false
			return 0.0
		"setOugis":
			var battle_ougi := BattleContext.battle()
			if battle_ougi != null and battle_ougi.has_method("play_ougi_cutin"):
				battle_ougi.play_ougi_cutin(str(u.unit_name), int(u.team), bool(u._sound_audible()), u)
			return 0.0
		"setActionResume", "setActionResume2", "resumeSkill":
			if str(u.unit_name) == "Minato" and bool(u._minato_rasengan_active):
				minato_rasengan_end()
			else:
				resume_action()
				u._buff_skill_up = 0
			return 0.0
		"setFont":
			return 0.0
		_:
			return 0.0

func do_move(value: String, duration: float = 0.1, scaled := false) -> void:
	var length: int = int(float(value))
	var kl: int = int(u.knock_length)
	if kl != 0:
		if kl == 1:
			return
		length = kl
	var dir := 1.0
	if int(u.state) == St.HURT:
		if not bool(u.knock_direction):
			dir = -1.0 if bool(u.hurt_from_right) else 1.0
		else:
			dir = -1.0 if bool(u.knock_direction) else 1.0
	else:
		dir = -1.0 if int(u.facing) < 0 else 1.0
	var dist: float = (float(length) * SPEED_SCALE) if scaled else float(length)
	u._move_vel = Vector2(dir * dist / duration, 0.0)
	u._move_t = duration

func charge_stop_check() -> void:
	var atk_dict: Dictionary = u._cur_atk
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if str(c.role) == "Bullet" or str(c.role) == "Trap":
			continue
		var dx: float = absf(c.global_position.x - u.global_position.x)
		if dx <= float(atk_dict.rx) + float(u.body_w) * 0.5 \
				and absf(c.global_position.y - u.global_position.y) <= float(atk_dict.ry):
			u._move_t = 0.0
			u._charge_collide = false
			return
	if float(u._move_t) <= 0.0:
		u._charge_collide = false

func do_jump(forward: bool) -> void:
	if int(u.state) in [St.FLOAT, St.AIRHURT, St.HURT, St.DEAD]:
		return
	u._arc_prev_state = int(u.state)
	u.state = St.JUMP
	u.origin_y = u.global_position.y
	var offset: float = 64.0 if forward else -64.0
	if int(u.facing) < 0:
		offset = -offset
	u._arc_from = u.global_position
	u._arc_to = Vector2(clampf(u.global_position.x + offset, float(u.arena_min_x), float(u.arena_max_x)), u.global_position.y)
	u._arc_h = 64.0
	u._arc_dur = 0.8
	u._arc_t = 0.0
	u._arc_kind = "jump"
	u._arc_active = true
	u._arc_freeze_t = 0.0
	if u.has_method("trigger_squash_stretch"):
		u.call("trigger_squash_stretch", Vector2(0.92, 1.09))

func change_action() -> void:
	var spec: Dictionary = BattleOverrides.change_action(str(u.unit_name), int(u._skill_change_buff))
	if spec.is_empty():
		return
	u._ca_active = true
	apply_change_spec(spec)
	if BattleOverrides.locks_ougis(str(u.unit_name), int(u._skill_change_buff)):
		if not u._ca_saved.has("flag:lock_ougis"):
			u._ca_saved["flag:lock_ougis"] = bool(u.ougi_locked)
		u.ougi_locked = true
	if str(u.unit_name) in ["Sasuke", "ImmortalSasuke"] and int(u._skill_change_buff) == 18:
		u.is_taunt = false
		if u.actions.has("Hurt"):
			u.hurt_action = "Hurt"
	BattleOverrides.on_change_action(u)

func change_action2() -> void:
	var spec: Dictionary = BattleOverrides.change_action2(str(u.unit_name), int(u._skill_change_buff))
	if not spec.is_empty():
		apply_change_spec(spec)

func apply_change_spec(spec: Dictionary) -> void:
	for slot in spec.get("slots", {}):
		var act: String = spec["slots"][slot]
		if act == "":
			continue
		if not u._ca_saved.has("slot:" + slot):
			u._ca_saved["slot:" + slot] = get_slot(slot)
		set_slot(slot, act)
	for f in spec.get("flags", {}):
		if not u._ca_saved.has("flag:" + f):
			u._ca_saved["flag:" + f] = get_flag(f)
		set_flag(f, bool(spec["flags"][f]))
	if spec.has("defense_add"):
		if not u._ca_saved.has("defense"):
			u._ca_saved["defense"] = int(u.defense)
		u.defense = int(u.defense) + int(spec["defense_add"])
	if spec.has("walk_speed"):
		if not u._ca_saved.has("walk_speed"):
			u._ca_saved["walk_speed"] = float(u.walk_speed)
		u.walk_speed = float(spec["walk_speed"])
	if spec.has("heal_buff"):
		u._heal_buff_value = int(spec["heal_buff"])
		u._buff_start_time = 15.0
		u._heal_buff_t = 0.0
	if spec.has("nattack_value") or spec.has("nattack_value_delta") or spec.get("nattack_from_spc3", false) \
			or spec.get("nattack_from_spc2", false):
		if not u._ca_saved.has("nattack"):
			u._ca_saved["nattack"] = u.n_attack.duplicate()
		var atk: Dictionary = u.n_attack.duplicate()
		if spec.has("nattack_value"):
			atk.value = int(spec["nattack_value"])
		elif spec.has("nattack_value_delta"):
			atk.value = int(atk.value) + int(spec["nattack_value_delta"])
		var spc_idx := 0
		if spec.get("nattack_from_spc3", false):
			spc_idx = 3
		elif spec.get("nattack_from_spc2", false):
			spc_idx = 2
		if spc_idx != 0:
			var s: Dictionary = u.spc_skills.get(spc_idx, {})
			if not s.is_empty():
				atk.type = s.get("type", atk.type)
				atk.rx = s.get("rx", atk.rx)
				atk.ry = s.get("ry", atk.ry)
		if spec.has("rx"):
			atk.rx = float(spec["rx"])
		if spec.has("ry"):
			atk.ry = float(spec["ry"])
		u.n_attack = atk
	if spec.has("hp_bar_y") and is_instance_valid(u._hp_bar):
		if not u._ca_saved.has("hp_bar_y"):
			u._ca_saved["hp_bar_y"] = u._hp_bar.position.y
		u._hp_bar.position.y = float(spec["hp_bar_y"])
	if spec.get("swap_skill1_spc", false):
		if not u._ca_saved.has("skill1"):
			u._ca_saved["skill1"] = u.skills[1].duplicate()
		var s1: Dictionary = u.skills[1].duplicate()
		var spc1: Dictionary = u.spc_skills.get(1, {})
		if not spc1.is_empty():
			s1.value = spc1.get("value", s1.value)
			s1.type = spc1.get("type", s1.type)
			s1.rx = spc1.get("rx", s1.rx)
			s1.ry = spc1.get("ry", s1.ry)
		u.skills[1] = s1
	if spec.has("mon_per"):
		u._mon_per = (spec["mon_per"] as Dictionary).duplicate()
		u._mon_per_t = 0.0

func minato_rasengan_begin() -> void:
	u._minato_rasengan_active = true
	u._minato_s2_action = str(u.skill_action.get(2, ""))
	u._minato_s2_stats = u.skills[2].duplicate()
	u.skill_action[2] = "skill11"
	var spc2: Dictionary = u.spc_skills.get(2, {})
	if not spc2.is_empty():
		var s2: Dictionary = u.skills[2].duplicate()
		s2.value = spc2.get("value", s2.value)
		s2.type = spc2.get("type", s2.type)
		s2.rx = spc2.get("rx", s2.rx)
		s2.ry = spc2.get("ry", s2.ry)
		u.skills[2] = s2

func minato_rasengan_end() -> void:
	if not bool(u._minato_rasengan_active):
		return
	u._minato_rasengan_active = false
	if str(u._minato_s2_action) != "":
		u.skill_action[2] = str(u._minato_s2_action)
	if not u._minato_s2_stats.is_empty():
		u.skills[2] = u._minato_s2_stats
	u._minato_s2_action = ""
	u._minato_s2_stats = {}

func resume_action() -> void:
	minato_rasengan_end()
	u._skill_change_buff = 0
	u._remove_buff_aura()
	u._mon_per.clear()
	u._mon_per_t = 0.0
	if not bool(u._ca_active):
		return
	for key in u._ca_saved:
		var v: Variant = u._ca_saved[key]
		var skey: String = str(key)
		if skey.begins_with("slot:"):
			set_slot(skey.substr(5), str(v))
		elif skey.begins_with("flag:"):
			set_flag(skey.substr(5), bool(v))
		elif skey == "defense":
			u.defense = int(v)
		elif skey == "walk_speed":
			u.walk_speed = float(v)
		elif skey == "nattack":
			u.n_attack = v
		elif skey == "skill1":
			u.skills[1] = v
		elif skey == "hp_bar_y" and is_instance_valid(u._hp_bar):
			u._hp_bar.position.y = float(v)
	u._ca_saved.clear()
	u._ca_active = false
	u._skill_change_buff = 0

func resume_transform(buff: int) -> void:
	if int(u.state) == St.DEAD:
		return
	var anim: String = BattleOverrides.transform_resume_action(str(u.unit_name), buff)
	if anim != "" and u.actions.has(anim):
		start_action(anim, St.KNOCKDOWN)

func get_slot(slot: String) -> String:
	match slot:
		"idle":
			return str(u.idle_action)
		"walk":
			return str(u.walk_action)
		"nattack":
			return str(u.nattack_action)
		"hurt":
			return str(u.hurt_action)
		"knock":
			return str(u.knock_action)
		_:
			if slot.begins_with("skill"):
				return str(u.skill_action.get(int(slot.substr(5)), ""))
	return ""

func set_slot(slot: String, act: String) -> void:
	var prev: String = get_slot(slot)
	match slot:
		"idle":
			u.idle_action = act
		"walk":
			u.walk_action = act
		"nattack":
			u.nattack_action = act
		"hurt":
			u.hurt_action = act
		"knock":
			u.knock_action = act
		_:
			if slot.begins_with("skill"):
				u.skill_action[int(slot.substr(5))] = act
	if (slot == "idle" or slot == "walk") and bool(u._looping) and str(u._action) == prev \
			and act != prev and act != "" and u.actions.has(act):
		play_loop(act)

func get_flag(f: String) -> bool:
	match f:
		"armor":
			return bool(u.is_armored)
		"only_skill_locked":
			return bool(u.only_skill_locked)
		"all_attack_locked":
			return bool(u.all_attack_locked)
		"taunt":
			return bool(u.is_taunt)
		"armor_broken":
			return bool(u.has_armor_broken)
		"lock_ougis":
			return bool(u.ougi_locked)
	return false

func set_flag(f: String, v: bool) -> void:
	match f:
		"armor":
			u.is_armored = v
		"only_skill_locked":
			u.only_skill_locked = v
		"all_attack_locked":
			u.all_attack_locked = v
		"taunt":
			u.is_taunt = v
		"armor_broken":
			u.has_armor_broken = v
		"lock_ougis":
			u.ougi_locked = v

func command(cmd: String) -> void:
	match cmd:
		"setInvincible":
			u.is_invincible = true
		"reInvincible":
			u.is_invincible = false
		"setInvisible":
			u._set_visible(false)
		"reInvisible":
			u._set_visible(true)
		"setGainCKR":
			u.ckr = mini(int(u.ckr) + 1500, 15000)
		"setDead":
			u._is_suicide = true
			u._die()
		"addHP":
			u.set_hp(int(u.max_hp))
		"findTarget":
			command_find_target()
		"setTransport":
			command_transport()
		"setTransport2":
			command_transport2()
		"reTransport":
			if float(u.origin_y) != 0.0:
				u.global_position.y = float(u.origin_y)
				u.origin_y = 0.0
		"pauseJump":
			u._arc_active = false
		"setCounter":
			command_counter()
		"setRevive":
			command_revive()
		"setTrade":
			command_trade()
		"addExtern":
			u._spawn_effect("TentenExtern")
		_:
			pass

func command_find_target() -> void:
	if not bool(u._find_enemy_2(["Hero"])):
		if str(u.unit_name) in ["RikudoNaruto", "SageNaruto"] or not bool(u._find_enemy_2(["Frog"])):
			u.main_target = null
	var t: Node2D = _valid_node(u.main_target)
	if t == null or bool(t.is_dead):
		return
	var toy: float = float(t.origin_y)
	var ty: float = toy if toy != 0.0 else t.global_position.y
	var uname: String = str(u.unit_name)
	match uname:
		"Dogs", "Yominuma", "SandBall", "Sabaku", "Yataikuzu", "Lee", "RockLee":
			u.mark_point = Vector2(t.global_position.x, ty)
		"Tsukuyomi":
			u.mark_point = Vector2(t.global_position.x, ty + 2.0)
		"KageFeng":
			u.mark_point = Vector2(t.global_position.x, ty + 6.0)
		"SansyoBlue", "SansyoGreen", "SansyoRed":
			var fan_x := {"SansyoBlue": -48.0, "SansyoGreen": 0.0, "SansyoRed": 48.0}
			u.mark_point = Vector2(t.global_position.x + float(fan_x[uname]), ty)
		_:
			var mx: float = t.global_position.x + 32.0 if int(t.facing) < 0 else t.global_position.x - 32.0
			u.mark_point = Vector2(mx, ty)

func command_transport() -> void:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt != null and not bool(tgt.is_dead):
		u._set_facing(-1 if int(tgt.facing) < 0 else 1)
	if str(u.unit_name) == "Sakura":
		var pos_y: float = u.global_position.y
		if float(u.origin_y) == 0.0:
			if pos_y == 0.0:
				pos_y = 0.1
			u.origin_y = pos_y
		u.global_position = Vector2(u.global_position.x, u.global_position.y - 64.0)
		return
	var dest: Vector2 = u.global_position
	var mp: Vector2 = u.mark_point
	var sp_pt: Vector2 = u.start_point
	if mp.x != 0.0:
		u.start_point = u.global_position
		dest = mp
		u.mark_point = Vector2.ZERO
	elif sp_pt.x != 0.0:
		dest = sp_pt
		u.start_point = Vector2.ZERO
	u.global_position = dest

func command_transport2() -> void:
	var dest: Vector2 = u.global_position
	if int(u.state) != St.NATTACK:
		for mo in u.monster_array.duplicate():
			if mo == null or not is_instance_valid(mo) or bool(mo.is_dead):
				continue
			if str(mo.unit_name) == "HiraishinMark":
				dest = mo.global_position
				mo._die()
	u.global_position = dest

func command_revive() -> void:
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or not bool(c.is_dead) or int(c.team) != int(u.team):
			continue
		if str(c.role) != "Hero" or float(c._reborn_t) <= 0.0:
			continue
		c._reborn_t = 0.0
		c._revive()

func command_trade() -> void:
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or not bool(c.is_dead):
			continue
		if str(c.role) != "Hero" or int(c.hearts) <= 0 or str(c.unit_name) == "Kakuzu":
			continue
		var sp: Vector2 = c.global_position - u.global_position
		if absf(sp.x) > 48.0 or absf(sp.y) > 48.0:
			continue
		c.hearts = int(c.hearts) - 1
		if int(c.team) != int(u.team):
			u.max_hp = int(u.max_hp) + 100
			u.n_attack.value = int(u.n_attack.value) + 5
		if bool(u.is_player):
			var amt: int = (50 + (int(c.level) - 1) * 10) if bool(u._is_hardcore_game()) else 50
			u.coin = int(u.coin) + amt

func command_counter() -> void:
	var countered := false
	for mo in u.monster_array:
		if not is_instance_valid(mo) or bool(mo.is_dead):
			continue
		var d: Vector2 = mo.global_position - u.global_position
		if absf(d.x) < 40.0 and absf(d.y) < 15.0:
			countered = true
	if countered:
		for node in u.get_tree().get_nodes_in_group("characters"):
			var c := node as Node2D
			if c != null and int(c.team) != int(u.team) and not bool(c.is_dead) and str(c.role) == "Hero":
				c.apply_damage(u, mini(int(c.hp), 2000), "c_hit")
	else:
		u.apply_damage(u, mini(int(u.hp), 2000), "c_hit")
	BattleOverrides.on_counter(u)
