extends Resource
class_name SpellBase

@export var data: SpellData

signal cast_succeeded(context: SpellContext)


func get_id() -> StringName:
	if data != null and data.spell_id != &"":
		return data.spell_id
	return &""


func get_display_name() -> String:
	if data != null and data.display_name != "":
		return data.display_name
	return "Spell"


func get_cast_range() -> float:
	if data != null:
		return data.cast_range
	return 10.0


func get_cooldown() -> float:
	if data != null:
		return data.cooldown
	return 1.0


func get_fp_cost() -> float:
	if data != null:
		return data.fp_cost
	return 10.0


func get_fp_cost_for_cast(_context: SpellContext) -> float:
	return get_fp_cost()


func get_cooldown_for_cast(_context: SpellContext) -> float:
	return get_cooldown()


func get_effect_color() -> Color:
	if data != null:
		return data.effect_color
	return Color.MAGENTA


func is_self_target() -> bool:
	return data != null and data.target_type == SpellData.TargetType.SELF


func can_cast(_context: SpellContext) -> bool:
	return true


func cast(_context: SpellContext) -> bool:
	return false


func get_failure_reason(_context: SpellContext) -> String:
	return "Invalid target"
