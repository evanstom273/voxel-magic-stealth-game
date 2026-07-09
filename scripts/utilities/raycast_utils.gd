extends RefCounted
class_name RaycastUtils


static func raycast_from_camera(
	camera: Camera3D,
	max_distance: float,
	exclude: Array[RID] = []
) -> Dictionary:
	var origin: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z
	var target: Vector3 = origin + direction * max_distance

	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = exclude

	return space.intersect_ray(query)


static func build_spell_context(
	caster: Node3D,
	camera: Camera3D,
	max_distance: float
) -> SpellContext:
	var ctx := SpellContext.new()
	ctx.caster = caster
	ctx.camera = camera

	var exclude: Array[RID] = []
	if caster is CollisionObject3D:
		exclude.append((caster as CollisionObject3D).get_rid())

	var cast_distance: float = maxf(max_distance + 2.0, 8.0)
	var hit: Dictionary = raycast_from_camera(camera, cast_distance, exclude)
	if hit.is_empty():
		ctx.has_hit = false
		ctx.hit_point = camera.global_position + (-camera.global_transform.basis.z * cast_distance)
		ctx.hit_normal = Vector3.UP
		ctx.hit_distance = cast_distance
	else:
		ctx.has_hit = true
		ctx.hit_point = hit.get("position", ctx.hit_point)
		ctx.hit_normal = hit.get("normal", Vector3.UP)
		ctx.collider = hit.get("collider")
		ctx.hit_distance = origin_distance(camera.global_position, ctx.hit_point)

	return ctx


static func build_self_context(caster: Node3D, camera: Camera3D) -> SpellContext:
	var ctx := SpellContext.new()
	ctx.caster = caster
	ctx.camera = camera
	ctx.has_hit = true
	ctx.hit_point = caster.global_position
	ctx.hit_normal = Vector3.UP
	ctx.hit_distance = 0.0
	return ctx


static func has_line_of_sight(
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
	world: World3D = null
) -> bool:
	if world == null:
		return true
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = exclude
	var hit: Dictionary = space.intersect_ray(query)
	return hit.is_empty()


static func sample_ground_position(
	world: World3D,
	point: Vector3,
	exclude: Array[RID] = [],
	probe_height: float = 10.0,
	probe_depth: float = 14.0
) -> Vector3:
	if world == null:
		return point
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var start: Vector3 = Vector3(point.x, point.y + probe_height, point.z)
	var end: Vector3 = Vector3(point.x, point.y - probe_depth, point.z)
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = exclude
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return point
	var ground: Vector3 = hit.get("position", point)
	return Vector3(point.x, ground.y, point.z)


static func has_clear_walk_path(
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
	world: World3D = null,
	clearance: float = 0.35
) -> bool:
	if world == null:
		return true
	if has_walkable_ground_path(from, to, exclude, world):
		return true
	var flat_to: Vector3 = to - from
	flat_to.y = 0.0
	var distance: float = flat_to.length()
	if distance <= 0.25:
		return true
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var heights: Array[float] = [0.6, 1.2]
	for height: float in heights:
		var start: Vector3 = from + Vector3.UP * height
		var end: Vector3 = to + Vector3.UP * height
		var query := PhysicsRayQueryParameters3D.create(start, end)
		query.exclude = exclude
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			continue
		var blocker_distance: float = start.distance_to(hit.get("position", end))
		if blocker_distance < distance - clearance:
			return false
	return true


static func has_walkable_ground_path(
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
	world: World3D = null,
	max_step_up: float = 0.42,
	max_step_down: float = 1.5,
	sample_spacing: float = 0.45,
	body_clearance: float = 0.35
) -> bool:
	if world == null:
		return true
	var flat_delta: Vector3 = to - from
	flat_delta.y = 0.0
	var horizontal_distance: float = flat_delta.length()
	if horizontal_distance <= 0.25:
		return true
	var sample_count: int = maxi(2, int(ceil(horizontal_distance / sample_spacing)) + 1)
	var previous_ground: Vector3 = sample_ground_position(world, from, exclude)
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	for step_index: int in range(1, sample_count):
		var t: float = float(step_index) / float(sample_count - 1)
		var sample_xz: Vector3 = from.lerp(to, t)
		var ground: Vector3 = sample_ground_position(world, sample_xz, exclude)
		var rise: float = ground.y - previous_ground.y
		if rise > max_step_up or rise < -max_step_down:
			return false
		var segment: Vector3 = ground - previous_ground
		segment.y = 0.0
		var segment_length: float = segment.length()
		if segment_length > 0.05:
			var waist_height: float = maxf(previous_ground.y, ground.y) + 1.0
			var start: Vector3 = Vector3(previous_ground.x, waist_height, previous_ground.z)
			var end: Vector3 = Vector3(ground.x, waist_height, ground.z)
			var query := PhysicsRayQueryParameters3D.create(start, end)
			query.exclude = exclude
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				var blocker_distance: float = start.distance_to(hit.get("position", end))
				if blocker_distance < segment_length - body_clearance:
					return false
		previous_ground = ground
	return true


static func apply_floor_aligned_velocity(
	body: CharacterBody3D,
	direction_xz: Vector3,
	speed: float
) -> void:
	if direction_xz.length_squared() < 0.001:
		body.velocity.x = 0.0
		body.velocity.z = 0.0
		if body.is_on_floor():
			body.velocity.y = 0.0
		return
	var direction: Vector3 = direction_xz.normalized()
	body.velocity.x = direction.x * speed
	body.velocity.z = direction.z * speed
	if body.is_on_floor():
		body.velocity.y = 0.0


static func horizontal_distance(from: Vector3, to: Vector3) -> float:
	var flat: Vector3 = to - from
	flat.y = 0.0
	return flat.length()


static func try_step_up(
	body: CharacterBody3D,
	direction: Vector3,
	exclude: Array[RID] = [],
	step_height: float = 0.42,
	step_depth: float = 0.4
) -> bool:
	if not body.is_on_floor() or direction.length_squared() < 0.001:
		return false
	var world: World3D = body.get_world_3d()
	if world == null:
		return false
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var forward: Vector3 = direction
	forward.y = 0.0
	forward = forward.normalized()
	var feet: Vector3 = sample_ground_position(world, body.global_position, exclude, 2.0, 3.0)
	var lower_from: Vector3 = feet + Vector3.UP * 0.08
	var lower_to: Vector3 = lower_from + forward * step_depth
	var lower_query := PhysicsRayQueryParameters3D.create(lower_from, lower_to)
	lower_query.exclude = exclude
	var lower_hit: Dictionary = space.intersect_ray(lower_query)
	if lower_hit.is_empty():
		return false
	var upper_from: Vector3 = feet + Vector3.UP * step_height
	var upper_to: Vector3 = upper_from + forward * step_depth
	var upper_query := PhysicsRayQueryParameters3D.create(upper_from, upper_to)
	upper_query.exclude = exclude
	if not space.intersect_ray(upper_query).is_empty():
		return false
	var floor_from: Vector3 = upper_to
	var floor_to: Vector3 = floor_from + Vector3.DOWN * (step_height + 0.15)
	var floor_query := PhysicsRayQueryParameters3D.create(floor_from, floor_to)
	floor_query.exclude = exclude
	var floor_hit: Dictionary = space.intersect_ray(floor_query)
	if floor_hit.is_empty():
		return false
	var floor_y: float = floor_hit.get("position", feet).y
	var rise: float = floor_y - feet.y
	if rise <= 0.02 or rise > step_height:
		return false
	body.global_position.y += rise
	return true


static func probe_direction_clear(
	origin: Vector3,
	direction: Vector3,
	distance: float,
	exclude: Array[RID] = [],
	world: World3D = null
) -> bool:
	if world == null:
		return true
	var flat_dir: Vector3 = direction
	flat_dir.y = 0.0
	if flat_dir.length_squared() < 0.001:
		return false
	flat_dir = flat_dir.normalized()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var start: Vector3 = origin + Vector3.UP * 1.0
	var end: Vector3 = start + flat_dir * distance
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = exclude
	return space.intersect_ray(query).is_empty()


static func can_step_in_direction(
	origin: Vector3,
	direction: Vector3,
	probe_distance: float,
	exclude: Array[RID] = [],
	world: World3D = null,
	max_step_down: float = 0.95,
	max_step_up: float = 0.42
) -> bool:
	if world == null:
		return true
	var flat_dir: Vector3 = direction
	flat_dir.y = 0.0
	if flat_dir.length_squared() < 0.001:
		return false
	flat_dir = flat_dir.normalized()
	var current_ground: Vector3 = sample_ground_position(world, origin, exclude)
	var probe_origin: Vector3 = origin + flat_dir * probe_distance
	var ahead_ground: Vector3 = sample_ground_position(world, probe_origin, exclude)
	var rise: float = ahead_ground.y - current_ground.y
	return rise <= max_step_up and rise >= -max_step_down


static func find_steering_direction(
	origin: Vector3,
	preferred_direction: Vector3,
	probe_distance: float,
	exclude: Array[RID] = [],
	world: World3D = null,
	max_step_down: float = -1.0,
	max_step_up: float = 0.42
) -> Vector3:
	var flat_pref: Vector3 = preferred_direction
	flat_pref.y = 0.0
	if flat_pref.length_squared() < 0.001:
		return Vector3.ZERO
	flat_pref = flat_pref.normalized()
	var check_ledge: bool = max_step_down >= 0.0
	if _is_steering_direction_clear(origin, flat_pref, probe_distance, exclude, world, check_ledge, max_step_down, max_step_up):
		return flat_pref
	var yaw_offsets: Array[float] = [deg_to_rad(40.0), deg_to_rad(-40.0), deg_to_rad(75.0), deg_to_rad(-75.0)]
	for yaw: float in yaw_offsets:
		var candidate: Vector3 = flat_pref.rotated(Vector3.UP, yaw)
		if _is_steering_direction_clear(origin, candidate, probe_distance, exclude, world, check_ledge, max_step_down, max_step_up):
			return candidate
	return Vector3.ZERO


static func _is_steering_direction_clear(
	origin: Vector3,
	direction: Vector3,
	probe_distance: float,
	exclude: Array[RID],
	world: World3D,
	check_ledge: bool,
	max_step_down: float,
	max_step_up: float
) -> bool:
	if not probe_direction_clear(origin, direction, probe_distance, exclude, world):
		return false
	if not check_ledge:
		return true
	return can_step_in_direction(origin, direction, probe_distance, exclude, world, max_step_down, max_step_up)


static func collect_collision_rids(nodes: Array) -> Array[RID]:
	var rids: Array[RID] = []
	for node: Variant in nodes:
		if node is CollisionObject3D:
			rids.append((node as CollisionObject3D).get_rid())
	return rids


static func find_blink_destination(
	caster: Node3D,
	camera: Camera3D,
	max_distance: float,
	player_height: float,
	exclude: Array[RID] = []
) -> Variant:
	var hit: Dictionary = raycast_from_camera(camera, max_distance, exclude)
	if hit.is_empty():
		return null

	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var point: Vector3 = hit.get("position", Vector3.ZERO)
	var surface_point: Vector3 = point
	var surface_normal: Vector3 = normal

	if normal.y < 0.45:
		var top_hit: Dictionary = _find_horizontal_surface_above(point, normal, exclude, space)
		if top_hit.is_empty():
			return null
		surface_point = top_hit.get("position", point)
		surface_normal = top_hit.get("normal", Vector3.UP)
		var horizontal_delta: float = Vector2(
			surface_point.x - point.x,
			surface_point.z - point.z
		).length()
		if horizontal_delta > 1.25:
			return null

	return _validate_blink_spot(
		surface_point,
		surface_normal,
		caster,
		max_distance,
		player_height,
		exclude,
		space
	)


static func _find_horizontal_surface_above(
	hit_point: Vector3,
	hit_normal: Vector3,
	exclude: Array[RID],
	space: PhysicsDirectSpaceState3D,
	max_probe_height: float = 5.0
) -> Dictionary:
	var offsets: Array[Vector3] = [
		Vector3.ZERO,
		hit_normal * 0.08,
		hit_normal * 0.2,
	]
	for offset: Vector3 in offsets:
		var start: Vector3 = hit_point + offset + Vector3.UP * max_probe_height
		var end: Vector3 = hit_point + offset + Vector3.DOWN * 1.0
		var query := PhysicsRayQueryParameters3D.create(start, end)
		query.exclude = exclude
		var down_hit: Dictionary = space.intersect_ray(query)
		if down_hit.is_empty():
			continue
		var down_normal: Vector3 = down_hit.get("normal", Vector3.UP)
		if down_normal.y >= 0.45:
			return down_hit
	return {}


static func _validate_blink_spot(
	surface_point: Vector3,
	surface_normal: Vector3,
	caster: Node3D,
	max_distance: float,
	player_height: float,
	exclude: Array[RID],
	space: PhysicsDirectSpaceState3D
) -> Variant:
	var destination: Vector3 = surface_point + surface_normal * 0.15
	if caster.global_position.distance_to(destination) > max_distance:
		return null

	var feet: Vector3 = destination
	var head: Vector3 = feet + Vector3.UP * player_height
	var body_query := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.1, head)
	body_query.exclude = exclude
	var body_hit: Dictionary = space.intersect_ray(body_query)
	if not body_hit.is_empty():
		var blocker_distance: float = feet.distance_to(body_hit.get("position", head))
		if blocker_distance < player_height - 0.2:
			return null

	return feet


static func origin_distance(from: Vector3, to: Vector3) -> float:
	return from.distance_to(to)
