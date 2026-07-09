extends Node3D
class_name ParticleCastBeamVfx

var _particles: GPUParticles3D
var _core: GPUParticles3D


func _ready() -> void:
	_particles = GPUParticles3D.new()
	_core = GPUParticles3D.new()
	add_child(_particles)
	add_child(_core)


func play(
	from_position: Vector3,
	to_position: Vector3,
	color: Color,
	duration: float = 0.28,
	width: float = 0.04,
	amount: int = 14
) -> void:
	var delta: Vector3 = to_position - from_position
	var length: float = delta.length()
	if length < 0.05:
		queue_free()
		return

	global_position = from_position
	look_at(to_position, Vector3.UP)

	var beam_color := SpellPalette.WAND_BEAM.lerp(color, 0.25)

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(width * 0.5, width * 0.5, length * 0.5)
	mat.direction = Vector3(0.0, 0.0, -1.0)
	mat.spread = 4.0
	mat.initial_velocity_min = length / duration * 0.95
	mat.initial_velocity_max = length / duration * 1.05
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.03
	mat.scale_max = 0.07
	mat.color = beam_color

	VfxParticleBuilder.apply_common(_particles, amount, duration, true, 0.75)
	_particles.process_material = mat
	_particles.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.07)
	_particles.material_override = VfxParticleBuilder.make_particle_material(beam_color, VfxParticleBuilder.ENERGY_SUBTLE)

	var core_mat := ParticleProcessMaterial.new()
	core_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	core_mat.emission_box_extents = Vector3(width * 0.2, width * 0.2, length * 0.5)
	core_mat.direction = Vector3(0.0, 0.0, -1.0)
	core_mat.spread = 2.0
	core_mat.initial_velocity_min = length / duration
	core_mat.initial_velocity_max = length / duration * 1.02
	core_mat.gravity = Vector3.ZERO
	core_mat.scale_min = 0.02
	core_mat.scale_max = 0.04
	core_mat.color = SpellPalette.WAND_IMPACT

	VfxParticleBuilder.apply_common(_core, maxi(4, amount / 4), duration, true, 0.6)
	_core.process_material = core_mat
	_core.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.05)
	_core.material_override = VfxParticleBuilder.make_particle_material(SpellPalette.WAND_IMPACT, VfxParticleBuilder.ENERGY_NORMAL)

	_particles.emitting = false
	_particles.restart()
	_particles.emitting = true
	_core.emitting = false
	_core.restart()
	_core.emitting = true

	var timer := get_tree().create_timer(duration + 0.08)
	timer.timeout.connect(queue_free)
