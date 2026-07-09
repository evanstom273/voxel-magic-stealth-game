extends Node3D
class_name SpellEffectPlaceholder

@onready var _mesh: MeshInstance3D = $MeshInstance3D
@onready var _light: OmniLight3D = $OmniLight3D


func setup(world_position: Vector3, color: Color, duration: float = 1.5) -> void:
	setup_burst(world_position, color, duration, 1.0)


func setup_flash(
	world_position: Vector3,
	color: Color,
	duration: float = 0.25,
	size: float = 1.0
) -> void:
	global_position = world_position
	scale = Vector3.ONE * 0.1 * size
	_apply_color(color, 5.0)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE * 1.8 * size, duration * 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_light_energy, 6.0 * size, 0.0, duration).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(_mesh, "visible", false, duration * 0.15)
	tween.tween_callback(queue_free).set_delay(duration)


func setup_burst(
	world_position: Vector3,
	color: Color,
	duration: float = 1.5,
	size: float = 1.0
) -> void:
	global_position = world_position
	scale = Vector3.ONE * 0.25 * size
	_apply_color(color, 3.5)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE * 3.5 * size, duration * 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_light_energy, 5.0 * size, 0.0, duration).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(_mesh, "visible", false, duration * 0.25)
	tween.tween_callback(queue_free).set_delay(duration)


func setup_beam(
	from_position: Vector3,
	to_position: Vector3,
	color: Color,
	duration: float = 0.4,
	width: float = 0.06
) -> void:
	var delta: Vector3 = to_position - from_position
	var length: float = delta.length()
	if length < 0.05:
		queue_free()
		return

	var beam_mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = width
	cylinder.bottom_radius = width
	cylinder.height = length
	beam_mesh.mesh = cylinder
	add_child(beam_mesh)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.9
	beam_mesh.set_surface_override_material(0, mat)

	global_position = from_position.lerp(to_position, 0.5)
	var direction: Vector3 = delta.normalized()
	if direction.is_equal_approx(Vector3.UP):
		beam_mesh.rotation_degrees = Vector3.ZERO
	elif direction.is_equal_approx(-Vector3.UP):
		beam_mesh.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	else:
		beam_mesh.look_at(global_position + direction, Vector3.UP)
		beam_mesh.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))

	_mesh.visible = false
	if _light != null:
		_light.global_position = to_position
		_light.light_color = color
		_light.light_energy = 4.0
		_light.omni_range = 4.0

	var tween := create_tween()
	tween.tween_property(beam_mesh, "scale", Vector3(1.0, 1.0, 0.2), duration * 0.6).set_ease(Tween.EASE_IN)
	tween.parallel().tween_method(_set_light_energy, 4.0, 0.0, duration)
	tween.tween_callback(queue_free).set_delay(duration)


func setup_ring(
	world_position: Vector3,
	color: Color,
	duration: float = 1.0,
	end_radius: float = 2.5
) -> void:
	global_position = world_position

	var ring_mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	ring_mesh.mesh = torus
	ring_mesh.rotation_degrees.x = 90.0
	add_child(ring_mesh)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.75
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mesh.set_surface_override_material(0, mat)

	_mesh.visible = false
	if _light != null:
		_light.light_color = color
		_light.light_energy = 2.5
		_light.omni_range = end_radius + 1.0

	scale = Vector3.ONE * 0.15
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE * end_radius, duration * 0.7).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_light_energy, 2.5, 0.0, duration)
	tween.chain().tween_property(ring_mesh, "visible", false, duration * 0.2)
	tween.tween_callback(queue_free).set_delay(duration)


func _apply_color(color: Color, emission_energy: float) -> void:
	if _mesh != null:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.9
		_mesh.set_surface_override_material(0, mat)
	if _light != null:
		_light.light_color = color
		_light.light_energy = emission_energy
		_light.omni_range = 5.0


func _set_light_energy(energy: float) -> void:
	if _light != null:
		_light.light_energy = energy
