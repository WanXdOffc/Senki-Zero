class_name UnitAI
extends RefCounted

const ATTACK_RANGE := 288.0
const TILE := 32.0
const AI_TICK := 0.1
const AI_RETREAT_THRESHOLD := {
	"Chiyo": 5000, "Kakuzu": 5000, "Kankuro": 5000,
}
const MON_NO_WALK := ["Dogs", "Mine", "Traps", "Yominuma", "Tsukuyomi"]
const MON_STEP_ON := ["Rocket", "Spider", "ClayBird"]
const MON_TARGETS := {
	"Mouse": [["Hero", "Clone"]],
	"Spider": [["Hero", "Clone"], ["Tower"]],
	"ClayBird": [["Hero", "Clone"], ["Tower"]],
}
const MON_TARGETS_DEFAULT := [["Hero", "Clone"], ["Frog"]]

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

var u: Node2D

func _init(unit: Node2D) -> void:
	u = unit

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

func ai_throttled(delta: float) -> void:
	if str(u.role) == "Mon" and BattleOverrides.mon_ai(u, delta):
		return
	var tick_step: float = u._diff_float("ai_tick", AI_TICK) if str(u.role) == "Hero" else AI_TICK
	tick_step = maxf(0.02, tick_step)
	u._ai_t = float(u._ai_t) + delta
	if float(u._ai_t) < tick_step:
		return
	u._ai_t = minf(float(u._ai_t) - tick_step, tick_step)
	if str(u.role) == "Frog":
		handle_frog_ai(delta)
	else:
		handle_ai(delta)

func handle_ai(delta: float) -> void:
	if bool(u.is_dead) or not u.is_inside_tree():
		return
	if str(u.role) == "Mon":
		if not bool(u._is_move_free()):
			return
		mon_ai(delta)
		return
	if not bool(u._is_move_free()):
		return
	if BattleOverrides.summon_ai(u, delta):
		return
	if str(u.role) == "Clone" and BattleOverrides.clone_ai(u, delta):
		return
	tick_gear_ai(delta)
	perform_ai(delta)

func mon_ai(delta: float) -> void:
	u.main_target = null
	var groups: Array = MON_TARGETS.get(str(u.unit_name), MON_TARGETS_DEFAULT)
	for group in groups:
		u.main_target = mon_find_target(group)
		if u.main_target != null:
			break
	if u.main_target == null:
		if str(u.unit_name) in MON_STEP_ON:
			var step_dir := Vector2(1.0 if int(u.team) == 1 else -1.0, 0.0)
			face_towards(step_dir)
			u._move_towards(step_dir, delta)
			return
		if int(u.state) == St.WALK:
			u._play_loop(str(u.idle_action))
		return

	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null:
		u.main_target = null
		return
	var sp: Vector2 = tgt.global_position - u.global_position
	var tgt_oy: float = float(tgt.origin_y)
	var my_oy: float = float(u.origin_y)
	sp.y = (tgt_oy if tgt_oy != 0.0 else tgt.global_position.y) \
		- (my_oy if my_oy != 0.0 else u.global_position.y)

	if absf(sp.x) > 32.0 or absf(sp.y) > 16.0:
		if not (str(u.unit_name) in MON_NO_WALK):
			face_towards(sp)
			u._move_towards(sp.normalized(), delta)
		return

	face_towards(sp)
	u.start_attack(0)

func mon_find_target(role_list: Array) -> Node2D:
	var best: Node2D = null
	var best_d := 0.0
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if bool(c.is_invincible) or not bool(c.is_shown):
			continue
		if not (str(c.role) in role_list):
			continue
		var sp: Vector2 = c.global_position - u.global_position
		if absf(sp.x) >= ATTACK_RANGE:
			continue
		var d: float = sp.length()
		if best == null or d < best_d:
			best = c
			best_d = d
	return best

func can_cast_skill(idx: int) -> bool:
	return bool(u._can[idx]) and bool(u.has_enough_chakra(idx))

func ai_handle_low_chakra(delta: float) -> bool:
	if str(u.role) != "Hero" or bool(u.chakra_bypass()):
		return false
	var ratio: float = float(u.chakra) / maxf(1.0, float(u.max_chakra))
	if ratio >= 0.20:
		return false
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null or bool(tgt.is_dead):
		return false
	if bool(u._can_item) and int(u.coin) >= 50:
		var hp_ratio: float = float(u.hp) / maxf(1.0, float(u.max_hp))
		if hp_ratio < 0.85 or bool(u._diff_bool("ai_smart_kite", false)):
			u.use_item()
			return true
	var sp: Vector2 = distance_to_target()
	var can_any: bool = can_cast_skill(1) or can_cast_skill(2) or can_cast_skill(3)
	if bool(u._diff_bool("ai_smart_kite", false)) and not can_any:
		var hp_ratio: float = float(u.hp) / maxf(1.0, float(u.max_hp))
		if hp_ratio < 0.60 and absf(sp.x) > 110.0:
			if step_back2(delta):
				return true
	if absf(sp.x) > 36.0 or absf(sp.y) > 28.0:
		face_towards(sp)
		u._move_towards(sp.normalized(), delta)
		return true
	face_towards(sp)
	u.start_attack(0)
	return true

func perform_ai(delta: float) -> void:
	if bool(u.is_guardian()):
		BattleOverrides.guardian_perform(u, delta)
		return
	u.main_target = null
	find_enemy_2(["Hero", "Mon"])

	var hidan_mark: bool = str(u.unit_name) == "Hidan" and bool(u._has_mon("CircleMark"))

	if not hidan_mark and (need_back_to_tower_to_restore_hp(delta) or need_back_to_defend_tower(delta)):
		return

	var cur_tgt: Node2D = _valid_node(u.main_target)
	if cur_tgt == null and u.main_target != null:
		u.main_target = null
	if cur_tgt == null and not hidan_mark and not bool(u.is_player) and not bool(u.is_controlled):
		var directive: Dictionary = director_directive()
		if not directive.is_empty() and apply_director_move(directive, delta):
			return

	cur_tgt = _valid_node(u.main_target)
	if cur_tgt != null or hidan_mark:
		if bool(u._diff_bool("ai_dodge_ougi", false)) and ai_try_dodge_ougi(delta):
			return
		cur_tgt = _valid_node(u.main_target)
		if cur_tgt != null and bool(u._diff_bool("ai_combo_chain", false)) and ai_try_combo_chain():
			return
		if float(u._ai_hesitate_t) > 0.0:
			if bool(u.is_free()) and int(u.state) != St.IDLE:
				u._play_loop(str(u.idle_action))
			return
		var hesitate: float = u._diff_float("ai_hesitate_chance", 0.0)
		if hesitate > 0.0 and randf() < hesitate:
			u._ai_hesitate_t = randf_range(0.25, 0.55)
			if bool(u.is_free()) and int(u.state) != St.IDLE:
				u._play_loop(str(u.idle_action))
			return
		cur_tgt = _valid_node(u.main_target)
		if cur_tgt != null and bool(u._diff_bool("ai_smart_kite", false)) and ai_try_smart_kite(delta):
			return
		cur_tgt = _valid_node(u.main_target)
		if cur_tgt != null and ai_handle_low_chakra(delta):
			return
		cur_tgt = _valid_node(u.main_target)
		if cur_tgt != null and bool(u._diff_bool("ai_y_align", false)) and ai_try_y_align(delta):
			return
		var handled: int = BattleOverrides.hero_priority(u, distance_to_target(), delta)
		if handled == 1:
			return
		cur_tgt = _valid_node(u.main_target)
		if handled == 0 and cur_tgt != null and hero_priority(distance_to_target(), delta):
			return

	u.main_target = null
	if not find_enemy_2(["Frog"]):
		find_enemy_2(["Tower"])
	if BattleOverrides.hero_fallback(u, delta) == 1:
		return
	var fb_tgt: Node2D = _valid_node(u.main_target)
	if fb_tgt == null and u.main_target != null:
		u.main_target = null
	if fb_tgt != null:
		var sp: Vector2 = distance_to_target()
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			face_towards(sp)
			u._move_towards(sp.normalized(), delta)
			return
		if bool(u.is_free()):
			face_towards(sp)
			if can_cast_skill(2) and str(fb_tgt.role) == "Frog" and bool(u.is_base_danger):
				u.cast_skill(2)
			else:
				u.start_attack(0)
		return

	check_healing_state(delta)

func ai_try_dodge_ougi(delta: float) -> bool:
	var threat: Node2D = null
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or bool(c.is_dead) or int(c.team) == int(u.team) or str(c.role) != "Hero":
			continue
		var cst: int = int(c.state)
		if cst != St.OATTACK and cst != St.O2ATTACK:
			continue
		var c_dx: float = absf(c.global_position.x - u.global_position.x)
		var c_dy: float = absf(c.global_position.y - u.global_position.y)
		if c_dx <= 160.0 and c_dy <= 52.0:
			threat = c
			break
	if threat == null:
		return false
	var dx: float = absf(threat.global_position.x - u.global_position.x)
	if bool(u.can_gear06) and dx <= 112.0 and not bool(u.is_armored) and not bool(u.is_invincible):
		u.use_gear(6)
		return true
	if bool(u.can_gear00) and is_equal_approx(float(u.walk_speed), 224.0):
		u.use_gear(0)
	var y_min: float = float(u.arena_min_y) + 8.0
	var y_max: float = float(u.arena_max_y) - 8.0
	var room_down: float = y_max - u.global_position.y
	var room_up: float = u.global_position.y - y_min
	var dodge_y: float = 1.0 if room_down >= room_up else -1.0
	var dodge_x := 0.0
	if dx < 112.0:
		dodge_x = -1.0 if threat.global_position.x > u.global_position.x else 1.0
	u._move_towards(Vector2(dodge_x, dodge_y).normalized(), delta)
	return true

func ai_try_combo_chain() -> bool:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null or bool(tgt.is_dead) or str(tgt.role) != "Hero":
		return false
	var tst: int = int(tgt.state)
	if tst not in [St.HURT, St.KNOCKDOWN, St.FLOAT, St.AIRHURT]:
		return false
	var sp: Vector2 = distance_to_target()
	if absf(sp.x) > 136.0 or absf(sp.y) > 36.0:
		return false
	u._ai_hesitate_t = 0.0
	var tdef: int = int(tgt.defense)
	var can_ougi2: bool = bool(u._can_ougi2) and ougi2_game_enabled() \
		and not BattleOverrides.ougi2_is_auto(str(u.unit_name))
	if can_ougi2 and tdef < 5000 and not bool(tgt.is_armored) and not bool(tgt.is_sticking) \
			and BattleOverrides.ougi2_target_ok(u, tgt):
		face_towards(sp)
		u.cast_ougi(2)
		return true
	if can_cast_skill(2) and tdef < 5000 and absf(sp.x) <= 96.0:
		face_towards(sp)
		u.cast_skill(2)
		return true
	if int(u.level) >= 2 and can_cast_skill(1) and absf(sp.x) <= 96.0:
		face_towards(sp)
		u.cast_skill(1)
		return true
	if can_cast_skill(3) and tdef < 5000 and not bool(tgt.is_armored) and not bool(u.is_taunt):
		face_towards(sp)
		u.cast_skill(3)
		return true
	return false

func ai_try_smart_kite(delta: float) -> bool:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null or bool(tgt.is_dead) or str(tgt.role) != "Hero":
		return false
	if can_cast_skill(1) or can_cast_skill(2) or can_cast_skill(3):
		return false
	if bool(u.is_healing) or float(u.hp) / maxf(1.0, float(u.max_hp)) >= 0.45:
		return false
	var sp: Vector2 = distance_to_target()
	if absf(sp.x) < 160.0:
		if not step_back2(delta):
			var y_min: float = float(u.arena_min_y) + 8.0
			var y_max: float = float(u.arena_max_y) - 8.0
			var away_y: float = 1.0 if (y_max - u.global_position.y) >= (u.global_position.y - y_min) else -1.0
			if absf(sp.y) < 40.0:
				u._move_towards(Vector2(0.0, away_y), delta)
			elif bool(u.is_free()) and int(u.state) != St.IDLE:
				u._play_loop(str(u.idle_action))
		return true
	if bool(u.is_free()) and int(u.state) != St.IDLE:
		u._play_loop(str(u.idle_action))
	return true

func ai_try_y_align(delta: float) -> bool:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null or bool(tgt.is_dead):
		return false
	if not (can_cast_skill(1) or can_cast_skill(2) or can_cast_skill(3) or bool(u._can_ougi1) or bool(u._can_ougi2)):
		return false
	var sp: Vector2 = distance_to_target()
	if absf(sp.x) > 224.0 or absf(sp.y) <= 28.0:
		return false
	var target_y: float = clampf(u.global_position.y + sp.y, float(u.arena_min_y) + 4.0, float(u.arena_max_y) - 4.0)
	var dy: float = target_y - u.global_position.y
	if absf(dy) <= 6.0:
		return false
	var dir_x: float = signf(sp.x) * 0.4 if absf(sp.x) > 96.0 else 0.0
	face_towards(sp)
	u._move_towards(Vector2(dir_x, signf(dy)).normalized(), delta)
	return true

func director_directive() -> Dictionary:
	var b := BattleContext.battle()
	if b == null or not b.has_method("director_order_for"):
		return {}
	return b.director_order_for(u)

func apply_director_move(d: Dictionary, delta: float) -> bool:
	match str(d.get("mode", "")):
		"retreat":
			return director_hold_x(own_base_x(), delta)
		"defend":
			return director_hold_x(float(d.get("x", own_base_x())), delta)
		"clear_frogs":
			return director_clear_frogs(delta)
	return false

func director_hold_x(x: float, delta: float) -> bool:
	var dx: float = x - u.global_position.x
	if absf(dx) <= 24.0:
		if bool(u.is_free()) and int(u.state) != St.IDLE:
			u._play_loop(str(u.idle_action))
		return true
	var dir := Vector2(signf(dx), 0.0)
	face_towards(dir)
	u._move_towards(dir, delta)
	return true

func director_clear_frogs(delta: float) -> bool:
	var frog: Node2D = nearest_enemy_role(["Frog"], 100000.0)
	if frog == null:
		return false
	var sp: Vector2 = frog.global_position - u.global_position
	if absf(sp.x) > 40.0:
		face_towards(sp)
		u._move_towards(sp, delta)
		return true
	if bool(u.is_free()):
		face_towards(sp)
		u.start_attack(0)
	return true

func own_base_x() -> float:
	var b := BattleContext.battle()
	if b != null and b.has_method("base_guard_x"):
		return float(b.base_guard_x(int(u.team)))
	return 11.0 * TILE if int(u.team) == 1 else float(u.arena_max_x) + 32.0 - 11.0 * TILE

func hero_priority(sp: Vector2, delta: float) -> bool:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null:
		return false
	var tdef: int = int(tgt.defense)
	var t_armored: bool = bool(tgt.is_armored)
	var t_sticking: bool = bool(tgt.is_sticking)
	var can_ougi2: bool = bool(u._can_ougi2) and ougi2_game_enabled() \
		and not BattleOverrides.ougi2_is_auto(str(u.unit_name))

	if can_ougi2 and tdef < 5000 and not t_armored and not t_sticking \
			and BattleOverrides.ougi2_target_ok(u, tgt):
		face_towards(sp)
		u.cast_ougi(2)
		return true
	if can_cast_skill(2) and tdef < 5000:
		face_towards(sp)
		u.cast_skill(2)
		return true
	if bool(u._can_ougi1) and tdef < 5000:
		if absf(sp.x) > 48.0 or absf(sp.y) > 32.0:
			if bool(u.can_gear00):
				u.use_gear(0)
			u._move_towards(sp.normalized(), delta)
			return true
		face_towards(sp)
		u.cast_ougi(1)
		return true
	if int(u.enemy_combat_point) > int(u.friend_combat_point) \
			and absi(int(u.enemy_combat_point) - int(u.friend_combat_point)) > retreat_threshold() \
			and not bool(u.is_healing):
		if absf(sp.x) < 160.0:
			step_back2(delta)
		else:
			u._play_loop(str(u.idle_action))
		return true
	if int(u.level) >= 2 and can_cast_skill(1):
		face_towards(sp)
		u.cast_skill(1)
		return true
	if can_cast_skill(3) and tdef < 5000 and not t_armored and not t_sticking and not bool(u.is_taunt):
		if absf(sp.x) > 156.0 or absf(sp.y) > 32.0:
			if bool(u.can_gear00):
				u.use_gear(0)
			u._move_towards(sp.normalized(), delta)
			return true
		if absf(sp.x) < 32.0:
			step_back(delta)
			return true
		face_towards(sp)
		u.cast_skill(3)
		return true
	if absf(sp.x) < 128.0:
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			u._move_towards(sp.normalized(), delta)
			return true
		face_towards(sp)
		u.start_attack(0)
		return true
	return false

func retreat_threshold() -> int:
	return int(AI_RETREAT_THRESHOLD.get(str(u.unit_name), 3000))

func ougi2_game_enabled() -> bool:
	var b := BattleContext.battle()
	if b == null:
		return true
	var v: Variant = b.get("ougi2_enabled")
	return true if v == null else bool(v)

func distance_to_target() -> Vector2:
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null:
		return Vector2.ZERO
	var tp: Vector2 = tgt.global_position
	var oy: float = float(tgt.origin_y)
	if oy != 0.0:
		tp.y = oy
	return tp - u.global_position

func face_towards(sp: Vector2) -> void:
	if absf(sp.x) > 1.0:
		u._set_facing(1 if sp.x > 0.0 else -1)

func find_enemy_2(roles: Array, search_range := 0.0, from_master := false) -> bool:
	u.enemy_combat_point = 0
	u.friend_combat_point = 0
	var my_role: String = str(u.role)
	if my_role in roles and my_role != "Clone" and not bool(u.is_dead) and bool(u.is_shown) \
			and not bool(u.is_guardian()):
		u.friend_combat_point = int(u.friend_combat_point) + combat_point_contribution(u.s_atk_cp)
	var cur_distance := 0.0
	var find_some := false
	var map_w: float = float(u.arena_max_x) + 32.0
	var origin: Vector2 = u.global_position
	var master: Node2D = _valid_node(u.master_unit)
	if from_master and master != null and not bool(master.is_dead):
		origin = master.global_position
	var search: float = search_range if search_range > 0.0 else ATTACK_RANGE
	var focus_low: bool = bool(u._diff_bool("ai_focus_low_hp", false)) and roles.has("Hero")
	for node in u.get_tree().get_nodes_in_group("characters"):
		var target := node as Node2D
		if target == null or target == u or bool(target.is_dead) or not bool(target.is_shown):
			continue
		var trole: String = str(target.role)
		if not (trole in roles):
			continue
		if trole == "Clone" or trole == "Bullet" or trole == "Trap" or trole == "Kugutsu":
			continue
		var sp: Vector2 = target.global_position - origin
		var dist: float = sp.length()
		if absf(sp.x) >= search:
			continue
		if int(target.team) == int(u.team):
			if absf(sp.x) < TILE * 3.0 and not bool(target.is_guardian()):
				u.friend_combat_point = int(u.friend_combat_point) + int(target._combat_point_contribution(u.s_atk_cp))
		else:
			if not bool(target.is_guardian()):
				u.enemy_combat_point = int(u.enemy_combat_point) + int(target._combat_point_contribution(u.s_atk_cp))
			if not bool(target.is_invincible) \
					and target.global_position.x >= TILE * 3.0 \
					and target.global_position.x <= map_w - TILE * 3.0:
				var score: float = dist
				if focus_low:
					if trole == "Hero":
						var hp_ratio: float = float(target.hp) / maxf(1.0, float(target.max_hp))
						score = dist * (0.45 + 0.55 * hp_ratio)
					else:
						score = dist * 1.15
				if cur_distance == 0.0 or score < cur_distance:
					cur_distance = score
					u.main_target = target
					find_some = true
	return find_some

func combat_point_contribution(obs_cp: Dictionary) -> int:
	var base := 0
	if bool(u._can[1]):
		base += int(obs_cp[1])
	if bool(u._can[2]):
		base += int(obs_cp[2])
	if bool(u._can[3]):
		base += int(obs_cp[3])
	return base + int(u.hp) \
		+ int(float(u.ckr) / 15000.0) * int(u.s_atk_cp[4]) \
		+ int(float(u.ckr2) / 25000.0) * int(u.s_atk_cp[5])

func check_retri() -> bool:
	if bool(u._can_item) and int(u.coin) >= 50:
		var diff_cfg: Dictionary = u._diff_cfg
		if not diff_cfg.is_empty():
			var hp_ratio: float = float(u.hp) / maxf(1.0, float(u.max_hp))
			if not bool(u.is_healing) and hp_ratio < float(u._diff_float("ramen_hp_ratio", 0.35)):
				u.use_item()
		elif is_hardcore_game():
			if int(u.battle_condition) >= 0:
				if not bool(u.is_healing):
					if int(u.max_hp) - int(u.hp) >= 3000 + int(u.gear_recover_value) and u.gear_array.size() > 1:
						u.use_item()
					elif int(u.hp) < 5000 and u.gear_array.size() > 0:
						u.use_item()
					elif int(u.hp) < 1500:
						u.use_item()
			else:
				if int(u.max_hp) - int(u.hp) >= 3000 + int(u.gear_recover_value) and not bool(u.is_healing) and u.gear_array.size() > 0:
					u.use_item()
				elif int(u.hp) < 3000:
					u.use_item()
		else:
			if int(u.hp) < 1500 and int(u.team) == 1:
				u.use_item()
			if int(u.hp) < 500 and int(u.team) == 2:
				u.use_item()

	if int(u.battle_condition) >= 0:
		var gate: float = u._push_gate_x()
		if int(u.team) == 1 and u.global_position.x >= gate:
			return false
		if int(u.team) == 2 and u.global_position.x <= gate:
			return false

	return int(u.hp) < 1500

func is_hardcore_game() -> bool:
	var b := BattleContext.battle()
	if b == null:
		return false
	var v: Variant = b.get("hardcore")
	return false if v == null else bool(v)

func cheats() -> int:
	var b := BattleContext.battle()
	if b == null:
		return 0
	var v: Variant = b.get("cheats")
	return 0 if v == null else int(v)

func check_base() -> bool:
	for node in u.get_tree().get_nodes_in_group("characters"):
		var target := node as Node2D
		if target == null or bool(target.is_dead) or int(target.team) == int(u.team):
			continue
		if str(target.role) not in ["Hero", "Clone", "Frog"]:
			continue
		var line: float = u._own_base_line()
		if (int(u.team) == 1 and target.global_position.x <= line) \
				or (int(u.team) == 2 and target.global_position.x >= line):
			u.main_target = target
			return true
	return false

func need_back_to_tower_to_restore_hp(delta: float) -> bool:
	if not check_retri():
		return false
	if _valid_node(u.main_target) != null:
		if step_back2(delta):
			if bool(u.can_gear00) and not bool(u.is_armored):
				u.use_gear(0)
			return true
	else:
		if bool(u.can_gear00):
			u.use_gear(0)
		if step_back(delta):
			return true
	return false

func need_back_to_defend_tower(delta: float) -> bool:
	if not (bool(u.is_base_danger) and check_base()):
		return false
	var need_back := false
	var line: float = u._own_base_line()
	if int(u.team) == 2:
		need_back = u.global_position.x < line
	else:
		need_back = u.global_position.x > line
	if need_back:
		if bool(u.can_gear00):
			u.use_gear(0)
		if step_back2(delta):
			return true
	return false

func step_back(delta: float) -> bool:
	var dir := Vector2(-1.0 if int(u.team) == 1 else 1.0, 0.0)
	if int(u.team) == 1:
		if u.global_position.x < TILE * 2.0:
			return false
	else:
		if u.global_position.x > float(u.arena_max_x) + 32.0 - TILE * 2.0:
			return false
	u._move_towards(dir, delta)
	return true

func step_back2(delta: float) -> bool:
	if int(u.team) == 1:
		if u.global_position.x < TILE * 2.0:
			return false
	else:
		if u.global_position.x > float(u.arena_max_x) + 32.0 - TILE * 2.0:
			return false

	var y_top: float = float(u.arena_min_y) + TILE * 0.5
	var y_bottom: float = float(u.arena_max_y)
	var back_y: float = float(u._back_y)
	var dir_y: float = float(u._dir_y)
	if back_y == 0.0:
		if randf() > 0.5:
			dir_y = 1.0 if u.global_position.y + 96.0 < y_bottom else -1.0
		else:
			dir_y = -1.0 if u.global_position.y - 96.0 > y_top else 1.0
		back_y = u.global_position.y + dir_y * 96.0
	else:
		var reached: bool = (dir_y == 1.0 and u.global_position.y >= back_y) \
			or (dir_y == -1.0 and u.global_position.y <= back_y)
		if reached:
			dir_y = -dir_y
			back_y = u.global_position.y + dir_y * 96.0
	u._dir_y = dir_y
	u._back_y = clampf(back_y, y_top, y_bottom)

	var dir := Vector2(-1.0 if int(u.team) == 1 else 1.0, dir_y)
	u._move_towards(dir, delta)
	return true

func check_healing_state(delta: float) -> void:
	if bool(u.is_healing) and float(u.hp) / maxf(1.0, float(u.max_hp)) < 1.0:
		if bool(u.is_free()):
			u._play_loop(str(u.idle_action))
		return
	if bool(u.can_gear00) and not bool(u.is_armored):
		u.use_gear(0)
	u._move_towards(Vector2(1.0 if int(u.team) == 1 else -1.0, 0.0), delta)

func tick_gear_ai(delta: float) -> void:
	u._gear_ai_t = float(u._gear_ai_t) - delta
	if float(u._gear_ai_t) <= 0.0:
		u._gear_ai_t = 4.0
		if bool(u._diff_bool("instant_buy_gear", false)):
			try_instant_buy_gear()
		else:
			var prefs: Array = BattleOverrides.gear_prefs(str(u.unit_name))
			u.try_buy_gear(int(prefs[0]), int(prefs[1]), int(prefs[2]))
	u.try_use_gear6()
	if bool(u.is_free()):
		if bool(u.can_gear00) and randf() < 0.01:
			u.use_gear(0)
		elif bool(u.can_gear03) and randf() < 0.01:
			u.use_gear(3)

func try_instant_buy_gear() -> void:
	if not bool(u._diff_bool("instant_buy_gear", false)) or not bool(u.gear_enabled):
		return
	var max_gear: int = int(u._diff_int("max_ai_gear", 3))
	var prefs: Array = BattleOverrides.gear_prefs(str(u.unit_name)).duplicate()
	if not prefs.has(6):
		prefs.insert(0, 6)
	if not prefs.has(5):
		prefs.append(5)
	for g in prefs:
		if u.gear_array.size() >= max_gear or int(u.coin) < 500:
			break
		var gear_id := int(g)
		if not (gear_id in u.gear_array):
			u.set_gear(gear_id)

func find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if str(c.role) == "Bullet" or str(c.role) == "Trap":
			continue
		var d: float = u.global_position.distance_squared_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best

func handle_frog_ai(delta: float) -> void:
	if bool(u.is_dead) or not bool(u._is_move_free()):
		return
	var tgt: Node2D = _valid_node(u.main_target)
	if tgt == null or bool(tgt.is_dead):
		tgt = find_frog_target()
		u.main_target = tgt
	if tgt != null and not bool(tgt.is_dead):
		var sp0: Vector2 = tgt.global_position - u.global_position
		var trole: String = str(tgt.role)
		if absf(sp0.x) > 64.0 and trole != "Frog" and trole != "Tower":
			tgt = null
			u.main_target = null

	if tgt != null and not bool(tgt.is_dead):
		var sp: Vector2 = tgt.global_position - u.global_position
		if absf(sp.x) > 1.0:
			u._set_facing(1 if sp.x > 0.0 else -1)
		if absf(sp.x) > 40.0 or absf(sp.y) > 10.0:
			u._move_towards(sp, delta)
		elif int(u.state) != St.NATTACK:
			u.start_attack(0)
		return

	var dir_x := 1.0 if int(u.team) == 1 else -1.0
	var dy: float = float(u.main_pos_y) - u.global_position.y
	var dir := Vector2(dir_x, 0.0)
	if absf(dy) > 8.0:
		dir = Vector2(dir_x, signf(dy)).normalized()
	if int(u.state) != St.WALK:
		u._play_loop(str(u.walk_action))
	u._move_towards(dir, delta)

func find_frog_target() -> Node2D:
	var frog: Node2D = nearest_enemy_role(["Frog"], GameData.ATTACK_RANGE)
	if frog != null:
		return frog
	var hero: Node2D = nearest_enemy_role(["Hero", "Clone"], 64.0)
	if hero != null:
		return hero
	return nearest_enemy_role(["Tower"], GameData.ATTACK_RANGE)

func nearest_enemy_role(role_list: Array, max_dist_x: float) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in u.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == u or bool(c.is_dead) or int(c.team) == int(u.team):
			continue
		if not (str(c.role) in role_list):
			continue
		var sp: Vector2 = c.global_position - u.global_position
		if absf(sp.x) > max_dist_x:
			continue
		var d: float = sp.length()
		if d <= best_d:
			best_d = d
			best = c
	return best

func ai_nattack_unreachable() -> bool:
	if bool(u.is_player) or not bool(u.ai_enabled):
		return false
	if bool(u._nattack_detonates()):
		return false
	var tgt_ref: Variant = u.main_target
	if tgt_ref == null:
		return false
	if not is_instance_valid(tgt_ref):
		u.main_target = null
		return true
	var tgt: Node2D = tgt_ref as Node2D
	if tgt == null or bool(tgt.is_dead):
		return true
	var sp: Vector2 = distance_to_target()
	var a: Dictionary = u.n_attack
	var reach_x: float = float(a.rx) + (float(u._hit_width()) + float(tgt._hit_width())) * 0.5
	if str(a.type) == "aAttack":
		if absf(sp.x) > reach_x:
			return true
	else:
		if int(u.facing) > 0 and sp.x <= 0.0:
			return true
		if int(u.facing) < 0 and sp.x >= 0.0:
			return true
		if absf(sp.x) > reach_x:
			return true
	if str(tgt.role) == "Tower":
		return false
	return absf(sp.y) > float(a.ry)
