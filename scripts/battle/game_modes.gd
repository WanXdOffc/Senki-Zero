@tool
class_name GameModes
extends RefCounted

const HEROES := [
	"Naruto", "Sasuke", "Sakura", "Kakashi", "Sai", "Ino", "Shikamaru", "Choji",
	"Hinata", "Kiba", "Shino", "Neji", "Lee", "Tenten", "Gaara", "Kankuro",
	"Asuma", "Chiyo", "Deidara", "Hidan", "Hiruzen", "Itachi", "Jiraiya", "Jugo",
	"Kakuzu", "Karin", "Kimimaro", "Kisame", "Konan", "Minato", "Orochimaru", "Pain",
	"Suigetsu", "Tobi", "Tobirama", "Tsunade",
]

const HERO_COUNT := 36

const ORDER := [
	"1v1", "3v3", "4v4", "deathmatch", "training",
]

const MODES := {
	"1v1": {
		"title": "1 VS 1", "desc": "",
		"players": 1, "enemies": 1,
		"gear": true, "spawn_4v4": false,
		"has_difficulty": true,
		"towers": true, "kill_target": 0,
	},
	"3v3": {
		"title": "3 VS 3", "desc": "Classic Mode",
		"players": 3, "enemies": 3,
		"gear": true, "spawn_4v4": false,
		"has_difficulty": true,
		"towers": true, "kill_target": 0,
	},
	"4v4": {
		"title": "4 VS 4", "desc": "",
		"players": 4, "enemies": 4,
		"gear": true, "spawn_4v4": true,
		"cheats": GameData.MAX_CHEATS,
		"has_difficulty": true,
		"towers": true, "kill_target": 0,
	},
	"deathmatch": {
		"title": "Deathmatch (4 VS 4)", "desc": "",
		"players": 4, "enemies": 4,
		"gear": true, "spawn_4v4": true,
		"cheats": GameData.MAX_CHEATS,
		"has_difficulty": false,
		"respawn_swap": true, "no_pick": true,
		"respawn_seconds": 5.0, "fixed_reborn": true,
		"towers": true, "kill_target": 15,
	},
	"training": {
		"title": "Training Mode", "desc": "Practice combos, skills, and gear",
		"players": 1, "enemies": 1,
		"gear": true, "spawn_4v4": false,
		"has_difficulty": false,
		"training": true,
		"respawn_seconds": 1.0, "fixed_reborn": true,
		"towers": true, "kill_target": 0,
	},
}

const DIFFICULTY_ORDER := ["easy", "normal", "hard", "hardcore"]

const DIFFICULTIES := {
	"easy": {
		"label": "Easy",
		"sublabel": "Genin",
		"ai_tick": 0.35,
		"ai_hesitate_chance": 0.35,
		"enemy_hp_mult": 0.8,
		"enemy_dmg_mult": 0.8,
		"enemy_cd_mult": 1.25,
		"enemy_ckr_mult": 0.8,
		"max_ai_gear": 1,
		"use_sub_log": false,
		"sub_log_aggressive": false,
		"use_ougi_chance": 0.25,
		"ramen_hp_ratio": 0.2,
		"instant_buy_gear": false,
		"frog_interval": 15.0,
		"enemy_director": false,
		"hardcore_music": false,
		"ai_y_align": false,
		"ai_combo_chain": false,
		"ai_smart_kite": false,
		"ai_focus_low_hp": false,
		"ai_dodge_ougi": false,
		"coin_mult": 0.75,
	},
	"normal": {
		"label": "Normal",
		"sublabel": "Chunin",
		"ai_tick": 0.15,
		"ai_hesitate_chance": 0.0,
		"enemy_hp_mult": 1.0,
		"enemy_dmg_mult": 1.0,
		"enemy_cd_mult": 1.0,
		"enemy_ckr_mult": 1.0,
		"max_ai_gear": 3,
		"use_sub_log": true,
		"sub_log_aggressive": false,
		"use_ougi_chance": 0.75,
		"ramen_hp_ratio": 0.35,
		"instant_buy_gear": false,
		"frog_interval": 15.0,
		"enemy_director": false,
		"hardcore_music": false,
		"ai_y_align": true,
		"ai_combo_chain": false,
		"ai_smart_kite": false,
		"ai_focus_low_hp": false,
		"ai_dodge_ougi": false,
		"coin_mult": 1.0,
	},
	"hard": {
		"label": "Hard",
		"sublabel": "Jonin",
		"ai_tick": 0.06,
		"ai_hesitate_chance": 0.0,
		"enemy_hp_mult": 1.2,
		"enemy_dmg_mult": 1.15,
		"enemy_cd_mult": 0.85,
		"enemy_ckr_mult": 1.25,
		"max_ai_gear": 3,
		"use_sub_log": true,
		"sub_log_aggressive": true,
		"use_ougi_chance": 1.0,
		"ramen_hp_ratio": 0.45,
		"instant_buy_gear": true,
		"frog_interval": 15.0,
		"enemy_director": true,
		"hardcore_music": false,
		"ai_y_align": true,
		"ai_combo_chain": true,
		"ai_smart_kite": true,
		"ai_focus_low_hp": true,
		"ai_dodge_ougi": false,
		"coin_mult": 1.5,
	},
	"hardcore": {
		"label": "Hardcore",
		"sublabel": "Kage",
		"ai_tick": 0.03,
		"ai_hesitate_chance": 0.0,
		"enemy_hp_mult": 1.45,
		"enemy_dmg_mult": 1.3,
		"enemy_cd_mult": 0.70,
		"enemy_ckr_mult": 1.5,
		"max_ai_gear": 3,
		"use_sub_log": true,
		"sub_log_aggressive": true,
		"use_ougi_chance": 1.0,
		"ramen_hp_ratio": 0.55,
		"instant_buy_gear": true,
		"frog_interval": 15.0,
		"enemy_director": true,
		"hardcore_music": true,
		"ai_y_align": true,
		"ai_combo_chain": true,
		"ai_smart_kite": true,
		"ai_focus_low_hp": true,
		"ai_dodge_ougi": true,
		"coin_mult": 2.0,
	},
}

static func get_mode(mode_id: String) -> Dictionary:
	if MODES.has(mode_id):
		return MODES[mode_id]
	return MODES["1v1"]

static func title(mode_id: String) -> String:
	return str(get_mode(mode_id).get("title", mode_id))

static func has(mode_id: String) -> bool:
	return MODES.has(mode_id)

static func has_difficulty(mode_id: String) -> bool:
	return bool(get_mode(mode_id).get("has_difficulty", false))

static func get_difficulty(diff_id: String) -> Dictionary:
	if DIFFICULTIES.has(diff_id):
		return DIFFICULTIES[diff_id]
	return DIFFICULTIES["normal"]

static func difficulty_label(diff_id: String) -> String:
	var d := get_difficulty(diff_id)
	return "%s (%s)" % [str(d.get("label", "Normal")), str(d.get("sublabel", "Chunin"))]
