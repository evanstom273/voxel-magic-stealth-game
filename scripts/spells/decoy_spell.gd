extends SpellBase
class_name DecoySpell

const DECOY_SCENE := preload("res://scenes/actors/player/PlayerDecoy.tscn")

@export var decoy_duration: float = 10.0
@export var attract_radius: float = 12.0


func can_cast(context: SpellContext) -> bool:
	return context.has_hit and context.hit_distance <= get_cast_range()


func cast(context: SpellContext) -> bool:
	if not can_cast(context):
		return false

	_clear_existing_decoys(context.caster)

	var root: Node = context.caster.get_tree().current_scene
	var color: Color = get_effect_color()
	var spawn_position: Vector3 = context.hit_point + context.hit_normal * 0.5

	SpellVfx.spawn_cast_beam(context.caster, spawn_position, color, 0.45, 0.05)
	SpellVfx.decoy_spawn(root, spawn_position, color)

	var decoy: PlayerDecoy = DECOY_SCENE.instantiate() as PlayerDecoy
	root.add_child(decoy)
	decoy.setup(spawn_position, decoy_duration, attract_radius, color)

	var blocked_melee: int = 0
	for receiver: NPCSpellReceiver in SpellEffects.find_guards_in_radius(context.caster, spawn_position, attract_radius):
		if _is_guard_attacking(receiver):
			blocked_melee += 1
			continue
		receiver.investigate_point(spawn_position)
		var guard_pos: Vector3 = SpellEffects.get_actor_center(receiver.get_parent() as Node3D)
		SpellVfx.spawn_beam(root, spawn_position + Vector3.UP * 1.0, guard_pos, color, 0.5, 0.05)

	if blocked_melee > 0:
		_show_decoy_melee_hint(context.caster)

	var bus: Node = context.caster.get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", spawn_position, 10.0, 0.7, "decoy", context.caster)

	cast_succeeded.emit(context)
	return true


func get_failure_reason(_context: SpellContext) -> String:
	return "Decoy: aim at a nearby surface"


func _is_guard_attacking(receiver: NPCSpellReceiver) -> bool:
	var body: Node = receiver.get_parent()
	if body == null:
		return false
	for child: Node in body.get_children():
		if child is GuardRoaming:
			return (child as GuardRoaming).is_attacking()
	return false


func _show_decoy_melee_hint(caster: Node3D) -> void:
	var tree: SceneTree = caster.get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("ui_hud"):
		if node is DebugHUD:
			(node as DebugHUD).show_mission_message("Decoy: guards in melee ignored the illusion.", 2.5)
			return


func _clear_existing_decoys(caster: Node3D) -> void:
	for node: Node in caster.get_tree().get_nodes_in_group("decoys"):
		if node is PlayerDecoy:
			node.queue_free()
