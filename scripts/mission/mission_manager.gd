extends Node

@export var reload_delay: float = 2.5
@export var win_reload_delay: float = 3.0

var _reload_timer: Timer
var _ended: bool = false


func _ready() -> void:
	_reload_timer = Timer.new()
	_reload_timer.one_shot = true
	_reload_timer.timeout.connect(_reload_current_scene)
	add_child(_reload_timer)
	call_deferred("_bind_scene")


func _bind_scene() -> void:
	_bind_player()
	_bind_targets()


func _bind_player() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var vitals: PlayerVitals = player.get_node_or_null("PlayerVitals") as PlayerVitals
	if vitals == null:
		return
	if not vitals.died.is_connected(_on_player_died):
		vitals.died.connect(_on_player_died)


func _bind_targets() -> void:
	for node: Node in get_tree().get_nodes_in_group("targets"):
		var receiver: NPCSpellReceiver = node.get_node_or_null("SpellReceiver") as NPCSpellReceiver
		if receiver == null:
			receiver = SpellEffects.find_spell_receiver(node)
		if receiver == null:
			continue
		if not receiver.eliminated.is_connected(_on_target_eliminated):
			receiver.eliminated.connect(_on_target_eliminated)


func fail_mission(reason: String) -> void:
	if _ended:
		return
	_ended = true
	_show_status(reason)
	_reload_timer.wait_time = reload_delay
	_reload_timer.start()


func win_mission(reason: String) -> void:
	if _ended:
		return
	_ended = true
	_show_status(reason)
	_reload_timer.wait_time = win_reload_delay
	_reload_timer.start()


func _on_player_died() -> void:
	fail_mission("Mission failed — you were defeated.")


func _on_target_eliminated() -> void:
	win_mission("Target eliminated — mission complete.")


func _show_status(message: String) -> void:
	var hud: DebugHUD = _find_debug_hud()
	if hud != null:
		hud.show_mission_message(message)


func _find_debug_hud() -> DebugHUD:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	for node: Node in tree.get_nodes_in_group("ui_hud"):
		if node is DebugHUD:
			return node as DebugHUD
	var current: Node = tree.current_scene
	if current == null:
		return null
	return current.get_node_or_null("UI/DebugHUD") as DebugHUD


func _reload_current_scene() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var scene_path: String = tree.current_scene.scene_file_path
	if scene_path.is_empty():
		return
	tree.reload_current_scene()
