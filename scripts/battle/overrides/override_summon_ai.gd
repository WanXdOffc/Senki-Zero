class_name OverrideSummonAI
extends RefCounted

const ATTACK_RANGE := 288.0
const SPEED_SCALE := 0.375

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

static func mon_ai(owner: Node2D, delta: float) -> bool:
	if owner == null:
		return false
	match owner.unit_name:
		"Kage":
			_kage_ai(owner, delta)
			return true
		"BugTomado", "FutonSRK", "FutonSRK2":
			_seek_forward_ai(owner, delta)
			return true
	return false

static func _forward_detonate(owner: Node2D, delta: float) -> void:
	if owner == null or owner.is_dead:
		return
	if owner.state != St.NATTACK:
		owner.start_attack(0)
	var dir: float = 1.0 if int(owner.facing) > 0 else -1.0
	owner.global_position.x = clampf(
		owner.global_position.x + dir * owner.walk_speed * SPEED_SCALE * delta,
		owner.arena_min_x, owner.arena_max_x)

static func _seek_forward_ai(owner: Node2D, delta: float) -> void:
	if owner == null or owner.is_dead:
		return
	var target: Node2D = _valid_node(owner._mon_find_target(["Hero", "Clone"]))
	if target == null:
		target = owner._mon_find_target(["Frog"])
	if target == null:
		_forward_detonate(owner, delta)
		return
	if not owner._is_move_free():
		return
	var sp: Vector2 = target.global_position - owner.global_position
	sp.y = (target.origin_y if target.origin_y != 0.0 else target.global_position.y) \
		- (owner.origin_y if owner.origin_y != 0.0 else owner.global_position.y)
	if absf(sp.x) > 32.0 or absf(sp.y) > 16.0:
		owner._face_towards(sp)
		var next: Vector2 = owner.global_position + sp.normalized() * owner.walk_speed \
			* SPEED_SCALE * delta
		next.x = clampf(next.x, owner.arena_min_x, owner.arena_max_x)
		next.y = clampf(next.y, owner.arena_min_y, owner.arena_max_y)
		owner.global_position = next
		if owner._action != "nAttack" or not owner._looping:
			owner._play_loop("nAttack")
		return
	owner._face_towards(sp)
	owner.start_attack(0)

static func _kage_ai(owner: Node2D, _delta: float) -> void:
	if owner == null or owner.is_dead:
		return
	var target: Node2D = _kage_capture_target(owner)
	if target == null:
		return
	var caster: Node2D = _valid_node(owner.master_unit)
	if caster == null:
		caster = owner
	var tip: float = _kage_frame_width(owner)
	var hand_x: float = owner.global_position.x + (tip if owner.facing > 0 else -tip)
	var hand: Node2D = caster.spawn_mon_at("KageHand", Vector2(hand_x, owner.global_position.y))
	if hand == null:
		return
	hand._set_facing(owner.facing)
	hand.start_attack(0)
	owner._action = ""
	owner._timeline = []
	owner.ai_enabled = false
	hand.died.connect(func(_h: Node2D) -> void:
		if is_instance_valid(owner) and not owner.is_dead:
			owner._die())

static func _kage_frame_width(owner: Node2D) -> float:
	if owner.sprite != null and owner.sprite.sprite_frames != null \
			and owner.sprite.sprite_frames.has_animation(owner._action):
		var tex: Texture2D = owner.sprite.sprite_frames.get_frame_texture(owner._action, owner.sprite.frame)
		if tex != null:
			var sc: float = maxf(1.0, float(owner._hd_scale))
			return float(tex.get_width()) / sc
	return 51.0

static func _kage_capture_target(owner: Node2D) -> Node2D:
	var reach: float = _kage_frame_width(owner)
	var ahead: float = 1.0 if int(owner.facing) > 0 else -1.0
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var hero := node as Node2D
		if hero == null or hero == owner or hero.is_dead or hero.team == owner.team:
			continue
		if hero.role != "Hero" and hero.role != "Clone":
			continue
		if hero.is_invincible or hero.is_armored or not hero.is_shown:
			continue
		if hero.state == St.O2ATTACK:
			continue
		var distance_x: float = (hero.global_position.x - owner.global_position.x) * ahead - reach
		if absf(distance_x) >= 32.0:
			continue
		var hero_ground: float = hero.origin_y if hero.origin_y != 0.0 else hero.global_position.y
		if absf(owner.global_position.y - hero_ground) < 48.0:
			return hero
	return null


static func summon_ai(owner: Node2D, delta: float) -> bool:
	if owner == null:
		return false
	match owner.unit_name:
		"DogWall":
			if owner.is_free():
				owner.start_attack(0)
			return true
		"Akamaru":
			_akamaru_ai(owner, delta)
			return true
		"MaskRaiton", "MaskFuton", "MaskKaton":
			_mask_ai(owner, delta)
			return true
		"Karasu":
			_karasu_ai(owner, delta)
			return true
		"Sanshouuo":
			_sanshouuo_ai(owner, delta)
			return true
		"Saso":
			_saso_ai(owner, delta)
			return true
		"Parents":
			_parents_ai(owner, delta)
			return true
		"Slug":
			_slug_ai(owner, delta)
			return true
		"Centipede":
			_centipede_ai(owner, delta)
			return true
		"Kurama":
			_kurama_ai(owner, delta)
			return true
	return false

static func _live_master(owner: Node2D) -> Node2D:
	var m: Node2D = _valid_node(owner.master_unit)
	if m == null or not is_instance_valid(m) or m.is_dead:
		return null
	return m

static func _master_active(master: Node2D) -> bool:
	if master == null or not is_instance_valid(master):
		return false
	match master.state:
		St.WALK, St.NATTACK, \
		St.SATTACK, St.OATTACK:
			return true
	return false

static func _mask_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	var raiton: bool = str(owner.unit_name) == "MaskRaiton"
	if raiton:
		if not owner._find_enemy_2(["Frog"]):
			owner._find_enemy_2(["Hero", "Mon"])
	else:
		if not owner._find_enemy_2(["Hero", "Mon"]):
			owner._find_enemy_2(["Frog"])
	if owner.main_target == null:
		owner._find_enemy_2(["Tower"])

	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		var dir: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(dir, 0.0), delta)
		return

	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Tower":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return

	if absf(sp.x) > 96.0 or absf(sp.y) > 16.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if (absf(sp.x) > 48.0 or absf(sp.y) > 16.0) and not owner._can[1]:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if owner.is_free():
		owner._face_towards(sp)
		if owner._can[1] and tgt.defense < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)

static func _slug_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Frog"]):
		if not owner._find_enemy_2(["Tower"]):
			owner.main_target = null
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		var dir: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(dir, 0.0), delta)
		return
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	var small: int = int(0)
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and not mo.is_dead and mo.unit_name == "SmallSlug":
			small += 1
	if owner._can[1] and small < 3:
		owner.cast_skill(1)
	elif owner._can[2]:
		owner.cast_skill(2)
	else:
		owner.start_attack(0)

static func _centipede_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Frog"]):
		if not owner._find_enemy_2(["Tower"]):
			owner.main_target = null
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		var dir: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(dir, 0.0), delta)
		return
	var sp: Vector2 = tgt.global_position - owner.global_position
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	owner.start_attack(0)

static func _kurama_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Hero", "Mon"]):
		if not owner._find_enemy_2(["Frog"]):
			owner._find_enemy_2(["Tower"])
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		var dir: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(dir, 0.0), delta)
		return
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 156.0 or absf(sp.y) > 48.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	owner.start_attack(0)

static func _akamaru_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	var reach: float = ATTACK_RANGE - 32.0
	if not owner._find_enemy_2(["Hero", "Mon"], reach, true):
		if not owner._find_enemy_2(["Frog"], reach, true):
			owner._find_enemy_2(["Tower"], reach, true)
	var master: Node2D = _valid_node(owner.master_unit)
	var has_master: bool = master != null and is_instance_valid(master) and not bool(master.is_dead)
	if has_master:
		var md: Vector2 = master.global_position - owner.global_position
		if absf(md.x) > ATTACK_RANGE - 48.0:
			if owner.is_free():
				owner._face_towards(md)
				owner._move_towards(md.normalized(), delta)
			return
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		if has_master:
			var md2: Vector2 = master.global_position - owner.global_position
			if absf(md2.x) > ATTACK_RANGE - 64.0:
				owner._face_towards(md2)
				owner._move_towards(md2.normalized(), delta)
				return
		if owner.state == St.WALK:
			owner._play_loop(owner.idle_action)
		return
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 48.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	if tgt.role != "Frog" and has_master and master._can[2] and tgt.defense < 5000.0 \
			and (master.is_controlled or not master.is_player) and master.is_free():
		master.cast_skill(2)
	else:
		owner.start_attack(0)

static func _karasu_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	var reach: float = ATTACK_RANGE - 32.0
	if not owner._find_enemy_2(["Hero", "Mon"], reach, true):
		owner._find_enemy_2(["Frog"], reach, true)
	var master: Node2D = _live_master(owner)
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt != null:
		if master != null:
			var md: Vector2 = master.global_position - owner.global_position
			if absf(md.x) > ATTACK_RANGE - 48.0 and owner.is_free():
				owner._face_towards(md)
				owner._move_towards(md.normalized(), delta)
				return
		var sp: Vector2 = owner._distance_to_target()
		if tgt.role == "Frog":
			if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
				if owner.is_free():
					owner._face_towards(sp)
					owner._move_towards(sp.normalized(), delta)
			elif owner.is_free():
				owner._face_towards(sp)
				owner.start_attack(0)
			return
		if absf(sp.x) > 32.0 or absf(sp.y) > 16.0:
			if owner.is_free():
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
			return
		if not owner.is_free():
			return
		owner._face_towards(sp)
		if master != null and master.is_free() and master._can[2] and tgt.defense < 5000 \
				and (master.is_controlled or master.ai_enabled):
			master.cast_skill(2)
		else:
			owner.start_attack(0)
		return
	if master != null:
		var md2: Vector2 = master.global_position - owner.global_position
		if absf(md2.x) > ATTACK_RANGE - 64.0:
			if owner.is_free():
				owner._face_towards(md2)
				owner._move_towards(md2.normalized(), delta)
			return
	if _master_active(master):
		var fwd: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(fwd, 0.0), delta)
	elif owner.state in [St.WALK, St.NATTACK]:
		owner._play_loop(owner.idle_action)

static func _sanshouuo_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	var reach: float = ATTACK_RANGE - 32.0
	if not owner._find_enemy_2(["Hero", "Mon"], reach, true):
		owner._find_enemy_2(["Frog"], reach, true)
	var master: Node2D = _live_master(owner)
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt != null and master != null:
		var md: Vector2 = master.global_position - owner.global_position
		if absf(md.x) > ATTACK_RANGE - 64.0 and owner.is_free():
			owner._face_towards(md)
			owner._move_towards(md.normalized(), delta)
			return
	if tgt == null:
		if master != null:
			var md2: Vector2 = master.global_position - owner.global_position
			if absf(md2.x) > ATTACK_RANGE - 64.0:
				if owner.is_free():
					owner._face_towards(md2)
					owner._move_towards(md2.normalized(), delta)
				return
		if _master_active(master):
			var fwd: float = 1.0 if int(owner.team) == 1 else -1.0
			owner._move_towards(Vector2(fwd, 0.0), delta)
		elif owner.state in [St.WALK, St.NATTACK]:
			owner._play_loop(owner.idle_action)
		return
	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Frog":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			if owner.is_free():
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return
	var close := absf(sp.x) <= 96.0 and absf(sp.y) <= 32.0
	var mid: bool = (absf(sp.x) > 32.0 or absf(sp.y) > 32.0) and not bool(owner._can[1])
	if not close or mid:
		if owner.is_free():
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	if owner._can[1] and tgt.defense < 5000:
		owner.cast_skill(1)
	else:
		owner.start_attack(0)

static func _saso_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	var reach: float = ATTACK_RANGE - 32.0
	if not owner._find_enemy_2(["Hero", "Mon"], reach, true):
		owner._find_enemy_2(["Frog"], reach, true)
	var master: Node2D = _live_master(owner)
	if master != null:
		var md: Vector2 = master.global_position - owner.global_position
		if absf(md.x) > 64.0 and owner.is_free():
			owner._face_towards(md)
			owner._move_towards(md.normalized(), delta)
			return
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		if owner.state == St.WALK:
			owner._play_loop(owner.idle_action)
		return
	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Frog":
		if absf(sp.x) > 48.0 or absf(sp.y) > 16.0:
			if owner.is_free():
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return
	if absf(sp.x) > 48.0 or absf(sp.y) > 16.0:
		if owner.is_free():
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	if owner._can[1] and tgt.defense < 5000:
		owner.cast_skill(1)
	else:
		owner.start_attack(0)

static func _parents_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Hero", "Mon"], ATTACK_RANGE - 32.0, true):
		if not owner._find_enemy_2(["Frog"], 48.0, true):
			owner._find_enemy_2(["Tower"], 48.0, true)
	var master: Node2D = _live_master(owner)
	var buffed: bool = int(owner._skill_change_buff) != 0
	if master != null and not buffed:
		var md: Vector2 = master.global_position - owner.global_position
		if absf(md.x) > 9.0 and owner.is_free():
			owner._face_towards(md)
			owner._move_towards(md.normalized(), delta)
			return
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		if master != null:
			var md2: Vector2 = master.global_position - owner.global_position
			if absf(md2.x) > 9.0 \
					and owner.state in [St.IDLE, St.WALK]:
				owner._face_towards(md2)
				owner._move_towards(md2.normalized(), delta)
				return
		if owner.state == St.WALK:
			owner._play_loop(owner.idle_action)
		return
	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Frog" or tgt.role == "Tower":
		if (absf(sp.x) > 48.0 or absf(sp.y) > 32.0) or buffed:
			return
		if owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return
	if not owner.is_free():
		return
	if master != null and master.is_free():
		if master._can[3] and tgt.defense < 5000 and not buffed \
				and (master.is_controlled or master.ai_enabled):
			owner._face_towards(sp)
			master.cast_skill(3)
		elif (absf(sp.x) > 48.0 or absf(sp.y) > 32.0) and buffed \
				and owner.state != St.NATTACK:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif master._can[2] and tgt.defense < 5000 and not buffed \
				and (master.is_controlled or master.ai_enabled):
			owner._face_towards(sp)
			master.cast_skill(2)
		else:
			owner._face_towards(sp)
			owner.start_attack(0)
	else:
		owner._face_towards(sp)
		owner.start_attack(0)

static func clone_ai(owner: Node2D, delta: float) -> bool:
	if owner == null:
		return false
	match owner.unit_name:
		"Naruto":
			_naruto_clone_ai(owner, delta, 0)
			return true
		"SageNaruto":
			_naruto_clone_ai(owner, delta, 1)
			return true
		"RikudoNaruto":
			_naruto_clone_ai(owner, delta, 2)
			return true
		"NarakaPath":
			_naraka_path_ai(owner, delta)
			return true
		"AnimalPath":
			_animal_path_ai(owner, delta)
			return true
		"AsuraPath":
			_asura_path_ai(owner, delta)
			return true
	return false

static func _naruto_clone_ai(owner: Node2D, delta: float, mode: int) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Hero", "Mon"]):
		if not owner._find_enemy_2(["Frog"]):
			owner._find_enemy_2(["Tower"])

	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		var dir: float = 1.0 if int(owner.team) == 1 else -1.0
		owner._move_towards(Vector2(dir, 0.0), delta)
		return

	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Tower" or tgt.role == "Frog":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return

	if mode == 0:
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return
		if owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return

	if absf(sp.x) > 128.0 or absf(sp.y) > 16.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if (absf(sp.x) > 48.0 or absf(sp.y) > 8.0) and not owner._can[1]:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if owner.is_free():
		owner._face_towards(sp)
		if mode == 1 and owner._can[1] and absf(sp.x) < 32.0:
			owner._step_back(delta)
		elif owner._can[1] and tgt.defense < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)

static func _clone_step_on(owner: Node2D, delta: float) -> void:
	var fwd := Vector2(1.0 if int(owner.team) == 1 else -1.0, 0.0)
	owner._face_towards(fwd)
	owner._move_towards(fwd, delta)

static func _naraka_path_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Hero"]):
		if not owner._find_enemy_2(["Frog"]):
			owner._find_enemy_2(["Tower"])

	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		_clone_step_on(owner, delta)
		return

	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Tower" or tgt.role == "Frog":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return

	if absf(sp.x) > 256.0 or absf(sp.y) > 16.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	if owner._has_living_mon():
		owner.start_attack(0)
		return
	var order := [1, 2]
	var cursor: int = int(owner.get_meta("naraka_path_cursor", 0)) % order.size()
	for k in order.size():
		var idx: int = order[(cursor + k) % order.size()]
		if owner._can[idx]:
			owner.set_meta("naraka_path_cursor", (cursor + k + 1) % order.size())
			owner.cast_skill(idx)
			return
	owner.start_attack(0)

static func _animal_path_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Frog"]):
		if not owner._find_enemy_2(["Tower"]):
			owner._find_enemy_2(["Hero"])

	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		_clone_step_on(owner, delta)
		return

	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Tower" or tgt.role == "Frog":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			if owner._can[1] and tgt.role != "Tower":
				owner.cast_skill(1)
			else:
				owner.start_attack(0)
		return

	if absf(sp.x) > 256.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if owner.is_free():
		owner._face_towards(sp)
		if owner._can[1]:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)

static func _asura_path_ai(owner: Node2D, delta: float) -> void:
	owner.main_target = null
	if not owner._find_enemy_2(["Hero"]):
		if not owner._find_enemy_2(["Frog"]):
			owner._find_enemy_2(["Tower"])

	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		_clone_step_on(owner, delta)
		return

	var sp: Vector2 = owner._distance_to_target()
	if tgt.role == "Tower" or tgt.role == "Frog":
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
		elif owner.is_free():
			owner._face_towards(sp)
			owner.start_attack(0)
		return

	if absf(sp.x) > 256.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if (absf(sp.x) > 32.0 or absf(sp.y) > 32.0) and not owner._can[1]:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._face_towards(sp)
	if owner._can[1]:
		if absf(sp.x) < 64.0 and owner.global_position.x > 64.0 \
				and owner.global_position.x < 95.0 * 32.0 - 64.0:
			if owner._step_back(delta):
				return
		owner.cast_skill(1)
	else:
		owner.start_attack(0)
