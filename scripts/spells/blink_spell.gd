extends SpellBase
class_name BlinkSpell


func can_cast(context: SpellContext) -> bool:
	return _find_destination(context) != null


func cast(context: SpellContext) -> bool:
	var destination: Variant = _find_destination(context)
	if destination == null:
		return false

	var color: Color = get_effect_color()
	var root: Node = context.caster.get_tree().current_scene
	var from_point: Vector3 = context.caster.global_position
	var from_fx: Vector3 = from_point + Vector3(0.0, 1.0, 0.0)
	var to_point: Vector3 = destination as Vector3
	var to_fx: Vector3 = to_point + Vector3(0.0, 1.0, 0.0)

	context.caster.global_position = to_point
	SpellVfx.blink_travel(root, from_fx, to_fx, color)
	cast_succeeded.emit(context)
	return true


func get_failure_reason(_context: SpellContext) -> String:
	return "Blink: aim at nearby floor or object top"


func _find_destination(context: SpellContext) -> Variant:
	if context.camera == null or context.caster == null:
		return null

	var exclude: Array[RID] = []
	if context.caster is CollisionObject3D:
		exclude.append((context.caster as CollisionObject3D).get_rid())

	var player_height: float = 2.0
	if context.caster is PlayerController:
		player_height = (context.caster as PlayerController).standing_height

	return RaycastUtils.find_blink_destination(
		context.caster,
		context.camera,
		get_cast_range(),
		player_height,
		exclude
	)
