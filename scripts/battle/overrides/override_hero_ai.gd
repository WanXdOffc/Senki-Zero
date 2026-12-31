class_name OverrideHeroAI
extends RefCounted

const ATTACK_RANGE := 288.0

const _COMMON_FALLBACK_MAP := {
	"Hinata": "hinata",
	"Kiba": "kiba",
	"Shino": "shino",
	"Gaara": "gaara",
	"Asuma": "asuma",
	"Sai": "sai",
	"Sasuke": "sasuke",
	"ImmortalSasuke": "immortal",
	"Karin": "karin",
	"Hiruzen": "hiruzen",
	"Itachi": "itachi",
	"Jugo": "jugo",
	"Orochimaru": "orochimaru",
	"Pain": "pain",
	"Nagato": "nagato",
	"Suigetsu": "suigetsu",
	"Tobi": "tobi",
	"Tobirama": "tobirama",
	"Tsunade": "tsunade",
}

enum St { DEAD, IDLE, WALK, NATTACK, SATTACK, OATTACK, O2ATTACK, HURT, KNOCKDOWN, FLOAT, JUMP, AIRHURT }

static func _valid_node(ref: Variant) -> Node2D:
	return ref as Node2D if is_instance_valid(ref) else null

# ---------------------------------------------------------------------------
# Hero AI Dispatch (grouped by village / faction)
# ---------------------------------------------------------------------------

static func hero_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if owner == null:
		return 0
	var uname: String = str(owner.unit_name)
	if _valid_node(owner.main_target) == null and uname != "Hidan":
		return 0

	# --- Konoha (Team 7, Hokage & Allied Jonin) ---
	match uname:
		"Naruto":
			return _naruto_priority(owner, sp, delta, 0)
		"SageNaruto":
			return _naruto_priority(owner, sp, delta, 1)
		"RikudoNaruto":
			return _naruto_priority(owner, sp, delta, 2)
		"Sakura":
			return _sakura_priority(owner, sp, delta)
		"Kakashi":
			return _kakashi_priority(owner, sp, delta)
		"Sai":
			return _sai_priority(owner, sp, delta)
		"Jiraiya":
			return _jiraiya_priority(owner, sp, delta, false)
		"SageJiraiya":
			return _jiraiya_priority(owner, sp, delta, true)
		"Tsunade":
			return _tsunade_priority(owner, sp, delta)
		"Hiruzen":
			return _hiruzen_priority(owner, sp, delta)
		"Tobirama":
			return _tobirama_priority(owner, sp, delta)
		"Minato":
			return _minato_priority(owner, sp, delta)

	# --- Konoha 11 & Sensei ---
	match uname:
		"Neji":
			return _neji_priority(owner, sp, delta)
		"Tenten":
			return _tenten_priority(owner, sp, delta)
		"Lee":
			return _lee_priority(owner, sp, delta, false)
		"RockLee":
			return _lee_priority(owner, sp, delta, true)
		"Shikamaru":
			return _shikamaru_priority(owner, sp, delta)
		"Choji":
			return _choji_priority(owner, sp, delta)
		"Ino":
			return _ino_priority(owner, sp, delta)
		"Asuma":
			return _asuma_priority(owner, sp, delta)
		"Hinata":
			return _hinata_priority(owner, sp, delta)
		"Kiba":
			return _kiba_priority(owner, sp, delta)
		"Shino":
			return _shino_priority(owner, sp, delta)

	# --- Sunagakure ---
	match uname:
		"Gaara":
			return _gaara_priority(owner, sp, delta)
		"Kankuro":
			return _kankuro_priority(owner, sp, delta)
		"Chiyo":
			return _chiyo_priority(owner, sp, delta)

	# --- Taka / Sound ---
	match uname:
		"Sasuke":
			return _sasuke_priority(owner, sp, delta)
		"ImmortalSasuke":
			return _immortal_sasuke_priority(owner, sp, delta)
		"Karin":
			return _karin_priority(owner, sp, delta)
		"Jugo":
			return _jugo_priority(owner, sp, delta)
		"Suigetsu":
			return _suigetsu_priority(owner, sp, delta)
		"Orochimaru":
			return _orochimaru_priority(owner, sp, delta)
		"Kimimaro":
			return _kimimaro_priority(owner, sp, delta)

	# --- Akatsuki ---
	match uname:
		"Pain":
			return _pain_priority(owner, sp, delta)
		"Nagato":
			return _nagato_priority(owner, sp, delta)
		"Konan":
			return _konan_priority(owner, sp, delta)
		"Itachi":
			return _itachi_priority(owner, sp, delta)
		"Kisame":
			return _kisame_priority(owner, sp, delta)
		"Deidara":
			return _deidara_priority(owner, sp, delta)
		"Kakuzu":
			return _kakuzu_priority(owner, sp, delta)
		"Hidan":
			return _hidan_priority(owner, sp, delta)
		"Tobi":
			return _tobi_priority(owner, sp, delta)

	return 0

static func hero_fallback(owner: Node2D, delta: float) -> int:
	if owner == null:
		return 0
	var uname: String = str(owner.unit_name)
	match uname:
		"Naruto":
			return _naruto_frog_tower(owner, delta, 0)
		"SageNaruto":
			return _naruto_frog_tower(owner, delta, 1)
		"RikudoNaruto":
			return _naruto_frog_tower(owner, delta, 2)
		"Neji":
			return _neji_frog_tower(owner, delta)
		"Shikamaru":
			return _shikamaru_frog_tower(owner, delta)
		"Choji":
			return _choji_frog_tower(owner, delta)
		"Sakura":
			return _sakura_frog_tower(owner, delta)
		"Tenten":
			return _tenten_frog_tower(owner, delta)
		"Kakashi":
			return _kakashi_frog_tower(owner, delta)
		"Ino":
			return _ino_frog_tower(owner, delta)
		"Minato":
			return _minato_frog_tower(owner, delta)
		"Konan":
			return _konan_frog_tower(owner, delta)
		"Deidara":
			return _deidara_frog_tower(owner, delta)
		"Kakuzu":
			return _kakuzu_frog_tower(owner, delta)
		"Hidan":
			return _hidan_frog_tower(owner, delta)

	if _COMMON_FALLBACK_MAP.has(uname):
		return _frog_tower_common(owner, delta, str(_COMMON_FALLBACK_MAP[uname]))
	return 0

static func guardian_perform(owner: Node2D, delta: float) -> void:
	if owner == null:
		return
	var target: Node2D = _guardian_find_target(owner)
	owner.main_target = target
	if target == null:
		var home: Vector2 = owner.spawn_point - owner.global_position
		if absf(home.x) > 32.0 or absf(home.y) > 32.0:
			owner._move_towards(home.normalized(), delta)
		elif owner.state != St.IDLE:
			owner._play_loop(owner.idle_action)
		return
	var sp: Vector2 = target.global_position - owner.global_position
	if absf(sp.x) > 128.0 or absf(sp.y) > 16.0:
		owner._move_towards(sp.normalized(), delta)
		return
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._move_towards(sp.normalized(), delta)
		return
	if not owner.is_free():
		return
	owner._set_facing(1 if sp.x > 0.0 else -1)
	var low_hp: bool = float(owner.hp) / maxf(1.0, float(owner.max_hp)) < 0.5
	if owner._can[1] and owner._skill_change_buff == 0 and (low_hp or _guardian_tower_pressured(owner)):
		owner.cast_skill(1)
	elif owner._can[2] and owner._skill_change_buff != 0:
		owner.cast_skill(2)
	else:
		owner.start_attack(0)

static func _guardian_find_target(owner: Node2D) -> Node2D:
	var right_side: bool = int(owner.team) == 2
	var zone_x: float = 81.0 * 32.0 if right_side else 14.0 * 32.0
	var frog: Node2D = _guardian_nearest(owner, ["Frog"], zone_x, right_side)
	if frog != null:
		return frog
	return _guardian_nearest(owner, ["Hero", "Clone", "Mon"], zone_x, right_side)

static func _guardian_nearest(owner: Node2D, roles: Array, zone_x: float, right_side: bool) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c == owner or c.is_dead or not c.is_shown or c.is_invincible:
			continue
		if c.team == owner.team or not (c.role in roles):
			continue
		var in_zone: bool = c.global_position.x >= zone_x if right_side else c.global_position.x <= zone_x
		if not in_zone:
			continue
		var d: float = owner.global_position.distance_squared_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best

static func _guardian_tower_pressured(owner: Node2D) -> bool:
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var c := node as Node2D
		if c == null or c.is_dead or c.team != owner.team or c.role != "Tower":
			continue
		if c.name.ends_with("Center") and float(c.hp) / maxf(1.0, float(c.max_hp)) < 0.5:
			return true
	return false


static func _jiraiya_priority(owner: Node2D, sp: Vector2, delta: float, sage: bool) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)

	if sage:
		if owner._can[2] and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(2)
			return 1
	elif owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled():
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	elif owner._can[2] and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1

	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1

	if ax < 128.0:
		if sage:
			if ax > 96.0 or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			if (ax > 32.0 or ay > 32.0) and not owner._can_ougi2:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
		elif ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_ougi(2)
			return 1
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_ougi(1)
			return 1
		if owner._can[3] and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(3)
			return 1
		if owner._can[1] and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _naruto_priority(owner: Node2D, sp: Vector2, delta: float, form: int) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	var ougi2_ok: bool = bool(owner._can_ougi2) and not bool(owner.is_controlled) and bool(owner._ougi2_game_enabled())

	if ougi2_ok and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[2] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if form == 2:
		if owner._can[3] and not armored and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(3)
			return 1
		if owner._can[1] and not armored and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1

	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not armored and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1

	if form == 2:
		if owner.can_gear03:
			owner.use_gear(3)
			return 2
		if ax < 128.0:
			if ax > 32.0 or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
				owner._face_towards(sp)
				owner.cast_ougi(1)
				return 1
			owner._face_towards(sp)
			owner.start_attack(0)
			return 1
		return 2

	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if form == 0:
			if ax < 32.0 and (owner._can[1] or owner._can_ougi1 or owner._can[3]):
				owner._step_back(delta)
				return 1
		elif ax < 32.0 and owner._can[1]:
			owner._step_back(delta)
			return 1
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
			owner._face_towards(sp)
			owner.cast_ougi(1)
			return 1
		if owner.can_gear03:
			owner.use_gear(3)
			return 1
		if form == 0 and owner._can[3] and not armored and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(3)
			return 1
		if owner._can[1] and not armored and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _naruto_frog_tower(owner: Node2D, delta: float, form: int) -> int:
	if owner.main_target == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		if form == 2:
			var _nt: Node2D = _valid_node(owner.main_target)
			if owner._can[1] and not owner.is_armored and _nt != null and str(_nt.role) == "Frog":
				owner.cast_skill(1)
			elif owner._can[2] and not owner.is_armored:
				owner.cast_skill(2)
			else:
				owner.start_attack(0)
		elif owner._can[2] and not owner.is_armored:
			owner.cast_skill(2)
		else:
			owner.start_attack(0)
	return 1

static func _neji_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if ax >= 128.0 and not owner.can_gear00:
		return 2
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored and tgt.state != St.KNOCKDOWN \
			and not tgt.is_sticking:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can[3] and tdef < 5000 and owner.is_armored:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2] and tdef < 5000:
			owner.cast_skill(2)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _neji_frog_tower(owner: Node2D, delta: float) -> int:
	return _frog_tower_common(owner, delta, "neji")

static func _shikamaru_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored and not tgt.is_sticking:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[2] and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner.level >= 2 and owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can[3] and tdef < 5000 and not tgt.is_armored and not tgt.is_sticking:
		if ax > 156.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 32.0:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _shikamaru_frog_tower(owner: Node2D, delta: float) -> int:
	return _frog_tower_common(owner, delta, "shikamaru")

static func _choji_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can[1] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can[3] and tdef < 5000 and not armored:
		if ax > 96.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not armored:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
			owner.cast_ougi(1)
		elif owner._can[2] and tdef < 5000 and not armored and owner._buff_skill_up != 0:
			owner.cast_skill(2)
		elif owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
				and tdef < 5000 and not armored:
			owner.cast_ougi(2)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _choji_frog_tower(owner: Node2D, delta: float) -> int:
	return _frog_tower_common(owner, delta, "choji")

static func _sakura_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	if not (owner.battle_condition >= 0 or owner._can_ougi1 or owner._can_ougi2):
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var buffed: bool = int(owner._skill_change_buff) != 0
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not buffed and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not buffed:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if hp_pct < 0.9 and owner._can[1]:
		owner.cast_skill(1)
		return 1
	if ax < 128.0:
		if (ax > 64.0 or ay > 32.0) and (not owner._can[2] or tdef < 5000):
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2] and not buffed and tdef < 5000:
			owner.cast_skill(2)
		elif owner._can[3] and not buffed and hp_pct > 0.5:
			owner.cast_skill(3)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _sakura_frog_tower(owner: Node2D, delta: float) -> int:
	return _frog_tower_common(owner, delta, "sakura")

static func _tenten_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var buffed: bool = int(owner._skill_change_buff) != 0
	if owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not buffed:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and not tgt.is_armored \
			and tdef < 5000 and not buffed:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not buffed and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if (ax > 96.0 or ay > 16.0) and not buffed:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner._can[2] and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(2)
			return 1
		if owner._can[3] and tdef < 5000:
			owner._face_towards(sp)
			owner.cast_skill(3)
			return 1
		if (ax > 32.0 or ay > 32.0) and not buffed:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _tenten_frog_tower(owner: Node2D, delta: float) -> int:
	return _frog_tower_common(owner, delta, "tenten")

static func _hinata_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if (owner._can[2] or owner._can[3]) and tdef < 5000 and owner._buff_skill_up != 0:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2]:
			owner.cast_skill(2)
		else:
			owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _kiba_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	if not (owner.battle_condition >= 0 or owner._can_ougi1 or owner._can_ougi2):
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var powerup: bool = int(owner._skill_change_buff) == 18
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not powerup and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 32.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not powerup:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[1] and owner.is_armored:
		owner.cast_skill(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[3] and not powerup and not owner.is_armored and hp_pct > 0.5:
			owner.cast_skill(3)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _shino_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 64.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 64.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[2] and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 64.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		elif owner._skill_change_buff != 0:
			owner._face_towards(sp)
			owner.start_attack(0)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if ax < 128.0:
		if owner.max_hp - owner.hp >= 3000 and owner.coin >= 50 \
				and not owner.is_healing and owner._can_item:
			owner.use_item()
		if (ax > 32.0 or ay > 32.0) and owner._skill_change_buff == 0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _ino_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if owner._skill_change_buff != 0:
		return 1
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner.max_hp - owner.hp >= 3000 and owner.coin >= 50 \
			and not owner.is_healing and owner._can_item and owner.is_armored:
		owner.use_item()
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled():
		if ax > 96.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if tdef < 5000 and (owner._can[3] or owner._can[2]):
		if ax > 96.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2]:
			owner.cast_skill(2)
		else:
			owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
			owner.cast_ougi(1)
		elif owner._can[1]:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _gaara_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not armored and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[2] and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not armored:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[1] and not armored:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _asuma_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[2] and tdef < 5000:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not owner._can[2]:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
				and tdef < 5000 and not tgt.is_armored:
			owner.cast_ougi(2)
		elif owner._can[1] and tdef < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _sai_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not armored and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 48.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[3] and tdef < 5000 and not armored:
		if ax > 64.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[2] and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
			return 1
		if owner._skill_change_buff != 0 and not armored:
			owner._face_towards(sp)
			owner.start_attack(0)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[1] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if ax < 128.0:
		if (ax > 8.0 or ay > 8.0) and armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not owner._can[1] and owner._skill_change_buff == 0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if not armored:
			owner._face_towards(sp)
			owner.start_attack(0)
		return 1
	return 2

static func _sasuke_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not armored and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[3] and not owner.is_taunt and not armored:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not owner._can[1] and not owner._can[2]:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
			if ax > 32.0 or ay > 32.0:
				owner._move_towards(sp.normalized(), delta)
				return 1
			owner.cast_ougi(1)
		elif owner._can[2] and not armored and tdef < 5000:
			owner.cast_skill(2)
		elif owner._can[1] and not armored and tdef < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _immortal_sasuke_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and not armored:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not armored and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[3] and not armored and not owner.is_taunt:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if ax < 128.0 or armored:
		if ax > 196.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 96.0 or ay > 32.0) and not armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not owner._can[1] and not owner._can[2]:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2] and not armored and tdef < 5000:
			owner.cast_skill(2)
		elif owner._can[1] and not armored and tdef < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _karin_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 96.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if hp_pct < 0.9 and owner._can_ougi1 and not owner.is_controlled \
			and owner._buff_start_time <= 0.0 and not owner.is_healing:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 128.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2]:
			owner.cast_skill(2)
		elif owner._can[1]:
			owner.cast_skill(1)
		elif ax > 32.0 or ay > 32.0:
			owner._move_towards(sp.normalized(), delta)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _konan_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can[1] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking and not armored:
		if ax > 48.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if tdef < 5000 and not owner.is_shown and not armored \
			and (owner._can[3] or owner._can[2]) \
			and tgt.state != St.KNOCKDOWN:
		if ax > 128.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 96.0:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		if owner._can[3]:
			owner.cast_skill(3)
		else:
			owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if (ax > 8.0 or ay > 8.0) and armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 32.0 and not armored:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
			owner.cast_ougi(1)
		elif owner._can[2] and not armored and tdef < 5000:
			owner.cast_skill(2)
		else:
			if owner.can_gear03:
				owner.use_gear(3)
			if not armored:
				owner.start_attack(0)
		return 1
	return 2

static func _konan_frog_tower(owner: Node2D, delta: float) -> int:
	if owner.main_target == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	if (ax > 8.0 or ay > 8.0) and owner.is_armored:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if ax > 32.0 or ay > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		if owner.can_gear03:
			owner.use_gear(3)
		var tgt: Node2D = _valid_node(owner.main_target)
		if owner._can_ougi1 and not owner.is_controlled and not owner.is_armored \
				and tgt.role == "Frog" and owner.is_base_danger:
			owner.cast_ougi(1)
		elif owner._can[2] and not owner.is_armored and tgt.role == "Frog" and owner.is_base_danger:
			owner.cast_skill(2)
		elif not owner.is_armored:
			owner.start_attack(0)
	return 1

static func _deidara_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		return 2
	if not (owner.battle_condition >= 0 or owner._can[3] or owner._can_ougi1 or owner.is_armored):
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not armored:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000 and not armored:
		if ax > 64.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[2] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
			return 1
		if owner._skill_change_buff != 0 and not armored:
			owner._face_towards(sp)
			owner.start_attack(0)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[1] and not armored:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if ax < 128.0:
		if (ax > 8.0 or ay > 8.0) and armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not owner._can[1] and owner._skill_change_buff == 0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if not armored:
			owner._face_towards(sp)
			owner.start_attack(0)
		return 1
	return 2

static func _deidara_frog_tower(owner: Node2D, delta: float) -> int:
	if owner.main_target == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		var tgt: Node2D = _valid_node(owner.main_target)
		if tgt.role == "Tower" and owner._can_ougi2 and not owner.is_controlled \
				and owner._ougi2_game_enabled() and not owner.is_armored and owner.is_base_danger:
			owner.cast_ougi(2)
		elif owner._can[1] and not owner.is_armored and tgt.role == "Tower":
			owner.cast_skill(1)
		elif owner._can[2] and not owner.is_armored:
			owner.cast_skill(2)
		elif not owner.is_armored:
			owner.start_attack(0)
	return 1

static func _hiruzen_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not armored and tgt.hp < 10000 and not tgt.can_gear06:
		if ax < 32.0:
			owner._step_back(delta)
			return 1
		if ax > 96.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000 and not armored and owner._skill_change_buff == 0:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner._can[1] and tdef < 5000 and not armored:
			if ax > 32.0 or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			owner._face_towards(sp)
			owner.cast_skill(1)
		elif owner._can[2] and tdef < 5000 and not armored:
			if ax < 32.0:
				owner._step_back(delta)
				return 1
			owner._face_towards(sp)
			owner.cast_skill(2)
		else:
			if ax > 32.0 or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			owner._face_towards(sp)
			owner.start_attack(0)
		return 1
	return 2

static func _itachi_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and not armored:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking and not armored:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not armored and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0 or armored:
		if ax > 196.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 56.0 or ay > 32.0) and not armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[3] and not armored and tdef < 5000:
			owner.cast_skill(3)
		elif owner._can[2] and not armored and tdef < 5000:
			owner.cast_skill(2)
		elif owner._can[1] and not armored and tdef < 5000:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _jugo_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var buffed: bool = int(owner._skill_change_buff) != 0
	if owner._can[3] and tdef < 5000 and not buffed:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
				and not buffed and tdef < 5000 and not tgt.is_armored \
				and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
			if ax > 32.0 or ay > 32.0:
				owner._move_towards(sp.normalized(), delta)
				return 1
			owner.cast_ougi(2)
		elif owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not buffed:
			if ax > 32.0 or ay > 32.0:
				owner._move_towards(sp.normalized(), delta)
				return 1
			owner.cast_ougi(1)
		elif owner._can[2] and tdef < 5000 and not buffed:
			owner.cast_skill(2)
		elif owner._can[1] and tdef < 5000 and not buffed:
			owner.cast_skill(1)
		elif ax > 48.0 or ay > 32.0:
			owner._move_towards(sp.normalized(), delta)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _orochimaru_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled():
		if ax > 128.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[2] and tdef < 5000:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[1] and tdef < 5000:
		if ax > 96.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and hp_pct < 0.9 and tdef < 5000:
			owner.cast_ougi(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _pain_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled():
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[1]:
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 196.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if (owner._can[2] or owner._can[3]) and tdef < 5000 and owner._buff_skill_up != 0:
		if ax > 128.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2]:
			owner.cast_skill(2)
		else:
			owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _nagato_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can[1] and owner._buff_start_time <= 0.0:
		var vp: Vector2 = owner.get_viewport().get_visible_rect().size
		var count: int = int(0)
		for node in owner.get_tree().get_nodes_in_group("characters"):
			var h := node as Node2D
			if h == null or h.team != owner.team or h.role != "Hero" or h.state != St.DEAD:
				continue
			var d: Vector2 = h.global_position - owner.global_position
			if absf(d.x) == vp.x or absf(d.y) == vp.y:
				count += 1
		if count >= 1:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled():
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 196.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[2] and tdef < 5000:
		if ax > 128.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 128.0 or ay > 64.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _suigetsu_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and not armored and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
		if ax > 48.0 or ay > 16.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and tdef < 5000 and not armored and owner._skill_change_buff == 0:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if (ax > 32.0 or ay > 32.0) and not armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2] and tdef < 5000 and not armored:
			owner.cast_skill(2)
		elif owner._can[1] and tdef < 5000 and not armored:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _tobi_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var buffed: bool = int(owner._skill_change_buff) != 0
	var low_target := float(tgt.hp) / maxf(1.0, float(tgt.max_hp)) < 0.5
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
		if ax > 48.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[3] and not buffed:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not buffed:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 64.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 32.0 and owner._can[2] and low_target:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		if owner._can[2] and tdef < 5000 and (low_target or not buffed):
			owner.cast_skill(2)
		elif owner._can[1] and tdef < 5000 and (low_target or not buffed):
			owner.cast_skill(1)
		else:
			if ax > 32.0 or ay > 32.0:
				owner._move_towards(sp.normalized(), delta)
				return 1
			if owner.can_gear03:
				owner.use_gear(3)
			owner.start_attack(0)
		return 1
	return 2

static func _tobirama_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and tdef < 5000:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[1] and not tgt.is_armored and tgt.is_free():
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can[2] and tdef < 5000:
		if ax > 64.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
			owner.cast_ougi(1)
		elif owner._can[3]:
			owner.cast_skill(3)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _tsunade_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not armored:
		if ax > 64.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[3] and tdef < 5000 and not armored:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not armored:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 64.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax > 32.0 or (ay > 32.0 and not owner._can[2] and not armored and not owner._can_ougi1):
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner.can_gear03:
			owner.use_gear(3)
		if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not armored:
			owner.cast_ougi(1)
		elif owner._can[2] and not armored:
			owner.cast_skill(2)
		elif owner._can[1] and not armored:
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
		return 1
	return 2

static func _minato_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if hp_pct < 0.3 and owner._can[1] and _minato_mark_behind(owner):
		owner.cast_skill(1)
		return 1
	if owner._can[1] and not _minato_has_mark(owner):
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and tdef < 5000:
		if ax > 64.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 64.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[2] and tdef < 5000:
		if ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and owner._skill_change_buff == 0:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[3]:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if ax > 352.0 or ay > 128.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if (ax > 32.0 or ay > 32.0) and owner.n_attack.value < 260:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	owner._face_towards(sp)
	owner.start_attack(0)
	return 1

static func _minato_has_mark(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and mo.unit_name == "HiraishinMark":
			return true
	return false

static func _minato_mark_behind(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and mo.unit_name == "HiraishinMark":
			if owner.team == 1 and mo.global_position.x < owner.global_position.x:
				return true
			if owner.team == 2 and mo.global_position.x > owner.global_position.x:
				return true
	return false

static func _minato_mark_forward(owner: Node2D) -> bool:
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and mo.unit_name == "HiraishinMark":
			if owner.team == 1 and mo.global_position.x > owner.global_position.x:
				return true
			if owner.team == 2 and mo.global_position.x < owner.global_position.x:
				return true
	return false

static func _minato_frog_tower(owner: Node2D, delta: float) -> int:
	var _mt: Node2D = _valid_node(owner.main_target)
	if _mt != null:
		var sp: Vector2 = owner._distance_to_target()
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner.is_free():
			owner._face_towards(sp)
			if owner._can[3] and str(_mt.role) == "Frog":
				owner.cast_skill(3)
			else:
				owner.start_attack(0)
		return 1
	var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
	if owner.is_healing and hp_pct < 1.0:
		if owner.is_free():
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[1] and _minato_mark_forward(owner):
		if owner.is_free():
			owner.cast_skill(1)
		return 1
	owner._check_healing_state(delta)
	return 1

static func _kakuzu_soul_target(owner: Node2D) -> Node2D:
	if not (owner._can[1] and not owner.is_controlled):
		return null
	if float(owner.hp) / maxf(1.0, float(owner.max_hp)) <= 0.3:
		return null
	var best: Node2D = null
	var best_d := 0.0
	for node in owner.get_tree().get_nodes_in_group("characters"):
		var t := node as Node2D
		if t == null or t.role != "Hero" or t.state != St.DEAD:
			continue
		var sp: Vector2 = t.global_position - owner.global_position
		if absf(sp.x) >= ATTACK_RANGE:
			continue
		var d: float = sp.length()
		if t.is_taunt:
			best = t
			best_d = d
		elif best == null or (best_d != 0.0 and d < best_d):
			best = t
			best_d = d
	return best

static func _kakuzu_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var soul: Node2D = _kakuzu_soul_target(owner)
	if soul != null:
		owner.main_target = soul
		var ssp: Vector2 = owner._distance_to_target()
		if absf(ssp.x) > 32.0 or absf(ssp.y) > 32.0:
			owner._face_towards(ssp)
			owner._move_towards(ssp.normalized(), delta)
			return 1
		owner._face_towards(ssp)
		owner.cast_skill(1)
		return 1
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var summon_able: bool = owner.monster_array.size() < 3 and int(owner.hearts) > 0
	if owner._can[3]:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and summon_able:
		owner.cast_ougi(1)
		return 1
	if owner._can[2]:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner.can_gear03:
			owner.use_gear(3)
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 5000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _kakuzu_frog_tower(owner: Node2D, delta: float) -> int:
	var soul: Node2D = _kakuzu_soul_target(owner)
	if soul != null:
		owner.main_target = soul
		var ssp: Vector2 = owner._distance_to_target()
		if absf(ssp.x) > 32.0 or absf(ssp.y) > 32.0:
			owner._face_towards(ssp)
			owner._move_towards(ssp.normalized(), delta)
			return 1
		owner._face_towards(ssp)
		owner.cast_skill(1)
		return 1
	if owner.main_target == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		var summon_able: bool = owner.monster_array.size() < 3 and int(owner.hearts) > 0
		if owner._can_ougi1 and not owner.is_controlled and not summon_able:
			owner.cast_ougi(1)
		else:
			owner.start_attack(0)
	return 1

static func _hidan_mark(owner: Node2D) -> Node2D:
	for mo in owner.monster_array:
		if mo != null and is_instance_valid(mo) and not mo.is_dead and mo.unit_name == "CircleMark":
			return mo
	return null

static func _hidan_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var mark: Node2D = _hidan_mark(owner)
	var found: bool = mark != null
	if mark != null:
		owner.main_target = mark
		var msp: Vector2 = mark.global_position - owner.global_position
		if absf(msp.x) > 8.0 or absf(msp.y) > 8.0:
			owner._face_towards(msp)
			owner._move_towards(msp.normalized(), delta)
			return 1
		if owner.is_armored:
			for node in owner.get_tree().get_nodes_in_group("characters"):
				var h := node as Node2D
				if h != null and h.team != owner.team and h.hp < 2000 \
						and h.state != St.DEAD and h.role == "Hero":
					owner.start_attack(0)
					return 1
			owner._play_loop(owner.idle_action)
			return 1
		sp = msp
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var armored: bool = bool(owner.is_armored)
	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() and not armored:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner._can[1] and not found:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[2] and tdef < 5000 and not armored:
		if ax > 56.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not armored and not found:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if (ax > 48.0 or ay > 32.0) and not armored:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		if owner._can_ougi1 and not armored and not owner.is_controlled and tdef < 5000:
			owner.cast_ougi(1)
		elif owner._can[3] and not armored:
			owner.cast_skill(3)
		elif not armored:
			owner.start_attack(0)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	return 2

static func _hidan_frog_tower(owner: Node2D, delta: float) -> int:
	var mark: Node2D = _hidan_mark(owner)
	if mark != null:
		owner.main_target = mark
		var msp: Vector2 = mark.global_position - owner.global_position
		if absf(msp.x) > 8.0 or absf(msp.y) > 8.0:
			owner._face_towards(msp)
			owner._move_towards(msp.normalized(), delta)
			return 1
		if owner.is_armored:
			for node in owner.get_tree().get_nodes_in_group("characters"):
				var h := node as Node2D
				if h != null and h.team != owner.team and h.hp < 2000 \
						and h.state != St.DEAD and h.role == "Hero":
					owner.start_attack(0)
					return 1
			owner._play_loop(owner.idle_action)
			return 1
	var _ht: Node2D = _valid_node(owner.main_target)
	if _ht != null and str(_ht.role) != "Mon" and not owner.is_armored:
		var sp: Vector2 = owner._distance_to_target()
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner.is_free():
			owner._face_towards(sp)
			var tgt: Node2D = _valid_node(owner.main_target)
			if owner._can[3] and tgt.role == "Frog" and owner.is_base_danger and not owner.is_armored:
				owner.cast_skill(3)
			elif owner._can[2] and tgt.role == "Frog" and owner.is_base_danger and not owner.is_armored:
				owner.cast_skill(2)
			else:
				owner.start_attack(0)
		return 1
	if not owner.is_armored:
		owner._check_healing_state(delta)
	elif owner.is_free():
		owner._play_loop(owner.idle_action)
	return 1

static func _ino_frog_tower(owner: Node2D, delta: float) -> int:
	if owner._skill_change_buff != 0:
		return 1
	return _frog_tower_common(owner, delta, "ino")

static func _frog_tower_common(owner: Node2D, delta: float, which: String) -> int:
	if owner.main_target == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		var tgt: Node2D = _valid_node(owner.main_target)
		match which:
			"neji":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[3] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"shikamaru":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"choji":
				if owner._can[2] and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(2)
				elif owner._can_ougi1 and not owner.is_controlled and owner.is_base_danger \
						and not owner.is_armored and tgt.role == "Frog":
					owner.cast_ougi(1)
				elif owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
						and tgt.role == "Tower" and not owner.is_armored:
					owner.cast_ougi(2)
				else:
					owner.start_attack(0)
			"sakura":
				var hp_pct := float(owner.hp) / maxf(1.0, float(owner.max_hp))
				if owner._can[1] and hp_pct < 0.9:
					owner.cast_skill(1)
				elif tgt.role == "Frog" and owner._can[2]:
					owner.cast_skill(2)
				elif tgt.role == "Tower" and owner._can[3] and owner._skill_change_buff == 0:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"tenten":
				if tgt.role == "Frog" and owner._can[1]:
					owner.cast_skill(1)
				elif tgt.role == "Frog" and owner._can[3]:
					owner.cast_skill(3)
				elif tgt.role == "Frog" and owner._can[2] and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"hinata":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[3] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"kiba":
				if owner._can[1] and owner.is_armored:
					owner.cast_skill(1)
				elif tgt.role == "Tower" and owner._can[3] \
						and owner._skill_change_buff != 18 and not owner.is_armored:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"shino":
				if owner._can[3] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				elif owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[1] and tgt.role == "Frog":
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"ino":
				if tgt.role == "Frog" and owner._can[1]:
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"gaara":
				if tgt.role == "Frog" and owner._can[1] and not owner.is_armored:
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"asuma":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[1] and tgt.role == "Frog":
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"sai":
				if tgt.role == "Frog" and owner._can[1] and not owner.is_armored:
					owner.cast_skill(1)
				elif owner._can[2] and tgt.defense < 5000 and not owner.is_armored \
						and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif not owner.is_armored:
					owner.start_attack(0)
			"sasuke":
				if owner._can[1] and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(1)
				elif owner._can[2] and owner.is_base_danger and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(2)
				elif owner._can[3] and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"immortal":
				if owner._can[1] and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(1)
				elif owner._can[2] and owner.is_base_danger and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"karin":
				if owner._can[1] and tgt.role == "Frog":
					owner.cast_skill(1)
				elif owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"hiruzen":
				if tgt.role == "Frog" and owner._can[1] and not owner.is_armored:
					owner.cast_skill(1)
				elif owner._can[2] and tgt.defense < 5000 and not owner.is_armored \
						and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"itachi":
				if owner._can[3] and not owner.is_armored and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				elif owner._can[2] and not owner.is_armored and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[1] and not owner.is_armored and tgt.role == "Frog":
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"jugo":
				if tgt.role == "Frog" and owner._can[1] and owner._skill_change_buff == 0:
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"orochimaru":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[1] and tgt.role == "Frog":
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			"pain":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[3] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"nagato":
				if owner._can[2] and tgt.role != "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[3] and tgt.role != "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				else:
					owner.start_attack(0)
			"suigetsu":
				if tgt.role == "Frog" and owner._can[1] and not owner.is_armored:
					owner.cast_skill(1)
				elif owner._can[2] and tgt.defense < 5000 and not owner.is_armored \
						and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"tobi":
				if owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				elif owner._can[1] and tgt.role == "Frog":
					owner.cast_skill(1)
				else:
					if owner.can_gear03:
						owner.use_gear(3)
					owner.start_attack(0)
			"tobirama":
				if owner._can[3] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(3)
				elif owner._can[2] and tgt.role == "Frog" and owner.is_base_danger:
					owner.cast_skill(2)
				else:
					owner.start_attack(0)
			"tsunade":
				if owner.can_gear03:
					owner.use_gear(3)
				if tgt.role == "Frog" and owner._can[1] and not owner.is_armored and owner.is_base_danger:
					owner.cast_skill(1)
				else:
					owner.start_attack(0)
			_:
				owner.start_attack(0)
	return 1

static func _lee_priority(owner: Node2D, sp: Vector2, delta: float, rock: bool) -> int:
	if not owner.is_free():
		return 2
	var lv: int = owner.hachimon
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		return 2
	var open_target: bool = not tgt.is_armored and tgt.state != St.KNOCKDOWN and not tgt.is_sticking

	if ax < 128.0 or (rock and lv >= 5):
		if owner._can[1] and lv < 5:
			owner._face_towards(sp)
			owner.cast_skill(1)
			return 1
		if rock and owner._can_ougi2 and owner._ougi2_game_enabled() and tgt.defense < 5000 and open_target and lv >= 3:
			owner._face_towards(sp)
			owner.cast_ougi(2)
			return 1
		if owner.enemy_combat_point > owner.friend_combat_point \
				and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
				and not owner.is_healing:
			if ax < 160.0:
				owner._step_back2(delta)
			else:
				owner._play_loop(owner.idle_action)
			return 1
		if ax < 128.0 or (rock and lv >= 5):
			var walk_threshold: float = 46.0 if rock else 48.0
			if ax > walk_threshold or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			if owner._can_ougi1 and tgt.defense < 5000 and open_target and lv >= 1:
				owner._face_towards(sp)
				owner.cast_ougi(1)
				return 1
			if owner._can[2]:
				owner._face_towards(sp)
				owner.cast_skill(2)
				return 1
			if rock and owner._can[3] and lv >= 3:
				owner._face_towards(sp)
				owner.cast_skill(3)
				return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _kimimaro_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)

	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can[2] and tdef < 5000:
		if ax > 128.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 96.0:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if owner._can[1] and tdef < 5000:
		if ax > 128.0 or ay > 16.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if ax < 96.0:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(1)
		return 1
	if owner._can[3] and tdef < 5000:
		if ax > 48.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if ax < 128.0:
		if ax > 32.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _kisame_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null or tgt.role == "Frog":
		return 2
	var ax: float = absf(sp.x)
	var ay: float = absf(sp.y)
	var tdef: int = int(tgt.defense)
	var buffed: bool = int(owner._skill_change_buff) != 0
	if not (ax < 128.0 or owner.can_gear00):
		return 2

	if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
			and tdef < 5000 and not tgt.is_armored \
			and tgt.state != St.KNOCKDOWN and not tgt.is_sticking \
			and not buffed:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can_ougi1 and not owner.is_controlled and tdef < 5000 and not buffed:
		if ax > 48.0 or ay > 32.0:
			if owner.can_gear00:
				owner.use_gear(0)
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
			and not owner.is_healing and not owner.is_controlled and not buffed:
		if ax < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if owner._can[3] and not buffed:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[2] and tdef < 5000 and not buffed:
		if ax > 96.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.cast_skill(2)
		return 1
	if ax < 128.0:
		if ax > 64.0 or ay > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if owner._can[1] and tdef < 5000 and not buffed:
			owner._face_towards(sp)
			owner.cast_skill(1)
		else:
			owner._face_towards(sp)
			owner.start_attack(0)
		return 1
	return 2

static func _kakashi_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt != null and tgt.role != "Frog" and owner.is_free():
		var ax: float = absf(sp.x)
		var ay: float = absf(sp.y)
		if owner._can[3]:
			owner._face_towards(sp)
			owner.cast_skill(3)
			return 1
		if owner._can[2] and tgt.defense < 5000:
			owner._face_towards(sp)
			owner.cast_skill(2)
			return 1
		if owner.enemy_combat_point > owner.friend_combat_point \
				and absi(owner.enemy_combat_point - owner.friend_combat_point) > 3000 \
				and not owner.is_healing and not owner.is_controlled:
			if ax < 160.0:
				owner._step_back2(delta)
			else:
				owner._play_loop(owner.idle_action)
			return 1
		if ax < 128.0:
			if ax > 64.0 or ay > 32.0:
				owner._face_towards(sp)
				owner._move_towards(sp.normalized(), delta)
				return 1
			if owner._can_ougi2 and not owner.is_controlled and owner._ougi2_game_enabled() \
					and tgt.defense < 5000 and not tgt.is_armored \
					and tgt.state != St.KNOCKDOWN and not tgt.is_sticking:
				owner._face_towards(sp)
				owner.cast_ougi(2)
			elif owner._can_ougi1 and not owner.is_controlled and tgt.defense < 5000:
				owner._face_towards(sp)
				owner.cast_ougi(1)
			elif owner._can[1] and tgt.defense < 5000:
				owner._face_towards(sp)
				owner.cast_skill(1)
			else:
				owner._face_towards(sp)
				owner.start_attack(0)
			return 1
	return _kakashi_frog_tower(owner, delta)

static func _kakashi_frog_tower(owner: Node2D, delta: float) -> int:
	owner.main_target = null
	if not owner._find_enemy_2(["Frog"]):
		owner._find_enemy_2(["Tower"])
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		return 0
	var sp: Vector2 = owner._distance_to_target()
	if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
		owner._face_towards(sp)
		owner._move_towards(sp.normalized(), delta)
		return 1
	if owner.is_free():
		owner._face_towards(sp)
		if owner._can[3] and tgt.role == "Frog":
			owner.cast_skill(3)
		elif owner._can[1] and tgt.role == "Frog":
			owner.cast_skill(1)
		else:
			owner.start_attack(0)
	return 1

static func _kankuro_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var found1: bool = owner._has_mon("Karasu")
	var found2: bool = owner._has_mon("Sanshouuo")
	var found3: bool = owner._has_mon("Saso")
	if owner._can[3]:
		owner._face_towards(sp)
		owner.cast_skill(3)
		return 1
	if owner._can[1] and not found1:
		owner.cast_skill(1)
		return 1
	if owner._can_ougi1 and not found2:
		owner._face_towards(sp)
		owner.cast_ougi(1)
		return 1
	if owner._can_ougi2 and owner._ougi2_game_enabled() and not found3:
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 5000 \
			and not owner.is_healing:
		if absf(sp.x) < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if absf(sp.x) < 128.0:
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2

static func _chiyo_puppet_holding(owner: Node2D) -> bool:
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

static func _chiyo_priority(owner: Node2D, sp: Vector2, delta: float) -> int:
	if not owner.is_free():
		return 2
	var tgt: Node2D = _valid_node(owner.main_target)
	if tgt == null:
		return 2
	if owner._can_ougi1 and owner._buff_start_time <= 0.0:
		var count: int = int(0)
		for node in owner.get_tree().get_nodes_in_group("characters"):
			var h := node as Node2D
			if h == null or h == owner or h.is_dead or h.team != owner.team:
				continue
			if h.role != "Hero" and h.role != "Clone":
				continue
			if h.unit_name == "Chiyo":
				continue
			if h.global_position.x - owner.global_position.x <= ATTACK_RANGE:
				count += 1
		if count >= 1:
			owner.cast_ougi(1)
			return 1
	if owner._can_ougi2 and owner._ougi2_game_enabled() and tgt.defense < 5000 \
			and not tgt.is_armored and tgt.state != St.KNOCKDOWN \
			and not tgt.is_sticking:
		if absf(sp.x) > 96.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		if absf(sp.x) < 48.0:
			owner._step_back(delta)
			return 1
		owner._face_towards(sp)
		owner.cast_ougi(2)
		return 1
	if owner._can[1] and not owner._has_mon("Parents"):
		owner.cast_skill(1)
		return 1
	if owner.enemy_combat_point > owner.friend_combat_point \
			and absi(owner.enemy_combat_point - owner.friend_combat_point) > 5000 \
			and not owner.is_healing:
		if absf(sp.x) < 160.0:
			owner._step_back2(delta)
		else:
			owner._play_loop(owner.idle_action)
		return 1
	if absf(sp.x) < 128.0:
		if absf(sp.x) > 32.0 or absf(sp.y) > 32.0:
			owner._face_towards(sp)
			owner._move_towards(sp.normalized(), delta)
			return 1
		owner._face_towards(sp)
		owner.start_attack(0)
		return 1
	return 2
