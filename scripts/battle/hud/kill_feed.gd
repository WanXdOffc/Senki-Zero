class_name KillFeed
extends RefCounted

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const MAX_ROWS := 3
const FEED_HOLD := 3.0
const MULTI_WINDOW := 8.0
const ALLY_BLUE := Color("#1E88E5")
const ENEMY_RED := Color("#D92B2B")

var _root: Control = null
var _ui_s: float = 1.0
var _vp: Vector2 = Vector2(1280.0, 720.0)
var _anchor_top_y: float = 96.0
var _right_margin: float = 14.0

var _feed_rows: Array[Control] = []
var _banner_queue: Array[Dictionary] = []
var _banner_active: bool = false
var _banner_node: Control = null

var _first_blood_done: bool = false
var _streaks: Dictionary = {}
var _multi_count: Dictionary = {}
var _multi_time: Dictionary = {}

func attach(root: Control, _scale_s: float, minimap_rect: Rect2 = Rect2(), ui_s: float = 1.0) -> void:
	_root = root
	_ui_s = ui_s
	_vp = _root.get_viewport().get_visible_rect().size if (_root != null and is_instance_valid(_root)) else Vector2(1280.0, 720.0)
	_right_margin = 14.0 * _ui_s
	if minimap_rect.size.y > 0.0:
		_anchor_top_y = minimap_rect.position.y + minimap_rect.size.y + 10.0 * _ui_s
	else:
		_anchor_top_y = 96.0 * _ui_s
	_feed_rows.clear()
	_banner_node = null
	_banner_active = false
	if _root != null and is_instance_valid(_root) and not _banner_queue.is_empty():
		_show_next_banner()

func report(slayer_name: String, dead_name: String, kill_num: int, is_tower: bool, slayer_team: int = -1) -> void:
	if slayer_name == "" or _root == null or not is_instance_valid(_root):
		return
	var is_ally: bool = _is_ally_team(slayer_team)
	_push_feed_row(slayer_name, dead_name, is_tower, is_ally)
	if is_tower:
		return

	var now: float = Time.get_ticks_msec() / 1000.0
	var events: Array[Dictionary] = []

	if not _first_blood_done:
		_first_blood_done = true
		events.append({"key": "kill.first_blood", "title": "FIRST BLOOD", "accent": _Theme.VERMILION, "sound": ""})

	# Shutdown check (ending victim's >= 3 streak)
	var victim_streak: int = int(_streaks.get(dead_name, 0))
	if victim_streak >= 3:
		events.append({"key": "kill.shutdown", "title": "SHUTDOWN", "accent": _Theme.OCHRE, "sound": ""})
	_streaks[dead_name] = 0

	# Update slayer streak & multi-kill
	var s_streak: int = int(_streaks.get(slayer_name, 0)) + 1
	_streaks[slayer_name] = s_streak

	var last_t: float = float(_multi_time.get(slayer_name, -999.0))
	var mc: int = (int(_multi_count.get(slayer_name, 0)) + 1) if (now - last_t) <= MULTI_WINDOW else 1
	_multi_time[slayer_name] = now
	_multi_count[slayer_name] = mc

	if mc == 2:
		events.append({"key": "kill.double", "title": "DOUBLE KILL", "accent": ALLY_BLUE if is_ally else ENEMY_RED, "sound": "kill2_1.ogg"})
	elif mc == 3:
		events.append({"key": "kill.triple", "title": "TRIPLE KILL", "accent": _Theme.OCHRE, "sound": "kill3_1.ogg"})
	elif mc >= 4:
		events.append({"key": "kill.quadra", "title": "QUADRA KILL", "accent": _Theme.VERMILION, "sound": "kill4.ogg"})
	elif s_streak == 3:
		events.append({"key": "kill.spree", "title": "KILLING SPREE", "accent": _Theme.OCHRE, "sound": "kill2_2.ogg"})
	elif s_streak >= 5 and s_streak % 2 == 1:
		events.append({"key": "kill.rampage", "title": "RAMPAGE", "accent": _Theme.VERMILION, "sound": "kill3_3.ogg"})

	# Pick the highest-priority headline if multiple triggered simultaneously
	if not events.is_empty():
		var top: Dictionary = events[events.size() - 1]
		if events.size() > 1 and str(events[0]["key"]) == "kill.first_blood":
			_banner_queue.append({
				"slayer": slayer_name,
				"title": Strings.t("kill.first_blood", "FIRST BLOOD"),
				"accent": _Theme.VERMILION,
				"is_ally": is_ally,
				"sound": "",
			})
		_banner_queue.append({
			"slayer": slayer_name,
			"title": Strings.t(str(top["key"]), str(top["title"])),
			"accent": top["accent"],
			"is_ally": is_ally,
			"sound": str(top["sound"]),
		})
		if not _banner_active:
			_show_next_banner()

func _is_ally_team(slayer_team: int) -> bool:
	if slayer_team <= 0:
		return true
	var battle: Node = BattleContext.battle()
	var p_team: int = int(battle.get("_player_team")) if battle != null else 1
	return slayer_team == p_team

# ---------------------------------------------------------------------------
# Compact MOBA Kill Feed (Top-Right, directly below Minimap)
# ---------------------------------------------------------------------------

func _push_feed_row(slayer: String, dead: String, is_tower: bool, is_ally: bool) -> void:
	while _feed_rows.size() >= MAX_ROWS:
		var oldest: Control = _feed_rows.pop_front()
		if oldest != null and is_instance_valid(oldest):
			oldest.queue_free()

	var row_w: float = 152.0 * _ui_s
	var row_h: float = 34.0 * _ui_s
	var target_x: float = _vp.x - _right_margin - row_w
	var accent: Color = ALLY_BLUE if is_ally else ENEMY_RED

	var row := Panel.new()
	row.size = Vector2(row_w, row_h)
	row.position = Vector2(_vp.x + 12.0, _anchor_top_y + float(_feed_rows.size()) * (row_h + 6.0 * _ui_s))
	row.z_index = 125
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", _Theme.make_box(
		Color(0.078, 0.082, 0.094, 0.92), _Theme.INK, 2, _Theme.INK, Vector2(3.0, 3.0) * _ui_s))
	_root.add_child(row)

	var bar := ColorRect.new()
	bar.color = accent
	bar.position = Vector2(2.0, 2.0)
	bar.size = Vector2(4.0 * _ui_s, row_h - 4.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)

	# Slayer portrait
	_add_portrait(row, slayer, Rect2(10.0 * _ui_s, 4.0 * _ui_s, 26.0 * _ui_s, 26.0 * _ui_s), accent)

	# Center glyph
	var glyph := Label.new()
	glyph.text = "⚑" if is_tower else "⚔"
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.position = Vector2(42.0 * _ui_s, 2.0 * _ui_s)
	glyph.size = Vector2(68.0 * _ui_s, row_h - 4.0 * _ui_s)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(glyph, maxi(9, int(13 * _ui_s)), _Theme.OCHRE if is_tower else _Theme.PAPER, false, 0, _Theme.INK, true)
	row.add_child(glyph)

	# Victim portrait or tower badge
	if is_tower:
		var tw_box := ColorRect.new()
		tw_box.color = ENEMY_RED if is_ally else ALLY_BLUE
		tw_box.position = Vector2(row_w - 34.0 * _ui_s, 5.0 * _ui_s)
		tw_box.size = Vector2(24.0 * _ui_s, 24.0 * _ui_s)
		tw_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tw_box)
		var tw_lbl := Label.new()
		tw_lbl.text = "T"
		tw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tw_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tw_lbl.size = tw_box.size
		tw_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(tw_lbl, maxi(8, int(12 * _ui_s)), _Theme.PAPER, false, 0, _Theme.INK, true)
		tw_box.add_child(tw_lbl)
	else:
		_add_portrait(row, dead, Rect2(row_w - 34.0 * _ui_s, 4.0 * _ui_s, 26.0 * _ui_s, 26.0 * _ui_s), ENEMY_RED if is_ally else ALLY_BLUE)

	_feed_rows.append(row)
	_relayout_feed_rows(row_h)

	var tw: Tween = row.create_tween()
	tw.tween_property(row, "position:x", target_x, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(FEED_HOLD)
	tw.tween_property(row, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		_feed_rows.erase(row)
		if is_instance_valid(row):
			row.queue_free()
		_relayout_feed_rows(row_h))

func _relayout_feed_rows(row_h: float) -> void:
	for i in _feed_rows.size():
		var r: Control = _feed_rows[i]
		if r == null or not is_instance_valid(r):
			continue
		var ty: float = _anchor_top_y + float(i) * (row_h + 6.0 * _ui_s)
		var tw: Tween = r.create_tween()
		tw.tween_property(r, "position:y", ty, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

# ---------------------------------------------------------------------------
# Slim Top-Center Kill Banner (Below Score Banner, FIFO Queue)
# ---------------------------------------------------------------------------

func _show_next_banner() -> void:
	if _banner_queue.is_empty() or _root == null or not is_instance_valid(_root):
		_banner_active = false
		_banner_node = null
		return
	_banner_active = true
	var data: Dictionary = _banner_queue.pop_front()
	var slayer: String = str(data.get("slayer", ""))
	var title: String = str(data.get("title", ""))
	var accent: Color = data.get("accent", _Theme.VERMILION)
	var is_ally: bool = bool(data.get("is_ally", true))
	var snd: String = str(data.get("sound", ""))

	var bw: float = 316.0 * _ui_s
	var bh: float = 42.0 * _ui_s
	var bx: float = (_vp.x - bw) * 0.5
	var by: float = 64.0 * _ui_s

	var panel := Panel.new()
	panel.position = Vector2(bx, by - 12.0 * _ui_s)
	panel.size = Vector2(bw, bh)
	panel.modulate.a = 0.0
	panel.z_index = 128
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _Theme.make_box(
		Color(0.078, 0.082, 0.094, 0.94), _Theme.INK, 2, accent, Vector2(4.0, 4.0) * _ui_s))
	_root.add_child(panel)
	_banner_node = panel

	var side_bar := ColorRect.new()
	side_bar.color = accent
	side_bar.position = Vector2(2.0, 2.0)
	side_bar.size = Vector2(6.0 * _ui_s, bh - 4.0)
	side_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(side_bar)

	_add_portrait(panel, slayer, Rect2(14.0 * _ui_s, 6.0 * _ui_s, 30.0 * _ui_s, 30.0 * _ui_s), ALLY_BLUE if is_ally else ENEMY_RED)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t_lbl.position = Vector2(50.0 * _ui_s, 2.0 * _ui_s)
	t_lbl.size = Vector2(bw - 64.0 * _ui_s, 24.0 * _ui_s)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(t_lbl, maxi(11, int(19 * _ui_s)), accent, true, 1, _Theme.INK)
	panel.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = slayer.to_upper()
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s_lbl.position = Vector2(50.0 * _ui_s, 24.0 * _ui_s)
	s_lbl.size = Vector2(bw - 64.0 * _ui_s, 15.0 * _ui_s)
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(s_lbl, maxi(7, int(10 * _ui_s)), _Theme.PAPER, false, 0, _Theme.INK, true)
	panel.add_child(s_lbl)

	_play_announce(snd)

	var tw: Tween = panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "position:y", by, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_interval(1.8)
	tw.chain().tween_property(panel, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free()
		_banner_node = null
		_show_next_banner())

func _add_portrait(parent: Control, hero: String, rect: Rect2, border_col: Color) -> void:
	var frame := Panel.new()
	frame.position = rect.position
	frame.size = rect.size
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, border_col, 1, _Theme.INK, Vector2.ZERO))
	parent.add_child(frame)

	var av_name: String = "Lee" if hero == "RockLee" else hero
	var tex: Texture2D = UiAtlas.texture("Result", "%s_small.png" % av_name)
	if tex == null:
		tex = UiAtlas.texture("UI", "%s_avator.png" % av_name)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = Vector2(1.0, 1.0)
		tr.size = rect.size - Vector2(2.0, 2.0)
		tr.clip_contents = true
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)

func _play_announce(file: String) -> void:
	if file == "" or _root == null or not is_instance_valid(_root):
		return
	var save: Node = _root.get_node_or_null("/root/SaveGame")
	if save != null and not bool(save.call("get_setting", "voice", true)):
		return
	var audio: Node = _root.get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", "res://assets/audio/Menu/%s" % file)
