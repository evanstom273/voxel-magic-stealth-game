extends Resource
class_name SpellData

enum TargetType {
	WORLD_POINT,
	NPC,
	SELF,
	GROUND_POINT,
}

@export var spell_id: StringName = &""
@export var display_name: String = ""
@export var cast_range: float = 10.0
@export var cooldown: float = 1.0
@export var fp_cost: float = 10.0
@export var target_type: TargetType = TargetType.WORLD_POINT
@export var effect_color: Color = Color(0.6, 0.3, 1.0, 1.0)
