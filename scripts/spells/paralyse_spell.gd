extends SpellBase
class_name ParalyseSpell

@export var paralyse_duration: float = 5.0


func can_cast(context: SpellContext) -> bool:
	if not context.has_hit or context.hit_distance > get_cast_range():
		return false
	var node: Node = context.get_collider_node()
	if node == null:
		return false
	return SpellEffects.find_spell_receiver(node) != null


func cast(context: SpellContext) -> bool:
	if not can_cast(context):
		return false

	var receiver: NPCSpellReceiver = SpellEffects.find_spell_receiver(context.get_collider_node())
	if receiver == null:
		return false

	var body: Node3D = receiver.get_parent() as Node3D
	var center: Vector3 = SpellEffects.get_actor_center(body)
	var root: Node = context.caster.get_tree().current_scene
	var ice_color := SpellPalette.FROST_HIT

	SpellVfx.spawn_cast_beam(context.caster, center, ice_color, 0.5, 0.07)
	SpellVfx.paralyse_hit(root, center, ice_color)
	receiver.apply_paralyse(paralyse_duration, ice_color)
	cast_succeeded.emit(context)
	return true
