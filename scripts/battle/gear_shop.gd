class_name GearShop
extends CanvasLayer

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const CHAKRA_BLUE := Color("#1E88E5")
const CLOSE_SOUND := "Audio/Menu/cancel.ogg"
const SELECT_SOUND := "Audio/Menu/select.ogg"
const BUY_SOUND := "Audio/Menu/confirm.ogg"

static var _scroll_icon_cache: Texture2D = null

static func gear_icon(gear_type: int) -> Texture2D:
	if gear_type >= 0 and gear_type < 9:
		var tex: Texture2D = UiAtlas.texture("Gears", "gear_%02d.png" % gear_type)
		if tex != null:
			return tex
	if _scroll_icon_cache == null:
		_scroll_icon_cache = _make_chakra_scroll_icon()
	return _scroll_icon_cache

static func _make_chakra_scroll_icon() -> Texture2D:
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color("#141518")
	var paper := Color("#F4EFE6")
	var ochre := Color("#F2A900")
	var blue := Color("#1E88E5")
	var blue_lt := Color("#64B5F6")
	# Outer ink border for scroll body
	img.fill_rect(Rect2i(7, 4, 22, 28), ink)
	img.fill_rect(Rect2i(9, 6, 18, 24), paper)
	# Top and bottom ochre scroll rollers
	img.fill_rect(Rect2i(3, 3, 30, 6), ink)
	img.fill_rect(Rect2i(4, 4, 28, 4), ochre)
	img.fill_rect(Rect2i(3, 27, 30, 6), ink)
	img.fill_rect(Rect2i(4, 28, 28, 4), ochre)
	# Center chakra diamond emblem
	for y in range(11, 25):
		for x in range(11, 25):
			var d: int = absi(x - 18) + absi(y - 18)
			if d <= 6:
				img.set_pixel(x, y, ink if d == 6 else (blue_lt if d <= 2 else blue))
	# Horizontal ink scroll lines
	img.fill_rect(Rect2i(11, 10, 14, 1), ink)
	img.fill_rect(Rect2i(11, 25, 14, 1), ink)
	return ImageTexture.create_from_image(img)

var player: BattleCharacter = null
var _root: Control = null
var _grid_refs: Dictionary = {}
var _detail_content: Control = null
var _owned_row: Control = null
var _coin_lbl: Label = null
var _slots_lbl: Label = null
var _buy_btn: Button = null
var _current: int = 0
var _built: bool = false

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	_root = Control.new()
	_root.name = "GearShopRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var strings: Node = get_node_or_null("/root/Strings")
	if strings != null and strings.has_signal("language_changed"):
		if not strings.is_connected("language_changed", _on_language_changed):
			strings.connect("language_changed", _on_language_changed)
	get_viewport().size_changed.connect(_on_resized)

func _on_language_changed(_lang: String) -> void:
	if visible:
		_rebuild()
		_refresh()

func open(for_player: BattleCharacter) -> void:
	player = for_player
	if _current < 0 or _current >= GameData.GEAR_INFO.size():
		_current = 0
	if player != null and (_current in player.gear_array):
		for i in GameData.GEAR_INFO.size():
			if not (i in player.gear_array):
				_current = i
				break
	_rebuild()
	visible = true
	get_tree().paused = true
	_refresh()

func close() -> void:
	visible = false
	get_tree().paused = false

func is_open() -> bool:
	return visible

func _on_resized() -> void:
	if visible:
		_rebuild()
		_refresh()

func _vp() -> Vector2:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return sz

func _rebuild() -> void:
	_grid_refs.clear()
	for c in _root.get_children():
		c.queue_free()
	_built = true

	var vp: Vector2 = _vp()

	# Dark scrim blocking battlefield clicks
	var scrim := ColorRect.new()
	scrim.color = Color(_Theme.INK.r, _Theme.INK.g, _Theme.INK.b, 0.78)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(scrim)

	var pw: float = minf(980.0, vp.x - 48.0)
	var ph: float = minf(588.0, vp.y - 44.0)
	var win := Panel.new()
	win.size = Vector2(pw, ph)
	win.position = (vp - win.size) * 0.5
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.INK, 4, _Theme.VERMILION, Vector2(8.0, 8.0)))
	_root.add_child(win)

	# Top Header Bar
	var head_h: float = 64.0
	var header := ColorRect.new()
	header.color = _Theme.INK
	header.position = Vector2(4.0, 4.0)
	header.size = Vector2(pw - 8.0, head_h)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(header)

	var h_line := ColorRect.new()
	h_line.color = _Theme.VERMILION
	h_line.position = Vector2(0.0, head_h - 4.0)
	h_line.size = Vector2(header.size.x, 4.0)
	h_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(h_line)

	var title_lbl := Label.new()
	title_lbl.text = Strings.t("gear.header", "GEAR SHOP")
	title_lbl.position = Vector2(22.0, 10.0)
	title_lbl.size = Vector2(260.0, 42.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(title_lbl, 30, _Theme.PAPER, true, 2, _Theme.VERMILION)
	header.add_child(title_lbl)

	# Coins & Slots Badges
	var coin_badge := _Theme.make_badge(Strings.t("common.coins_fmt", "%d COINS", [0]), _Theme.OCHRE, _Theme.INK, _Theme.INK, 14, Vector2(3.0, 3.0))
	coin_badge.position = Vector2(header.size.x - 418.0, 14.0)
	coin_badge.custom_minimum_size = Vector2(150.0, 34.0)
	coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(coin_badge)
	var cb_txt := coin_badge.find_child("Text", true, false)
	if cb_txt is Label:
		_coin_lbl = cb_txt as Label

	var slot_badge := _Theme.make_badge(Strings.t("gear.slots_fmt", "SLOTS %d/3", [0]), _Theme.CHARCOAL, _Theme.PAPER, _Theme.VERMILION, 13, Vector2(3.0, 3.0))
	slot_badge.position = Vector2(header.size.x - 254.0, 14.0)
	slot_badge.custom_minimum_size = Vector2(124.0, 34.0)
	slot_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(slot_badge)
	var sb_txt := slot_badge.find_child("Text", true, false)
	if sb_txt is Label:
		_slots_lbl = sb_txt as Label

	var close_btn := _make_comic_button("✕  " + Strings.t("common.close", "CLOSE"), Vector2(110.0, 38.0), _Theme.PAPER, _Theme.INK, _Theme.VERMILION, _Theme.PAPER, 13)
	close_btn.position = Vector2(header.size.x - 122.0, 12.0)
	close_btn.pressed.connect(_on_close)
	header.add_child(close_btn)

	# Body split: Left 60% item grid, Right 40% detail + buy + equipped slots
	var body_y: float = head_h + 18.0
	var body_h: float = ph - body_y - 18.0
	var left_w: float = floorf((pw - 52.0) * 0.59)
	var right_x: float = 20.0 + left_w + 16.0
	var right_w: float = pw - right_x - 20.0

	_build_grid(win, Rect2(20.0, body_y, left_w, body_h))
	_build_detail_pane(win, Rect2(right_x, body_y, right_w, body_h))

func _build_grid(parent: Control, area: Rect2) -> void:
	var frame := Panel.new()
	frame.position = area.position
	frame.size = area.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	parent.add_child(frame)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8.0, 8.0)
	scroll.size = area.size - Vector2(16.0, 16.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var card_w: float = floorf((scroll.size.x - 18.0 - 8.0) * 0.5)
	var card_h: float = 84.0
	for i in GameData.GEAR_INFO.size():
		var info: Dictionary = GameData.GEAR_INFO[i]
		var cost: int = BattleCharacter.gear_cost(i)
		var is_chakra: bool = (i == 9)

		var card := Panel.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.CHARCOAL, 2, _Theme.INK, Vector2.ZERO))
		grid.add_child(card)

		var icon_bg := ColorRect.new()
		icon_bg.color = _Theme.INK
		icon_bg.position = Vector2(8.0, 12.0)
		icon_bg.size = Vector2(60.0, 60.0)
		icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon_bg)

		var icon := TextureRect.new()
		icon.texture = gear_icon(i)
		icon.position = Vector2(4.0, 4.0)
		icon.size = Vector2(52.0, 52.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_bg.add_child(icon)

		var name_lbl := Label.new()
		name_lbl.text = Strings.t("gear.%d.name" % i, str(info["name"])).to_upper()
		name_lbl.position = Vector2(76.0, 10.0)
		name_lbl.size = Vector2(card_w - 86.0, 34.0)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(name_lbl, 11, _Theme.INK, false, 0, _Theme.INK, true)
		card.add_child(name_lbl)

		var price_lbl := Label.new()
		price_lbl.text = Strings.t("common.coins_fmt", "%d COINS", [cost])
		price_lbl.position = Vector2(76.0, 52.0)
		price_lbl.size = Vector2(104.0, 20.0)
		price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(price_lbl, 11, _Theme.VERMILION, false, 0, _Theme.INK, true)
		card.add_child(price_lbl)

		if is_chakra:
			var tag := ColorRect.new()
			tag.color = CHAKRA_BLUE
			tag.position = Vector2(card_w - 64.0, 50.0)
			tag.size = Vector2(56.0, 18.0)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(tag)
			var t_lbl := Label.new()
			t_lbl.text = Strings.t("gear.chakra_tag", "CHAKRA")
			t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			t_lbl.size = tag.size
			t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(t_lbl, 9, _Theme.PAPER, false, 0, _Theme.INK, true)
			tag.add_child(t_lbl)

		var owned_ov := ColorRect.new()
		owned_ov.color = Color(0.08, 0.08, 0.09, 0.65)
		owned_ov.size = Vector2(card_w, card_h)
		owned_ov.visible = false
		owned_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(owned_ov)

		var owned_lbl := Label.new()
		owned_lbl.text = Strings.t("gear.owned", "OWNED")
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		owned_lbl.size = owned_ov.size
		owned_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(owned_lbl, 18, _Theme.OCHRE, true, 2, _Theme.INK)
		owned_ov.add_child(owned_lbl)

		var idx: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_on_select(idx))

		_grid_refs[i] = {"panel": card, "name": name_lbl, "price": price_lbl, "owned": owned_ov}

func _build_detail_pane(parent: Control, area: Rect2) -> void:
	var inv_h: float = 104.0
	var detail_h: float = area.size.y - inv_h - 14.0

	var detail_panel := Panel.new()
	detail_panel.position = area.position
	detail_panel.size = Vector2(area.size.x, detail_h)
	detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 4, _Theme.INK, Vector2(5.0, 5.0)))
	parent.add_child(detail_panel)

	_detail_content = Control.new()
	_detail_content.position = Vector2(14.0, 14.0)
	_detail_content.size = detail_panel.size - Vector2(28.0, 92.0)
	_detail_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_child(_detail_content)

	_buy_btn = _make_comic_button(Strings.t("gear.buy", "BUY ITEM  ▸"), Vector2(detail_panel.size.x - 32.0, 56.0),
		_Theme.VERMILION, _Theme.PAPER, _Theme.OCHRE, _Theme.INK, 20)
	_buy_btn.position = Vector2(16.0, detail_h - 72.0)
	_buy_btn.add_theme_font_override("font", _Theme.get_display_font())
	_buy_btn.pressed.connect(_on_buy)
	detail_panel.add_child(_buy_btn)

	# Equipped Inventory Box
	var inv_panel := Panel.new()
	inv_panel.position = Vector2(area.position.x, area.position.y + detail_h + 14.0)
	inv_panel.size = Vector2(area.size.x, inv_h)
	inv_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.INK, _Theme.INK, 3, _Theme.OCHRE, Vector2(4.0, 4.0)))
	parent.add_child(inv_panel)

	var inv_lbl := Label.new()
	inv_lbl.text = Strings.t("gear.equipped", "EQUIPPED GEAR  (MAX 3)")
	inv_lbl.position = Vector2(12.0, 6.0)
	inv_lbl.size = Vector2(area.size.x - 24.0, 18.0)
	inv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(inv_lbl, 11, _Theme.OCHRE, false, 0, _Theme.INK, true)
	inv_panel.add_child(inv_lbl)

	_owned_row = Control.new()
	_owned_row.position = Vector2(12.0, 28.0)
	_owned_row.size = Vector2(area.size.x - 24.0, 64.0)
	_owned_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_panel.add_child(_owned_row)

func _refresh() -> void:
	if player == null:
		return
	if is_instance_valid(_coin_lbl):
		_coin_lbl.text = Strings.t("common.coins_fmt", "%d COINS", [player.coin])
	if is_instance_valid(_slots_lbl):
		_slots_lbl.text = Strings.t("gear.slots_fmt", "SLOTS %d/3", [player.gear_array.size()])

	for i in _grid_refs:
		var ref: Dictionary = _grid_refs[i]
		var panel: Panel = ref["panel"]
		var name_lbl: Label = ref["name"]
		var price_lbl: Label = ref["price"]
		var owned_ov: ColorRect = ref["owned"]
		var owned: bool = i in player.gear_array
		var selected: bool = (i == _current)
		owned_ov.visible = owned

		if selected:
			panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.VERMILION, _Theme.INK, 3, _Theme.OCHRE, Vector2.ZERO))
			name_lbl.add_theme_color_override("font_color", _Theme.PAPER)
			price_lbl.add_theme_color_override("font_color", _Theme.OCHRE)
		else:
			panel.add_theme_stylebox_override("panel", _Theme.make_box(_Theme.PAPER, _Theme.CHARCOAL, 2, _Theme.INK, Vector2.ZERO))
			name_lbl.add_theme_color_override("font_color", _Theme.INK)
			price_lbl.add_theme_color_override("font_color", _Theme.VERMILION)

	_refresh_detail()
	_rebuild_owned()

func _refresh_detail() -> void:
	if not is_instance_valid(_detail_content):
		return
	for c in _detail_content.get_children():
		c.queue_free()

	if _current < 0 or _current >= GameData.GEAR_INFO.size():
		return
	var info: Dictionary = GameData.GEAR_INFO[_current]
	var cost: int = BattleCharacter.gear_cost(_current)
	var is_chakra: bool = (_current == 9)
	var sz: Vector2 = _detail_content.size

	var icon_box := ColorRect.new()
	icon_box.color = _Theme.INK
	icon_box.position = Vector2(0.0, 0.0)
	icon_box.size = Vector2(88.0, 88.0)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_content.add_child(icon_box)

	var icon := TextureRect.new()
	icon.texture = gear_icon(_current)
	icon.position = Vector2(6.0, 6.0)
	icon.size = Vector2(76.0, 76.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(icon)

	var name_lbl := Label.new()
	name_lbl.text = Strings.t("gear.%d.name" % _current, str(info["name"])).to_upper()
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.position = Vector2(102.0, 4.0)
	name_lbl.size = Vector2(sz.x - 102.0, 48.0)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(name_lbl, 20, _Theme.PAPER, true, 0, _Theme.INK)
	_detail_content.add_child(name_lbl)

	var price_badge := _Theme.make_badge(Strings.t("common.coins_fmt", "%d COINS", [cost]), _Theme.OCHRE, _Theme.INK, _Theme.INK, 12, Vector2(3.0, 3.0))
	price_badge.position = Vector2(102.0, 56.0)
	price_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_content.add_child(price_badge)

	if is_chakra:
		var ck_lbl := Label.new()
		ck_lbl.text = Strings.t("gear.chakra_bonus", "+40 MAX CHAKRA  •  +4.5/S REGEN")
		ck_lbl.position = Vector2(0.0, 102.0)
		ck_lbl.size = Vector2(sz.x, 22.0)
		ck_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_Theme.style_label(ck_lbl, 12, Color("#64B5F6"), false, 0, _Theme.INK, true)
		_detail_content.add_child(ck_lbl)

	var desc_y: float = 128.0 if is_chakra else 108.0
	var desc_lbl := Label.new()
	desc_lbl.text = Strings.t("gear.%d.desc" % _current, str(info["desc"]))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.position = Vector2(0.0, desc_y)
	desc_lbl.size = Vector2(sz.x, maxf(64.0, sz.y - desc_y))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(desc_lbl, 15, _Theme.PAPER, false, 0, _Theme.INK, false)
	_detail_content.add_child(desc_lbl)

	if is_instance_valid(_buy_btn) and player != null:
		var owned: bool = _current in player.gear_array
		var full: bool = player.gear_array.size() >= 3
		var afford: bool = player.coin >= cost
		if owned:
			_buy_btn.disabled = true
			_buy_btn.text = Strings.t("gear.already_owned", "ALREADY OWNED")
		elif full:
			_buy_btn.disabled = true
			_buy_btn.text = Strings.t("gear.max_slots", "SLOTS FULL (3/3)")
		elif not afford:
			_buy_btn.disabled = true
			_buy_btn.text = Strings.t("gear.need_fmt", "NEED %d COINS", [cost])
		else:
			_buy_btn.disabled = false
			_buy_btn.text = Strings.t("gear.buy_fmt", "BUY ITEM  ▸  (%d)", [cost])

func _rebuild_owned() -> void:
	if not is_instance_valid(_owned_row) or player == null:
		return
	for c in _owned_row.get_children():
		c.queue_free()
	var gap: float = 10.0
	var slot_w: float = (_owned_row.size.x - gap * 2.0) / 3.0
	var slot_h: float = _owned_row.size.y
	for i in 3:
		var box := Panel.new()
		box.position = Vector2(i * (slot_w + gap), 0.0)
		box.size = Vector2(slot_w, slot_h)
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		var has_item: bool = i < player.gear_array.size()
		box.add_theme_stylebox_override("panel", _Theme.make_box(
			_Theme.PAPER if has_item else _Theme.CHARCOAL,
			_Theme.OCHRE if has_item else Color("#40444C"), 2, _Theme.INK, Vector2.ZERO))
		_owned_row.add_child(box)

		if has_item:
			var g_id: int = int(player.gear_array[i])
			var icon := TextureRect.new()
			icon.texture = gear_icon(g_id)
			icon.position = Vector2(6.0, 8.0)
			icon.size = Vector2(46.0, 46.0)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(icon)

			var gl := Label.new()
			gl.text = Strings.t("gear.%d.name" % g_id, str(GameData.GEAR_INFO[g_id]["name"]))
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gl.position = Vector2(54.0, 8.0)
			gl.size = Vector2(slot_w - 60.0, 46.0)
			gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(gl, 9, _Theme.INK, false, 0, _Theme.INK, true)
			box.add_child(gl)

			box.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					get_viewport().set_input_as_handled()
					_on_select(g_id))
		else:
			var el := Label.new()
			el.text = Strings.t("gear.empty", "EMPTY")
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			el.size = box.size
			el.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_Theme.style_label(el, 10, Color("#8C929C"), false, 0, _Theme.INK, true)
			box.add_child(el)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B):
		get_viewport().set_input_as_handled()
		_on_close()

func _on_select(index: int) -> void:
	if index == _current:
		return
	_play(SELECT_SOUND)
	_current = index
	_refresh()

func _on_buy() -> void:
	if player == null or _current < 0 or _current >= GameData.GEAR_INFO.size():
		return
	if _current in player.gear_array:
		return
	if player.set_gear(_current):
		_play(BUY_SOUND)
		_refresh()
		_sync_hud()
	else:
		_play(CLOSE_SOUND)

func _on_close() -> void:
	_play(CLOSE_SOUND)
	close()

func _play(path: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", path)

func _sync_hud() -> void:
	var hud: Node = BattleContext.hud()
	if hud != null and hud.has_method("refresh_gears"):
		hud.call("refresh_gears")

func _make_comic_button(text: String, sz: Vector2, bg: Color, fg: Color,
		hover_bg: Color, hover_fg: Color, font_px: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size = sz
	btn.custom_minimum_size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _Theme.ui_font_heavy())
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", hover_fg)
	btn.add_theme_color_override("font_pressed_color", _Theme.PAPER)
	btn.add_theme_color_override("font_disabled_color", Color("#9EA4AE"))
	btn.add_theme_stylebox_override("normal", _Theme.make_box(bg, _Theme.INK, 3, _Theme.INK, Vector2(4.0, 4.0)))
	btn.add_theme_stylebox_override("hover", _Theme.make_box(hover_bg, _Theme.INK, 3, _Theme.INK, Vector2(5.0, 5.0)))
	btn.add_theme_stylebox_override("pressed", _Theme.make_box(_Theme.INK, _Theme.OCHRE, 3, _Theme.INK, Vector2(2.0, 2.0)))
	btn.add_theme_stylebox_override("disabled", _Theme.make_box(_Theme.CHARCOAL, _Theme.INK, 2, _Theme.INK, Vector2.ZERO))
	return btn
