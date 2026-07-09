extends Area3D
class_name VisibilityZone

enum ZoneType {
	DARK,
	NORMAL,
	BRIGHT,
}

@export var zone_type: ZoneType = ZoneType.DARK


func _ready() -> void:
	add_to_group("visibility_zones")


func get_modifier() -> float:
	match zone_type:
		ZoneType.DARK:
			return 0.4
		ZoneType.BRIGHT:
			return 1.25
		_:
			return 1.0
