extends Node3D
class_name GuardZone

@export var half_extents: Vector3 = Vector3(4.0, 0.0, 4.0)
@export_range(0.0, 1.0, 0.05) var interest_point_chance: float = 0.7
@export var destination_pick_attempts: int = 8

var _interest_points: Array[Marker3D] = []


func _ready() -> void:
	_collect_interest_points()


func get_center() -> Vector3:
	return global_position


func is_inside(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return (
		absf(local.x) <= half_extents.x
		and absf(local.z) <= half_extents.z
	)


func get_roam_destination(
	from_position: Vector3 = Vector3.ZERO,
	world: World3D = null,
	exclude: Array[RID] = [],
	require_clear_path: bool = false
) -> Vector3:
	var candidates: Array[Vector3] = []
	if not _interest_points.is_empty() and randf() <= interest_point_chance:
		var shuffled: Array[Marker3D] = _interest_points.duplicate()
		shuffled.shuffle()
		for marker: Marker3D in shuffled:
			candidates.append(marker.global_position)
	for _i: int in range(destination_pick_attempts):
		candidates.append(_random_point_in_zone())
	for candidate: Vector3 in candidates:
		var grounded: Vector3 = RaycastUtils.sample_ground_position(world, candidate, exclude)
		if not require_clear_path or world == null:
			return grounded
		if RaycastUtils.has_clear_walk_path(from_position, grounded, exclude, world):
			return grounded
	if candidates.is_empty():
		return global_position
	return RaycastUtils.sample_ground_position(world, candidates[0], exclude)


func _random_point_in_zone() -> Vector3:
	var local := Vector3(
		randf_range(-half_extents.x, half_extents.x),
		0.0,
		randf_range(-half_extents.z, half_extents.z)
	)
	var world_pos: Vector3 = to_global(local)
	return RaycastUtils.sample_ground_position(get_world_3d(), world_pos, [])


func _collect_interest_points() -> void:
	_interest_points.clear()
	for child: Node in get_children():
		if child is Marker3D:
			_interest_points.append(child as Marker3D)
