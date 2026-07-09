extends SpellBase
class_name PhaseSwapSpell


func can_cast(context: SpellContext) -> bool:
	var body: Node3D = _resolve_npc_body(context)
	if body == null or not context.has_hit:
		return false
	if _distance_to_target(context.caster, body) > get_cast_range():
		return false
	return _has_clear_los(context, body)


func cast(context: SpellContext) -> bool:
	if not can_cast(context):
		return false

	var body: Node3D = _resolve_npc_body(context)
	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(body)
	if body == null or receiver == null:
		return false

	var color: Color = get_effect_color()
	var root: Node = context.caster.get_tree().current_scene
	var caster_pos: Vector3 = context.caster.global_position
	var target_pos: Vector3 = body.global_position
	var caster_fx: Vector3 = caster_pos + Vector3(0.0, 1.0, 0.0)
	var target_fx: Vector3 = target_pos + Vector3(0.0, 1.0, 0.0)

	SpellVfx.spawn_cast_beam(context.caster, target_fx, color, 0.4, 0.09)
	SpellVfx.phase_swap(root, caster_fx, target_fx, color)
	context.caster.global_position = target_pos
	body.global_position = caster_pos
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
	receiver.is_investigating = false

	var bus: Node = context.caster.get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", target_pos, 14.0, 0.95, "phase_swap", context.caster)
	cast_succeeded.emit(context)
	return true


func get_failure_reason(context: SpellContext) -> String:
	var body: Node3D = _resolve_npc_body(context)
	if body == null or not context.has_hit:
		return "Phase Swap: aim at a person"
	var distance: float = _distance_to_target(context.caster, body)
	if distance > get_cast_range():
		return "Phase Swap: too far (%.1fm / %.0fm)" % [distance, get_cast_range()]
	if not _has_clear_los(context, body):
		return "Phase Swap: blocked by cover"
	return "Phase Swap: cannot cast"


func _resolve_npc_body(context: SpellContext) -> Node3D:
	var node: Node = context.get_collider_node()
	if node == null:
		return null
	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(node)
	if receiver == null or not receiver.is_alive:
		return null
	return receiver.get_parent() as Node3D


func _distance_to_target(caster: Node3D, target: Node3D) -> float:
	return caster.global_position.distance_to(target.global_position)


func _has_clear_los(context: SpellContext, target_node: Node3D) -> bool:
	var exclude: Array[RID] = RaycastUtils.collect_collision_rids([context.caster, target_node])
	return RaycastUtils.has_line_of_sight(
		context.camera.global_position,
		SpellEffects.get_actor_center(target_node),
		exclude,
		context.caster.get_world_3d()
	)
