extends CharacterBody3D
class_name GuardController

@export_range(20.0, 60.0, 0.5) var floor_max_angle_degrees: float = 50.0
@export_range(0.05, 0.5, 0.01) var floor_snap_distance: float = 0.5


func _ready() -> void:
	floor_max_angle = deg_to_rad(floor_max_angle_degrees)
	floor_snap_length = floor_snap_distance
	floor_stop_on_slope = false
	floor_constant_speed = true


func _physics_process(delta: float) -> void:
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	if is_on_floor():
		velocity.y = 0.0
