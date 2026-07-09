extends Node3D
class_name SpatialStreakVfx

var _trail: GPUParticles3D
var _start_wisp: GPUParticles3D
var _end_wisp: GPUParticles3D


func _ready() -> void:
	_trail = GPUParticles3D.new()
	_start_wisp = GPUParticles3D.new()
	_end_wisp = GPUParticles3D.new()
	add_child(_trail)
	add_child(_start_wisp)
	add_child(_end_wisp)


func play(from_position: Vector3, to_position: Vector3, effect_color: Color, effect_duration: float, streak_scale: float) -> void:
	var delta: Vector3 = to_position - from_position
	var length: float = delta.length()
	if length < 0.05:
		queue_free()
		return

	var wisp_color := SpellPalette.APPARITION.lerp(effect_color, 0.15)
	global_position = from_position
	look_at(to_position, Vector3.UP)

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(0.03 * streak_scale, 0.03 * streak_scale, length * 0.5)
	mat.direction = Vector3(0.0, 0.0, -1.0)
	mat.spread = 3.0
	mat.initial_velocity_min = length / effect_duration * 0.98
	mat.initial_velocity_max = length / effect_duration * 1.02
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.03 * streak_scale
	mat.scale_max = 0.06 * streak_scale
	mat.color = wisp_color

	var amount: int = clampi(int(length * 2.5), 8, 20)
	VfxParticleBuilder.apply_common(_trail, amount, effect_duration, true, 0.65)
	_trail.process_material = mat
	_trail.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.06 * streak_scale)
	_trail.material_override = VfxParticleBuilder.make_particle_material(wisp_color, VfxParticleBuilder.ENERGY_SUBTLE)
	_trail.emitting = false
	_trail.restart()
	_trail.emitting = true

	_configure_wisp(_start_wisp, wisp_color, streak_scale)
	_configure_wisp(_end_wisp, wisp_color, streak_scale)
	_start_wisp.global_position = from_position
	_end_wisp.global_position = to_position
	_start_wisp.emitting = false
	_start_wisp.restart()
	_start_wisp.emitting = true
	_end_wisp.emitting = false
	_end_wisp.restart()
	_end_wisp.emitting = true

	var timer := get_tree().create_timer(effect_duration + 0.15)
	timer.timeout.connect(queue_free)


func _configure_wisp(particles: GPUParticles3D, wisp_color: Color, streak_scale: float) -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.1 * streak_scale
	mat.direction = Vector3(0.0, 0.4, 0.0)
	mat.spread = 50.0
	mat.initial_velocity_min = 0.3 * streak_scale
	mat.initial_velocity_max = 0.9 * streak_scale
	mat.gravity = Vector3(0.0, 0.2, 0.0)
	mat.scale_min = 0.04 * streak_scale
	mat.scale_max = 0.09 * streak_scale
	mat.color = wisp_color
	VfxParticleBuilder.apply_common(particles, 8, 0.25, true, 0.8)
	particles.process_material = mat
	particles.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.08 * streak_scale)
	particles.material_override = VfxParticleBuilder.make_particle_material(wisp_color, VfxParticleBuilder.ENERGY_SUBTLE)
