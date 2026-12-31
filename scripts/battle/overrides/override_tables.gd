class_name OverrideTables
extends RefCounted

const STATIC_MONS := ["HiraishinMark", "CircleMark"]

const BASE_ARMOR := ["Kiba"]

const MON_SKIP_DEAD := ["BugTomado"]

const MON_ANCHOR := {
	"Bug": 0.6,
	"Tenmu": -0.1,
	"Kaiten": 0.25,
	"Hasan": 0.28,
	"Crash": 0.25,
	"Crash2": 0.25,
	"CircleMark": 0.5,
	"Wave": 0.1,
}

const MON_SPAWN := {
	"ThunderWave": {"dx": 0.0, "dy": 1.0, "attack": true, "ai": false},
	"Shenwei": {"dx": 96.0, "dy": 0.0, "attack": true, "ai": false},
	"Dogs": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"Paku": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"BugPillar": {"dx": 64.0, "dy": -1.0, "attack": true, "ai": false},
	"Bug": {"dx": 30.0, "dy": -44.0, "attack": false, "ai": true},
	"FakeShino": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"BugTomado": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"FutonSRK": {"dx": 48.0, "dy": 0.0, "attack": false, "ai": true},
	"FutonSRK2": {"dx": 48.0, "dy": 0.0, "attack": false, "ai": true},
	"Bikyu": {
		"dx": 52.0, "dy": 30.0, "attack": true, "ai": false,
		"armor_broken": true, "line": 320.0, "line_y": 64.0, "anchor_x": 0.0,
	},
	"SasukeSusano": {
		"attach": true, "dx": 0.0, "dy": 6.0, "z": -1,
		"attack": false, "ai": false,
	},
	"ItachiSusano": {
		"attach": true, "dx": 0.0, "dy": 40.0, "z": -1,
		"attack": false, "ai": false,
	},
	"Qilin": {"dx": 4.0, "dy": 6.0, "attack": true, "ai": false},
	"Tuji": {"dx": 64.0, "dy": 24.0, "attack": true, "ai": false},
	"Tuji2": {"dx": 64.0, "dy": 24.0, "attack": true, "ai": false},
	"DotonPillar": {"dx": 48.0, "dy": 4.0, "attack": true, "ai": false},
	"SakuraBom": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"InkBird": {"dx": 48.0, "dy": 0.0, "attack": true, "ai": false, "directional": true},
	"InkDragon": {
		"dx": 48.0, "dy": 0.0, "attack": true, "ai": false,
		"glide": {"speed": 100.0, "time": 2},
	},
	"Tiger": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"Snake": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"Mouse": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"DeidaraBom": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"FakeDeidara": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"ClayBird": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"ChuiDi": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"KageFeng": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"Kage": {
		"dx": 15.5, "dy": 0.0, "attack": true, "ai": true, "lock_caster": true,
		"anchor_x": 0.0, "catch_one": true,
	},
	"KageHand": {"dx": 48.0, "dy": 0.0, "attack": true, "ai": false},
	"KageHands": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false},
	"QuanRen": {"dx": 64.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"Tenmu": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"Kaiten": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false},
	"Hasan": {"dx": 24.0, "dy": 0.0, "attack": true, "ai": false},
	"Crash": {"dx": 32.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"Crash2": {"dx": 32.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"LeeBom": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false},
	"SandHand": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"SandBall": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"Sabaku": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"SandWave": {"dx": 48.0, "dy": 4.0, "attack": true, "ai": false},
	"Yataikuzu": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"Yominuma": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
		"z": -10,
	},
	"Tsukuyomi": {
		"dx": 48.0, "dy": 4.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"FakeTobirama": {"dx": 32.0, "dy": 0.0, "attack": true, "ai": false},
	"FakeItachi": {"dx": 0.0, "dy": 4.0, "attack": true, "ai": false},
	"FakeMinato": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"HiraishinMark": {
		"dx": 32.0, "dy": 0.0, "attack": false, "ai": false,
		"marker": true, "life": 999999.0,
	},
	"Shoryu": {"dx": 0.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"Mine": {
		"dx": 32.0, "dy": 0.0, "attack": false, "ai": true,
		"hidden_from_opponent": true,
	},
	"Traps": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"Rocket": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"Kuroari": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"Sanbao": {"dx": 48.0, "dy": 4.0, "attack": true, "ai": false},
	"CircleMark": {
		"dx": 0.0, "dy": 0.0, "attack": false, "ai": false,
		"marker": true, "life": 999999.0,
	},
	"Wave": {
		"dx": 120.0, "dy": 0.0, "attack": true, "ai": false, "delay": 0.6,
		"pull": {"radius": 220.0, "speed": 700.0},
	},
	"Shark": {"dx": 48.0, "dy": 4.0, "attack": true, "ai": false},
	"Shark2": {
		"dx": 32.0, "dy": 0.0, "attack": true, "ai": false,
		"glide": {"speed": 224.0, "time": 1.0},
	},
	"Steam": {"dx": 16.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"Kubi": {
		"dx": 32.0, "dy": 0.0, "attack": true, "ai": false,
		"glide": {"speed": 160.0, "time": 0.8, "reverse": true, "free": true},
	},
	"WaterBullet": {
		"dx": 32.0, "dy": 0.0, "attack": true, "ai": false,
		"glide": {"speed": 224.0, "time": 1.0},
	},
	"WaterBom": {
		"dx": 32.0, "dy": 0.0, "attack": true, "ai": false,
		"glide": {"speed": 224.0, "time": 1.0},
	},
	"TamaBomb": {"dx": 32.0, "dy": 0.0, "attack": true, "ai": false},
	"Shenwei2": {"dx": 32.0, "dy": 0.0, "attack": true, "ai": false},
	"FireRain": {
		"dx": 75.0, "dy": 1.0, "attack": true, "ai": false, "at_origin": true,
	},
	"SuiRyuDan": {"dx": 48.0, "dy": 4.0, "attack": true, "ai": false},
	"Suiji": {"dx": 64.0, "dy": 24.0, "attack": true, "ai": false},
	"Suijin": {"dx": 64.0, "dy": -1.0, "attack": true, "ai": false},
	"SmallSlug": {"dx": 32.0, "dy": 0.0, "attack": false, "ai": true},
	"PaperRain": {"dx": 16.0, "dy": 0.0, "attack": true, "ai": false, "at_origin": true},
	"SansyoBlue": {
		"dx": 48.0, "dy": 30.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"SansyoGreen": {
		"dx": 144.0, "dy": 31.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"SansyoRed": {
		"dx": 240.0, "dy": 32.0, "attack": true, "ai": false,
		"teleport_on_spawn": true,
	},
	"Jibaku": {"dx": 96.0, "dy": 0.0, "attack": true, "ai": false},
	"JibakuEX": {"dx": 96.0, "dy": 0.0, "attack": true, "ai": false},
}

const CLONE_SUMMON := {
	"Kakashi": {
		"name": "DogWall", "kind": "Kuchiyose", "anchor_y": 0.1,
		"nattack_value": 1060, "hp_from_master_max": true,
		"defense_from_master": true, "level_from_master": true,
	},
	"Kiba": {
		"name": "Akamaru", "kind": "Kuchiyose",
		"hp_from_master_max": true, "nattack_from_master": true,
	},
	"Deidara": {
		"name": "Centipede", "kind": "Kuchiyose",
		"hp_from_master_max": true, "nattack_from_master": true,
		"defense_from_master": true, "level_from_master": true,
	},
	"Tsunade": {
		"name": "Slug", "kind": "Kuchiyose",
		"hp_from_master_max": true, "nattack_from_master": true,
		"defense_from_master": true, "level_from_master": true,
	},
	"Chiyo": {
		"name": "Parents", "kind": "Kugutsu",
		"hp_from_master_max": true, "nattack_from_master": true,
		"defense_from_master": true, "level_from_master": true,
	},
	"Nagato": {"name": "NarakaPath", "kind": "Ninja"},
}

const CLONE_CYCLE := {
	"Kakuzu": {
		"names": ["MaskRaiton", "MaskFuton", "MaskKaton"], "kind": "Kugutsu",
		"hp_from_master_max": true, "nattack_from_master": true,
		"defense_from_master": true, "level_from_master": true,
	},
}

const CLONE_SUMMON_ON_ACTION := {
	"RikudoNaruto": {
		"action": "skill05", "name": "Kurama", "kind": "Kuchiyose",
		"defense": 5000, "walk_speed": 320, "armor_broken": true,
		"nattack_value": 1060, "hp_from_master_max": true, "hp_bar_y": -120.0,
	},
}

const CLONE_BY_INDEX := {
	"Kankuro": {
		"names": ["Karasu", "Sanshouuo", "Saso"], "kind": "Kugutsu", "offset": 0,
		"hp_from_master_max": true, "nattack_from_master": true,
		"defense_from_master": true, "level_from_master": true,
		"persistent": true,
	},
	"NarakaPath": {"names": ["AnimalPath", "AsuraPath", "PertaPath", "HumanPath"], "kind": "Ninja", "offset": 0},
}

const SURVIVING_SUMMONS := {
	"NarakaPath": ["AnimalPath", "AsuraPath", "PertaPath", "HumanPath"],
}

static func summon_survives_owner(owner_name: String, mon_name: String) -> bool:
	return mon_name in SURVIVING_SUMMONS.get(owner_name, [])


const GENERIC_CLONES := [
	"Naruto", "SageNaruto", "RikudoNaruto", "Chiyo", "Deidara", "Kankuro", "Sakura",
]

const BUFF_AURA := {
	"Kakuzu": "jdBuff",
}

static func buff_aura(unit_name: String) -> String:
	return String(BUFF_AURA.get(unit_name, ""))

const TRANSFORMS := {
	"Naruto": "SageNaruto",
	"SageNaruto": "RikudoNaruto",
	"Jiraiya": "SageJiraiya",
	"Sasuke": "ImmortalSasuke",
	"Lee": "RockLee",
	"RockLee": "Lee",
	"Pain": "Nagato",
}

const CHANGE_ACTIONS := {
	"Kakashi": {
		"slots": {"skill1": "skill10", "skill2": "skill11", "idle": "skill12"},
		"swap_skill1_spc": true,
	},
	"Choji": {
		"slots": {"idle": "skill09", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value_delta": 460, "nattack_from_spc3": true, "rx": 32, "ry": 48,
		"defense_add": 5000, "hp_bar_y": -108.0,
	},
	"Gaara": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true},
		"defense_add": 5000,
		"hp_bar_y": -134.0,
	},
	"Hidan": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true, "taunt": true},
	},
	"Hiruzen": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 560, "rx": 16, "ry": 48,
	},
	"Itachi": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11", "knock": "skill09"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 560, "walk_speed": 112, "rx": 128, "ry": 64, "defense_add": 5000,
	},
	"Jugo": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"only_skill_locked": true},
		"nattack_value": 1960, "walk_speed": 320, "rx": 16, "ry": 48,
	},
	"Kisame": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"only_skill_locked": true},
		"nattack_value": 660, "walk_speed": 112, "rx": 32, "ry": 48,
	},
	"Konan": {
		"slots": {"idle": "skill10", "walk": "skill11"},
		"flags": {"armor": true, "all_attack_locked": true},
		"walk_speed": 320, "hp_bar_y": -90.0,
	},
	"Naruto": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11", "knock": "skill09"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 960, "nattack_from_spc3": true, "walk_speed": 320, "defense_add": 5000,
	},
	"RikudoNaruto": {
		"slots": {"idle": "skill09", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true, "armor_broken": true},
		"nattack_value": 560, "walk_speed": 320, "defense_add": 5000,
	},
	"SageNaruto": {
		"slots": {"idle": "skill09", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true, "armor_broken": true},
		"walk_speed": 320, "defense_add": 5000,
	},
	"Sasuke": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11", "knock": "skill09"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 560, "nattack_from_spc3": true, "walk_speed": 320, "defense_add": 5000,
	},
	"ImmortalSasuke": {
		"slots": {"idle": "skill09", "nattack": "skill11", "walk": "skill12"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 1160, "walk_speed": 112, "rx": 156, "ry": 64, "defense_add": 5000,
	},
	"Suigetsu": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value": 1960, "rx": 16, "ry": 48,
	},
	"Tsunade": {
		"slots": {"idle": "skill10", "nattack": "skill12", "walk": "skill11"},
		"flags": {"armor": true, "only_skill_locked": true},
		"nattack_value_delta": 250, "nattack_from_spc3": true, "rx": 32, "ry": 48, "heal_buff": 3000,
	},
	"Shino": {"slots": {"nattack": "skill10"}},
	"Tenten": {"slots": {"nattack": "skill10"}},
	"Tobi": {"slots": {"walk": "skill10"}, "walk_speed": 320},
	"Akamaru": {
		"slots": {"idle": "skill10", "walk": "skill11", "nattack": "skill12"},
		"nattack_value_delta": 360,
	},
	"Parents": {
		"slots": {"walk": "skill10", "nattack": "skill11"},
		"flags": {"only_skill_locked": true},
		"nattack_value": 2460, "rx": 16, "ry": 48, "walk_speed": 460,
	},
	"Han": {
		"slots": {"idle": "skill12", "nattack": "skill11", "walk": "skill10"},
		"flags": {"armor": true, "armor_broken": true},
		"nattack_value_delta": 700, "nattack_from_spc2": true, "rx": 0, "ry": 48,
		"hp_bar_y": -120.0,
	},
	"Roshi": {
		"slots": {"idle": "skill12", "nattack": "skill11", "walk": "skill10"},
		"flags": {"armor": true, "armor_broken": true},
		"nattack_value_delta": 700, "nattack_from_spc2": true, "rx": 0, "ry": 48,
		"hp_bar_y": -120.0,
	},
}

const CHANGE_ACTIONS2 := {
	"Nagato": {"slots": {"hurt": "skill09"}},
}

const GEAR_BUY := {
	"Asuma": [6, 5, 2], "Chiyo": [6, 7, 4], "Choji": [6, 1, 4],
	"Deidara": [0, 1, 5], "Gaara": [6, 2, 5], "Hidan": [6, 1, 7],
	"Hinata": [0, 1, 2], "Hiruzen": [0, 2, 8], "Ino": [6, 5, 1],
	"Itachi": [6, 2, 5], "Jiraiya": [6, 1, 2], "Jugo": [6, 1, 2],
	"Kakashi": [6, 5, 2], "Kakuzu": [3, 8, 4], "Kankuro": [6, 4, 8],
	"Karin": [6, 1, 7], "Kiba": [0, 4, 8], "Kimimaro": [6, 5, 7],
	"Kisame": [0, 1, 5], "Konan": [3, 5, 2], "Lee": [6, 7, 2],
	"RockLee": [6, 7, 2],
	"Minato": [6, 5, 2], "Naruto": [3, 7, 2], "Neji": [0, 1, 7],
	"Orochimaru": [6, 8, 1], "Pain": [6, 5, 1], "Sai": [6, 5, 1],
	"Sakura": [0, 4, 8], "Sasuke": [6, 1, 2], "Shikamaru": [0, 7, 8],
	"Shino": [0, 1, 2], "Suigetsu": [0, 5, 1], "Tenten": [0, 5, 2],
	"Tobi": [3, 2, 5], "Tobirama": [6, 1, 7], "Tsunade": [3, 2, 4],
	"SageNaruto": [3, 7, 2], "RikudoNaruto": [3, 7, 2],
	"ImmortalSasuke": [6, 1, 2], "SageJiraiya": [6, 1, 2], "Nagato": [6, 5, 7],
}

const GEAR_BUY_DEFAULT := [8, 4, 6]

static func gear_prefs(unit_name: String) -> Array:
	return GEAR_BUY.get(unit_name, GEAR_BUY_DEFAULT)

static func change_action(unit_name: String, buff: int) -> Dictionary:
	if unit_name == "Sasuke" and buff == 17:
		return {"slots": {"hurt": "skill08"}, "flags": {"taunt": true}}
	if unit_name == "ImmortalSasuke" and buff == 17:
		return {"slots": {"hurt": "skill10"}, "flags": {"taunt": true}}
	if unit_name == "Sakura" and buff == 17:
		return {"slots": {"nattack": "skill10"}}
	if unit_name == "Sai" and buff == 17:
		return {"slots": {"nattack": "skill10"}}
	if unit_name == "Sai" and buff == 18:
		return {
			"slots": {"idle": "skill11", "walk": "skill12"},
			"flags": {"armor": true, "all_attack_locked": true},
			"walk_speed": 320,
			"mon_per": {
				"name": "Mouse", "interval": 0.5, "dx": 32.0,
				"sound": "Audio/Sai/ink_mouse.ogg",
			},
		}
	if unit_name == "Deidara" and buff == 17:
		return {"slots": {"nattack": "skill10"}}
	if unit_name == "Deidara" and buff == 18:
		return {
			"slots": {"idle": "skill11", "walk": "skill12"},
			"flags": {"armor": true, "all_attack_locked": true},
			"walk_speed": 320,
			"mon_per": {"name": "Spider", "interval": 0.5, "dx": 32.0},
		}
	if unit_name == "Kiba" and buff == 18:
		return {"slots": {"nattack": "skill09"}, "nattack_value_delta": 360}
	if unit_name == "Minato" and buff == 17:
		return {"slots": {"skill1": "skill10"}}
	if unit_name == "Minato" and buff == 18:
		return {
			"slots": {"nattack": "skill12"},
			"nattack_value_delta": 200, "rx": 16.0, "ry": 48.0,
		}
	return CHANGE_ACTIONS.get(unit_name, {})

static func change_action2(unit_name: String, _buff: int) -> Dictionary:
	return CHANGE_ACTIONS2.get(unit_name, {})

const OUGI_LOCK_CHANGE_ACTIONS := [
	"Naruto", "SageNaruto", "RikudoNaruto", "Sasuke", "ImmortalSasuke",
	"Choji", "Gaara", "Hidan", "Hiruzen", "Itachi", "Jugo", "Kisame",
	"Konan", "Suigetsu", "Tsunade",
]

static func locks_ougis(unit_name: String, buff: int) -> bool:
	if unit_name in ["Sasuke", "ImmortalSasuke"]:
		return buff == 18
	if unit_name in ["Sai", "Deidara"]:
		return buff == 18
	return unit_name in OUGI_LOCK_CHANGE_ACTIONS

static func change_action_persists(unit_name: String, buff: int) -> bool:
	if unit_name == "Kiba" and buff == 17:
		return true
	if unit_name == "Minato" and buff == 17:
		return true
	return unit_name in ["Kankuro", "Chiyo", "Parents", "Hiruzen", "Kisame", "Suigetsu", "Jugo"]

static func is_static_mon(mon_name: String) -> bool:
	return mon_name in STATIC_MONS

static func mon_spawn(mon_name: String) -> Dictionary:
	return MON_SPAWN.get(mon_name, {})

static func mon_anchor(mon_name: String) -> float:
	return float(MON_ANCHOR.get(mon_name, -1.0))

static func skip_dead_action(unit_name: String) -> bool:
	return unit_name in MON_SKIP_DEAD

static func can_clone(unit_name: String) -> bool:
	return CLONE_SUMMON.has(unit_name) or CLONE_SUMMON_ON_ACTION.has(unit_name) \
		or CLONE_BY_INDEX.has(unit_name) or CLONE_CYCLE.has(unit_name) \
		or unit_name in GENERIC_CLONES

static func clone_summon_spec(owner: Node2D) -> Dictionary:
	if CLONE_SUMMON.has(owner.unit_name):
		return CLONE_SUMMON[owner.unit_name]
	if CLONE_SUMMON_ON_ACTION.has(owner.unit_name):
		var spec: Dictionary = CLONE_SUMMON_ON_ACTION[owner.unit_name]
		if owner._action == String(spec["action"]):
			return spec
	return {}

static func transform_target(unit_name: String) -> String:
	return TRANSFORMS.get(unit_name, "")

static func transform_resume_action(unit_name: String, buff: int) -> String:
	match unit_name:
		"Naruto":
			return "skill09" if buff == 17 else ""
		"SageNaruto":
			return "skill08" if buff == 17 else ""
		"Sasuke":
			return "skill09" if buff == 18 else ""
		"Itachi":
			return "skill09" if buff == 17 else ""
	return ""


const AUTO_OUGI2 := ["Kakuzu"]

static func ougi2_is_auto(unit_name: String) -> bool:
	return unit_name in AUTO_OUGI2

