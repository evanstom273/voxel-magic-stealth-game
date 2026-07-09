extends SpellBase
class_name DisarmSpell

func can_cast(context: SpellContext) -> bool:
	if not context.has_hit or context.hit_distance > get_cast_range():
		return false
	var node: Node = context.get_collider_node()
	if node == null:
		return false
	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(node)
	return receiver != null and receiver.is_armed and receiver.is_alive


func cast(context: SpellContext) -> bool:
	if not can_cast(context):
		return false

	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(context.get_collider_node())
	if receiver == null:
		return false

	var body: Node3D = receiver.get_parent() as Node3D
	var color: Color = get_effect_color()
	var center: Vector3 = SpellEffects.get_actor_center(body)
	var root: Node = context.caster.get_tree().current_scene
	var hand_pos: Vector3 = body.global_position + Vector3(0.2, 0.8, 0.0)

	SpellVfx.spawn_cast_beam(context.caster, center, color, 0.45, 0.06)
	SpellVfx.disarm_hit(root, hand_pos, color)
	receiver.disarm()
	cast_succeeded.emit(context)
	return true
