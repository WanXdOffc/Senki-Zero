class_name TrainingPanel
extends RefCounted

const DESIGN_H := 320.0
const TRAIN_COG_PATH := "res://assets/ui/cogwheel.png"
const TRAIN_GOLD := Color("#ffd76a")
const TRAIN_CONTROLS := [
	{"key": "no_cd", "label_key": "training.no_cd", "label": "NO CD", "toggle": true, "col": 0, "row": 0, "span": 1},
	{"key": "speed", "label_key": "training.speed", "label": "SPEED", "toggle": true, "col": 1, "row": 0, "span": 1},
	{"key": "inf_chakra", "label_key": "training.inf_ckr", "label": "INF CHAKRA", "toggle": true, "col": 0, "row": 1, "span": 1},
	{"key": "full_ckr", "label_key": "training.full_ckr", "label": "FULL CKR", "toggle": false, "col": 1, "row": 1, "span": 1},
	{"key": "max_lv", "label_key": "training.max_lv", "label": "MAX LV", "toggle": false, "col": 0, "row": 2, "span": 1},
	{"key": "add_coin", "label_key": "training.add_coin", "label": "+3000 COIN", "toggle": false, "col": 1, "row": 2, "span": 1},
	{"key": "heal_reset", "label_key": "training.heal", "label": "HEAL / RESET", "toggle": false, "col": 0, "row": 3, "span": 1},
	{"key": "dummy_attack", "label_key": "training.dummy", "label": "DUMMY", "toggle": true, "col": 1, "row": 3, "span": 1},
]

var _root: Control = null
var _btn: TextureButton = null
var _panel: Panel = null
var _title_lbl: Label = null
var _rows: Dictionary = {}
var _panel_open: bool = false

func clear_ui() -> void:
	_root = null
	_btn = null
	_panel = null
	_title_lbl = null
	_rows.clear()

func build(root: Control, design_w: float, scale_s: float) -> void:
	_root = root
	_rows.clear()
	if _root == null or not is_instance_valid(_root):
		return

	var cog_tex: Texture2D = null
	if ResourceLoader.exists(TRAIN_COG_PATH):
		cog_tex = load(TRAIN_COG_PATH) as Texture2D
	var cog_size := Vector2(36.0, 36.0)
	_btn = TextureButton.new()
	_btn.name = "TrainingTools"
	_btn.texture_normal = cog_tex
	_btn.ignore_texture_size = true
	_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_btn.size = cog_size * scale_s
	_btn.position = _tl(design_w - 121.0 - cog_size.x - 6.0, 272.0, cog_size.x, cog_size.y, scale_s)
	_btn.z_index = 102
	_btn.pressed.connect(toggle)
	_root.add_child(_btn)

	var pw := 204.0
	var ph := 134.0
	_panel = Panel.new()
	_panel.name = "TrainingPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 0.90)
	sb.border_color = TRAIN_GOLD
	sb.set_border_width_all(maxi(1, int(2.0 * scale_s)))
	sb.set_corner_radius_all(maxi(2, int(3.0 * scale_s)))
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.size = Vector2(pw, ph) * scale_s
	_panel.position = _tl(design_w - pw - 6.0, 122.0, pw, ph, scale_s)
	_panel.z_index = 103
	_panel.visible = _panel_open
	_root.add_child(_panel)

	var title := Label.new()
	title.text = Strings.t("training.title", "TRAINING")
	_title_lbl = title
	title.add_theme_font_size_override("font_size", maxi(9, int(11.0 * scale_s)))
	title.add_theme_color_override("font_color", TRAIN_GOLD)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", maxi(1, int(2.0 * scale_s)))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0.0, 3.0 * scale_s)
	title.size = Vector2(pw, 15.0) * scale_s
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(title)

	var pad := 6.0
	var gap := 6.0
	var row_h := 22.0
	var row_gap := 4.0
	var top_y := 22.0
	var half_w := (pw - pad * 2.0 - gap) * 0.5
	var full_w := pw - pad * 2.0

	for spec in TRAIN_CONTROLS:
		var key: String = str(spec["key"])
		var label_key: String = str(spec["label_key"])
		var label: String = Strings.t(label_key, str(spec["label"]))
		var col: int = int(spec["col"])
		var row: int = int(spec["row"])
		var span: int = int(spec["span"])
		var bw: float = full_w if span >= 2 else half_w
		var bx: float = pad + float(col) * (half_w + gap)
		var by: float = top_y + float(row) * (row_h + row_gap)

		var btn := Button.new()
		btn.name = "Train_" + key
		btn.text = label
		btn.focus_mode = Control.FOCUS_NONE
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.size = Vector2(bw, row_h) * scale_s
		btn.position = Vector2(bx, by) * scale_s
		btn.add_theme_font_override("font", preload("res://scripts/ui/manga_theme.gd").get_body_font("", true))
		btn.add_theme_font_size_override("font_size", maxi(8, int(9.0 * scale_s)))
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_outline_color", Color.BLACK)
		btn.add_theme_constant_override("outline_size", maxi(1, int(1.5 * scale_s)))
		for state in ["normal", "hover", "pressed", "focus"]:
			var st := StyleBoxFlat.new()
			var base_bg := Color(0.12, 0.14, 0.18, 0.95)
			st.bg_color = base_bg.lightened(0.1) if state != "normal" else base_bg
			st.border_color = TRAIN_GOLD
			st.set_border_width_all(maxi(1, int(1.5 * scale_s)))
			st.set_corner_radius_all(maxi(1, int(2.0 * scale_s)))
			btn.add_theme_stylebox_override(state, st)
		btn.pressed.connect(_on_action.bind(key))
		_panel.add_child(btn)
		_rows[key] = {"button": btn, "label_key": label_key, "label": str(spec["label"]), "toggle": bool(spec["toggle"])}

	refresh()

func toggle() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	_panel_open = not _panel.visible
	_panel.visible = _panel_open
	if _panel.visible:
		refresh()

func _on_action(key: String) -> void:
	var battle: Node = BattleContext.battle()
	if battle == null:
		return
	if _root != null and is_instance_valid(_root):
		var audio: Node = _root.get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.call("play_sfx", "res://assets/audio/Menu/chang_btn.ogg")
	match key:
		"no_cd":
			battle.call("set_training_no_cd", not bool(battle.get("training_no_cd")))
		"inf_chakra":
			battle.call("set_training_inf_chakra", not bool(battle.get("training_inf_chakra")))
		"speed":
			battle.call("set_training_speed", not bool(battle.get("training_speed")))
		"full_ckr":
			battle.call("training_full_ckr")
		"max_lv":
			battle.call("training_max_level")
		"add_coin":
			battle.call("training_add_coin", 3000)
		"dummy_attack":
			battle.call("set_training_dummy_attack", not bool(battle.get("training_dummy_attack")))
		"heal_reset":
			battle.call("training_heal_reset")
	refresh()

func refresh() -> void:
	var battle: Node = BattleContext.battle()
	if battle == null:
		return
	if _title_lbl != null and is_instance_valid(_title_lbl):
		_title_lbl.text = Strings.t("training.title", "TRAINING")
	for key in _rows:
		var row: Dictionary = _rows[key]
		var btn: Button = row.get("button") as Button
		if btn == null or not is_instance_valid(btn):
			continue
		if not bool(row.get("toggle", false)):
			btn.text = Strings.t(str(row.get("label_key", "")), str(row.get("label", "")))
			continue
		var on := false
		var text := ""
		var on_str: String = Strings.t("common.on", "ON")
		var off_str: String = Strings.t("common.off", "OFF")
		match str(key):
			"no_cd":
				on = bool(battle.get("training_no_cd"))
				text = Strings.t("training.no_cd_fmt", "NO CD: %s", [on_str if on else off_str])
			"inf_chakra":
				on = bool(battle.get("training_inf_chakra"))
				text = Strings.t("training.inf_ckr_fmt", "INF CKR: %s", [on_str if on else off_str])
			"speed":
				on = bool(battle.get("training_speed"))
				text = Strings.t("training.speed_fmt", "SPEED: %s", [on_str if on else off_str])
			"dummy_attack":
				on = bool(battle.get("training_dummy_attack"))
				var d_st: String = Strings.t("training.dummy_atk", "ATK") if on else Strings.t("training.dummy_idle", "IDLE")
				text = Strings.t("training.dummy_fmt", "DUMMY: %s", [d_st])
		btn.text = text
		var active_color := Color("#ff8d8d") if str(key) == "dummy_attack" else (Color("#64b5f6") if str(key) == "inf_chakra" else Color("#8dff8d"))
		btn.add_theme_color_override("font_color", active_color if on else Color.WHITE)
		var bg_on := Color(0.32, 0.10, 0.10, 0.95) if str(key) == "dummy_attack" else (Color(0.08, 0.19, 0.36, 0.95) if str(key) == "inf_chakra" else Color(0.10, 0.24, 0.10, 0.95))
		var bg_off := Color(0.12, 0.14, 0.18, 0.95)
		for state in ["normal", "hover", "pressed", "focus"]:
			var sb := btn.get_theme_stylebox(state) as StyleBoxFlat
			if sb != null:
				var c := bg_on if on else bg_off
				sb.bg_color = c.lightened(0.1) if state != "normal" else c

static func _tl(x: float, y: float, _w: float, h: float, scale_s: float) -> Vector2:
	return Vector2(x * scale_s, (DESIGN_H - y - h) * scale_s)
