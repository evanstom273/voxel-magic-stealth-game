extends SpellBase
class_name KillingSpell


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
	if body == null:
		return false

	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(body)
	if receiver == null:
		return false

	var color: Color = get_effect_color()
	var center: Vector3 = SpellEffects.get_actor_center(body)
	var root: Node = context.caster.get_tree().current_scene

	SpellVfx.spawn_cast_beam(context.caster, center, color, 0.55, 0.1)
	SpellVfx.killing_hit(root, center, color)
	receiver.eliminate(color)
	var bus: Node = context.caster.get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", center, 16.0, 1.0, "killing", context.caster)
	cast_succeeded.emit(context)
	return true


func get_failure_reason(context: SpellContext) -> String:
	var body: Node3D = _resolve_npc_body(context)
	if body == null or not context.has_hit:
		return "Killing: aim at a person"
	var distance: float = _distance_to_target(context.caster, body)
	if distance > get_cast_range():
		return "Killing: too far (%.1fm / %.0fm)" % [distance, get_cast_range()]
	if not _has_clear_los(context, body):
		return "Killing: blocked by cover"
	return "Killing: cannot cast"


func _resolve_npc_body(context: SpellContext) -> Node3D:
	var node: Node = context.get_collider_node()
	if node == null:
		return null
	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(node)
	if receiver == null:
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
