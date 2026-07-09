extends SpellBase
class_name LightSpell

const LUMOS_COLOR := Color(1.0, 0.95, 0.72, 1.0)
const NOX_COLOR := Color(0.55, 0.65, 0.9, 1.0)


func can_cast(context: SpellContext) -> bool:
	return context.caster != null


func cast(context: SpellContext) -> bool:
	var wand: WandViewmodel = _find_wand(context.caster)
	if wand == null:
		return false

	var turning_on: bool = not wand.is_torch_enabled()
	var root: Node = context.caster.get_tree().current_scene
	var tip: Vector3 = wand.get_tip_global_position()

	wand.set_torch_enabled(turning_on)

	if turning_on:
		SpellVfx.light_on(root, tip, LUMOS_COLOR)
		wand.play_torch_pulse()
	else:
		SpellVfx.light_off(root, tip, NOX_COLOR)

	cast_succeeded.emit(context)
	return true


func get_fp_cost_for_cast(context: SpellContext) -> float:
	var wand: WandViewmodel = _find_wand(context.caster)
	if wand != null and wand.is_torch_enabled():
		return 0.0
	return get_fp_cost()


func get_cooldown_for_cast(context: SpellContext) -> float:
	var wand: WandViewmodel = _find_wand(context.caster)
	if wand != null and wand.is_torch_enabled():
		return 0.0
	return get_cooldown()


func get_toggle_name(context: SpellContext) -> String:
	var wand: WandViewmodel = _find_wand(context.caster)
	if wand != null and wand.is_torch_enabled():
		return "Nox"
	return "Lumos"


func get_failure_reason(_context: SpellContext) -> String:
	return "Wand not ready"


func _find_wand(caster: Node3D) -> WandViewmodel:
	return caster.get_node_or_null("Head/Camera3D/WandViewmodel") as WandViewmodel
