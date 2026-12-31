extends Node

signal changed

const SIDES := ["player", "enemy"]
const DIFFICULTIES := ["easy", "normal", "hard", "hardcore"]

const MAP_MIN := 1
const MAP_MAX := 5

const MAPS: Array[Dictionary] = [
	{"id": 0, "name": "RANDOM MAP", "sub": "Pick a random arena", "bg": ""},
	{"id": 1, "name": "KONOHA FOREST", "sub": "Training grounds outside the leaf", "bg": "res://assets/maps/map_bg1.png"},
	{"id": 2, "name": "HIDDEN RAIN", "sub": "Dark pillared bridge over deep water", "bg": "res://assets/maps/map_bg2.png"},
	{"id": 3, "name": "SUNAGAKURE CANYON", "sub": "Desert cliffs under bright skies", "bg": "res://assets/maps/map_bg3.png"},
	{"id": 4, "name": "AKATSUKI HIDEOUT", "sub": "Torchlit crimson stone chamber", "bg": "res://assets/maps/map_bg4.png"},
	{"id": 5, "name": "LAND OF IRON", "sub": "Snowy pass marked by ancient blades", "bg": "res://assets/maps/map_bg5.png"},
]

var player_roster: Array = [""]
var enemy_roster: Array = [""]
var map_id := 1
var mode := "1v1"
var difficulty: String = "normal"
var roster_mode := ""
var player_group := "Konoha"
var view_name := ""
var has_played_intro: bool = false

var player_name: String:
	get:
		return str(player_roster[0]) if not player_roster.is_empty() else ""
	set(value):
		set_slot("player", 0, value)

var enemy_name: String:
	get:
		return str(enemy_roster[0]) if not enemy_roster.is_empty() else ""
	set(value):
		set_slot("enemy", 0, value)

func roster(side: String) -> Array:
	return player_roster if side == "player" else enemy_roster

func set_slot(side: String, index: int, hero: String) -> void:
	var team := roster(side)
	while team.size() <= index:
		team.append("")
	team[index] = hero
	changed.emit()

func clear_slot(side: String, index: int) -> void:
	var team := roster(side)
	if index >= 0 and index < team.size():
		team[index] = ""
		changed.emit()

func resize_rosters(mode_id: String) -> void:
	if mode_id != roster_mode:
		player_roster.clear()
		enemy_roster.clear()
		view_name = ""
	roster_mode = mode_id
	var m := GameModes.get_mode(mode_id)
	_resize(player_roster, int(m.get("players", 1)))
	_resize(enemy_roster, int(m.get("enemies", 1)))

func start_mode(mode_id: String) -> void:
	mode = mode_id
	if not GameModes.has_difficulty(mode_id):
		difficulty = "normal"
	player_roster.clear()
	enemy_roster.clear()
	view_name = ""
	roster_mode = mode_id
	var m := GameModes.get_mode(mode_id)
	_resize(player_roster, int(m.get("players", 1)))
	_resize(enemy_roster, int(m.get("enemies", 1)))
	changed.emit()

func set_difficulty(diff: String) -> void:
	if DIFFICULTIES.has(diff) and GameModes.has_difficulty(mode):
		difficulty = diff
	else:
		difficulty = "normal"
	changed.emit()

func get_difficulty_config() -> Dictionary:
	if not GameModes.has_difficulty(mode):
		return GameModes.get_difficulty("normal")
	return GameModes.get_difficulty(difficulty)

func is_hardcore() -> bool:
	return difficulty == "hardcore" and GameModes.has_difficulty(mode)

func _resize(team: Array, count: int) -> void:
	while team.size() < count:
		team.append("")
	while team.size() > count:
		team.pop_back()

func first_empty_slot(side: String) -> int:
	var team := roster(side)
	for i in team.size():
		if str(team[i]) == "":
			return i
	return -1

func randomize_map() -> void:
	map_id = randi_range(MAP_MIN, MAP_MAX)

func set_map_selection(selected_id: int) -> void:
	if selected_id <= 0:
		randomize_map()
	else:
		map_id = clampi(selected_id, MAP_MIN, MAP_MAX)
	changed.emit()

func get_map_info(id: int) -> Dictionary:
	for entry in MAPS:
		if int(entry["id"]) == id:
			return entry
	return MAPS[1]

func set_player(cname: String) -> void:
	player_name = cname

func set_enemy(cname: String) -> void:
	enemy_name = cname

func reset() -> void:
	player_roster = [""]
	enemy_roster = [""]
	map_id = 1
	mode = "1v1"
	difficulty = "normal"
	roster_mode = ""
	player_group = "Konoha"
	view_name = ""
