extends RefCounted
class_name VisionCone


static func is_in_horizontal_cone(
	origin: Vector3,
	forward: Vector3,
	target: Vector3,
	view_angle_degrees: float
) -> bool:
	var flat_forward: Vector3 = forward
	flat_forward.y = 0.0
	var to_target: Vector3 = target - origin
	to_target.y = 0.0
	if flat_forward.length_squared() < 0.001 or to_target.length_squared() < 0.001:
		return false
	flat_forward = flat_forward.normalized()
	to_target = to_target.normalized()
	var half_angle: float = deg_to_rad(view_angle_degrees * 0.5)
	return flat_forward.angle_to(to_target) <= half_angle


static func horizontal_distance(from: Vector3, to: Vector3) -> float:
	var flat: Vector3 = to - from
	flat.y = 0.0
	return flat.length()
