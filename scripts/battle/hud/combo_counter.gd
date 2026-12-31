class_name ComboCounter
extends RefCounted

const _Theme := preload("res://scripts/ui/manga_theme.gd")

const COMBO_WINDOW := 2.5

var _root: Control = null
var _holder: Control = null
var _num_lbl: Label = null
var _word_lbl: Label = null
var _rank_lbl: Label = null
var _bar_fill: ColorRect = null
var _bar_max_w: float = 152.0

var _count: int = 0
var _timer: float = 0.0
var _fading: bool = false
var _tw: Tween = null
var _fade_tw: Tween = null

func clear_ui() -> void:
	_root = null
	_holder = null
	_num_lbl = null
	_word_lbl = null
	_rank_lbl = null
	_bar_fill = null

func attach(root: Control, vp: Vector2) -> void:
	_root = root
	if _root == null or not is_instance_valid(_root):
		return

	var ui_s: float = clampf(vp.y / 720.0, 0.72, 1.30)
	var base_pos := Vector2(22.0 * ui_s, clampf(vp.y * 0.36, 170.0, 290.0))

	_holder = Control.new()
	_holder.name = "ComboCounter"
	_holder.position = base_pos
	_holder.size = Vector2(220.0, 96.0) * ui_s
	_holder.pivot_offset = Vector2(18.0, 48.0) * ui_s
	_holder.visible = false
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.z_index = 180
	_root.add_child(_holder)

	# Hard offset shadow + slanted ink panel
	var sh := ColorRect.new()
	sh.color = _Theme.VERMILION
	sh.position = Vector2(5.0, 12.0) * ui_s
	sh.size = Vector2(174.0, 56.0) * ui_s
	sh.rotation_degrees = -6.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(sh)

	var bg := ColorRect.new()
	bg.color = _Theme.INK
	bg.position = Vector2(0.0, 8.0) * ui_s
	bg.size = Vector2(174.0, 56.0) * ui_s
	bg.rotation_degrees = -6.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(bg)

	# Hit count display
	_num_lbl = Label.new()
	_num_lbl.text = "0"
	_num_lbl.position = Vector2(10.0, -4.0) * ui_s
	_num_lbl.size = Vector2(96.0, 62.0) * ui_s
	_num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_num_lbl.rotation_degrees = -6.0
	_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_num_lbl, maxi(20, int(46 * ui_s)), _Theme.OCHRE, true, maxi(2, int(4 * ui_s)), _Theme.INK)
	_holder.add_child(_num_lbl)

	_word_lbl = Label.new()
	_word_lbl.text = Strings.t("combo.hits", "HITS!")
	_word_lbl.position = Vector2(110.0, 14.0) * ui_s
	_word_lbl.size = Vector2(72.0, 32.0) * ui_s
	_word_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_word_lbl.rotation_degrees = -6.0
	_word_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_word_lbl, maxi(12, int(20 * ui_s)), _Theme.PAPER, true, maxi(2, int(3 * ui_s)), _Theme.INK)
	_holder.add_child(_word_lbl)

	# Draining combo timer bar
	_bar_max_w = 152.0 * ui_s
	var bar_bg := ColorRect.new()
	bar_bg.color = _Theme.CHARCOAL
	bar_bg.position = Vector2(10.0, 56.0) * ui_s
	bar_bg.size = Vector2(_bar_max_w + 4.0, 7.0 * ui_s)
	bar_bg.rotation_degrees = -6.0
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = _Theme.OCHRE
	_bar_fill.position = Vector2(2.0, 1.5)
	_bar_fill.size = Vector2(_bar_max_w, maxf(2.0, 7.0 * ui_s - 3.0))
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_bar_fill)

	# Rank callout stamp underneath
	_rank_lbl = Label.new()
	_rank_lbl.text = ""
	_rank_lbl.position = Vector2(14.0, 66.0) * ui_s
	_rank_lbl.size = Vector2(220.0, 24.0) * ui_s
	_rank_lbl.rotation_degrees = -4.0
	_rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_Theme.style_label(_rank_lbl, maxi(10, int(14 * ui_s)), _Theme.VERMILION, true, maxi(1, int(3 * ui_s)), _Theme.INK)
	_holder.add_child(_rank_lbl)

	if _count > 0 and _timer > 0.0:
		_holder.visible = true
		_sync_visuals()

func register_hit() -> void:
	_count += 1
	_timer = COMBO_WINDOW
	_fading = false
	if _holder == null or not is_instance_valid(_holder):
		return
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_holder.visible = true
	_holder.modulate.a = 1.0
	_sync_visuals()
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_holder.scale = Vector2(1.32, 1.32)
	_tw = _holder.create_tween()
	_tw.tween_property(_holder, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func tick(delta: float) -> void:
	if _count <= 0:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.0
		_count = 0
		if _holder != null and is_instance_valid(_holder) and not _fading:
			_fading = true
			if _fade_tw != null and _fade_tw.is_valid():
				_fade_tw.kill()
			_fade_tw = _holder.create_tween()
			_fade_tw.tween_property(_holder, "modulate:a", 0.0, 0.22)
			_fade_tw.tween_callback(func() -> void:
				if is_instance_valid(_holder):
					_holder.visible = false
				_fading = false)
		return
	if is_instance_valid(_bar_fill):
		_bar_fill.size.x = maxf(0.0, _bar_max_w * clampf(_timer / COMBO_WINDOW, 0.0, 1.0))

func _sync_visuals() -> void:
	if is_instance_valid(_num_lbl):
		_num_lbl.text = str(_count)
		_num_lbl.add_theme_color_override("font_color", _Theme.VERMILION if _count >= 20 else (_Theme.OCHRE if _count >= 5 else _Theme.PAPER))
	if is_instance_valid(_word_lbl):
		_word_lbl.text = Strings.t("combo.hit", "HIT!") if _count == 1 else Strings.t("combo.hits", "HITS!")
	if is_instance_valid(_rank_lbl):
		var rk := ""
		var col: Color = _Theme.OCHRE
		if _count >= 20:
			rk = Strings.t("combo.master", "SHINOBI MASTER!")
			col = _Theme.VERMILION
		elif _count >= 15:
			rk = Strings.t("combo.unstoppable", "UNSTOPPABLE!")
			col = _Theme.VERMILION
		elif _count >= 10:
			rk = Strings.t("combo.great", "GREAT!")
			col = _Theme.OCHRE
		elif _count >= 5:
			rk = Strings.t("combo.nice", "NICE!")
			col = _Theme.PAPER
		_rank_lbl.text = rk
		_rank_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_bar_fill):
		_bar_fill.size.x = maxf(0.0, _bar_max_w * clampf(_timer / COMBO_WINDOW, 0.0, 1.0))
