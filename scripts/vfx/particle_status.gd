extends Node3D
class_name ParticleStatusVfx

enum Profile { FROZEN, SHIMMER }

var _particles: GPUParticles3D
var _lifetime_timer: Timer


func attach_to(parent: Node3D, local_offset: Vector3, effect_color: Color, effect_duration: float, status_profile: Profile) -> void:
	parent.add_child(self)
	position = local_offset
	_build(status_profile, effect_color)

	_lifetime_timer = Timer.new()
	_lifetime_timer.one_shot = true
	_lifetime_timer.wait_time = effect_duration
	_lifetime_timer.timeout.connect(queue_free)
	add_child(_lifetime_timer)
	_lifetime_timer.start()


func _build(status_profile: Profile, effect_color: Color) -> void:
	_particles = GPUParticles3D.new()
	add_child(_particles)

	var mat := ParticleProcessMaterial.new()
	var color: Color = effect_color
	var amount: int = 6
	var lifetime: float = 1.6

	match status_profile:
		Profile.FROZEN:
			# Skyrim lingering frost — slow crystals around target
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			mat.emission_ring_radius = 0.5
			mat.emission_ring_height = 1.1
			mat.emission_ring_inner_radius = 0.38
			mat.direction = Vector3(0.0, 0.15, 0.0)
			mat.spread = 20.0
			mat.initial_velocity_min = 0.04
			mat.initial_velocity_max = 0.12
			mat.gravity = Vector3(0.0, -0.08, 0.0)
			mat.scale_min = 0.04
			mat.scale_max = 0.09
			mat.angular_velocity_min = -0.8
			mat.angular_velocity_max = 0.8
			color = SpellPalette.FROST_STATUS
			amount = 7
		Profile.SHIMMER:
			# Illusion cloak — faint drifting motes
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.5
			mat.direction = Vector3(0.0, 0.2, 0.0)
			mat.spread = 180.0
			mat.initial_velocity_min = 0.03
			mat.initial_velocity_max = 0.1
			mat.gravity = Vector3.ZERO
			mat.scale_min = 0.04
			mat.scale_max = 0.08
			color = SpellPalette.ILLUSION_SOFT
			amount = 6

	mat.color = color
	VfxParticleBuilder.apply_common(_particles, amount, lifetime, false, 0.0)
	_particles.process_material = mat
	_particles.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.08)
	_particles.material_override = VfxParticleBuilder.make_particle_material(color, VfxParticleBuilder.ENERGY_SUBTLE)
	_particles.emitting = true
