extends Node2D

const _BattleSpawner := preload("res://scripts/battle/arena/battle_spawner.gd")
const _BattleVfx := preload("res://scripts/battle/arena/battle_vfx.gd")
const _BattleAtmosphere := preload("res://scripts/battle/arena/battle_atmosphere.gd")

@export var map_id: int = 1
@export var mode_id: String = "1v1"
@export var respawn_seconds: float = 5.0
@export var frog_enabled: bool = true
@export var frog_interval: float = 15.0
@export var frog_count: int = 6
@onready var _map_layer: Node2D = get_node_or_null("MapLayer")
@onready var _battle_hud: BattleHUD = get_node_or_null("BattleHUD") as BattleHUD
var player: BattleCharacter = null
var enemy: BattleCharacter = null
var _camera: Camera2D = null
var _cam_focus: BattleCharacter = null
var _cam_focus_t := 0.0
var _cam_base_zoom := 2.25
var _cam_zoom_mult := 1.0
var _cam_zoom_target := 1.0
var _cam_zoom_hold := 0.0
var _base_time_scale := 1.0
var _hitstop_active := false
var _hitstop_token := 0

const TEAM_KONOHA := 1
const TEAM_AKATSUKI := 2
const FROG_KONOHA := "KotetsuFrog"
const FROG_AKATSUKI := "FemalePainFrog"
const DEFAULT_FROG_INTERVAL := 15.0
const BACKDROP_H := 128.0
const BACKDROP_Y := 192.0

var _spawner: RefCounted
var _vfx: RefCounted
var _atmosphere: RefCounted

var _finished := false
var _elapsed := 0.0
var _scores := {1: 0, 2: 0}
var _towers := {1: [], 2: []}
var _tower_total := {1: 0, 2: 0}
var _map_size := Vector2(3072, 320)
var _frog_timer := 0.0
var _guardian_spawned := {1: false, 2: false}

var directors_enabled := false
var _directors := {}

var cutin_enabled := true

var _bgm_index := 0
var _bgm_rotate := false
var _bgm_list: Array = []

var _backdrop_layer: CanvasLayer
var _backdrop: Sprite2D
var _backdrop_scale: float = 1.0
var _map_root: Node2D = null
var _using_baked_map: bool = false

var _mode := {}
var _heroes: Array = []
var _team_heroes := {1: [], 2: []}
var _player_team := TEAM_KONOHA
var _enemy_team := TEAM_AKATSUKI
var exp_bound := 25
var k_frog_name := FROG_KONOHA
var a_frog_name := FROG_AKATSUKI
var k_exp_bound := 25
var a_exp_bound := 25
var difficulty := "normal"
var difficulty_cfg: Dictionary = {}
var hardcore := false
var hardcore_music := false
var ougi2_enabled := true
var cheats := 0

var training_mode := false
var training_no_cd := false
var training_inf_chakra := false
var training_speed := false
var training_dummy_attack := false

func _init() -> void:
	_spawner = _BattleSpawner.new(self)
	_vfx = _BattleVfx.new(self)
	_atmosphere = _BattleAtmosphere.new()

func _enter_tree() -> void:
	BattleContext.register(self)

func _exit_tree() -> void:
	_restore_time_scale(true)
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and gm.has_signal("graphics_changed"):
		if gm.graphics_changed.is_connected(_apply_hd_filters):
			gm.graphics_changed.disconnect(_apply_hd_filters)
	if _atmosphere != null:
		_atmosphere.cleanup()
	BattleContext.clear(self)
	UnitLoader.clear_cache()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and not bool(audio.is_preload_enabled()):
		audio.clear_stream_cache()

func _ready() -> void:
	BattleContext.register(self, _battle_hud)
	_apply_config()
	_start_bgm()
	_build_backdrop()
	_setup_map()
	_setup_directors()
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and gm.has_signal("graphics_changed"):
		if not gm.graphics_changed.is_connected(_apply_hd_filters):
			gm.graphics_changed.connect(_apply_hd_filters)
	get_viewport().size_changed.connect(_set_camera_zoom)
	if frog_enabled:
		_spawner.spawn_frog_wave()
		_frog_timer = frog_interval

func _apply_config() -> void:
	var cfg := get_node_or_null("/root/GameConfig")
	if cfg != null:
		map_id = int(cfg.map_id)
		mode_id = str(cfg.mode)
		if not GameModes.has(mode_id):
			mode_id = "1v1"
		difficulty = str(cfg.difficulty) if GameModes.has_difficulty(mode_id) else "normal"
		if not GameModes.DIFFICULTIES.has(difficulty):
			difficulty = "normal"
	else:
		difficulty = "normal"
	_mode = GameModes.get_mode(mode_id)
	training_mode = bool(_mode.get("training", false))
	if training_mode or not GameModes.has_difficulty(mode_id):
		difficulty = "normal"
	difficulty_cfg = GameModes.get_difficulty(difficulty)
	hardcore = (difficulty == "hardcore") and GameModes.has_difficulty(mode_id)
	hardcore_music = bool(difficulty_cfg.get("hardcore_music", false)) and GameModes.has_difficulty(mode_id)
	cheats = int(_mode.get("cheats", 0))
	frog_interval = float(difficulty_cfg.get("frog_interval", DEFAULT_FROG_INTERVAL))
	directors_enabled = bool(difficulty_cfg.get("enemy_director", false)) and mode_id in ["3v3", "4v4"]
	if training_mode:
		frog_enabled = false
		directors_enabled = false
		hardcore = false
		hardcore_music = false
		training_no_cd = false
		training_inf_chakra = false
		training_speed = false
		training_dummy_attack = false
	respawn_seconds = float(_mode.get("respawn_seconds", respawn_seconds))
	ougi2_enabled = true

# ---------------------------------------------------------------------------
# Training Mode Controls
# ---------------------------------------------------------------------------

func set_training_no_cd(on: bool) -> void:
	training_no_cd = on

func set_training_inf_chakra(on: bool) -> void:
	training_inf_chakra = on

func set_training_speed(on: bool) -> void:
	training_speed = on
	for hero in _heroes:
		if hero != null and is_instance_valid(hero):
			hero.apply_training_speed(on)

func training_full_ckr() -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	player.ckr = 45000
	player.ckr2 = 50000
	player.chakra = player.max_chakra
	player.chakra_changed.emit(player.chakra, player.max_chakra)

func spawn_status_text(pos: Vector2, text: String, color: Color) -> void:
	_vfx.spawn_status_text(pos, text, color)

func training_max_level() -> void:
	if not is_instance_valid(player):
		return
	if player.level < BattleCharacter.MAX_LEVEL:
		player.set_experience(2500.0)
	if not player.is_dead:
		player.set_hp(player.max_hp)

func training_add_coin(amount := 3000) -> void:
	if not is_instance_valid(player):
		return
	player.coin += amount
	spawn_coin_display(player.global_position + Vector2(0, -player.body_h * 0.5), amount)

func set_training_dummy_attack(on: bool) -> void:
	training_dummy_attack = on
	if is_instance_valid(enemy):
		enemy.ai_enabled = on
		if not on:
			enemy._ai_walk_dir = Vector2.ZERO
			if not enemy.is_dead and enemy.state == BattleCharacter.St.WALK:
				enemy._play_loop(enemy.idle_action)

func training_heal_reset() -> void:
	for unit in [player, enemy]:
		if not is_instance_valid(unit):
			continue
		if unit.is_dead:
			unit._reborn_t = 0.0
			unit._revive()
		unit._clear_deheal()
		unit._break_stick()
		unit.catch_one = false
		unit.set_hp(unit.max_hp)
		unit.chakra = unit.max_chakra
		unit.chakra_changed.emit(unit.chakra, unit.max_chakra)
		unit._spawn_effect("hp_restore")
	if is_instance_valid(enemy):
		enemy.ai_enabled = training_dummy_attack
		if not training_dummy_attack:
			enemy._ai_walk_dir = Vector2.ZERO
			if enemy.state == BattleCharacter.St.WALK:
				enemy._play_loop(enemy.idle_action)

# ---------------------------------------------------------------------------
# Main Loop & BGM
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_tick_camera_focus(delta)
	_tick_camera_smooth(delta)
	if _atmosphere != null and _camera != null and is_instance_valid(_camera):
		_atmosphere.tick(delta, _camera.get_screen_center_position(), get_viewport().get_visible_rect().size)
	if _finished:
		return
	_elapsed += delta
	if frog_enabled:
		_frog_timer -= delta
		if _frog_timer <= 0.0:
			_frog_timer = frog_interval
			_spawner.spawn_frog_wave()
	for d in _directors.values():
		d.tick(delta)

func _start_bgm() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	audio.preload_group("Effect")
	if not hardcore_music:
		audio.play_bgm("res://assets/audio/Music/Battle1.ogg")
		return
	_bgm_index = 0
	_bgm_list = []
	for track_name in _hardcore_playlist():
		var path := "res://assets/audio/Music/%s.ogg" % track_name
		if ResourceLoader.exists(path):
			_bgm_list.append(path)
	if _bgm_list.is_empty():
		_bgm_list = ["res://assets/audio/Music/Battle1.ogg"]
	_bgm_rotate = true
	_play_rotating_bgm()
	if not audio.bgm_finished.is_connected(_on_bgm_finished):
		audio.bgm_finished.connect(_on_bgm_finished)

func _hardcore_playlist() -> Array:
	var id := clampi(map_id - 1, 0, 4)
	return ["Battle%d" % (2 + id * 3), "Battle%d" % (3 + id * 3), "Battle%d" % (1 + id * 3)]

func _play_rotating_bgm() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio == null or _bgm_list.is_empty():
		return
	audio.play_bgm(_bgm_list[_bgm_index % _bgm_list.size()], 0.0, false)

func _on_bgm_finished() -> void:
	if not _bgm_rotate or _finished or _bgm_list.is_empty():
		return
	_bgm_index = (_bgm_index + 1) % _bgm_list.size()
	_play_rotating_bgm()

# ---------------------------------------------------------------------------
# Queries, Map & Camera
# ---------------------------------------------------------------------------

func elapsed_seconds() -> float:
	return _elapsed

func set_frozen(frozen: bool) -> void:
	if frozen:
		_restore_time_scale()
	process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT

func team_score(team: int) -> int:
	return _scores.get(team, 0)

func team_tower_count(team: int) -> int:
	return _towers.get(team, []).size()

func _setup_map() -> void:
	var info := MapLoader.load_map(map_id)
	if info.is_empty():
		push_warning("Battle: map %d metadata not found" % map_id)
		return
	_build_map_layers(info)
	_set_arena(info)
	_spawner.build_squads(info)
	_set_camera_limits()
	_set_camera_zoom()
	if bool(_mode.get("towers", true)):
		_spawner.spawn_towers(info)
	if _atmosphere != null:
		_atmosphere.setup(self, map_id)
	_setup_minimap()

func _setup_minimap() -> void:
	var hud := _hud()
	if hud == null:
		return
	for team in _towers:
		for tower in _towers[team]:
			hud.track_minimap(tower, "tower")
	for hero in _heroes:
		hud.track_minimap(hero, "hero")

func _setup_directors() -> void:
	if not directors_enabled:
		return
	_directors[_enemy_team] = AIDirector.new(_enemy_team, self)

func director_order_for(unit: BattleCharacter) -> Dictionary:
	if not directors_enabled or unit == null:
		return {}
	var d: AIDirector = _directors.get(unit.team)
	if d == null:
		return {}
	return d.directive_for(unit)

func director_state() -> Dictionary:
	var out := {}
	for t in _directors:
		out[t] = _directors[t].state()
	return out

func team_units(for_team: int) -> Array:
	return _team_heroes.get(for_team, [])

func towers(for_team: int) -> Array:
	return _towers.get(for_team, [])

func tower_count_for(for_team: int) -> int:
	return _towers.get(for_team, []).size()

func map_mid_x() -> float:
	return _map_size.x * 0.5

func base_guard_x(for_team: int) -> float:
	return 11.0 * 32.0 if for_team == TEAM_KONOHA else _map_size.x - 11.0 * 32.0

func _set_arena(info: Dictionary) -> void:
	_map_size = MapLoader.map_pixel_size(info)
	if _map_size.x <= 0.0:
		_map_size = Vector2(3072, 320)

func _apply_arena(c: BattleCharacter) -> void:
	c.arena_min_x = 32.0
	c.arena_max_x = _map_size.x - 32.0
	c.arena_min_y = _map_size.y * 0.45
	c.arena_max_y = _map_size.y

func _set_camera_limits() -> void:
	var cam := _camera
	if cam == null:
		return
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(_map_size.x)
	cam.limit_bottom = int(_map_size.y)

func _set_camera_zoom() -> void:
	var cam := _camera
	if cam == null:
		return
	_cam_base_zoom = get_viewport().get_visible_rect().size.y / 320.0
	cam.zoom = Vector2.ONE * (_cam_base_zoom * _cam_zoom_mult)

func set_controlled_hero(hero: BattleCharacter) -> void:
	if hero == null or not is_instance_valid(hero) or hero == player:
		return
	player = hero
	if _camera != null and is_instance_valid(_camera):
		_camera.make_current()
	var h := _hud()
	if h != null:
		h.set_player(hero)
	_cam_focus = null
	_cam_focus_t = 0.0

func focus_camera_on_caster(hero: BattleCharacter, duration := 6.0) -> void:
	if hero == null or not is_instance_valid(hero) or hero == player or hero.is_dead:
		return
	if _cam_focus == hero:
		_cam_focus_t = maxf(_cam_focus_t, clampf(duration, 0.2, 10.0))
		return
	_cam_focus = hero
	_cam_focus_t = clampf(duration, 0.2, 10.0)
	_attach_camera_to(hero)

func _attach_camera_to(hero: BattleCharacter) -> void:
	if _camera == null or not is_instance_valid(_camera) \
			or hero == null or not is_instance_valid(hero):
		return
	_camera.make_current()

func _restore_camera_focus() -> void:
	_cam_focus = null
	_cam_focus_t = 0.0
	if is_instance_valid(player):
		_attach_camera_to(player)

func _tick_camera_smooth(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	var target_node: BattleCharacter = _cam_focus if is_instance_valid(_cam_focus) else player
	if target_node != null and is_instance_valid(target_node):
		var alpha: float = 1.0 - exp(-12.0 * delta)
		_camera.global_position = _camera.global_position.lerp(target_node.global_position, alpha)
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var zoom_fx_on: bool = gm == null or bool(gm.get("camera_zoom_fx"))
	if not zoom_fx_on:
		_cam_zoom_hold = 0.0
		_cam_zoom_target = 1.0
	if _cam_zoom_hold > 0.0:
		_cam_zoom_hold = maxf(0.0, _cam_zoom_hold - delta)
		if _cam_zoom_hold <= 0.0:
			_cam_zoom_target = 1.0
	if not is_equal_approx(_cam_zoom_mult, _cam_zoom_target):
		var z_alpha: float = 1.0 - exp(-9.0 * delta)
		_cam_zoom_mult = lerpf(_cam_zoom_mult, _cam_zoom_target, z_alpha)
		if absf(_cam_zoom_mult - _cam_zoom_target) < 0.002:
			_cam_zoom_mult = _cam_zoom_target
		_camera.zoom = Vector2.ONE * (_cam_base_zoom * _cam_zoom_mult)

func trigger_ougi_impact() -> void:
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var allow_stop: bool = gm != null and bool(gm.get("hit_stop"))
	var allow_zoom: bool = gm != null and bool(gm.get("camera_zoom_fx"))
	if allow_stop and not _hitstop_active and not _finished and not get_tree().paused:
		_base_time_scale = maxf(0.25, Engine.time_scale)
		_hitstop_active = true
		_hitstop_token += 1
		var my_token: int = _hitstop_token
		Engine.time_scale = 0.05
		var t: SceneTreeTimer = get_tree().create_timer(0.045, true, false, true)
		t.timeout.connect(func() -> void:
			if _hitstop_token == my_token:
				Engine.time_scale = _base_time_scale
				_hitstop_active = false)
	if allow_zoom:
		_cam_zoom_target = 1.06
		_cam_zoom_hold = 0.22

func _restore_time_scale(force_one: bool = false) -> void:
	_hitstop_token += 1
	_hitstop_active = false
	if force_one:
		_base_time_scale = 1.0
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = maxf(0.25, _base_time_scale)

func _tick_camera_focus(delta: float) -> void:
	if _cam_focus == null:
		return
	_cam_focus_t -= delta
	var caster := _cam_focus
	var done := _cam_focus_t <= 0.0 or not is_instance_valid(caster) or caster.is_dead
	if not done:
		done = caster.state != BattleCharacter.St.OATTACK \
			and caster.state != BattleCharacter.St.O2ATTACK
	if done:
		_restore_camera_focus()

func _build_backdrop() -> void:
	_backdrop_layer = CanvasLayer.new()
	_backdrop_layer.name = "Backdrop"
	_backdrop_layer.layer = -1
	add_child(_backdrop_layer)
	_backdrop = Sprite2D.new()
	_backdrop.name = "MapBackdrop"
	_backdrop.centered = false
	_backdrop_layer.add_child(_backdrop)
	_apply_backdrop_tier()
	get_viewport().size_changed.connect(_place_backdrop)

func _apply_backdrop_tier() -> void:
	if _backdrop == null or not is_instance_valid(_backdrop):
		return
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var preset: String = str(gm.get("preset")) if gm != null else "hd"
	var path: String = MapLoader.backdrop_path(map_id, preset)
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return
	_backdrop.texture = tex
	_backdrop_scale = maxf(1.0, float(tex.get_height()) / BACKDROP_H)
	_backdrop.texture_filter = HdAssets.desired_filter(gm, true)
	_place_backdrop()

func _place_backdrop() -> void:
	if _backdrop == null:
		return
	var s := get_viewport().get_visible_rect().size.y / 320.0
	var sc: float = s / maxf(1.0, _backdrop_scale)
	_backdrop.scale = Vector2(sc, sc)
	_backdrop.position = Vector2(0.0, (320.0 - BACKDROP_Y - BACKDROP_H) * s)

func _apply_hd_filters() -> void:
	_apply_backdrop_tier()
	if _using_baked_map:
		_apply_baked_map_tier()

func _build_map_layers(info: Dictionary) -> void:
	var map_parent: Node2D = _map_layer if is_instance_valid(_map_layer) else self
	if is_instance_valid(_map_layer):
		for child in _map_layer.get_children():
			child.queue_free()

	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var preset: String = str(gm.get("preset")) if gm != null else "hd"
	var chunks: Array = MapLoader.baked_chunks(map_id, preset)
	if chunks.is_empty():
		chunks = MapLoader.baked_chunks(map_id, "low")
	if not chunks.is_empty():
		_using_baked_map = true
		_map_root = Node2D.new()
		_map_root.name = "BakedMap"
		map_parent.add_child(_map_root)
		_apply_baked_map_tier()
		return

	_using_baked_map = false
	var packed := _map_scene()
	if packed != null:
		_spawn_tilemap_layers(packed, map_parent)
		return
	_build_map_layers_png(info, map_parent)

func _apply_baked_map_tier() -> void:
	if _map_root == null or not is_instance_valid(_map_root):
		return
	for child in _map_root.get_children():
		child.queue_free()
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var preset: String = str(gm.get("preset")) if gm != null else "hd"
	var chunks: Array = MapLoader.baked_chunks(map_id, preset)
	if chunks.is_empty():
		chunks = MapLoader.baked_chunks(map_id, "low")
	var tex_filter: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST if preset == "low" else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in range(chunks.size()):
		var c: Dictionary = chunks[i]
		var path: String = str(c["path"])
		var tex: Texture2D = load(path) as Texture2D
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.name = "BakedChunk_%d" % i
		spr.texture = tex
		spr.centered = false
		spr.position = Vector2(float(c["x"]), 0.0)
		spr.scale = Vector2(float(c["w"]) / maxf(1.0, float(tex.get_width())), float(c["h"]) / maxf(1.0, float(tex.get_height())))
		spr.texture_filter = tex_filter
		spr.z_index = -100
		spr.add_to_group("map_layer")
		_map_root.add_child(spr)

func _map_scene() -> PackedScene:
	var path := "res://assets/maps/%d.tmx" % map_id
	if ResourceLoader.exists(path):
		return load(path) as PackedScene
	return null

func _spawn_tilemap_layers(packed: PackedScene, map_parent: Node2D) -> void:
	var map_root := packed.instantiate() as Node2D
	if map_root == null:
		return
	map_root.name = "Map"
	map_parent.add_child(map_root)
	_map_root = map_root
	var z := -100
	for child in map_root.get_children():
		if not (child is TileMapLayer):
			continue
		var layer := child as TileMapLayer
		var layer_name := str(layer.name)
		if layer_name == "tower":
			layer.visible = false
			continue
		layer.add_to_group("map_layer")
		layer.z_index = z
		z += 10

func _build_map_layers_png(info: Dictionary, map_parent: Node2D) -> void:
	var center := MapLoader.map_pixel_size(info) * 0.5
	var z := -100
	for layer in info.get("layers", []):
		var layer_name := str(layer.get("name", ""))
		if layer_name == "tower":
			continue
		var tex := MapLoader.layer_texture(map_id, layer_name)
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "Map_" + layer_name
		sprite.texture = tex
		sprite.position = center
		sprite.z_index = z
		sprite.add_to_group("map_layer")
		map_parent.add_child(sprite)
		z += 10

# ---------------------------------------------------------------------------
# Match Events, Towers & Results
# ---------------------------------------------------------------------------

func swap_respawn_unit(hero: BattleCharacter) -> void:
	_spawner.swap_respawn_unit(hero)

func _on_tower_damaged(_hp: int, _max_hp: int, tower: BattleCharacter) -> void:
	_spawner.on_tower_damaged(tower)

func _on_tower_died(tower: BattleCharacter) -> void:
	if tower == null or not _towers.has(tower.team):
		return
	var hud := _hud()
	if is_instance_valid(tower.slayer):
		var s: BattleCharacter = tower.slayer
		if is_instance_valid(s.master_unit):
			s = s.master_unit
		if is_instance_valid(s) and s.role != "Frog":
			s.tower_kills += 1
			if hud != null:
				hud.report_kill(s.unit_name, "Tower", s.kill_num, true, s.team)
	if hud != null:
		hud.mark_tower_destroyed(tower)
	_towers[tower.team].erase(tower)
	_check_towers()

func _check_towers() -> void:
	if _finished or training_mode:
		return
	_spawner.update_frog_tiers()
	if _tower_total[1] == 0 and _tower_total[2] == 0:
		return
	if _towers[TEAM_KONOHA].is_empty():
		_end_match(TEAM_AKATSUKI)
	elif _towers[TEAM_AKATSUKI].is_empty():
		_end_match(TEAM_KONOHA)

func _end_match(winner_team: int) -> void:
	if _finished or training_mode:
		return
	_restore_time_scale()
	_finished = true
	var won := winner_team == _player_team
	var seconds := int(_elapsed)
	var is_hardcore := hardcore
	var has_diff := GameModes.has_difficulty(mode_id)
	var coin_mult: float = float(difficulty_cfg.get("coin_mult", 1.0)) if has_diff else 1.0
	var score := _result_score(player.kill_num - player.dead_num, seconds, is_hardcore)
	var reward: Dictionary = {}
	var save := get_node_or_null("/root/SaveGame")
	if save != null:
		reward = save.record_match(player.unit_name, won, player.kill_num, player.dead_num, seconds, score, is_hardcore, coin_mult)
	else:
		reward = {"reward": 0, "extra": 0, "total": 0, "rank": "Defeat" if not won else "C", "wins": 0, "new_best": false}
	var screen := ResultScreen.new()
	screen.name = "ResultScreen"
	add_child(screen)
	screen.setup({
		"won": won,
		"rank": str(reward.get("rank", "C")),
		"reward": reward,
		"score": score,
		"seconds": seconds,
		"hardcore": is_hardcore,
		"difficulty": difficulty,
		"has_difficulty": has_diff,
		"mode_id": mode_id,
		"coin_mult": coin_mult,
		"player": player,
		"heroes": _heroes,
		"player_team": _player_team,
	})

func _result_score(kill_dead: int, total_seconds: int, is_hardcore: bool) -> float:
	var minutes := total_seconds / 60.0
	if is_hardcore:
		if total_seconds > 900:
			return ((kill_dead / minutes) / 3.0) * 100.0
		return ((kill_dead - ((minutes - 15.0) * 3.0)) / 45.0) * 100.0
	if total_seconds > 600:
		return ((kill_dead / minutes) / 4.0) * 100.0
	return ((kill_dead - ((minutes - 10.0) * 4.0)) / 40.0) * 100.0

func _hud() -> BattleHUD:
	if _battle_hud != null and is_instance_valid(_battle_hud):
		return _battle_hud
	return BattleContext.hud()

func _report_kill(who: BattleCharacter) -> void:
	if not is_instance_valid(who.slayer):
		return
	var s: BattleCharacter = who.slayer
	if is_instance_valid(s.master_unit):
		s = s.master_unit
	if not is_instance_valid(s) or s == who or s.role == "Frog":
		return
	var hud := _hud()
	if hud != null:
		hud.report_kill(s.unit_name, who.unit_name, s.kill_num, false, s.team)

func _on_died(who: BattleCharacter) -> void:
	if _finished or who == null:
		return
	var winner := 3 - who.team
	_scores[winner] = _scores.get(winner, 0) + 1
	_report_kill(who)

	if training_mode:
		return

	var target := int(_mode.get("kill_target", 0))
	if target > 0 and int(_scores.get(winner, 0)) >= target:
		_end_match(winner)
		return

	if who.reborn_enabled:
		return
	_end_match(winner)

# ---------------------------------------------------------------------------
# Arena VFX & Ougi Cut-In Delegation (BattleVfx)
# ---------------------------------------------------------------------------

func spawn_damage_text(pos: Vector2, value: int, critical: int, incoming := false) -> void:
	_vfx.spawn_damage_text(pos, value, critical, incoming)

func spawn_heal_text(pos: Vector2, amount: int) -> void:
	_vfx.spawn_heal_text(pos, amount)

func spawn_coin_display(pos: Vector2, amount: int) -> void:
	_vfx.spawn_coin_display(pos, amount)

func play_ougi_cutin(unit_name: String, unit_team: int, play_voice := true,
		caster: BattleCharacter = null) -> void:
	_vfx.play_ougi_cutin(unit_name, unit_team, play_voice, caster)

func spawn_effect(effect_type: String, source: BattleCharacter) -> void:
	_vfx.spawn_effect(effect_type, source)

func spawn_afterimage_ghost(unit: BattleCharacter, tint: Color) -> void:
	_vfx.spawn_afterimage_ghost(unit, tint)

func spawn_impact_glow(pos: Vector2, color: Color, big: bool = false) -> void:
	_vfx.spawn_impact_glow(pos, color, big)
