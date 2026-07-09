extends Node

@export var debug_show_events: bool = true
@export var low_intensity_threshold: float = 0.35

signal sound_emitted(world_position: Vector3, radius: float, intensity: float, type_name: String)


func emit_sound(
	world_position: Vector3,
	radius: float,
	intensity: float = 1.0,
	type_name: String = "generic",
	source: Node = null
) -> void:
	sound_emitted.emit(world_position, radius, intensity, type_name)
	if debug_show_events:
		_show_debug_ring(world_position, radius, intensity)
	_notify_guards(world_position, radius, intensity, source)


func _notify_guards(world_position: Vector3, radius: float, intensity: float, source: Node) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("guards"):
		var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(node)
		if receiver == null or not receiver.is_alive or receiver.is_paralysed:
			continue
		var roaming: GuardRoaming = _find_roaming(node)
		if roaming != null and roaming.is_attacking():
			continue
		var guard_pos: Vector3 = node.global_position
		if guard_pos.distance_to(world_position) > radius:
			continue
		if roaming != null and roaming.get_state() == GuardRoaming.State.CHASING:
			roaming.notify_suspicious_sound(world_position)
			continue
		if roaming != null and intensity < low_intensity_threshold:
			roaming.notify_suspicious_sound(world_position)
		else:
			receiver.investigate_point(world_position)


func _find_roaming(guard_node: Node) -> GuardRoaming:
	for child: Node in guard_node.get_children():
		if child is GuardRoaming:
			return child as GuardRoaming
	return null


func _show_debug_ring(world_position: Vector3, radius: float, intensity: float) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var color: Color = Color(0.95, 0.85, 0.2, 0.45) if intensity >= low_intensity_threshold else Color(0.6, 0.7, 0.9, 0.35)
	SpellEffects.spawn_ring(root, world_position + Vector3.UP * 0.05, color, 0.55, radius)
