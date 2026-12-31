class_name KillFeed
extends RefCounted

const DESIGN_H := 320.0

var _root: Control = null
var _scale_s: float = 1.0
var _queue: Array = []
var _active: bool = false
var _spc_shown: Dictionary = {}
var _spc: Sprite2D = null

func attach(root: Control, scale_s: float) -> void:
	_root = root
	_scale_s = scale_s
	_active = false
	_spc = null
	if _root != null and is_instance_valid(_root) and not _queue.is_empty():
		_show_next()

func report(slayer_name: String, dead_name: String, kill_num: int, is_tower: bool) -> void:
	if slayer_name == "":
		return
	_queue.append({"slayer": slayer_name, "dead": dead_name, "kills": kill_num, "tower": is_tower})
	if not _active:
		_show_next()

func _show_next() -> void:
	if _queue.is_empty() or _root == null or not is_instance_valid(_root):
		_active = false
		_spc_shown.clear()
		return
	_active = true
	var data: Dictionary = _queue.pop_front()
	var box := Node2D.new()
	_root.add_child(box)

	var is_tower: bool = bool(data.get("tower", false))
	var slayer: String = str(data.get("slayer", ""))
	var dead: String = str(data.get("dead", ""))
	var frames: Array = [
		"%s_rp.png" % slayer,
		"%s_rpf.png" % slayer,
		"destroy.png" if is_tower else "slain.png",
		"%s_rpf.png" % dead,
	]
	if not is_tower:
		frames.append("%s_rp.png" % dead)

	var x := 0.0
	for frame in frames:
		var tex: Texture2D = UiAtlas.texture("Report", str(frame))
		if tex == null:
			continue
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.scale = Vector2(_scale_s, _scale_s)
		sp.position = Vector2(x, -float(tex.get_height()) * _scale_s * 0.5)
		box.add_child(sp)
		x += float(tex.get_width()) * _scale_s

	var vp: Vector2 = _root.get_viewport().get_visible_rect().size
	box.position = Vector2((vp.x - x) * 0.5, (DESIGN_H - 240.0) * _scale_s)
	box.z_index = 500
	box.scale = Vector2(0.01, 0.01)
	var tw: Tween = box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.2)
	tw.tween_interval(2.0)
	tw.tween_property(box, "scale", Vector2(0.01, 0.01), 0.2)
	tw.tween_callback(box.queue_free)
	tw.tween_callback(_show_next)
	_maybe_spc(data)

func _maybe_spc(data: Dictionary) -> void:
	if bool(data.get("tower", false)) or _root == null or not is_instance_valid(_root):
		return
	var slayer: String = str(data.get("slayer", ""))
	var n: int = int(_spc_shown.get(slayer, 0))
	_spc_shown[slayer] = n + 1
	if n == 0:
		return
	var kill_num: int = int(data.get("kills", 0))
	var frame := ""
	var sound := ""
	if n == 1:
		if kill_num < 10:
			frame = "DoubleKill_rpf.png"
			sound = "kill2_1.ogg"
		elif kill_num < 20:
			frame = "KillingSpree_rpf.png"
			sound = "kill2_2.ogg"
		elif kill_num < 30:
			frame = "Unstoppable_rpf.png"
			sound = "kill2_3.ogg"
		else:
			frame = "Godlike_rpf.png"
			sound = "kill2_4.ogg"
	elif n == 2:
		if kill_num < 10:
			frame = "TripeKill_rpf.png"
			sound = "kill3_1.ogg"
		elif kill_num < 20:
			frame = "Domination_rpf.png"
			sound = "kill3_2.ogg"
		elif kill_num < 30:
			frame = "Rampage_rpf.png"
			sound = "kill3_3.ogg"
		else:
			frame = "Holyshit_rpf.png"
			sound = "kill3_4.ogg"
	else:
		frame = "MonsterKill_rpf.png"
		sound = "kill4.ogg"

	if _spc != null and is_instance_valid(_spc):
		_spc.queue_free()
		_spc = null
	var tex: Texture2D = UiAtlas.texture("Report", frame)
	if tex == null:
		return
	_spc = Sprite2D.new()
	_spc.texture = tex
	var vp: Vector2 = _root.get_viewport().get_visible_rect().size
	var base := Vector2(vp.x * 0.5, (DESIGN_H - 205.0) * _scale_s)
	_spc.position = base
	_spc.z_index = 500
	_root.add_child(_spc)
	if n >= 2:
		_spc.scale = Vector2(_scale_s * 2.0, _scale_s * 2.0)
		var tw2: Tween = _spc.create_tween()
		tw2.tween_property(_spc, "scale", Vector2(_scale_s, _scale_s), 0.8)
		tw2.tween_interval(1.6)
		tw2.tween_callback(_clear_spc.bind(_spc))
		var shake: Tween = _spc.create_tween()
		shake.set_loops()
		shake.tween_property(_spc, "position:x", base.x + 4.0 * _scale_s, 0.1)
		shake.tween_property(_spc, "position:x", base.x - 4.0 * _scale_s, 0.1)
	else:
		_spc.scale = Vector2(_scale_s, _scale_s)
		_spc.modulate.a = 0.0
		var tw: Tween = _spc.create_tween()
		tw.set_parallel(true)
		tw.tween_property(_spc, "modulate:a", 1.0, 0.8)
		tw.tween_property(_spc, "position:y", base.y - 10.0 * _scale_s, 0.8)
		tw.chain().tween_interval(1.6)
		tw.chain().tween_callback(_clear_spc.bind(_spc))
	_play_announce(sound)

func _clear_spc(node: Sprite2D = null) -> void:
	if node == null:
		node = _spc
	if node != null and is_instance_valid(node):
		node.queue_free()
	if _spc == node:
		_spc = null

func _play_announce(file: String) -> void:
	if file == "" or _root == null or not is_instance_valid(_root):
		return
	var save: Node = _root.get_node_or_null("/root/SaveGame")
	if save != null and not bool(save.call("get_setting", "voice", true)):
		return
	var audio: Node = _root.get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play_sfx", "res://assets/audio/Menu/%s" % file)
