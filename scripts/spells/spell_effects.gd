extends Node
class_name SpellEffects

const EFFECT_SCENE := preload("res://scenes/spells/SpellEffectPlaceholder.tscn")


static func spawn_burst(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float = 1.5,
	size: float = 1.0
) -> void:
	_spawn_effect(parent, "setup_burst", [world_position, color, duration, size])


static func spawn_beam(
	parent: Node,
	from_position: Vector3,
	to_position: Vector3,
	color: Color,
	duration: float = 0.4,
	width: float = 0.06
) -> void:
	_spawn_effect(parent, "setup_beam", [from_position, to_position, color, duration, width])


static func spawn_ring(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float = 1.0,
	end_radius: float = 2.5
) -> void:
	_spawn_effect(parent, "setup_ring", [world_position, color, duration, end_radius])


static func spawn_impact(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float = 1.2,
	size: float = 1.5
) -> void:
	spawn_burst(parent, world_position, color, duration, size)
	spawn_ring(parent, world_position, color, duration * 0.85, 1.5 * size)


static func spawn_flash(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float = 0.25,
	size: float = 1.0
) -> void:
	_spawn_effect(parent, "setup_flash", [world_position, color, duration, size])


static func spawn_cast_beam(
	caster: Node3D,
	to_position: Vector3,
	color: Color,
	duration: float = 0.4,
	width: float = 0.06
) -> void:
	if caster == null:
		return
	var parent: Node = caster.get_tree().current_scene
	spawn_beam(parent, get_wand_tip(caster), to_position, color, duration, width)


static func get_wand_tip(caster: Node3D) -> Vector3:
	var wand: WandViewmodel = caster.get_node_or_null("Head/Camera3D/WandViewmodel") as WandViewmodel
	if wand != null:
		return wand.get_tip_global_position()
	var camera: Camera3D = caster.get_node_or_null("Head/Camera3D") as Camera3D
	if camera != null:
		return camera.global_position
	return caster.global_position + Vector3(0.0, 1.5, 0.0)


static func get_actor_center(body: Node3D) -> Vector3:
	return body.global_position + Vector3(0.0, 1.0, 0.0)


static func _spawn_effect(parent: Node, method: StringName, args: Array) -> void:
	if parent == null:
		return
	var effect: Node3D = EFFECT_SCENE.instantiate() as Node3D
	parent.add_child(effect)
	if effect.has_method(method):
		effect.callv(method, args)


static func find_spell_receiver(start: Node) -> NPCSpellReceiver:
	var current: Node = start
	while current != null:
		if current is NPCSpellReceiver:
			return current as NPCSpellReceiver
		var receiver: Node = current.get_node_or_null("SpellReceiver")
		if receiver is NPCSpellReceiver:
			return receiver as NPCSpellReceiver
		current = current.get_parent()
	return null


static func get_receiver_world_position(receiver: NPCSpellReceiver) -> Vector3:
	var body: Node3D = receiver.get_parent() as Node3D
	if body != null:
		return body.global_position
	return Vector3.ZERO


static func find_guards_in_radius(origin: Node, world_position: Vector3, radius: float) -> Array[NPCSpellReceiver]:
	var results: Array[NPCSpellReceiver] = []
	for node: Node in origin.get_tree().get_nodes_in_group("guards"):
		var receiver: NPCSpellReceiver = find_spell_receiver(node)
		if receiver != null and get_receiver_world_position(receiver).distance_to(world_position) <= radius:
			results.append(receiver)
	return results
