extends SpellBase
class_name LureSpell

@export var lure_radius: float = 8.0


func can_cast(context: SpellContext) -> bool:
	return context.has_hit and context.hit_distance <= get_cast_range()


func cast(context: SpellContext) -> bool:
	if not can_cast(context):
		return false

	var root: Node = context.caster.get_tree().current_scene
	var color: Color = get_effect_color()
	var hit: Vector3 = context.hit_point

	SpellEffects.spawn_cast_beam(context.caster, hit, color, 0.45, 0.05)
	SpellEffects.spawn_ring(root, hit, color, 1.8, 3.0)
	SpellEffects.spawn_burst(root, hit + Vector3.UP * 0.35, color, 2.2, 1.4)

	for receiver: NPCSpellReceiver in SpellEffects.find_guards_in_radius(context.caster, hit, lure_radius):
		receiver.investigate_point(hit)
		var guard_pos: Vector3 = SpellEffects.get_actor_center(receiver.get_parent() as Node3D)
		SpellEffects.spawn_beam(root, hit + Vector3.UP * 0.2, guard_pos, color, 0.6, 0.04)

	cast_succeeded.emit(context)
	return true
