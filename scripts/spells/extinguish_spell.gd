extends SpellBase
class_name ExtinguishSpell


func can_cast(context: SpellContext) -> bool:
	return _find_extinguishable(context) != null


func cast(context: SpellContext) -> bool:
	var target: ExtinguishableLight = _find_extinguishable(context)
	if target == null:
		return false
	if not target.extinguish():
		return false
	var root: Node = context.caster.get_tree().current_scene
	var color: Color = get_effect_color()
	var smoke_pos: Vector3 = target.global_position + Vector3.UP * 1.35
	SpellVfx.spawn_cast_beam(context.caster, target.global_position, color, 0.35, 0.05)
	SpellVfx.extinguish_hit(root, smoke_pos, color)
	cast_succeeded.emit(context)
	return true


func get_failure_reason(context: SpellContext) -> String:
	if _find_extinguishable(context) == null:
		return "Extinguish: aim at a lit torch or lamp"
	return "Extinguish: cannot cast"


func _find_extinguishable(context: SpellContext) -> ExtinguishableLight:
	var from_collider: ExtinguishableLight = _find_from_collider(context)
	if from_collider != null:
		return from_collider
	if not context.has_hit:
		return null
	return _find_near_hit_point(context)


func _find_from_collider(context: SpellContext) -> ExtinguishableLight:
	var node: Node = context.get_collider_node()
	while node != null:
		if node is ExtinguishableLight:
			var light: ExtinguishableLight = node as ExtinguishableLight
			if light.is_lit:
				return light
		node = node.get_parent()
	return null


func _find_near_hit_point(context: SpellContext) -> ExtinguishableLight:
	var best: ExtinguishableLight = null
	var best_distance: float = 1.75
	var aim_point: Vector3 = context.hit_point
	for node: Node in context.caster.get_tree().get_nodes_in_group("extinguishable_lights"):
		if node is not ExtinguishableLight:
			continue
		var light: ExtinguishableLight = node as ExtinguishableLight
		if not light.is_lit:
			continue
		var flame_point: Vector3 = light.global_position + Vector3.UP * 1.35
		var distance: float = aim_point.distance_to(flame_point)
		if distance < best_distance:
			best_distance = distance
			best = light
	return best
