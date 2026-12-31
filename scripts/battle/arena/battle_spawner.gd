class_name BattleSpawner
extends RefCounted

const TEAM_KONOHA := 1
const TEAM_AKATSUKI := 2
const TOWER_HP := 50000
const CENTER_HP := 80000
const UNIT_SCENE := "res://scenes/battle_unit.tscn"
const FROG_KONOHA_X := 13.0 * 32.0
const CUSTOM_SPAWN_KONOHA := Vector2(432.0, 240.0)
const CUSTOM_SPAWN_AKATSUKI := Vector2(2608.0, 240.0)
const GUARDIAN_TRIGGER := 0.8
const GUARDIAN_LEFT_X := 272.0
const GUARDIAN_SPAWN_Y := 80.0

var b: Node2D

func _init(battle: Node2D) -> void:
	b = battle

func build_squads(info: Dictionary) -> void:
	b._heroes.clear()
	b._team_heroes = {1: [], 2: []}
	var cfg: Node = b.get_node_or_null("/root/GameConfig")
	var player_team: int = TEAM_AKATSUKI if cfg != null and str(cfg.get("player_group")) == "Akatsuki" else TEAM_KONOHA
	var enemy_team: int = 3 - player_team
	b._player_team = player_team
	b._enemy_team = enemy_team

	var mode: Dictionary = b._mode
	var p_count: int = int(mode.get("players", 1))
	var e_count: int = int(mode.get("enemies", 1))
	var used: Array = []
	var p_names: Array = _roster_for(player_team, p_count, used)
	var e_names: Array = _roster_for(enemy_team, e_count, used)
	var p_points: Array = _spawn_points(info, player_team)
	var e_points: Array = _spawn_points(info, enemy_team)
	var p_pos: Array = _squad_positions(player_team, p_points, p_names.size())
	var e_pos: Array = _squad_positions(enemy_team, e_points, e_names.size())

	if bool(b.training_mode):
		var map_size: Vector2 = b._map_size
		var mid_x: float = map_size.x * 0.5
		var mid_y: float = clampf(map_size.y * 0.67, map_size.y * 0.45 + 16.0, map_size.y - 16.0)
		var dir: float = 1.0 if player_team == TEAM_KONOHA else -1.0
		p_pos = [Vector2(mid_x - 80.0 * dir, mid_y)]
		e_pos = [Vector2(mid_x + 80.0 * dir, mid_y)]

	var p_hero: Node2D = spawn_hero(str(p_names[0]), player_team, p_pos[0], true, "Player")
	var e_hero: Node2D = spawn_hero(str(e_names[0]), enemy_team, e_pos[0], false, "Enemy")
	b.player = p_hero
	b.enemy = e_hero
	if is_instance_valid(p_hero):
		var cam := Camera2D.new()
		cam.name = "Camera"
		b.add_child(cam)
		cam.global_position = p_hero.global_position
		cam.make_current()
		b._camera = cam
		var hud: Node = b.call("_hud")
		if hud != null:
			hud.call("set_player", p_hero)
	for i in range(1, p_names.size()):
		spawn_hero(str(p_names[i]), player_team, p_pos[i])
	for i in range(1, e_names.size()):
		spawn_hero(str(e_names[i]), enemy_team, e_pos[i])

func spawn_hero(unit_name: String, team: int, pos: Vector2, is_controlled: bool = false, node_name: String = "") -> Node2D:
	var resolved: Dictionary = UnitLoader.resolve(unit_name, "Ninja")
	if resolved.get("data") == null:
		push_warning("Battle: cannot spawn hero '%s'" % unit_name)
		return null
	var packed: PackedScene = load(UNIT_SCENE) as PackedScene
	if packed == null:
		return null
	var hero: Node2D = packed.instantiate() as Node2D
	if hero == null:
		return null
	if node_name != "":
		hero.name = node_name
	var mode: Dictionary = b._mode
	var mode_id: String = str(b.mode_id)
	var is_training: bool = bool(b.training_mode)
	var dummy_atk: bool = bool(b.training_dummy_attack)
	var respawn_sec: float = float(b.respawn_seconds)
	hero.unit_data = resolved["data"]
	hero.frames = resolved["frames"]
	hero.role = "Hero"
	hero.team = team
	hero.is_player = is_controlled
	hero.ai_enabled = (not is_controlled) and (not is_training or dummy_atk)
	if not is_controlled and team == int(b._enemy_team) and not is_training and GameModes.has_difficulty(mode_id):
		hero.call("set_difficulty_profile", b.difficulty_cfg)
	hero.reborn_enabled = true
	hero.reborn_time = respawn_sec
	hero._base_reborn = respawn_sec
	hero.gear_enabled = bool(mode.get("gear", true))
	hero.respawn_swap = bool(mode.get("respawn_swap", false))
	hero.fixed_reborn = bool(mode.get("fixed_reborn", false))
	hero.spawn_point = pos
	b.call("_apply_arena", hero)
	b.add_child(hero)
	hero.global_position = pos
	hero.call("_set_facing", 1 if team == TEAM_KONOHA else -1)
	var audio: Node = b.get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("preload_group", unit_name)
	if mode_id == "1v1":
		hero.coin = 3000
		hero.call("set_experience", 2500.0)
		hero.call("_increase_ckr", 25000)
		hero.call("set_hp", int(hero.max_hp))
	if bool(hero.ai_enabled):
		hero.call("try_instant_buy_gear")
	var on_died_cb := Callable(b, "_on_died")
	if not hero.died.is_connected(on_died_cb):
		hero.died.connect(on_died_cb)
	b._heroes.append(hero)
	b._team_heroes[team].append(hero)
	return hero

func swap_respawn_unit(hero: Node2D) -> void:
	if not is_instance_valid(hero):
		return
	var uname: String = str(hero.unit_name)
	var excluded := {uname: true}
	var form: String = BattleOverrides.transform_target(uname)
	if form != "":
		excluded[form] = true
	for base in BattleOverrides.TRANSFORMS:
		if str(BattleOverrides.TRANSFORMS[base]) == uname:
			excluded[base] = true
	var pool: Array = []
	for h in GameModes.HEROES:
		if not excluded.has(h):
			pool.append(h)
	if pool.is_empty():
		return
	hero.hachimon = 0
	hero.hearts = 0
	hero.call("load_unit", str(pool[randi() % pool.size()]))
	hero.call("reapply_gear_passives")

func spawn_towers(info: Dictionary) -> void:
	for meta in MapLoader.objects(info, "meta"):
		var tower_name: String = str(meta.get("name", ""))
		if tower_name == "":
			continue
		var team: int = TEAM_KONOHA if tower_name.begins_with("Konoha") else TEAM_AKATSUKI
		var tower: Node2D = _spawn_tower(meta, team)
		if tower != null:
			b._towers[team].append(tower)
	b._tower_total[1] = b._towers[1].size()
	b._tower_total[2] = b._towers[2].size()

func spawn_unit(unit_name: String, kind: String, spawn_role: String, unit_team: int, pos: Vector2) -> Node2D:
	var resolved: Dictionary = UnitLoader.resolve(unit_name, kind)
	if resolved.get("data") == null:
		push_warning("Battle: cannot spawn %s (kind %s)" % [unit_name, kind])
		return null
	var packed: PackedScene = load(UNIT_SCENE) as PackedScene
	if packed == null:
		return null
	var unit: Node2D = packed.instantiate() as Node2D
	if unit == null:
		return null
	unit.unit_data = resolved["data"]
	unit.frames = resolved["frames"]
	unit.role = spawn_role
	unit.team = unit_team
	unit.is_player = false
	unit.ai_enabled = false
	unit.reborn_enabled = false
	b.add_child(unit)
	unit.global_position = pos
	return unit

func spawn_frog_wave() -> void:
	var map_size: Vector2 = b._map_size
	_spawn_frog_side(TEAM_KONOHA, str(b.k_frog_name), FROG_KONOHA_X)
	_spawn_frog_side(TEAM_AKATSUKI, str(b.a_frog_name), map_size.x - FROG_KONOHA_X)

func on_tower_damaged(tower: Node2D) -> void:
	if not is_instance_valid(tower):
		return
	var hp_bar: Variant = tower.get("_hp_bar")
	if is_instance_valid(hp_bar):
		(hp_bar as Node2D).visible = true
	if bool(b.training_mode):
		return
	if float(tower.hp) / maxf(1.0, float(tower.max_hp)) > GUARDIAN_TRIGGER:
		return
	var t_team: int = int(tower.team)
	if bool(b.hardcore) and not bool(b._guardian_spawned.get(t_team, false)) and _is_center_tower(tower):
		spawn_guardian(t_team)

func spawn_guardian(for_team: int = -1, slot: int = 0) -> void:
	if for_team < 0:
		for_team = int(b._enemy_team)
	b._guardian_spawned[for_team] = true
	var map_size: Vector2 = b._map_size
	var guard_name: String = "Han" if (slot + randi()) % 2 == 0 else "Roshi"
	var home_x: float = (map_size.x - GUARDIAN_LEFT_X) if for_team == TEAM_AKATSUKI else GUARDIAN_LEFT_X
	var pos := Vector2(home_x, map_size.y - GUARDIAN_SPAWN_Y)
	if slot > 0:
		pos.x += float((slot % 3) - 1) * 48.0
	var guardian: Node2D = spawn_unit(guard_name, "Guardian", "Hero", for_team, pos)
	if guardian == null:
		return
	guardian.spawn_point = pos
	guardian.ai_enabled = true
	guardian.reborn_enabled = false
	guardian.gear_enabled = false
	guardian.main_pos_y = pos.y
	guardian.level = 6
	guardian.call("_update_hp_bottom")
	guardian.call("_set_facing", -1 if for_team == TEAM_AKATSUKI else 1)
	b.call("_apply_arena", guardian)
	var hud: Node = b.call("_hud")
	if hud != null:
		hud.call("track_minimap", guardian, "guardian")

func update_frog_tiers() -> void:
	var towers_map: Dictionary = b._towers
	var totals: Dictionary = b._tower_total
	var konoha: int = (towers_map[TEAM_KONOHA] as Array).size()
	var akatsuki: int = (towers_map[TEAM_AKATSUKI] as Array).size()
	var k_t1: int = int(ceil(float(maxi(1, int(totals[TEAM_KONOHA]))) * 2.0 / 3.0))
	var k_t2: int = int(ceil(float(maxi(1, int(totals[TEAM_KONOHA]))) / 3.0))
	var a_t1: int = int(ceil(float(maxi(1, int(totals[TEAM_AKATSUKI]))) * 2.0 / 3.0))
	var a_t2: int = int(ceil(float(maxi(1, int(totals[TEAM_AKATSUKI]))) / 3.0))
	if konoha <= k_t1:
		b.a_frog_name = "PainFrog"
		b.k_exp_bound = 50
	if konoha <= k_t2:
		b.a_frog_name = "ObitoFrog"
		b.k_exp_bound = 100
	if akatsuki <= a_t1:
		b.k_frog_name = "IzumoFrog"
		b.a_exp_bound = 50
	if akatsuki <= a_t2:
		b.k_frog_name = "KakashiFrog"
		b.a_exp_bound = 100
	b.exp_bound = int(b.k_exp_bound)
	for h in b._heroes:
		if not is_instance_valid(h):
			continue
		if int(h.team) == TEAM_KONOHA:
			h.battle_condition = konoha - akatsuki
			if konoha <= k_t2:
				h.is_base_danger = true
		else:
			h.battle_condition = akatsuki - konoha
			if akatsuki <= a_t2:
				h.is_base_danger = true

func _roster_for(team: int, count: int, used: Array) -> Array:
	var cfg: Node = b.get_node_or_null("/root/GameConfig")
	var side: String = "player" if team == int(b._player_team) else "enemy"
	var configured: Array = []
	if cfg != null:
		for n in cfg.call("roster", side):
			var s_n: String = str(n)
			configured.append(s_n if GameModes.HEROES.has(s_n) else "")

	var names: Array = []
	for i in count:
		var n: String = str(configured[i]) if i < configured.size() else ""
		if n != "" and not used.has(n):
			names.append(n)
			used.append(n)
		else:
			names.append("")
	for i in names.size():
		if str(names[i]) == "":
			names[i] = _pick_unused(used)
			if str(names[i]) != "":
				used.append(names[i])
	return names

func _squad_positions(_team: int, points: Array, count: int) -> Array:
	var out: Array = []
	for i in count:
		out.append(_point_at(points, i))
	return out

func _pick_unused(used: Array) -> String:
	var pool: Array = []
	for h in GameModes.HEROES:
		if not used.has(h):
			pool.append(h)
	if pool.is_empty():
		return str(GameModes.HEROES[randi() % GameModes.HEROES.size()])
	return str(pool[randi() % pool.size()])

func _spawn_points(info: Dictionary, team: int) -> Array:
	var names: Array = ["SpawnPoint01", "SpawnPoint02", "SpawnPoint03"] if team == TEAM_KONOHA else ["SpawnPoint04", "SpawnPoint05", "SpawnPoint06"]
	var points: Array = []
	for n in names:
		var p: Vector2 = _spawn_point(info, str(n))
		if p != Vector2.ZERO:
			points.append(p)
	var map_size: Vector2 = b._map_size
	if points.is_empty():
		points.append(Vector2(352.0, 160.0) if team == TEAM_KONOHA else Vector2(map_size.x - 384.0, 160.0))
	var mode: Dictionary = b._mode
	if bool(mode.get("spawn_4v4", false)):
		points.push_front(CUSTOM_SPAWN_KONOHA if team == TEAM_KONOHA else CUSTOM_SPAWN_AKATSUKI)
	return points

func _point_at(points: Array, index: int) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	return points[mini(index, points.size() - 1)]

func _spawn_point(info: Dictionary, wanted: String) -> Vector2:
	for ob in MapLoader.objects(info, "object"):
		if str(ob.get("name", "")) == wanted:
			return Vector2(float(ob.get("x", 0)), float(ob.get("y", 0)))
	return Vector2.ZERO

func _spawn_tower(meta: Dictionary, team: int) -> Node2D:
	var tower_name: String = str(meta.get("name", ""))
	var is_center: bool = tower_name.ends_with("Center")
	var pos := Vector2(
		float(meta.get("x", 0)) + float(meta.get("width", 0)) * 0.5,
		float(meta.get("y", 0)) + float(meta.get("height", 0)) * 0.5)
	var tower: Node2D = spawn_unit("CenterData" if is_center else "TowerData", "Tower", "Tower", team, pos)
	if tower == null:
		return null
	tower.sprite_anchor_y = 0.5
	var map_frames: SpriteFrames = _tower_frames(is_center)
	if map_frames != null:
		tower.frames = map_frames
		tower.sprite.sprite_frames = map_frames
	tower.call("_sync_sprite_offset")
	tower.name = tower_name
	tower.max_hp = CENTER_HP if is_center else TOWER_HP
	tower.hp = int(tower.max_hp)
	tower.call("_set_facing", -1 if team == TEAM_AKATSUKI else 1)
	tower.call("_update_hp_bar")
	var hp_bar: Variant = tower.get("_hp_bar")
	if is_instance_valid(hp_bar):
		(hp_bar as Node2D).visible = false
	tower.health_changed.connect(Callable(b, "_on_tower_damaged").bind(tower))
	tower.died.connect(Callable(b, "_on_tower_died"))
	return tower

func _tower_frames(is_center: bool) -> SpriteFrames:
	var atlas: String = "Unit/Tower/Tower%d" % int(b.map_id)
	var frame_name: String = "htower" if is_center else "tower"
	var tex: Texture2D = UiAtlas.texture(atlas, frame_name)
	if tex == null:
		return null
	var sf := SpriteFrames.new()
	sf.add_animation(&"Idle")
	sf.set_animation_loop(&"Idle", true)
	sf.set_animation_speed(&"Idle", 5.0)
	sf.add_frame(&"Idle", tex)
	sf.add_animation(&"Dead")
	sf.set_animation_loop(&"Dead", false)
	sf.set_animation_speed(&"Dead", 10.0)
	sf.add_frame(&"Dead", tex)
	return sf

func _spawn_frog_side(team: int, frog_name: String, base_x: float) -> void:
	var map_size: Vector2 = b._map_size
	var count: int = int(b.frog_count)
	var p_ref: Variant = b.get("player")
	var has_p: bool = is_instance_valid(p_ref)
	var min_y: float = float((p_ref as Node2D).arena_min_y) if has_p else map_size.y * 0.45
	var max_y: float = float((p_ref as Node2D).arena_max_y) if has_p else map_size.y
	for i in count:
		var lane: float = ((5.5 - float(i) / 1.5) * 32.0) if i < int(count / 2.0) else ((3.5 - float(i) / 1.5) * 32.0)
		var y: float = map_size.y - lane
		var frog: Node2D = spawn_unit(frog_name, "Frog", "Frog", team, Vector2(base_x, y))
		if frog == null:
			continue
		frog.main_pos_y = y
		frog.allow_skills = false
		frog.ai_enabled = true
		frog.arena_min_y = min_y
		frog.arena_max_y = max_y
		frog.call("_set_facing", 1 if team == TEAM_KONOHA else -1)

func _is_center_tower(tower: Node2D) -> bool:
	return str(tower.name).ends_with("Center")
