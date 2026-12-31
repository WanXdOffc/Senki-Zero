class_name UnitCombat
extends RefCounted

const CRIT_RANGE := 50
const ATTACK_RANGE := 288.0
const MAX_LEVEL := 6

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

var u: Node2D

func _init(unit: Node2D) -> void:
	u = unit

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

func attack(hit_type: String) -> void:
	u._cur_hit = hit_type
	if int(u.state) == St.HURT and str(u.unit_name) in ["Sasuke", "ImmortalSasuke", "NarakaPath"]:
		u._heal(260)
		var s1: Dictionary = u.spc_skills.get(1, {})
		if not s1.is_empty():
			u._cur_atk = s1.duplicate()
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or int(c.team) == int(u.team) or bool(c.is_dead):
			continue
		if str(c.role) == "Bullet" or str(c.role) == "Trap":
			continue
		c.receive_attack(u)

func receive_attack(attacker: Node2D) -> void:
	if attacker == null or bool(u.is_dead):
		return
	if not BattleOverrides.on_accept_attack(u, attacker):
		return
	if not bool(u.is_shown):
		return
	if bool(u.is_invincible):
		return
	match str(u.role):
		"Tower":
			receive_tower(attacker)
		_:
			receive_hero(attacker)

func receive_bullet(attacker: Node2D) -> void:
	if attacker == null or bool(u.is_dead):
		return
	if not BattleOverrides.on_accept_attack(u, attacker):
		return
	if not bool(u.is_shown):
		return
	if bool(u.is_invincible):
		return
	u.slayer = attacker
	react_to_hit(attacker, str(attacker._cur_hit))
	if BattleOverrides.on_bullet_hit(u, attacker):
		apply_damage(attacker)
	if str(attacker.unit_name) == "Shintenshin":
		apply_mind_control(attacker)

func apply_mind_control(bullet: Node2D) -> void:
	if bool(bullet._shintenshin_caught):
		return
	if str(u.role) != "Hero" or bool(u.is_guardian()) or bool(u.is_dead) or bool(u.is_controlled):
		return
	var ino: Node2D = _valid_node(bullet.master_unit)
	if ino == null or bool(ino.is_dead):
		return
	bullet._shintenshin_caught = true
	u.is_controlled = true
	u.controller = ino
	u._mc_saved = {"team": int(u.team), "ai": bool(u.ai_enabled), "is_player": bool(u.is_player)}
	u.team = int(ino.team)
	if bool(ino.is_player):
		u._mc_player_body = true
		u.is_player = true
		u.ai_enabled = false
		ino.is_player = false
		ino.ai_enabled = false
		ino._mc_handed = true
	else:
		u._mc_player_body = false
		u.is_player = false
		u.ai_enabled = true
	if int(u.state) != St.DEAD:
		u.state = St.IDLE
		u._play_loop(str(u.idle_action))
	ino._begin_mind_control()
	if bool(u._mc_player_body):
		var battle := BattleContext.battle()
		if battle != null and battle.has_method("set_controlled_hero"):
			battle.set_controlled_hero(u)

func begin_mind_control() -> void:
	if bool(u.is_dead):
		return
	u._mc_left = 15.0
	u.is_armored = true
	u.is_invincible = false
	u._start_action("skill10")

func release_mind_control() -> void:
	u._mc_left = 0.0
	u.is_armored = false
	if bool(u._mc_handed):
		u._mc_handed = false
		u.is_player = true
		u.ai_enabled = false
		var battle := BattleContext.battle()
		if battle != null and battle.has_method("set_controlled_hero"):
			battle.set_controlled_hero(u)
	if not bool(u.is_dead):
		u.state = St.IDLE
		u._play_loop(str(u.idle_action))
	for node in u.get_tree().get_nodes_in_group("characters"):
		var victim := node as Node2D
		if victim != null and bool(victim.is_controlled) and victim.controller == u:
			victim._release_control()

func release_control() -> void:
	u.is_controlled = false
	u._mc_player_body = false
	var saved: Dictionary = u._mc_saved
	u.team = int(saved.get("team", int(u.team)))
	u.ai_enabled = bool(saved.get("ai", bool(u.ai_enabled)))
	u.is_player = bool(saved.get("is_player", bool(u.is_player)))
	u.controller = null
	u._mc_saved = {}
	if int(u.state) != St.DEAD:
		u.state = St.IDLE
		u._play_loop(str(u.idle_action))

func receive_tower(attacker: Node2D) -> void:
	if str(attacker._cur_hit) in ["f_hit", "c_hit", "o_hit", "b_hit", "bc_hit"]:
		return
	if x_overlap(attacker):
		apply_damage(attacker)

func receive_hero(attacker: Node2D) -> void:
	if not x_overlap(attacker):
		return
	if str(attacker._cur_hit) == "":
		return
	attacker.hit_one = true
	u.slayer = attacker
	react_to_hit(attacker, str(attacker._cur_hit))
	if BattleOverrides.on_hit(u, attacker):
		apply_damage(attacker)

func hit_width() -> float:
	var spr: AnimatedSprite2D = u.sprite
	if spr != null and spr.sprite_frames != null \
			and spr.sprite_frames.has_animation(spr.animation):
		var tex: Texture2D = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
		if tex != null:
			var sc: float = maxf(1.0, float(u._hd_scale))
			return maxf(float(u.body_w), float(tex.get_width()) / sc)
	return float(u.body_w)

func x_overlap(attacker: Node2D) -> bool:
	var a: Dictionary = attacker._cur_atk
	var distance_x: float = attacker.global_position.x - u.global_position.x
	var atk_range_x: float = float(a.rx) + (float(attacker._hit_width()) + hit_width()) * 0.5
	var ax: float = absf(distance_x)
	var hit_x := false
	if str(a.type) == "aAttack":
		hit_x = ax <= atk_range_x
	else:
		if int(attacker.facing) > 0 and distance_x < 0.0 and -distance_x < atk_range_x:
			u.hurt_from_left = true
			hit_x = true
		elif int(attacker.facing) < 0 and distance_x > 0.0 and distance_x < atk_range_x:
			u.hurt_from_right = true
			hit_x = true
	if not hit_x:
		return false
	if str(u.role) == "Tower":
		return true
	var a_oy: float = float(attacker.origin_y)
	var attacker_y: float = a_oy if int(attacker.state) == St.JUMP and a_oy != 0.0 else attacker.global_position.y
	var u_oy: float = float(u.origin_y)
	var my_y: float = u_oy if int(u.state) in [St.FLOAT, St.JUMP, St.AIRHURT] and u_oy != 0.0 else u.global_position.y
	return absf(my_y - attacker_y) <= float(a.ry)

func react_to_hit(attacker: Node2D, hit_type: String) -> void:
	if str(u.role) == "Frog":
		react_frog_hit(attacker, hit_type)
		return
	match hit_type:
		"l_hit":
			if not bool(u.is_armored):
				u.knock_length = 32
			hurt()
		"c_hit", "bc_hit":
			if not bool(u.is_armored):
				u.knock_length = 1
			BattleOverrides.on_c_hit(u, attacker)
			u.sticker = attacker
			hurt()
		"sl_hit":
			if not bool(u.is_armored):
				u.knock_length = 1
			hurt()
			if is_equal_approx(float(u.walk_speed), 224.0):
				u.walk_speed = 112.0
				u._speed_buff_t = 3.0
		"ts_hit":
			if not bool(u.is_armored):
				u.knock_length = 1
			var ts_caught: bool = hurt()
			var atk_name: String = str(attacker.unit_name)
			if ts_caught and (not bool(attacker.catch_one) or atk_name == "FakeMinato"):
				attacker.catch_one = true
				var ts_master: Node2D = _valid_node(attacker.master_unit)
				if ts_master != null and not bool(ts_master.is_dead):
					var ts_off := 64.0 if atk_name == "FakeMinato" else 48.0
					var ts_oy := 2.0 if atk_name == "FakeMinato" else 0.0
					u.global_position = Vector2(
						ts_master.global_position.x + (-ts_off if int(ts_master.facing) < 0 else ts_off),
						ts_master.global_position.y + ts_oy)
		"o_hit":
			if not bool(u.is_armored):
				u.knock_length = 48
			u.knock_direction = int(attacker.facing) < 0
			hard_hurt(0.5, false, false)
		"o2_hit":
			if not bool(u.is_armored):
				u.knock_length = 1
			u.knock_direction = int(attacker.facing) < 0
			if hard_hurt(1.0, false, false):
				u._spawn_effect("stun")
		"ob_hit":
			if not bool(u.is_armored):
				u.knock_length = 1
			u.knock_direction = int(attacker.facing) < 0
			if hard_hurt(2.0, false, false):
				u._spawn_effect("stun")
			apply_deheal(attacker)
		"ct_hit":
			if bool(attacker.catch_one):
				return
			var atk_name: String = str(attacker.unit_name)
			var shika: Node2D = _valid_node(BattleOverrides.shikamaru_catch_master(attacker))
			if shika != null:
				var dur := 6.0 if atk_name == "KageHand" else 3.0
				if hard_hurt(dur, false, true):
					attacker.catch_one = true
					u.global_position = Vector2(
						attacker.global_position.x, attacker.global_position.y - 1.0)
					if atk_name == "KageHand":
						attacker.latch(dur)
						BattleOverrides.start_lost_blood(u, shika, dur)
				return
			if atk_name == "Kakuzu" and _valid_node(attacker.master_unit) == null:
				if not bool(u.is_armored):
					u.knock_length = 1
				if hard_hurt(1.5, false, true):
					attacker.catch_one = true
					u.global_position = Vector2(
						attacker.global_position.x + (-28.0 if int(attacker.facing) < 0 else 28.0),
						attacker.global_position.y + 1.0)
					u._set_facing(-int(attacker.facing))
				return
			if atk_name in ["Kuroari", "Shenwei", "Shenwei2", "Sabaku"]:
				if hard_hurt(3.0, true, false):
					attacker.catch_one = true
					u._schedule_re_catch(2.9)
				return
			if atk_name == "SandBall":
				if hard_hurt(1.0, true, false):
					attacker.catch_one = true
					u._schedule_re_catch(0.9)
				return
			if atk_name in ["Lee", "RockLee"]:
				if hard_hurt(1.0, true, false):
					attacker.catch_one = true
					u._schedule_re_catch(1.1)
				return
			if atk_name == "Parents":
				if hard_hurt(2.0, false, true):
					attacker.catch_one = true
					u.global_position = Vector2(
						attacker.global_position.x + 2.0,
						attacker.global_position.y + 2.0)
				return
			var ct_master: Node2D = _valid_node(attacker.master_unit)
			if ct_master != null and str(ct_master.unit_name) == "Itachi":
				if hard_hurt(3.0, false, true):
					attacker.catch_one = true
					u.global_position = Vector2(
						attacker.global_position.x + 2.0,
						attacker.global_position.y + 2.0)
				return
			hard_hurt(0.6, false, true)
			attacker.catch_one = true
		"f_hit", "bf_hit":
			u._auto_flip(attacker)
			float_up(64.0, true)
		"f2_hit":
			u._auto_flip(attacker)
			float_up(128.0, true)
		"b_hit":
			u._auto_flip(attacker)
			float_up(16.0, false)
		"ab_hit":
			absorb(attacker.global_position, true)
		"s_hit":
			absorb(attacker.global_position, false)
		"ac_hit":
			if int(u.state) == St.FLOAT or int(u.state) == St.AIRHURT:
				air_hurt()
			else:
				if not bool(u.is_armored):
					u.knock_length = 1
				hurt()

func react_frog_hit(attacker: Node2D, hit_type: String) -> void:
	match hit_type:
		"o_hit":
			if not bool(u.is_armored):
				u.knock_length = 48
			u.knock_direction = int(attacker.facing) < 0
			hurt()
		"ac_hit":
			air_hurt()
		"f_hit", "bf_hit":
			u._auto_flip(attacker)
			float_up(64.0, true)
		"f2_hit":
			u._auto_flip(attacker)
			float_up(128.0, true)
		"b_hit":
			u._auto_flip(attacker)
			float_up(16.0, false)
		"ab_hit":
			absorb(attacker.global_position, true)
		"s_hit":
			absorb(attacker.global_position, false)

func apply_damage(attacker: Node2D, override_value: int = -1, effect_override: String = "") -> void:
	if bool(u.is_dead):
		return
	if str(u.role) == "Tower" and not damages_tower(attacker):
		return
	u.slayer = attacker
	var attack_value: int = int(attacker._cur_atk.value) if override_value < 0 else override_value
	var atk_owner: Node2D = _valid_node(attacker.owner_hero())
	if atk_owner != null and not atk_owner._diff_cfg.is_empty():
		var dmg_mult: float = float(atk_owner._diff_float("enemy_dmg_mult", 1.0))
		if not is_equal_approx(dmg_mult, 1.0):
			attack_value = maxi(1, int(round(float(attack_value) * dmg_mult)))
	var hit_type: String = str(attacker._cur_hit) if effect_override == "" else effect_override
	if hit_type == "":
		hit_type = "n_hit"

	var critical: int = randi_range(0, CRIT_RANGE - 1)
	var real := 0
	var cannot_miss := false
	if str(attacker.unit_name) == "Hiruzen" and int(attacker.state) == St.O2ATTACK:
		cannot_miss = true

	var my_def: int = int(u.defense)
	if cannot_miss:
		real = attack_value + critical
	elif bool(attacker.has_armor_broken) \
			and (_valid_node(attacker.master_unit) != null or int(attacker.state) == St.NATTACK):
		real = attack_value + critical
	elif attack_value <= my_def:
		real = critical
	else:
		real = attack_value - my_def + critical
		var decrease := 0.0
		if bool(u.has_armor_meta()):
			decrease += 0.25
		decrease += BattleOverrides.damage_reduction(u)
		if real < int(real * decrease):
			real = 0
		else:
			real = int(real * (1.0 - decrease))

	real = maxi(real, 0)
	u.set_hp(int(u.hp) - real)
	if real > 0:
		if u.has_method("trigger_hit_flash"):
			u.call("trigger_hit_flash", 0.07)
		if str(u.role) == "Hero":
			var is_ougi_hit: bool = (int(attacker.state) == St.OATTACK or int(attacker.state) == St.O2ATTACK) \
				or (atk_owner != null and (int(atk_owner.state) == St.OATTACK or int(atk_owner.state) == St.O2ATTACK))
			if is_ougi_hit:
				var battle_node: Node = BattleContext.battle()
				if battle_node != null and battle_node.has_method("trigger_ougi_impact"):
					battle_node.call("trigger_ougi_impact")
	if atk_owner != null and str(u.role) != "Bullet":
		atk_owner.total_damage = int(atk_owner.total_damage) + real
	if real > 0 and str(u.role) != "Bullet" and bool(attacker.is_player_owned()):
		var hud_node: Node = BattleContext.hud()
		if hud_node != null and hud_node.has_method("register_player_hit"):
			hud_node.call("register_player_hit")
	apply_hit_ckr(attacker, real)
	if str(attacker.role) == "Hero" and not bool(attacker.is_dead) and str(u.role) != "Bullet":
		if int(attacker.state) == St.NATTACK or bool(attacker._is_basic):
			attacker.restore_chakra(4.0)
	spawn_damage_text(real, critical, attacker)
	if str(attacker.role) != "Frog" and str(u.role) != "Frog":
		spawn_hit_spark(hit_type)
		if real > 0:
			var battle_fx: Node = BattleContext.battle()
			if battle_fx != null and battle_fx.has_method("spawn_impact_glow"):
				var glow_pos: Vector2 = u.global_position + Vector2(0.0, -float(u.body_h) * 0.5)
				var is_ougi_fx: bool = (int(attacker.state) == St.OATTACK or int(attacker.state) == St.O2ATTACK) \
					or (atk_owner != null and (int(atk_owner.state) == St.OATTACK or int(atk_owner.state) == St.O2ATTACK))
				if is_ougi_fx:
					battle_fx.call("spawn_impact_glow", glow_pos, Color("#F2A900"), true)
				elif int(attacker.state) == St.SATTACK:
					battle_fx.call("spawn_impact_glow", glow_pos, Color("#64B5F6"), false)
				elif hit_type in ["f_hit", "f2_hit", "bf_hit", "o_hit", "o2_hit", "ob_hit"]:
					battle_fx.call("spawn_impact_glow", glow_pos, Color("#FF7043"), false)
	if int(u.hp) <= 0:
		if BattleOverrides.on_lethal(u):
			return
		die()

func damages_tower(attacker: Node2D) -> bool:
	if attacker == null or not is_instance_valid(attacker):
		return false
	if bool(attacker._is_basic):
		return true
	var ast: int = int(attacker.state)
	if ast != St.NATTACK and ast != St.SATTACK \
			and ast != St.OATTACK and ast != St.O2ATTACK:
		return false
	var hit: String = str(attacker._cur_hit)
	if hit in ["f_hit", "c_hit", "o_hit", "b_hit", "bc_hit"]:
		return false
	if str(attacker._cur_atk.type) == "nAttack":
		return true
	return hit == "n_hit"

func apply_hit_ckr(attacker: Node2D, real: int) -> void:
	var atk_master: Node2D = _valid_node(attacker.master_unit)
	var current_attacker: Node2D = atk_master if atk_master != null else attacker
	var gain_ckr: bool = bool(current_attacker.is_attack_gain_ckr)
	var halve: bool = int(u._cheats()) >= GameData.MAX_CHEATS
	var master: Node2D = _valid_node(u.master_unit)

	if str(u.role) == "Clone" and master != null and not bool(master.is_controlled):
		var clone_gain := 0
		match str(u.unit_name):
			"Naruto":
				clone_gain = int(real * 15 / 100.0)
			"SageNaruto":
				clone_gain = int(real * 25 / 100.0)
			"RikudoNaruto":
				clone_gain = int(real * 35 / 100.0)
		if halve:
			clone_gain /= 2
		if gain_ckr:
			var clone_cut := int(clone_gain * 25 / 100.0)
			clone_gain = 0 if clone_gain <= clone_cut else clone_gain - clone_cut
		master._increase_ckr(clone_gain)
	elif not bool(u.is_controlled):
		var victim_gain: int = real
		var lv: int = int(u.level)
		if lv == 5:
			victim_gain = real + int(real * 5 / 100.0)
		elif lv == 6:
			victim_gain = real + int(real * 10 / 100.0)
		victim_gain += int(real * int(u.gear_ckr_value) / 100.0)
		if halve:
			victim_gain /= 2
		if gain_ckr:
			var victim_cut := int(victim_gain * 25 / 100.0)
			victim_gain = 0 if victim_gain <= victim_cut else victim_gain - victim_cut
		var gainable := true
		if str(u.unit_name) == "Tsunade" and int(u._skill_change_buff) != 0:
			gainable = false
		if str(attacker.unit_name) == "Hinata" and int(attacker._buff_skill_up) != 0:
			gainable = false
		if gainable:
			u._increase_ckr(victim_gain)

	if str(u.role) == "Hero" and not bool(current_attacker.is_controlled):
		var attacker_gain := 0
		if str(attacker.unit_name) == "Kisame" and int(attacker._skill_change_buff) != 0:
			attacker_gain = int(real * (80 if bool(attacker.is_attack_gain_ckr) else 65) / 100.0)
		elif bool(current_attacker.is_attack_gain_ckr):
			attacker_gain = int(real * 15 / 100.0)
		if attacker_gain != 0:
			current_attacker._increase_ckr(attacker_gain)

func spawn_hit_spark(hit_type: String) -> void:
	var battle := BattleContext.battle()
	if battle == null:
		return
	if battle.has_method("spawn_effect"):
		battle.spawn_effect(hit_type, u)

func spawn_damage_text(value: int, critical: int, attacker: Node2D) -> void:
	if value <= 0:
		return
	var outgoing: bool = attacker != null and bool(attacker.is_player_owned())
	var incoming: bool = bool(u.is_player) and not outgoing
	if not outgoing and not incoming:
		return
	var node := BattleContext.battle()
	if node != null and node.has_method("spawn_damage_text"):
		node.spawn_damage_text(u.global_position + Vector2(0, -float(u.body_h)), value,
			critical, incoming)

func hurt() -> bool:
	if int(u.state) in [St.SATTACK, St.JUMP, St.OATTACK, St.O2ATTACK, St.FLOAT, St.DEAD, St.KNOCKDOWN, St.AIRHURT]:
		return false
	if bool(u.is_sticking) or bool(u.catch_one) or bool(u.is_armored):
		return false
	if BattleOverrides.hurt_immune(u):
		return false
	u.state = St.HURT
	u._start_action(str(u.hurt_action), St.HURT)
	return true

func hard_hurt(duration: float, catch_flag := false, stick := true) -> bool:
	if bool(u.is_armored) or bool(u.is_sticking) or bool(u.catch_one):
		return false
	if int(u.state) in [St.DEAD, St.AIRHURT]:
		return false
	if int(u.state) == St.O2ATTACK:
		return false
	if BattleOverrides.hurt_immune(u):
		return false
	if int(u.state) in [St.FLOAT, St.AIRHURT, St.JUMP]:
		u.global_position.y = float(u.origin_y)
		u.origin_y = 0.0
	if catch_flag:
		u.is_shown = false
		u._set_visible(false)
	if stick:
		u.is_sticking = true
		u.sticker = _valid_node(u.slayer)
	var tw: Tween = u._absorb_tw
	if tw != null and tw.is_valid():
		tw.kill()
	u.state = St.HURT
	u._start_action(str(u.hurt_action), St.HURT)
	u._wait_t = 0.0
	u._hold_t = duration
	return true

func latch(duration: float) -> void:
	if duration <= 0.0 or bool(u.is_dead):
		return
	u._looping = true
	u._timeline = []
	u._wait_t = 0.0
	latch_poll(duration, 0.0)

func latch_poll(duration: float, elapsed: float) -> void:
	if bool(u.is_dead):
		return
	var tree := u.get_tree()
	if tree == null:
		return
	var t := tree.create_timer(0.1)
	t.timeout.connect(func() -> void:
		if not is_instance_valid(u) or bool(u.is_dead):
			return
		var next: float = elapsed + 0.1
		if next >= duration or not has_sticking_victim():
			if not bool(u.is_dead):
				die()
			return
		latch_poll(duration, next))

func has_sticking_victim() -> bool:
	var tree := u.get_tree()
	if tree == null:
		return false
	for node in tree.get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or bool(hero.is_dead):
			continue
		if bool(hero.is_sticking) and hero.sticker == u:
			return true
	return false

func release_sticking_victims() -> void:
	if not u.is_inside_tree():
		return
	for node in u.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero == u or bool(hero.is_dead):
			continue
		if bool(hero.is_sticking) and hero.sticker == u:
			hero._break_stick()

func break_stick() -> void:
	u.is_sticking = false
	u.sticker = null
	u._hold_t = 0.0
	if int(u.state) == St.HURT and not bool(u.is_dead):
		u.state = St.IDLE
		u._play_loop(str(u.idle_action))

func air_hurt() -> void:
	if int(u.state) != St.FLOAT and int(u.state) != St.AIRHURT:
		return
	u.state = St.AIRHURT
	u._start_action("AirHurt", St.AIRHURT)
	if bool(u._arc_active):
		u._arc_freeze_t = 0.2

func float_up(float_height: float, cancel_skill: bool) -> void:
	if int(u.state) == St.SATTACK and not cancel_skill:
		return
	if int(u.state) in [St.JUMP, St.FLOAT, St.O2ATTACK, St.OATTACK, St.AIRHURT, St.DEAD]:
		return
	if bool(u.is_sticking) or bool(u.catch_one) or bool(u.is_armored):
		return
	if BattleOverrides.hurt_immune(u):
		return
	u.state = St.FLOAT
	u.origin_y = u.global_position.y
	var offset := 0.0
	var dur := 0.3
	var h := 16.0
	if float_height == 64.0:
		offset = 64.0 if int(u.facing) < 0 else -64.0
		dur = 0.8
		h = 64.0
	elif float_height == 128.0:
		offset = 128.0 if int(u.facing) < 0 else -128.0
		dur = 1.0
		h = 64.0
	else:
		offset = 8.0 if int(u.facing) < 0 else -8.0
	u._arc_from = u.global_position
	u._arc_to = Vector2(clampf(u.global_position.x + offset, float(u.arena_min_x), float(u.arena_max_x)), u.global_position.y)
	u._arc_h = h
	u._arc_dur = dur
	u._arc_t = 0.0
	u._arc_kind = "float"
	u._arc_active = true
	u._start_action("Float", St.FLOAT)

func absorb(pos: Vector2, immediate: bool) -> void:
	if not bool(u.is_free()):
		return
	if bool(u.is_armored) or bool(u.is_sticking):
		return
	u.state = St.HURT
	var target := pos
	if not immediate:
		var dir: Vector2 = u.global_position - pos
		target = u.global_position
		target.x = u.global_position.x - 16.0 if dir.x > 0.0 else u.global_position.x + 16.0
		target.y = u.global_position.y - 8.0 if dir.y > 0.0 else u.global_position.y + 8.0
	var prev_tw: Tween = u._absorb_tw
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()
	var tw: Tween = u.create_tween()
	u._absorb_tw = tw
	tw.tween_property(u, "global_position", target, 0.2)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(u) or bool(u.is_dead):
			return
		if int(u.state) != St.HURT or float(u._hold_t) > 0.0 or bool(u.is_sticking) or bool(u.catch_one):
			return
		u.state = St.IDLE
		u._play_loop(str(u.idle_action)))

func knockdown() -> void:
	if int(u.state) == St.KNOCKDOWN or int(u.state) == St.DEAD:
		return
	u.state = St.KNOCKDOWN
	if u.actions.has("KnockDown"):
		u._start_action(str(u.knock_action), St.KNOCKDOWN)
	else:
		u.state = St.IDLE
		u._play_loop(str(u.idle_action))

func die() -> void:
	if bool(u.is_dead):
		u._is_suicide = false
		return
	var suicide: bool = bool(u._is_suicide)
	u._is_suicide = false
	u._suicide_reborn = suicide
	var was_air: bool = int(u.state) == St.FLOAT or int(u.state) == St.AIRHURT
	u.is_dead = true
	u.state = St.DEAD
	u.is_sticking = false
	u.catch_one = false
	u.hit_one = false
	u.is_invincible = false
	u.origin_y = 0.0
	u._hold_t = 0.0
	release_sticking_victims()
	clear_deheal()
	if float(u._mc_left) > 0.0:
		release_mind_control()
	u.resume_action()
	if str(u.role) == "Hero" or str(u.role) == "Clone":
		u._cleanup_monsters()
	BattleOverrides.on_death(u)
	if int(u.hearts) < 1:
		u.hearts = int(u.hearts) + 1
	var slayer: Node2D = _valid_node(u.slayer)
	if not suicide:
		u.dead_num = int(u.dead_num) + 1
		if slayer != null and not bool(slayer.is_dead) and slayer != u:
			var killer: Node2D = _valid_node(u._kill_owner(slayer))
			if str(u.role) == "Hero" and killer != null and str(killer.role) != "Frog":
				killer.kill_num = int(killer.kill_num) + 1
			if str(u.role) == "Frog":
				slayer.frog_num = int(slayer.frog_num) + 1
			award_kill_xp(killer)
		award_kill_coin()
		if slayer != null:
			BattleOverrides.on_kill(u, slayer)
	u.set_hp(0)
	if str(u.role) == "Clone" and not was_air:
		u._spawn_effect("smk")
		u.died.emit(u)
		u.queue_free()
		return
	if u.actions.has("Dead") and not BattleOverrides.skip_dead_action(str(u.unit_name)):
		u._start_action("Dead", St.DEAD)
	else:
		u._finish_dead()
	u.died.emit(u)

func award_kill_coin() -> void:
	var slayer: Node2D = _valid_node(u.slayer)
	if slayer == null or slayer == u or bool(slayer.is_dead):
		return
	var killer: Node2D = _valid_node(u._kill_owner(slayer))
	if killer == null:
		return
	var hardcore: bool = bool(u._is_hardcore_game())
	var display := 0
	var my_max_hp: int = int(u.max_hp)
	match str(u.role):
		"Frog":
			var frog_amt := 30 if my_max_hp == 10000 else (20 if my_max_hp == 5000 else 10)
			killer.coin = int(killer.coin) + frog_amt
			if bool(killer.is_player):
				display = frog_amt
		"Tower":
			var tower_amt := (1000 if my_max_hp > 40000 else 500) if hardcore else 300
			var tower_team := (850 if my_max_hp > 40000 else 350) if hardcore else 150
			killer.coin = int(killer.coin) + tower_amt
			if bool(killer.is_player):
				display = tower_amt
			for h in same_group_heroes(killer):
				h.coin = int(h.coin) + tower_team
				if bool(h.is_player):
					display = tower_team
		"Hero":
			var guardian: bool = bool(u.is_guardian())
			var lv: int = int(u.level)
			var hero_amt := 1000 if guardian else ((50 + (lv - 1) * 10) if hardcore else 50)
			var hero_team := 850 if guardian else ((25 + (lv - 1) * 10) if hardcore else 25)
			killer.coin = int(killer.coin) + hero_amt
			if bool(killer.is_player):
				display = hero_amt
			for h in same_group_heroes(killer):
				h.coin = int(h.coin) + hero_team
				if bool(h.is_player):
					display = hero_team
	if display > 0:
		spawn_coin_display(display)

func spawn_coin_display(amount: int) -> void:
	var battle := BattleContext.battle()
	if battle != null and battle.has_method("spawn_coin_display"):
		battle.spawn_coin_display(u.global_position + Vector2(0, -float(u.body_h) * 0.5), amount)

func award_kill_xp(killer: Node2D) -> void:
	if killer == null or str(killer.role) != "Hero" or bool(killer.is_dead):
		return
	var bonus: bool = str(killer.unit_name) in ["Naruto", "SageNaruto"]
	match str(u.role):
		"Frog":
			grant_xp(killer, 12 if bonus else 10)
		"Tower":
			grant_xp(killer, 625 if bonus else 500)
			for h in same_group_heroes(killer):
				grant_xp(h, 250)
		"Hero":
			grant_xp(killer, 125 if bonus else 100)
			for h in same_group_heroes(killer):
				grant_xp(h, 25)

func grant_xp(hero: Node2D, value: int) -> void:
	if hero == null or bool(hero.is_dead) or int(hero.level) >= MAX_LEVEL:
		return
	hero.add_experience(value)

func same_group_heroes(killer: Node2D) -> Array:
	var out: Array = []
	for node in u.get_tree().get_nodes_in_group("characters"):
		var h := node as Node2D
		if h == null or h == killer or bool(h.is_dead) or str(h.role) != "Hero" or int(h.team) != int(killer.team):
			continue
		out.append(h)
	return out

func apply_buff(buff_value: int) -> void:
	var atk_dict: Dictionary = u._cur_atk
	var atype: String = str(atk_dict.type)
	if atype == "hBuff":
		u._buff_hp = buff_value
		u._buff_hp_t = 15.0 if str(u.unit_name) == "Tsunade" else 10.0
		attach_buff_aura("hBuff")
	elif atype in ["sBuff", "rsBuff", "hsBuff", "dcBuff"]:
		u._buff_skill_up = buff_value
		u.skills[1].value = int(u.skills[1].value) + buff_value
		u.skills[2].value = int(u.skills[2].value) + buff_value
		u.skills[3].value = int(u.skills[3].value) + buff_value
		u._buff_skill_t = maxf(0.1, float(atk_dict.ry))
		attach_buff_aura(atype)
		if atype == "hsBuff":
			BattleOverrides._reveal_invisible(u)
			if str(u.unit_name) == "Neji":
				u.is_armored = true
	elif atype == "stBuff":
		u._cloak(maxf(0.1, float(atk_dict.ry)))
	elif atype in ["cBuff", "tBuff"]:
		u._skill_change_buff = buff_value
		var aura: String = BattleOverrides.buff_aura(str(u.unit_name))
		if aura == "" and atype == "tBuff":
			aura = "tBuff"
		attach_buff_aura(aura)
		var special: Dictionary = BattleOverrides.change_action_special(u, buff_value)
		if special.is_empty():
			if BattleOverrides.change_action_persists(str(u.unit_name), buff_value):
				u._ca_timer = 0.0
			else:
				u._ca_timer = 0.0 if bool(u.is_guardian()) else maxf(0.1, float(atk_dict.ry))
			u.change_action()
		elif bool(special.get("auto_resume", true)):
			u._ca_timer = maxf(0.1, float(atk_dict.ry))
	elif atype in ["GroupHeal", "GroupBuff"]:
		u._heal_buff_value = int(u._heal_buff_value) + buff_value
		u._buff_start_time = 10.0
		u._heal_buff_t = 0.0
	elif atype == "gBuff":
		u._skill_change_buff = buff_value
		u.change_action2()

func attach_buff_aura(aura_name: String) -> void:
	remove_buff_aura()
	var spec := EffectDefs.resolve(aura_name)
	if spec.is_empty():
		return
	var sf := SpriteFrames.new()
	sf.add_animation("fx")
	sf.set_animation_speed("fx", float(spec.get("fps", 10)))
	sf.set_animation_loop("fx", true)
	var atlas := str(spec.get("atlas", EffectDefs.ATLAS))
	var root := str(spec.get("root", ""))
	for i in range(1, int(spec.get("count", 1)) + 1):
		var tex := UiAtlas.texture(atlas, "%s%02d" % [root, i])
		if tex != null:
			sf.add_frame("fx", tex)
	if sf.get_frame_count("fx") == 0:
		return
	var aura := AnimatedSprite2D.new()
	aura.name = "BuffAura"
	aura.sprite_frames = sf
	aura.centered = false
	var aura_k: float = HdAssets.atlas_scale(atlas)
	aura.scale = Vector2.ONE / aura_k
	aura.texture_filter = HdAssets.desired_filter(u.get_node_or_null("/root/GraphicsManager"), true)
	aura.z_index = 1
	aura.position = Vector2(0.0, float(spec.get("offset_y", 0.0)))
	u.add_child(aura)
	aura.add_to_group("vfx")
	aura.frame_changed.connect(sync_buff_aura_offset)
	aura.animation_changed.connect(sync_buff_aura_offset)
	aura.play("fx")
	u._buff_aura = aura
	sync_buff_aura_offset()

func sync_buff_aura_offset() -> void:
	var aura: AnimatedSprite2D = u._buff_aura as AnimatedSprite2D if is_instance_valid(u._buff_aura) else null
	if aura == null:
		return
	var tex: Texture2D = aura.sprite_frames.get_frame_texture("fx", aura.frame)
	if tex != null:
		aura.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())

func remove_buff_aura() -> void:
	var aura: AnimatedSprite2D = u._buff_aura as AnimatedSprite2D if is_instance_valid(u._buff_aura) else null
	if aura != null:
		if aura.get_parent() == u:
			u.remove_child(aura)
		aura.queue_free()
	u._buff_aura = null

func apply_deheal(attacker: Node2D) -> void:
	if int(u._deheal_value) <= 0:
		u._deheal_value = 1000
		u._deheal_ticks = 0
		u._deheal_tick = 0.0
		u._deheal_slayer = attacker
		attach_deheal_fx()
	else:
		u._deheal_value = int(u._deheal_value) + 1000

func clear_deheal() -> void:
	u._deheal_value = 0
	u._deheal_ticks = 0
	u._deheal_tick = 0.0
	u._deheal_slayer = null
	remove_deheal_fx()

func tick_deheal(delta: float) -> void:
	if int(u._deheal_value) <= 0:
		return
	if bool(u.is_dead):
		clear_deheal()
		return
	u._deheal_tick = float(u._deheal_tick) + delta
	if float(u._deheal_tick) < 1.0:
		return
	u._deheal_tick = float(u._deheal_tick) - 1.0
	u._deheal_ticks = int(u._deheal_ticks) + 1
	var ds: Node2D = _valid_node(u._deheal_slayer)
	if ds != null:
		apply_damage(ds, int(u._deheal_value), "c_hit")
	if bool(u.is_dead) or int(u._deheal_ticks) >= 10:
		clear_deheal()

func attach_deheal_fx() -> void:
	remove_deheal_fx()
	var spec := EffectDefs.resolve("dhBuff")
	if spec.is_empty():
		return
	var sf := SpriteFrames.new()
	sf.add_animation("fx")
	sf.set_animation_speed("fx", float(spec.get("fps", 10)))
	sf.set_animation_loop("fx", true)
	var atlas := str(spec.get("atlas", EffectDefs.ATLAS))
	var root := str(spec.get("root", ""))
	for i in range(1, int(spec.get("count", 1)) + 1):
		var tex := UiAtlas.texture(atlas, "%s%02d" % [root, i])
		if tex != null:
			sf.add_frame("fx", tex)
	if sf.get_frame_count("fx") == 0:
		return
	var fx := Node2D.new()
	fx.name = "DehealFx"
	fx.z_index = 1
	u.add_child(fx)
	fx.add_to_group("vfx")
	u._deheal_fx = fx
	var dh_k: float = HdAssets.atlas_scale(atlas)
	var dh_filter: CanvasItem.TextureFilter = HdAssets.desired_filter(u.get_node_or_null("/root/GraphicsManager"), true)
	for off in spec.get("sprite_offsets", []):
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = sf
		spr.centered = false
		spr.scale = Vector2.ONE / dh_k
		spr.texture_filter = dh_filter
		spr.position = Vector2(float(off[0]), float(off[1]))
		fx.add_child(spr)
		spr.frame_changed.connect(sync_deheal_sprite.bind(spr))
		spr.animation_changed.connect(sync_deheal_sprite.bind(spr))
		spr.play("fx")
		sync_deheal_sprite(spr)

func sync_deheal_sprite(spr: AnimatedSprite2D) -> void:
	if spr == null or not is_instance_valid(spr) or spr.sprite_frames == null:
		return
	var tex: Texture2D = spr.sprite_frames.get_frame_texture("fx", spr.frame)
	if tex != null:
		spr.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())

func remove_deheal_fx() -> void:
	var fx: Node2D = _valid_node(u._deheal_fx)
	if fx != null:
		if fx.get_parent() == u:
			u.remove_child(fx)
		fx.queue_free()
	u._deheal_fx = null

func apply_pull(delta: float) -> void:
	var pr: float = float(u._pull_radius)
	var ps: float = float(u._pull_speed)
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if str(c.role) in ["Tower", "Bullet", "Trap"]:
			continue
		if bool(c.is_invincible) or not bool(c.is_shown):
			continue
		var sp: Vector2 = u.global_position - c.global_position
		var d: float = sp.length()
		if d <= 1.0 or d > pr:
			continue
		var step: float = minf(ps * delta, d)
		c.global_position = Vector2(
			clampf(c.global_position.x + sp.x / d * step, float(c.arena_min_x), float(c.arena_max_x)),
			clampf(c.global_position.y + sp.y / d * step, float(c.arena_min_y), float(c.arena_max_y)))

func heal_buff_tick() -> void:
	var val: int = int(u._heal_buff_value)
	if val <= 0 or bool(u.is_dead):
		return
	if str(u.unit_name) == "Chiyo":
		for node in u.get_tree().get_nodes_in_group("characters"):
			var h := node as Node2D
			if h == null or h == u or bool(h.is_dead) or int(h.team) != int(u.team):
				continue
			if str(h.role) != "Hero" and str(h.role) != "Clone":
				continue
			if absf(h.global_position.x - u.global_position.x) > ATTACK_RANGE:
				continue
			h._increase_ckr(val)
			h._spawn_effect("Hupo")
	elif str(u.unit_name) == "Karin":
		for node in u.get_tree().get_nodes_in_group("characters"):
			var h := node as Node2D
			if h == null or bool(h.is_dead) or int(h.team) != int(u.team):
				continue
			if str(h.role) != "Hero" and str(h.role) != "Clone":
				continue
			if absf(h.global_position.x - u.global_position.x) > 128.0 + hit_width() * 0.5:
				continue
			if absf(h.global_position.y - u.global_position.y) > 128.0:
				continue
			h._heal(val)
			if bool(h.is_shown):
				h._spawn_effect("Kagura")
	else:
		u._heal(val)

func process_projectile(delta: float) -> void:
	u._bullet_life = float(u._bullet_life) - delta
	if float(u._bullet_life) <= 0.0:
		die()
		return
	if bool(u._is_marker):
		return
	u.global_position.x += float(u._bullet_speed) * (1.0 if int(u.facing) > 0 else -1.0) * delta
	if u.global_position.x < float(u.arena_min_x) - 64.0 or u.global_position.x > float(u.arena_max_x) + 64.0:
		die()
		return
	if float(u._bullet_arm_t) > 0.0:
		u._bullet_arm_t = float(u._bullet_arm_t) - delta
		return
	if str(u.role) == "Bullet":
		drive_bullet_nattack(delta)
		return
	if float(u._bullet_tick_interval) > 0.0:
		if float(u._bullet_tick_t) > 0.0:
			u._bullet_tick_t = float(u._bullet_tick_t) - delta
			return
		u._bullet_tick_t = float(u._bullet_tick_interval)
		for node in u.get_tree().get_nodes_in_group("characters"):
			var f := node as Node2D
			if f == null or f == u or bool(f.is_dead) or int(f.team) == int(u.team):
				continue
			if str(f.role) == "Bullet" or str(f.role) == "Trap":
				continue
			var fbox: float = 24.0 + float(f.body_w) * 0.5
			if absf(f.global_position.x - u.global_position.x) <= fbox \
					and absf(f.global_position.y - u.global_position.y) <= float(f.body_h):
				f.apply_damage(u)
		return
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if str(c.role) == "Bullet" or str(c.role) == "Trap":
			continue
		var box: float = 24.0 + float(c.body_w) * 0.5
		if absf(c.global_position.x - u.global_position.x) <= box and absf(c.global_position.y - u.global_position.y) <= float(c.body_h):
			if u._bullet_hit_list.has(c):
				continue
			u._bullet_hit_list[c] = true
			c.receive_bullet(u)
			if bool(u._bullet_hit_once):
				die()
				return
			if bool(u._bullet_dealloc_on_hero) and str(c.role) == "Hero" and not bool(c.is_guardian()):
				die()
				return

func arm_bullet_nattack() -> void:
	u._play_loop("nAttack")
	u._bullet_hit_tl = u._build_timeline(u.actions.get("nAttack", {}))
	u._bullet_hit_ti = 0
	u._bullet_hit_frame_t = 0.0
	u._bullet_hit_wait_t = 0.0

func drive_bullet_nattack(delta: float) -> void:
	if u._bullet_hit_tl.is_empty():
		return
	var fps := 10.0
	var spr: AnimatedSprite2D = u.sprite
	if spr != null and spr.sprite_frames != null \
			and spr.sprite_frames.has_animation("nAttack"):
		var sf_speed: float = spr.sprite_frames.get_animation_speed("nAttack")
		if sf_speed > 0.0:
			fps = sf_speed
	var frame_time: float = 1.0 / maxf(fps, 0.001)
	if float(u._bullet_hit_wait_t) > 0.0:
		u._bullet_hit_wait_t = float(u._bullet_hit_wait_t) - delta
		if float(u._bullet_hit_wait_t) > 0.0:
			return
		delta = -float(u._bullet_hit_wait_t)
		u._bullet_hit_wait_t = 0.0
		u._bullet_hit_ti = int(u._bullet_hit_ti) + 1
	u._bullet_hit_frame_t = float(u._bullet_hit_frame_t) + delta
	var guard := 0
	while true:
		guard += 1
		if guard > 8192:
			return
		if int(u._bullet_hit_ti) >= u._bullet_hit_tl.size():
			u._bullet_hit_ti = 0
		var item: Dictionary = u._bullet_hit_tl[int(u._bullet_hit_ti)]
		if item.t == "frame":
			if float(u._bullet_hit_frame_t) < frame_time:
				return
			u._bullet_hit_frame_t = float(u._bullet_hit_frame_t) - frame_time
			u._bullet_hit_ti = int(u._bullet_hit_ti) + 1
			continue
		if item.type == "setAttackBox":
			var force_hit: String = str(u.mon_force_hit)
			bullet_broadcast(str(item.value) if force_hit == "" else force_hit)
		else:
			var wait: float = float(u._dispatch_event(str(item.type), str(item.value)))
			if wait > 0.0:
				if wait > float(u._bullet_hit_frame_t):
					u._bullet_hit_wait_t = wait - float(u._bullet_hit_frame_t)
					u._bullet_hit_frame_t = 0.0
					return
				u._bullet_hit_frame_t = float(u._bullet_hit_frame_t) - wait
		u._bullet_hit_ti = int(u._bullet_hit_ti) + 1
		if bool(u.is_dead):
			return

func bullet_broadcast(hit_type: String) -> void:
	u._cur_hit = hit_type
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if str(c.role) == "Bullet" or str(c.role) == "Trap":
			continue
		var box: float = 24.0 + float(c.body_w) * 0.5
		if absf(c.global_position.x - u.global_position.x) <= box \
				and absf(c.global_position.y - u.global_position.y) <= float(c.body_h):
			c.receive_bullet(u)
			if bool(u.is_dead):
				return
			if bool(u._bullet_hit_once):
				die()
				return
			if bool(u._bullet_dealloc_on_hero) and str(c.role) == "Hero" and not bool(c.is_guardian()):
				die()
				return
