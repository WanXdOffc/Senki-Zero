class_name BattleContext
extends RefCounted

static var current_battle: Node = null
static var current_hud: BattleHUD = null

static func register(battle: Node, hud: BattleHUD = null) -> void:
	current_battle = battle
	if hud != null and is_instance_valid(hud):
		current_hud = hud
	elif battle != null and is_instance_valid(battle):
		current_hud = battle.get_node_or_null("BattleHUD") as BattleHUD
	else:
		current_hud = null

static func register_hud(hud: BattleHUD) -> void:
	if hud != null and is_instance_valid(hud):
		current_hud = hud

static func clear(battle: Node = null) -> void:
	if battle == null or current_battle == battle:
		current_battle = null
		current_hud = null

static func battle() -> Node:
	if current_battle != null and is_instance_valid(current_battle):
		return current_battle
	current_battle = null
	return null

static func hud() -> BattleHUD:
	if current_hud != null and is_instance_valid(current_hud):
		return current_hud
	var b := battle()
	if b != null:
		var found := b.get_node_or_null("BattleHUD") as BattleHUD
		if found != null and is_instance_valid(found):
			current_hud = found
			return found
	current_hud = null
	return null

static func player() -> BattleCharacter:
	var b := battle()
	if b == null:
		return null
	var p: Variant = b.get("player")
	if p is BattleCharacter and is_instance_valid(p):
		return p as BattleCharacter
	return null
