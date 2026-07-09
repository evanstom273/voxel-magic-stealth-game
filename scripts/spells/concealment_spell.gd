extends SpellBase
class_name ConcealmentSpell

@export var concealment_duration: float = 5.0


func can_cast(_context: SpellContext) -> bool:
	return true


func cast(context: SpellContext) -> bool:
	var color: Color = get_effect_color()
	var root: Node = context.caster.get_tree().current_scene

	if context.caster is PlayerController:
		(context.caster as PlayerController).apply_concealment(concealment_duration)

	SpellVfx.concealment_cast(root, context.caster.global_position, color)
	cast_succeeded.emit(context)
	return true
