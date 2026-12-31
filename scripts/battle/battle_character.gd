extends Node2D
class_name BattleCharacter

const _UnitAI := preload("res://scripts/battle/unit/unit_ai.gd")
const _UnitCombat := preload("res://scripts/battle/unit/unit_combat.gd")
const _UnitStats := preload("res://scripts/battle/unit/unit_stats.gd")
const _UnitTimeline := preload("res://scripts/battle/unit/unit_timeline.gd")
const _HIT_FLASH_SHADER := preload("res://assets/shaders/battle/character_hd2d.gdshader")
const _BattleAtmosphere := preload("res://scripts/battle/arena/battle_atmosphere.gd")

signal health_changed(hp: int, max_hp: int)
signal chakra_changed(chakra: float, max_chakra: float)
signal died(character: BattleCharacter)

const SPEED_SCALE := 0.375
const DEFAULT_BODY_W := 64
const DEFAULT_BODY_H := 64
const CRIT_RANGE := 50
const CRIT_RANGE_GEAR := 60
const LEVEL_UP := [
	{"exp": 500, "maxhp": 500, "attack": 9, "reborn": 1},
	{"exp": 1000, "maxhp": 1000, "attack": 18, "reborn": 2},
	{"exp": 1500, "maxhp": 2000, "attack": 27, "reborn": 3},
	{"exp": 2000, "maxhp": 2500, "attack": 36, "reborn": 4},
	{"exp": 2500, "maxhp": 3000, "attack": 45, "reborn": 5},
]
const MAX_LEVEL := 6
const MAP_ANCHOR := 32.0
const GROUND_EPS := 0.5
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

@export var unit_data: UnitData
@export var frames: SpriteFrames
@export var team: int = 1
@export var is_player: bool = false
@export var ai_enabled: bool = false
@export var role: String = "Hero"
@export var allow_skills: bool = true
@export var arena_min_x: float = 32.0
@export var arena_max_x: float = 3040.0
@export var arena_min_y: float = 32.0
@export var arena_max_y: float = 176.0
@export var reborn_enabled: bool = true
@export var reborn_time: float = 5.0
@export var respawn_swap: bool = false
@export var fixed_reborn: bool = false

var _ai: RefCounted
var _combat: RefCounted
var _timeline_ctrl: RefCounted
var _stats: RefCounted

var is_controlled := false
var controller: BattleCharacter = null
var _mc_saved := {}
var _mc_player_body := false
var _mc_left := 0.0
var _mc_handed := false
var _shintenshin_caught := false
var unit_name := ""
var display_name := ""
var state: int = St.IDLE
var facing := 1
var is_dead := false
var _ai_t := 0.0
var _ai_walk_dir := Vector2.ZERO
var _diff_cfg: Dictionary = {}
var _ai_hesitate_t := 0.0
var _ougi_roll_cd := 0.0

var max_hp := 100
var hp := 100
var defense := 0
var level := 1
var experience := 0.0
var walk_speed := 224.0
var body_w := float(DEFAULT_BODY_W)
var body_h := float(DEFAULT_BODY_H)
var combat_point := 0
var ckr := 0
var ckr2 := 0
var chakra: float = 100.0
var max_chakra: float = 100.0
var chakra_regen_bonus: float = 0.0
var _no_chakra_sfx_t: float = 0.0
var _base_fx_t: float = 0.0
var _flash_mat: ShaderMaterial = null
var _flash_t: float = 0.0
var _flash_dur: float = 0.07
var _afterimage_cd: float = 0.0
var coin := 50
var kill_num := 0
var dead_num := 0
var frog_num := 0
var total_damage := 0
var tower_kills := 0

var n_attack := _atk(0, "nAttack", 16, 48)
var skills := {}
var spc_skills := {}
var s_atk_cp := {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
var enemy_combat_point := 0
var friend_combat_point := 0
var battle_condition := 0
var is_base_danger := false

var _base_max_hp := 100
var _base_attack := 0
var _base_attack2 := 0
var _base_attack3 := 0
var _base_reborn := 5.0
var _base_walk_speed := 224.0
var ougi1_unlocked := false
var ougi2_unlocked := false
var ougi_locked := false

var actions := {}
var master_unit: BattleCharacter = null
var main_target: BattleCharacter = null
var slayer: BattleCharacter = null
var monster_array: Array[BattleCharacter] = []
var main_pos_y := 0.0

var knock_length := 0
var knock_direction := false
var hurt_from_left := false
var hurt_from_right := false
var is_invincible := false
var is_armored := false
var is_sticking := false
var is_shown := true
var is_healing := false
var attack_held := false
var _nattack_cut := false
var _nattack_hits := 0
var hit_one := false
var catch_one := false
var _is_suicide := false
var _suicide_reborn := false
var origin_y := 0.0
var sprite_anchor_y := 0.0
var sprite_anchor_x := 0.5
var mark_point := Vector2.ZERO
var start_point := Vector2.ZERO
var gravity_scale := 1.0
var _back_y := 0.0
var _dir_y := 0.0
var virtual_dir := Vector2.ZERO

var idle_action := "Idle"
var walk_action := "Walk"
var nattack_action := "nAttack"
var hurt_action := "Hurt"
var knock_action := "KnockDown"
var only_skill_locked := false
var all_attack_locked := false
var is_taunt := false
var has_armor_broken := false
var skill_action := {1: "skill01", 2: "skill02", 3: "skill03", 4: "skill04", 5: "skill05"}
var _skill_change_buff := 0
var _ca_saved := {}
var _ca_active := false
var _ca_timer := 0.0
var _mon_per := {}
var _mon_per_t := 0.0
var hachimon := 0
var _restore_t := 0.0
var hearts := 0:
	set(value):
		hearts = value
		if _stats != null:
			_stats.sync_heart_effect()
var sticker: BattleCharacter = null
var _phase_t := 0.0

var _action := ""
var _looping := false
var _timeline: Array = []
var _ti := 0
var _frame_t := 0.0
var _wait_t := 0.0
var _move_vel := Vector2.ZERO
var _move_t := 0.0
var _glide_reverse := false
var _glide_free := false
var _glide_time := 0.0
var _charge_collide := false
var _dead_removed := false
var _hold_t := 0.0
var _absorb_tw: Tween = null

var spawn_point := Vector2.ZERO
var _reborn_t := 0.0
var _reborn_skull: Sprite2D
var _reborn_label: Label

var _cd := {1: 0.0, 2: 0.0, 3: 0.0}
var _cd_max := {1: 0.0, 2: 0.0, 3: 0.0}
var _can := {1: true, 2: true, 3: true}
var _can_ougi1 := false
var _can_ougi2 := false
var _can_item := true
var _item_cd := 0.0
var _buff_skill_up := 0
var _buff_skill_t := 0.0
var _buff_hp := 0
var _buff_hp_t := 0.0
var _heal_t := 0.0
var _heal_buff_value := 0
var _buff_start_time := 0.0
var _heal_buff_t := 0.0

var gear_array: Array[int] = []
var gear_ckr_value := 0
var is_attack_gain_ckr := false
var is_gear_cd := false
var gear_recover_value := 0
var has_armor := false
var can_gear00 := false
var can_gear03 := false
var can_gear06 := false
var gear_enabled := true
var _gear_cd := {0: 0.0, 3: 0.0, 6: 0.0}
var _gear_ai_t := 2.0

var _cur_atk := _atk(0, "nAttack", 16, 48)
var _cur_hit := "n_hit"
var _is_basic := false
var mon_force_hit := ""

var _arc_active := false
var _arc_from := Vector2.ZERO
var _arc_to := Vector2.ZERO
var _arc_h := 0.0
var _arc_t := 0.0
var _arc_dur := 0.0
var _arc_kind := ""
var _arc_prev_state: int = St.IDLE
var _arc_freeze_t := 0.0

var _invuln_t := 0.0
var _invis_t := 0.0
var _speed_buff_t := 0.0

var _bullet_speed := 0.0
var _bullet_life := 0.0
var _bullet_hit_once := false
var _bullet_hit_list := {}
var _bullet_dealloc_on_hero := false
var _bullet_hit_tl: Array = []
var _bullet_hit_ti := 0
var _bullet_hit_frame_t := 0.0
var _bullet_hit_wait_t := 0.0
var _bullet_ground_y := 0.0
var _minato_rasengan_active := false
var _minato_s2_action := ""
var _minato_s2_stats := {}
var _bullet_arm_t := 0.0
var _bullet_tick_interval := 0.0
var _bullet_tick_t := 0.0
var _is_marker := false
var _pull_radius := 0.0
var _pull_speed := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite

var _hp_bar: Node2D
var _hp_fill: Sprite2D
var _hp_bottom: Sprite2D
var _shadow: Sprite2D
static var _shadow_tex: Texture2D = null
var _shadow_base_scale: float = 1.0
var _hd_scale: float = 1.0
var _cur_is_fx: bool = false
var _sprite_base_scale: Vector2 = Vector2.ONE
var _heart_effect: Sprite2D
var _bamen_effect: Sprite2D
var _bamen_off := 0.0
var _buff_aura: AnimatedSprite2D
var _deheal_value := 0
var _deheal_ticks := 0
var _deheal_tick := 0.0
var _deheal_slayer: BattleCharacter
var _deheal_fx: Node2D

static func _atk(value: int, type: String, rx: float, ry: float) -> Dictionary:
	return {"value": value, "type": type, "rx": rx, "ry": ry}

static func _to_int(v, fallback: int) -> int:
	var s := str(v)
	return int(s) if s.is_valid_int() else fallback

static func _truthy(v) -> bool:
	var s := str(v).strip_edges().to_lower()
	return s != "" and s != "0" and s != "false"

static func gear_cost(gear_type: int) -> int:
	if gear_type == 9:
		return 1000
	return 500 if gear_type % 3 == 0 else 1000

static func gear_name(gear_type: int) -> String:
	return "Gear%02d" % gear_type

func _init() -> void:
	_ai = _UnitAI.new(self)
	_combat = _UnitCombat.new(self)
	_timeline_ctrl = _UnitTimeline.new(self)
	_stats = _UnitStats.new(self)

func _ready() -> void:
	add_to_group("characters")
	if role == "Bullet" or role == "Trap":
		add_to_group("projectiles")

	if frames != null:
		sprite.sprite_frames = frames
	if sprite != null:
		sprite.centered = false
		if not sprite.frame_changed.is_connected(_sync_sprite_offset):
			sprite.frame_changed.connect(_sync_sprite_offset)
		if not sprite.animation_changed.is_connected(_sync_sprite_offset):
			sprite.animation_changed.connect(_sync_sprite_offset)
		if role in ["Hero", "Clone", "Mon", "Frog", "Tower"] and sprite.material == null:
			_flash_mat = ShaderMaterial.new()
			_flash_mat.shader = _HIT_FLASH_SHADER
			_flash_mat.set_shader_parameter("flash_amount", 0.0)
			sprite.material = _flash_mat
		_sync_sprite_offset()
		_apply_sprite_filter()
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and gm.has_signal("graphics_changed"):
		if not gm.graphics_changed.is_connected(_apply_sprite_filter):
			gm.graphics_changed.connect(_apply_sprite_filter)

	_parse_stats()
	hp = max_hp
	chakra = max_chakra
	_build_hp_bar()
	_setup_shadow()
	health_changed.emit(hp, max_hp)
	chakra_changed.emit(chakra, max_chakra)
	if spawn_point == Vector2.ZERO:
		spawn_point = global_position

	if role == "Hero" or role == "Clone" or role == "Mon" or role == "Tower" or role == "Frog":
		_play_loop(idle_action)

func _exit_tree() -> void:
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and gm.has_signal("graphics_changed"):
		if gm.graphics_changed.is_connected(_apply_sprite_filter):
			gm.graphics_changed.disconnect(_apply_sprite_filter)

func _apply_sprite_filter() -> void:
	if sprite == null:
		return
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var preset: String = str(gm.get("preset")) if gm != null else "hd"
	var qmode: int = 0 if preset == "low" else (1 if preset == "medium" else 2)
	var is_fx: bool = _cur_is_fx
	if qmode == 0:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _flash_mat != null:
		_flash_mat.set_shader_parameter("quality_mode", qmode)
		_flash_mat.set_shader_parameter("is_hd_effect", 1 if is_fx else 0)
		var battle: Node = BattleContext.battle()
		var mid: int = int(battle.map_id) if (battle != null and "map_id" in battle) else 1
		var rim: Dictionary = _BattleAtmosphere.rim_light_for_map(mid)
		_flash_mat.set_shader_parameter("rim_color", rim.get("color", Color("#FFF2B8")))
		_flash_mat.set_shader_parameter("rim_strength", clampf(float(rim.get("strength", 0.32)) * 0.45, 0.12, 0.22))

func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	_tick_visual_juice(delta)
	_stats.tick_timers(delta)
	_stats.update_healing_flag()
	if is_player and not ai_enabled:
		if Input.is_action_just_pressed("attack"):
			press_attack()
		if Input.is_action_just_released("attack"):
			release_attack()
		if Input.is_action_just_pressed("item"):
			use_item()
	_combat.tick_deheal(delta)
	if _pull_radius > 0.0 and not is_dead:
		_combat.apply_pull(delta)
	_update_shadow()

	if state == St.DEAD and _reborn_t > 0.0:
		_tick_reborn(delta)
		return

	if role == "Bullet" or role == "Trap":
		if is_dead:
			_timeline_ctrl.drive_timeline(delta)
		else:
			_combat.process_projectile(delta)
		return

	if _arc_active:
		_process_arc(delta)

	if _move_t > 0.0:
		var step := minf(delta, _move_t)
		_move_t -= delta
		_move_vel_apply(step)
		if _move_t <= 0.0:
			_end_glide()

	if _charge_collide:
		_timeline_ctrl.charge_stop_check()

	if state == St.DEAD or is_dead:
		_timeline_ctrl.drive_timeline(delta)
		return

	if state in [St.IDLE, St.WALK, St.NATTACK]:
		if is_player and not ai_enabled:
			_handle_input(delta)
		elif ai_enabled:
			_ai.ai_throttled(delta)
	if ai_enabled and state == St.WALK and _ai_walk_dir != Vector2.ZERO:
		_walk_step(_ai_walk_dir, delta)
	else:
		_ai_walk_dir = Vector2.ZERO

	_timeline_ctrl.drive_timeline(delta)

# ---------------------------------------------------------------------------
# Movement, Input & Core State
# ---------------------------------------------------------------------------

func _is_move_free() -> bool:
	return state == St.IDLE or state == St.WALK

func is_free() -> bool:
	return state == St.IDLE or state == St.WALK or state == St.NATTACK

func is_guardian() -> bool:
	return unit_name in ["Roshi", "Han"]

func has_armor_meta() -> bool:
	return has_armor

func _move_vel_apply(delta: float) -> void:
	var next := global_position + _move_vel * delta
	next.x = clampf(next.x, arena_min_x, arena_max_x)
	global_position = next

func _end_glide() -> void:
	if _glide_reverse:
		_glide_reverse = false
		_move_vel = -_move_vel
		_move_t = _glide_time
		return
	if _glide_free:
		_glide_free = false
		despawn()

func _process_arc(delta: float) -> void:
	if _arc_dur <= 0.0:
		_arc_active = false
		return
	if _arc_freeze_t > 0.0:
		_arc_freeze_t -= delta
		return
	_arc_t += delta
	var p := clampf(_arc_t / _arc_dur, 0.0, 1.0)
	var pos := _arc_from.lerp(_arc_to, p)
	pos.y -= 4.0 * _arc_h * p * (1.0 - p)
	global_position = pos
	if p >= 1.0:
		_arc_active = false
		global_position = _arc_to
		_on_arc_done()

func _on_arc_done() -> void:
	trigger_squash_stretch(Vector2(1.10, 0.90))
	if _arc_kind == "float":
		_combat.knockdown()
	elif _arc_kind == "jump":
		if not _looping and _ti < _timeline.size():
			state = _arc_prev_state
		else:
			state = St.IDLE
			_play_loop(idle_action)

func trigger_hit_flash(duration: float = 0.07) -> void:
	if _flash_mat == null:
		return
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and not bool(gm.get("hit_flash")):
		return
	_flash_dur = maxf(0.01, duration)
	_flash_t = _flash_dur
	_flash_mat.set_shader_parameter("flash_amount", 0.85)

func trigger_squash_stretch(target_scale: Vector2) -> void:
	if sprite == null:
		return
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null and not bool(gm.get("squash_stretch")):
		return
	sprite.scale = _sprite_base_scale * target_scale

func _tick_visual_juice(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		if _flash_mat != null:
			_flash_mat.set_shader_parameter("flash_amount", (_flash_t / _flash_dur) * 0.85 if _flash_t > 0.0 else 0.0)
	if sprite != null and sprite.scale != _sprite_base_scale:
		var gm: Node = get_node_or_null("/root/GraphicsManager")
		if gm != null and not bool(gm.get("squash_stretch")):
			sprite.scale = _sprite_base_scale
		else:
			var a: float = 1.0 - exp(-16.0 * delta)
			sprite.scale = sprite.scale.lerp(_sprite_base_scale, a)
			if sprite.scale.distance_to(_sprite_base_scale) < 0.005:
				sprite.scale = _sprite_base_scale
	if _afterimage_cd > 0.0:
		_afterimage_cd = maxf(0.0, _afterimage_cd - delta)
	elif role == "Hero" and not is_dead and is_shown:
		var gm: Node = get_node_or_null("/root/GraphicsManager")
		if gm != null and bool(gm.get("afterimage")):
			var is_fast_move: bool = _move_t > 0.0 and absf(_move_vel.x) >= 180.0
			var is_ougi_or_jump: bool = state in [St.JUMP, St.OATTACK, St.O2ATTACK]
			if is_fast_move or is_ougi_or_jump:
				_afterimage_cd = 0.05
				var battle: Node = BattleContext.battle()
				if battle != null and battle.has_method("spawn_afterimage_ghost"):
					var tint: Color = Color("#F2A900") if state in [St.OATTACK, St.O2ATTACK] else (Color("#1E88E5") if team == 1 else Color("#D92B2B"))
					battle.call("spawn_afterimage_ghost", self, tint)

func _handle_input(delta: float) -> void:
	if is_dead:
		return
	if _is_move_free():
		var dir := Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_up", "move_down")) + virtual_dir
		if dir.length() > 0.01:
			_walk_step(dir, delta)
			if absf(dir.x) > 0.01:
				_set_facing(1 if dir.x > 0.0 else -1)
			if state != St.WALK:
				_play_loop(walk_action)
		else:
			if state != St.IDLE:
				_play_loop(idle_action)

	if Input.is_action_just_pressed("skill1"):
		cast_skill(1)
	elif Input.is_action_just_pressed("skill2"):
		cast_skill(2)
	elif Input.is_action_just_pressed("skill3"):
		cast_skill(3)
	elif Input.is_action_just_pressed("ougi1"):
		cast_ougi(1)
	elif Input.is_action_just_pressed("ougi2"):
		cast_ougi(2)

func _move_towards(dir: Vector2, _delta: float = 0.0) -> void:
	if state != St.WALK:
		_play_loop(walk_action)
	var m := maxf(absf(dir.x), absf(dir.y))
	_ai_walk_dir = dir / m if m > 0.0001 else Vector2.ZERO

func _walk_step(dir: Vector2, delta: float) -> void:
	var step := walk_speed * SPEED_SCALE * delta
	var next := global_position + dir * step
	next.x = clampf(next.x, arena_min_x, arena_max_x)
	next.y = clampf(next.y, arena_min_y, arena_max_y)
	if ai_enabled and is_healing:
		var line := _own_base_line()
		if team == 1:
			next.x = minf(next.x, line)
		else:
			next.x = maxf(next.x, line)
	global_position = next
	if absf(dir.x) > 0.0001:
		_set_facing(1 if dir.x > 0.0 else -1)

# ---------------------------------------------------------------------------
# Arena & Base Geometry
# ---------------------------------------------------------------------------

func _map_width() -> float:
	return arena_max_x + 32.0

func _own_base_line() -> float:
	return TILE * 11.0 if team == 1 else _map_width() - TILE * 11.0

func _push_gate_x() -> float:
	return _map_width() - TILE * 36.0 if team == 1 else TILE * 36.0

func _in_own_base() -> bool:
	var line := _own_base_line()
	if team == 1:
		return global_position.x <= line
	return global_position.x >= line

func _in_enemy_base() -> bool:
	if team == 1:
		return global_position.x >= arena_max_x + 32.0 - TILE * 2.0
	return global_position.x <= TILE * 2.0

# ---------------------------------------------------------------------------
# Reborn & Ownership
# ---------------------------------------------------------------------------

func _finish_dead() -> void:
	if _dead_removed:
		return
	_dead_removed = true
	if reborn_enabled and role == "Hero":
		_start_reborn()
		return
	queue_free()

func _start_reborn() -> void:
	is_shown = false
	_invis_t = 0.0
	if sprite:
		sprite.visible = true
		sprite.modulate.a = 1.0
	if _hp_bar:
		_hp_bar.visible = false
	if _heart_effect != null and is_instance_valid(_heart_effect):
		_heart_effect.visible = false
	if _bamen_effect != null and is_instance_valid(_bamen_effect):
		_bamen_effect.visible = false
	_reborn_t = 3.0 if _suicide_reborn else maxf(0.5, reborn_time)
	_suicide_reborn = false

	var corpse_y := _corpse_center_y()
	_reborn_skull = Sprite2D.new()
	_reborn_skull.texture = UiAtlas.texture("Report", "skull.png")
	_reborn_skull.position = Vector2(0, corpse_y)
	_reborn_skull.z_index = 120
	add_child(_reborn_skull)

	_reborn_label = Label.new()
	_reborn_label.text = str(int(ceil(_reborn_t)))
	_reborn_label.add_theme_font_size_override("font_size", 14)
	_reborn_label.add_theme_color_override("font_color", Color.WHITE)
	_reborn_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_reborn_label.add_theme_constant_override("outline_size", 3)
	_reborn_label.position = Vector2(9, corpse_y - 10.0)
	_reborn_label.z_index = 121
	add_child(_reborn_label)

func _corpse_center_y() -> float:
	var h := body_h
	if sprite != null and sprite.sprite_frames != null:
		var anim := sprite.animation
		if sprite.sprite_frames.has_animation(anim):
			var count := sprite.sprite_frames.get_frame_count(anim)
			if count > 0:
				var tex := sprite.sprite_frames.get_frame_texture(anim, clampi(sprite.frame, 0, count - 1))
				if tex != null:
					h = float(tex.get_height()) / maxf(1.0, _hd_scale)
	return -h * 0.5

func _tick_reborn(delta: float) -> void:
	_reborn_t -= delta
	if _reborn_label != null:
		_reborn_label.text = str(maxi(0, int(ceil(_reborn_t))))
	if _reborn_t <= 0.0:
		_revive()

func _revive() -> void:
	is_dead = false
	state = St.IDLE
	_dead_removed = false
	hit_one = false
	catch_one = false
	is_sticking = false
	is_invincible = false
	is_armored = unit_name in BattleOverrides.BASE_ARMOR
	is_taunt = false
	has_armor_broken = false
	only_skill_locked = false
	all_attack_locked = false
	_hold_t = 0.0
	origin_y = 0.0
	_arc_active = false
	_arc_freeze_t = 0.0
	_move_t = 0.0
	_charge_collide = false
	_cur_hit = ""
	sticker = null
	_phase_t = 0.0
	modulate.a = 1.0
	resume_action()
	_stats.reapply_gear_on_reborn()
	if respawn_swap:
		var battle := BattleContext.battle()
		if battle != null and battle.has_method("swap_respawn_unit"):
			battle.swap_respawn_unit(self)
	if _reborn_skull != null:
		_reborn_skull.queue_free()
		_reborn_skull = null
	if _reborn_label != null:
		_reborn_label.queue_free()
		_reborn_label = null
	global_position = spawn_point
	modulate.a = 1.0
	_set_visible(true)
	set_hp(max_hp)
	chakra = max_chakra
	chakra_changed.emit(chakra, max_chakra)
	_set_facing(1 if team == 1 else -1)
	_play_loop(idle_action)
	health_changed.emit(hp, max_hp)
	if level < 4:
		add_experience(_stats.exp_bound())

func owner_hero() -> BattleCharacter:
	var hero := self
	var guard := 0
	while hero != null and is_instance_valid(hero.master_unit) and guard < 8:
		hero = hero.master_unit
		guard += 1
	return hero

func is_player_owned() -> bool:
	if is_player:
		return true
	var hero := owner_hero()
	return hero != null and hero.is_player

func _kill_owner(from: BattleCharacter) -> BattleCharacter:
	var hero: BattleCharacter = from.owner_hero() if from != null else null
	if hero != null and hero.is_controlled and is_instance_valid(hero.controller):
		return hero.controller
	return hero

# ---------------------------------------------------------------------------
# Attack, Skill & Ougi Entry Points
# ---------------------------------------------------------------------------

func start_attack(_kind: int) -> void:
	if not _is_move_free() or is_dead:
		return
	if all_attack_locked and not only_skill_locked:
		return
	if not actions.has("nAttack"):
		return
	_cur_atk = n_attack.duplicate()
	_cur_atk.value = int(_cur_atk.value)
	_cur_hit = ""
	_nattack_hits = 0
	_nattack_cut = false
	_start_action(nattack_action, St.NATTACK)
	_swing_attached_susanoo()

func press_attack() -> void:
	attack_held = true
	start_attack(0)

func release_attack() -> void:
	attack_held = false
	if _action == nattack_action:
		_nattack_cut = true

func _nattack_detonates() -> bool:
	var act: Dictionary = actions.get(nattack_action, {})
	for step in act.get("steps", []):
		if str(step.get("type", "")) == "setDetonation":
			return true
	return false

func _swing_attached_susanoo() -> void:
	if unit_name != "ImmortalSasuke":
		return
	for mo in monster_array:
		if mo != null and is_instance_valid(mo) and mo.unit_name == "SasukeSusano" \
				and not mo.is_dead:
			mo.start_attack(0)

func cast_skill(idx: int) -> void:
	if not is_free() or is_dead:
		return
	if all_attack_locked:
		return
	if is_player and only_skill_locked:
		return
	if idx < 1 or idx > 3:
		return
	var action_name: String = skill_action.get(idx, "skill%02d" % idx)
	if not actions.has(action_name):
		return
	if BattleOverrides.skill_locked(self, idx, false):
		return
	if role == "Hero" and not has_enough_chakra(idx):
		if is_player and _no_chakra_sfx_t <= 0.0:
			_no_chakra_sfx_t = 0.35
			var audio: Node = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.call("play_sfx", "res://assets/audio/Menu/cancel.ogg")
			var battle: Node = BattleContext.battle()
			if battle != null and battle.has_method("spawn_status_text"):
				battle.call("spawn_status_text", global_position + Vector2(0.0, -body_h * 0.7), "NO CHAKRA", Color("#1E88E5"))
			var hud_node: Node = BattleContext.hud()
			if hud_node != null and hud_node.has_method("flash_no_chakra"):
				hud_node.call("flash_no_chakra")
		return
	if not cooldown_bypass():
		if not _can[idx]:
			return
		_can[idx] = false
		_cd[idx] = _cd_max[idx]
	if role == "Hero" and not chakra_bypass():
		spend_chakra(skill_chakra_cost(idx))
	var atk: Dictionary = skills.get(idx, _atk(0, "aAttack", 32, 48)).duplicate()
	_cur_atk = atk
	_cur_hit = ""
	_stats.reveal_on_cast()
	_start_action(action_name, St.SATTACK)

func cast_ougi(idx: int, force := false) -> void:
	if is_dead:
		return
	if not force:
		if not is_free():
			return
		if all_attack_locked:
			return
		if ougi_locked and is_player:
			return
		if BattleOverrides.skill_locked(self, idx, true):
			return
		if ai_enabled and not is_player and not _diff_cfg.is_empty():
			var ougi_chance := _diff_float("use_ougi_chance", 1.0)
			if ougi_chance < 1.0:
				if _ougi_roll_cd > 0.0:
					return
				if randf() > ougi_chance:
					_ougi_roll_cd = 1.5
					return
		if not cooldown_bypass():
			if idx == 1:
				if ckr < 15000 or not ougi1_unlocked:
					return
				ckr -= 15000
			else:
				if ckr2 < 25000 or not ougi2_unlocked:
					return
				ckr2 -= 25000
	var action_name: String = skill_action.get(idx + 3, "skill%02d" % (idx + 3))
	if not actions.has(action_name):
		return
	var atk: Dictionary = skills.get(idx + 3, _atk(0, "aAttack", 32, 48)).duplicate()
	_cur_atk = atk
	_cur_hit = ""
	_stats.reveal_on_cast()
	_start_action(action_name, St.OATTACK if idx == 1 else St.O2ATTACK)

func _cast_lock() -> void:
	_action = ""
	_timeline = []
	_wait_t = 0.0
	_looping = true
	state = St.SATTACK

func _summon_lock_release() -> void:
	if is_dead:
		return
	state = St.IDLE
	catch_one = false
	_play_loop(idle_action)

func _detonate() -> void:
	_die()

# ---------------------------------------------------------------------------
# Unit Loading, Transformation & Spawning
# ---------------------------------------------------------------------------

func load_unit(new_unit: String, kind: String = "Ninja") -> void:
	var resolved := UnitLoader.resolve(new_unit, kind)
	if resolved.data == null:
		push_warning("BattleCharacter: cannot load unit '%s'" % new_unit)
		return
	resume_action()
	unit_data = resolved.data
	frames = resolved.frames
	if frames != null and sprite != null:
		sprite.sprite_frames = frames
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.preload_group(new_unit)
	actions.clear()
	_parse_stats()
	_reapply_level()
	hp = max_hp
	if _hp_bar != null:
		_hp_bar.queue_free()
		_hp_bar = null
		_hp_fill = null
		_hp_bottom = null
	_build_hp_bar()
	health_changed.emit(hp, max_hp)
	_play_loop(idle_action)

func transform_form(play_idle := true) -> void:
	var next := BattleOverrides.transform_target(unit_name)
	if next == "":
		return
	var resolved := UnitLoader.resolve(next)
	if resolved.data == null:
		return
	var was_lee := unit_name in ["Lee", "RockLee"]
	resume_action()
	var old_hp := hp
	var old_max_hp := max_hp
	var old_nattack_value := int(n_attack.value)
	unit_data = resolved.data
	frames = resolved.frames
	if frames != null:
		sprite.sprite_frames = frames
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.preload_group(next)
	actions.clear()
	_parse_stats()
	_reapply_level()
	max_hp = maxi(1, old_max_hp)
	n_attack.value = old_nattack_value
	hp = clampi(old_hp, 1, max_hp)
	_update_hp_bar()
	_update_hp_bottom()
	health_changed.emit(hp, max_hp)
	_sync_sprite_offset()
	if was_lee and hachimon >= 3:
		_attach_buff_aura("bmBuff")
	if play_idle:
		if state != St.DEAD:
			state = St.IDLE
		_play_loop(idle_action)

func _spawn_effect(effect_type: String) -> void:
	var battle := BattleContext.battle()
	if battle != null and battle.has_method("spawn_effect"):
		battle.spawn_effect(effect_type, self)

func _play_sound(path: String, is_voice := false) -> void:
	if path == "" or not _sound_audible():
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	if is_voice:
		audio.play_voice(path)
	else:
		audio.play_sfx(path)

func _sound_audible() -> bool:
	if is_player:
		return true
	var battle := BattleContext.battle()
	if battle == null:
		return false
	var listener: Node2D = battle.get("player")
	if listener == null or not is_instance_valid(listener):
		return false
	var vp := get_viewport().get_visible_rect().size
	var scale_s := vp.y / 320.0
	var half := vp.x / maxf(0.001, scale_s) * 0.5
	return absf(global_position.x - listener.global_position.x) < half

func _spawn(unit_name_to_spawn: String, kind: String, spawn_role: String = "Mon") -> BattleCharacter:
	var resolved := UnitLoader.resolve(unit_name_to_spawn, kind)
	if resolved.data == null:
		print("[%s] cannot spawn '%s' (kind %s)" % [display_name, unit_name_to_spawn, kind])
		return null
	var scene_path := "res://scenes/battle_unit.tscn"
	var packed: PackedScene = load(scene_path)
	var unit: BattleCharacter
	if packed != null:
		unit = packed.instantiate()
	else:
		unit = BattleCharacter.new()
		var s := AnimatedSprite2D.new()
		s.name = "Sprite"
		s.offset = Vector2(0, -24)
		unit.add_child(s)
	unit.unit_data = resolved.data
	unit.frames = resolved.frames
	unit.team = team
	unit.role = spawn_role
	unit.arena_min_x = arena_min_x
	unit.arena_max_x = arena_max_x
	unit.arena_min_y = arena_min_y
	unit.arena_max_y = arena_max_y
	var parent := _battle_root()
	if parent == null:
		return null
	parent.add_child(unit)
	return unit

func _battle_root() -> Node:
	var battle := BattleContext.battle()
	return battle if battle != null else get_parent()

func spawn_mon(mon_name: String) -> void:
	if mon_name == "":
		return
	var spawn_spec := BattleOverrides.mon_spawn(mon_name)
	var delay := float(spawn_spec.get("delay", 0.0))
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(_spawn_mon_now.bind(mon_name))
		return
	_spawn_mon_now(mon_name)

func _spawn_mon_now(mon_name: String) -> void:
	if mon_name == "" or is_dead or not is_instance_valid(self):
		return
	var kind := "Mon"
	var spec := BattleOverrides.mon_spawn(mon_name)
	var attach := bool(spec.get("attach", false))
	var dx := float(spec.get("dx", 32.0))
	if not attach:
		dx *= (1.0 if facing > 0 else -1.0)
	var dy := float(spec.get("dy", 0.0))
	var tier := _mon_tier(mon_name)
	var spawn_role := "Trap" if tier == "static" else "Mon"
	var unit := _spawn(mon_name, kind, spawn_role)
	if unit == null:
		unit = _spawn(mon_name, "Kugutsu", spawn_role)
	if unit == null:
		unit = _spawn(mon_name, "Kuchiyose", spawn_role)
	if unit == null:
		return
	if attach:
		unit.reparent(self)
		unit.position = Vector2(dx, dy)
		unit.z_index = int(spec.get("z", 0))
		unit.is_invincible = true
	else:
		var base_y := global_position.y
		if bool(spec.get("at_origin", false)) and origin_y != 0.0:
			base_y = origin_y
		unit.global_position = Vector2(
			clampf(global_position.x + dx, arena_min_x, arena_max_x), base_y + dy)
		if spec.has("z"):
			unit.z_index = int(spec["z"])
	unit._set_facing(facing)
	unit.master_unit = self
	if mon_name == "HiraishinMark":
		_can[1] = true
		_cd[1] = 0.0
	var pull: Dictionary = spec.get("pull", {})
	if not pull.is_empty():
		unit._pull_radius = float(pull.get("radius", 160.0))
		unit._pull_speed = float(pull.get("speed", 300.0))
	if not attach:
		unit.is_invincible = true
	var glide: Dictionary = spec.get("glide", {})
	if not glide.is_empty():
		unit._move_vel = Vector2(
			(1.0 if facing > 0 else -1.0) * float(glide.get("speed", 0.0)), 0.0)
		unit._move_t = float(glide.get("time", 1.0))
		unit._glide_time = unit._move_t
		unit._glide_reverse = bool(glide.get("reverse", false))
		unit._glide_free = bool(glide.get("free", false))
	if bool(spec.get("hidden_from_opponent", false)):
		var battle := BattleContext.battle()
		var human: BattleCharacter = battle.get("player") if battle != null else null
		if human != null and is_instance_valid(human) and unit.team != human.team:
			unit._set_visible(false)
	if mon_name in ["Mine", "Kuroari", "SmallSlug"]:
		unit._spawn_effect("smk")
	unit.mon_force_hit = str(spec.get("force_hit", ""))
	var anchor := BattleOverrides.mon_anchor(mon_name)
	if anchor != -1.0:
		unit.sprite_anchor_y = anchor
		unit._sync_sprite_offset()
	if spec.has("anchor_x"):
		unit.sprite_anchor_x = float(spec["anchor_x"])
		unit._sync_sprite_offset()
	unit.ai_enabled = bool(spec["ai"]) if spec.has("ai") else tier != "static"
	if bool(spec.get("armor_broken", false)):
		unit.has_armor_broken = true
	if spec.has("line"):
		unit.n_attack.rx = float(spec["line"])
		unit.n_attack.ry = float(spec.get("line_y", 64.0))
		unit.n_attack.type = "nAttack"
	if bool(spec.get("directional", false)):
		unit.n_attack.type = "nAttack"
	if tier == "static":
		unit._bullet_life = float(spec.get("life", 20.0))
		unit._bullet_hit_once = true
		unit._cur_hit = "n_hit"
		if bool(spec.get("marker", false)):
			unit._is_marker = true
	monster_array.append(unit)
	unit.died.connect(_on_mon_dead)
	if bool(spec.get("lock_caster", false)) and not attach and not is_dead:
		_cast_lock()
	if bool(spec.get("catch_one", false)) and not attach and not is_dead:
		catch_one = true
	if bool(spec.get("teleport_on_spawn", false)) and bool(spec.get("attack", false)):
		unit._command_find_target()
		unit._command_transport()
	if bool(spec.get("attack", false)):
		unit.start_attack(0)

func spawn_mon_at(mon_name: String, pos: Vector2) -> BattleCharacter:
	var unit := _spawn(mon_name, "Mon", "Mon")
	if unit == null:
		unit = _spawn(mon_name, "Kugutsu", "Mon")
	if unit == null:
		unit = _spawn(mon_name, "Kuchiyose", "Mon")
	if unit == null:
		return null
	unit.global_position = Vector2(clampf(pos.x, arena_min_x, arena_max_x), clampf(pos.y, arena_min_y, arena_max_y))
	unit._set_facing(facing)
	unit.master_unit = self
	unit.ai_enabled = false
	unit.is_invincible = true
	monster_array.append(unit)
	unit.died.connect(_on_mon_dead)
	return unit

func _spawn_mon_per() -> void:
	var mon_name := str(_mon_per.get("name", ""))
	if mon_name == "":
		return
	var base_y := global_position.y
	if origin_y != 0.0:
		base_y = origin_y
	var dx := float(_mon_per.get("dx", 32.0)) * (1.0 if facing > 0 else -1.0)
	var unit := spawn_mon_at(mon_name, Vector2(global_position.x + dx, base_y))
	if unit == null:
		return
	unit.ai_enabled = true
	unit._set_facing(facing)
	var snd := str(_mon_per.get("sound", ""))
	if snd != "":
		_play_sound(snd)

func _mon_tier(mon_name: String) -> String:
	if BattleOverrides.is_static_mon(mon_name):
		return "static"
	return "ai"

func _on_mon_dead(monster: BattleCharacter) -> void:
	BattleOverrides.on_mon_dealloc(self, monster)
	monster_array.erase(monster)

func _cleanup_monsters() -> void:
	var kinds := monster_array.duplicate()
	monster_array.clear()
	for mo in kinds:
		if mo == null or not is_instance_valid(mo) or mo.is_dead:
			continue
		if BattleOverrides.summon_survives_owner(unit_name, mo.unit_name):
			if is_instance_valid(master_unit):
				var new_master: BattleCharacter = master_unit
				if not new_master.is_dead:
					if mo.died.is_connected(_on_mon_dead):
						mo.died.disconnect(_on_mon_dead)
					var new_cb := Callable(new_master, "_on_mon_dead")
					if not mo.died.is_connected(new_cb):
						mo.died.connect(new_cb)
					mo.master_unit = new_master
					new_master.monster_array.append(mo)
					continue
		mo.despawn()

func despawn() -> void:
	if is_dead:
		return
	is_dead = true
	state = St.DEAD
	is_sticking = false
	catch_one = false
	_release_sticking_victims()
	_cleanup_monsters()
	died.emit(self)
	queue_free()

func spawn_clone(clone_time: int) -> void:
	var result := BattleOverrides.create_clone(self, clone_time)
	if result == null:
		return
	monster_array.append(result)
	result.died.connect(_on_mon_dead)

func spawn_bullet(bullet_name: String) -> void:
	var unit := _spawn(bullet_name, "Projectile", "Bullet")
	if unit == null:
		return
	unit.team = team
	var dx := 32.0
	var dy := -body_h * 0.5
	var speed := 320.0
	var life := 2.0
	var hit_once := true
	var hit_type := "n_hit"
	match bullet_name:
		"PaperSrk":
			dy = -52.0
			speed = 96.0
			life = 2.0
			hit_once = false
			hit_type = "bl_hit"
		"PaperSpear":
			dx = 68.0
			dy = -42.0
			speed = 96.0
			life = 2.0
			hit_once = false
			hit_type = "bl_hit"
		"Bone", "BoneBullet":
			speed = 96.0
			life = 2.0
			hit_once = false
			hit_type = "c_hit" if bullet_name == "BoneBullet" else "bl_hit"
			if bullet_name == "Bone":
				dy = 0.0
		"FlyKnife", "TentenSRK":
			speed = 224.0
			life = 1.0
			hit_once = false
			hit_type = "bl_hit"
		"HugeSRK":
			_init_huge_srk(unit, global_position.y - body_h * 0.5, 224.0)
			get_tree().create_timer(0.2).timeout.connect(_spawn_huge_srk_pair)
			return
		"HiraishinKunai":
			dx = 42.0
			speed = 196.0
			life = 1.0
			hit_type = "bl_hit"
			hit_once = false
			unit._bullet_dealloc_on_hero = true
			unit._bullet_ground_y = global_position.y
		"Shintenshin":
			dx = 42.0
			dy = 0.0
			unit._bullet_ground_y = global_position.y
	unit.global_position = Vector2(
		clampf(global_position.x + (dx if facing > 0 else -dx), arena_min_x, arena_max_x),
		global_position.y + dy)
	unit._set_facing(facing)
	unit.master_unit = self
	unit._bullet_speed = speed
	unit._bullet_life = life
	unit._bullet_hit_once = hit_once
	unit._cur_hit = hit_type
	unit._is_basic = state == St.NATTACK
	unit._cur_atk = unit.n_attack.duplicate()
	unit._combat.arm_bullet_nattack()
	monster_array.append(unit)
	unit.died.connect(_on_mon_dead)

func _init_huge_srk(huge_unit: BattleCharacter, y: float, dist: float) -> void:
	var dx := 76.0
	huge_unit.global_position = Vector2(
		clampf(global_position.x + (dx if facing > 0 else -dx), arena_min_x, arena_max_x), y)
	huge_unit._set_facing(facing)
	huge_unit.master_unit = self
	huge_unit.scale = Vector2(0.8, 0.8)
	huge_unit._is_basic = state == St.NATTACK
	huge_unit._bullet_speed = dist
	huge_unit._bullet_life = 1.0
	huge_unit._bullet_arm_t = 0.5
	huge_unit._bullet_hit_once = false
	huge_unit._cur_hit = "bl_hit"
	huge_unit._cur_atk = huge_unit.n_attack.duplicate()
	huge_unit._combat.arm_bullet_nattack()
	monster_array.append(huge_unit)
	huge_unit.died.connect(_on_mon_dead)

func _spawn_huge_srk_pair() -> void:
	if not is_instance_valid(self) or is_dead:
		return
	var mid_y := global_position.y - body_h * 0.5
	for oy in [-23.0, 23.0]:
		var extra := _spawn("HugeSRK", "Projectile", "Bullet")
		if extra != null:
			_init_huge_srk(extra, mid_y + oy, 352.0)

func spawn_trap(trap_name: String) -> void:
	if BattleOverrides.on_set_trap(self, trap_name):
		return
	var unit := _spawn(trap_name, "Projectile", "Trap")
	if unit == null:
		unit = _spawn(trap_name, "Mon", "Trap")
	if unit == null:
		return
	unit.team = team
	unit.global_position = Vector2(
		clampf(global_position.x + (80.0 if facing > 0 else -80.0), arena_min_x, arena_max_x),
		global_position.y)
	unit.master_unit = self
	unit._bullet_life = 2.5
	unit._bullet_hit_once = true
	unit._cur_hit = "n_hit"
	monster_array.append(unit)
	unit.died.connect(_on_mon_dead)

func spawn_trap_at(trap_name: String, pos: Vector2, spawn_role: String = "Trap") -> BattleCharacter:
	var unit := _spawn(trap_name, "Projectile", spawn_role)
	if unit == null:
		unit = _spawn(trap_name, "Mon", spawn_role)
	if unit == null:
		return null
	unit.team = team
	unit.global_position = pos
	unit._set_facing(facing)
	unit.master_unit = self
	if spawn_role == "Trap":
		unit._bullet_life = 2.5
		unit._bullet_hit_once = true
		unit._cur_hit = "n_hit"
	monster_array.append(unit)
	unit.died.connect(_on_mon_dead)
	return unit

func _monster_attack(skill_num: int) -> void:
	if BattleOverrides.on_mon_attack(self, skill_num):
		return
	for mo in monster_array:
		if is_instance_valid(mo) and not mo.is_dead and mo.role != "Trap":
			mo.start_attack(0)

func _has_mon(mon_name: String) -> bool:
	for mo in monster_array:
		if is_instance_valid(mo) and not mo.is_dead and mo.unit_name == mon_name:
			return true
	return false

func _has_living_mon() -> bool:
	for mo in monster_array:
		if mo != null and is_instance_valid(mo) and not mo.is_dead \
				and mo.role != "Trap":
			return true
	return false

# ---------------------------------------------------------------------------
# Visuals & Sprite Sync
# ---------------------------------------------------------------------------

func _auto_flip(attacker: BattleCharacter) -> void:
	if facing == attacker.facing:
		_set_facing(-facing)

func _set_facing(f: int) -> void:
	facing = f
	if sprite:
		sprite.flip_h = facing < 0
		if not is_equal_approx(sprite_anchor_x, 0.5):
			_sync_sprite_offset()
	for mo in monster_array:
		if mo != null and is_instance_valid(mo) \
				and mo.unit_name in ["SasukeSusano", "ItachiSusano"]:
			mo._set_facing(f)
	if _heart_effect != null and is_instance_valid(_heart_effect):
		_heart_effect.position.x = -22.0 if f > 0 else 22.0
	if _bamen_effect != null and is_instance_valid(_bamen_effect):
		_bamen_effect.position.x = -_bamen_off if f > 0 else _bamen_off

func _set_visible(v: bool) -> void:
	is_shown = v
	if sprite:
		sprite.visible = v
		if v:
			sprite.modulate.a = 1.0
	if _hp_bar:
		_hp_bar.visible = v
	if _heart_effect != null and is_instance_valid(_heart_effect):
		_heart_effect.visible = v
	if _bamen_effect != null and is_instance_valid(_bamen_effect):
		_bamen_effect.visible = v

func _schedule_re_catch(delay: float) -> void:
	if delay <= 0.0:
		return
	var tree := get_tree()
	if tree == null:
		return
	var t := tree.create_timer(delay)
	t.timeout.connect(func() -> void:
		if is_instance_valid(self) and not is_dead:
			_set_visible(true))

func _sync_sprite_offset() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := sprite.animation
	if not sprite.sprite_frames.has_animation(anim):
		return
	var count := sprite.sprite_frames.get_frame_count(anim)
	if count <= 0:
		return
	var tex := sprite.sprite_frames.get_frame_texture(anim, clampi(sprite.frame, 0, count - 1))
	if tex == null:
		return
	var k: float = HdAssets.texture_scale(tex)
	var is_fx: bool = false
	if tex is AtlasTexture and (tex as AtlasTexture).atlas != null:
		is_fx = (tex as AtlasTexture).atlas.resource_path.ends_with("_Skill.png")
	var fx_changed: bool = is_fx != _cur_is_fx
	_cur_is_fx = is_fx
	var scale_changed: bool = not is_equal_approx(_hd_scale, k)
	if scale_changed or (sprite.scale == Vector2.ONE and not is_equal_approx(k, 1.0)):
		var rx: float = sprite.scale.x / _sprite_base_scale.x if _sprite_base_scale.x > 0.0001 else 1.0
		var ry: float = sprite.scale.y / _sprite_base_scale.y if _sprite_base_scale.y > 0.0001 else 1.0
		_hd_scale = k
		_sprite_base_scale = Vector2.ONE / k
		sprite.scale = Vector2(_sprite_base_scale.x * rx, _sprite_base_scale.y * ry)
	if _flash_mat != null and (scale_changed or fx_changed):
		_apply_sprite_filter()
	var ax := sprite_anchor_x if not sprite.flip_h else 1.0 - sprite_anchor_x
	sprite.offset = Vector2(-tex.get_width() * ax, -tex.get_height() * (1.0 - sprite_anchor_y))

static func _get_ground_shadow_texture() -> Texture2D:
	if _shadow_tex != null:
		return _shadow_tex
	var w := 56
	var h := 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := float(w - 1) * 0.5
	var cy := float(h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var dx: float = (float(x) - cx) / (cx + 0.5)
			var dy: float = (float(y) - cy) / (cy + 0.5)
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var falloff: float = clampf(1.0 - d, 0.0, 1.0)
				var a: float = smoothstep(0.0, 1.0, falloff) * 0.88
				img.set_pixel(x, y, Color(0.05, 0.05, 0.07, a))
	_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex

func _setup_shadow() -> void:
	if _shadow != null or role not in ["Hero", "Frog", "Clone", "Mon", "Kugutsu"]:
		return
	var tex := _get_ground_shadow_texture()
	if tex == null:
		return
	_shadow = Sprite2D.new()
	_shadow.name = "GroundShadow"
	_shadow.texture = tex
	_shadow.centered = true
	_shadow.show_behind_parent = true
	_shadow.z_index = -1
	_shadow_base_scale = clampf(float(body_w) / 64.0, 0.65, 1.40)
	_shadow.scale = Vector2.ONE * _shadow_base_scale
	_shadow.modulate = Color(1.0, 1.0, 1.0, 0.62)
	add_child(_shadow)
	move_child(_shadow, 0)

func _update_shadow() -> void:
	if _shadow == null:
		return
	if is_dead or not is_shown:
		_shadow.visible = false
		return
	_shadow.visible = true
	_shadow_base_scale = clampf(float(body_w) / 64.0, 0.65, 1.40)
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	var is_low: bool = gm != null and str(gm.get("preset")) == "low"
	if is_low:
		_shadow.position = Vector2.ZERO
		_shadow.scale = Vector2.ONE * _shadow_base_scale
		_shadow.modulate.a = 0.52
		return
	var airborne: bool = _arc_active or state in [St.FLOAT, St.JUMP, St.AIRHURT]
	var air_h := 0.0
	if airborne:
		var ground_y := global_position.y
		if _arc_active and _arc_dur > 0.0:
			var p: float = clampf(_arc_t / _arc_dur, 0.0, 1.0)
			ground_y = lerpf(_arc_from.y, _arc_to.y, p)
		elif origin_y != 0.0:
			ground_y = origin_y
		air_h = maxf(0.0, ground_y - global_position.y)
	var t: float = clampf(air_h / 96.0, 0.0, 1.0)
	_shadow.position = Vector2(0.0, air_h)
	_shadow.scale = Vector2.ONE * (_shadow_base_scale * lerpf(1.0, 0.45, t))
	_shadow.modulate.a = lerpf(0.62, 0.22, t)

func _spawn_afterimage() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := sprite.animation
	if not sprite.sprite_frames.has_animation(anim):
		return
	var tex := sprite.sprite_frames.get_frame_texture(anim, sprite.frame)
	if tex == null:
		return
	var root := _battle_root()
	if root == null:
		return
	var ghost := Sprite2D.new()
	ghost.name = "ShadowGhost"
	ghost.texture = tex
	ghost.centered = false
	ghost.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	ghost.scale = _sprite_base_scale
	ghost.texture_filter = sprite.texture_filter
	ghost.flip_h = facing < 0
	ghost.modulate = Color(0.25, 1.0, 0.35, 180.0 / 255.0) if team == 1 else Color(1.0, 0.3, 0.3, 180.0 / 255.0)
	ghost.z_as_relative = false
	ghost.z_index = -900
	root.add_child(ghost)
	ghost.global_position = global_position
	ghost.visible = false
	var tw := ghost.create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func() -> void: ghost.visible = true)
	tw.tween_interval(0.1)
	tw.tween_callback(ghost.queue_free)

# ---------------------------------------------------------------------------
# Delegated Facade: UnitStats
# ---------------------------------------------------------------------------

func _parse_stats() -> void:
	_stats.parse_stats()

func _reapply_level() -> void:
	_stats.reapply_level()

func add_experience(value: int) -> void:
	_stats.add_experience(value)

func set_experience(value: float) -> void:
	_stats.set_experience(value)

func set_difficulty_profile(cfg: Dictionary) -> void:
	_stats.set_difficulty_profile(cfg)

func _reapply_difficulty_after_spawn() -> void:
	_stats.reapply_difficulty_after_spawn()

func _diff_float(key: String, fallback: float) -> float:
	return _stats.diff_float(key, fallback)

func _diff_bool(key: String, fallback: bool) -> bool:
	return _stats.diff_bool(key, fallback)

func _diff_int(key: String, fallback: int) -> int:
	return _stats.diff_int(key, fallback)

func cooldown_bypass() -> bool:
	return _stats.cooldown_bypass()

func training_speed_on() -> bool:
	return _stats.training_speed_on()

func apply_training_speed(on: bool) -> void:
	_stats.apply_training_speed(on)

func set_hp(value: int) -> void:
	_stats.set_hp(value)

func _heal(amount: int) -> void:
	_stats.heal(amount)

func _increase_ckr(value: int) -> void:
	_stats.increase_ckr(value)

func chakra_bypass() -> bool:
	return _stats.chakra_bypass()

func skill_chakra_cost(idx: int) -> float:
	return _stats.skill_chakra_cost(idx)

func has_enough_chakra(idx: int) -> bool:
	return _stats.has_enough_chakra(idx)

func restore_chakra(amount: float) -> void:
	_stats.restore_chakra(amount)

func spend_chakra(amount: float) -> bool:
	return _stats.spend_chakra(amount)

func use_item() -> void:
	_stats.use_item()

func set_gear(gear_type: int) -> bool:
	return _stats.set_gear(gear_type)

func try_buy_gear(g1: int, g2: int, g3: int) -> void:
	_stats.try_buy_gear(g1, g2, g3)

func try_use_gear6() -> void:
	_stats.try_use_gear6()

func use_gear(gear_type: int) -> void:
	_stats.use_gear(gear_type)

func _cloak(duration: float) -> void:
	_stats.cloak(duration)

func is_gear_cooling(gear_type: int) -> bool:
	return _stats.is_gear_cooling(gear_type)

func reapply_gear_passives() -> void:
	_stats.reapply_gear_passives()

func _build_hp_bar() -> void:
	_stats.build_hp_bar()

func _update_hp_bar() -> void:
	_stats.update_hp_bar()

func _update_hp_bottom() -> void:
	_stats.update_hp_bottom()

func _sync_heart_avatar() -> void:
	_stats.sync_heart_avatar()

func _sync_heart_effect() -> void:
	_stats.sync_heart_effect()

func _sync_bamen_avatar() -> void:
	_stats.sync_bamen_avatar()

func _sync_bamen_effect() -> void:
	_stats.sync_bamen_effect()

# ---------------------------------------------------------------------------
# Delegated Facade: UnitAI
# ---------------------------------------------------------------------------

func _mon_find_target(role_list: Array) -> BattleCharacter:
	return _ai.mon_find_target(role_list) as BattleCharacter

func _ougi2_game_enabled() -> bool:
	return _ai.ougi2_game_enabled()

func _distance_to_target() -> Vector2:
	return _ai.distance_to_target()

func _face_towards(sp: Vector2) -> void:
	_ai.face_towards(sp)

func _find_enemy_2(roles: Array, search_range := 0.0, from_master := false) -> bool:
	return _ai.find_enemy_2(roles, search_range, from_master)

func _combat_point_contribution(obs_cp: Dictionary) -> int:
	return _ai.combat_point_contribution(obs_cp)

func _is_hardcore_game() -> bool:
	return _ai.is_hardcore_game()

func _cheats() -> int:
	return _ai.cheats()

func _step_back(delta: float) -> bool:
	return _ai.step_back(delta)

func _step_back2(delta: float) -> bool:
	return _ai.step_back2(delta)

func _check_healing_state(delta: float) -> void:
	_ai.check_healing_state(delta)

func try_instant_buy_gear() -> void:
	_ai.try_instant_buy_gear()

func _ai_nattack_unreachable() -> bool:
	return _ai.ai_nattack_unreachable()

# ---------------------------------------------------------------------------
# Delegated Facade: UnitCombat
# ---------------------------------------------------------------------------

func _attack(hit_type: String) -> void:
	_combat.attack(hit_type)

func receive_attack(attacker: BattleCharacter) -> void:
	_combat.receive_attack(attacker)

func receive_bullet(attacker: BattleCharacter) -> void:
	_combat.receive_bullet(attacker)

func _begin_mind_control() -> void:
	_combat.begin_mind_control()

func _release_mind_control() -> void:
	_combat.release_mind_control()

func _release_control() -> void:
	_combat.release_control()

func _hit_width() -> float:
	return _combat.hit_width()

func apply_damage(attacker: BattleCharacter, override_value: int = -1, effect_override: String = "") -> void:
	_combat.apply_damage(attacker, override_value, effect_override)

func latch(duration: float) -> void:
	_combat.latch(duration)

func _release_sticking_victims() -> void:
	_combat.release_sticking_victims()

func _break_stick() -> void:
	_combat.break_stick()

func _die() -> void:
	_combat.die()

func _apply_buff(buff_value: int) -> void:
	_combat.apply_buff(buff_value)

func _attach_buff_aura(aura_name: String) -> void:
	_combat.attach_buff_aura(aura_name)

func _remove_buff_aura() -> void:
	_combat.remove_buff_aura()

func _clear_deheal() -> void:
	_combat.clear_deheal()

func _heal_buff_tick() -> void:
	_combat.heal_buff_tick()

# ---------------------------------------------------------------------------
# Delegated Facade: UnitTimeline
# ---------------------------------------------------------------------------

func _play_loop(action_name: String) -> void:
	_timeline_ctrl.play_loop(action_name)

func _start_action(action_name: String, new_state: int = -1) -> void:
	_timeline_ctrl.start_action(action_name, new_state)

func _build_timeline(action: Dictionary) -> Array:
	return _timeline_ctrl.build_timeline(action)

func _dispatch_event(type: String, value: String) -> float:
	return _timeline_ctrl.dispatch_event(type, value)

func change_action() -> void:
	_timeline_ctrl.change_action()

func change_action2() -> void:
	_timeline_ctrl.change_action2()

func _minato_rasengan_begin() -> void:
	_timeline_ctrl.minato_rasengan_begin()

func resume_action() -> void:
	_timeline_ctrl.resume_action()

func _resume_transform(buff: int) -> void:
	_timeline_ctrl.resume_transform(buff)

func _set_slot(slot: String, act: String) -> void:
	_timeline_ctrl.set_slot(slot, act)

func _command_find_target() -> void:
	_timeline_ctrl.command_find_target()

func _command_transport() -> void:
	_timeline_ctrl.command_transport()
