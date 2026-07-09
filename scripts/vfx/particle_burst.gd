extends Node3D
class_name ParticleBurstVfx

enum Profile {
	GENERIC,
	ICE,
	SPARK,
	GHOST,
	SHIMMER,
	BLINK,
	KILLING,
	WARM,
	SWAP,
	RING,
}

@export var duration: float = 0.6
@export var color: Color = Color.WHITE
@export var effect_scale: float = 1.0
@export var particle_amount: int = 12
@export var profile: Profile = Profile.GENERIC

var _particles: GPUParticles3D


func _ready() -> void:
	_particles = GPUParticles3D.new()
	add_child(_particles)


func play(
	world_position: Vector3,
	effect_color: Color,
	effect_duration: float,
	burst_scale: float,
	amount: int,
	burst_profile: Profile = Profile.GENERIC
) -> void:
	global_position = world_position
	duration = effect_duration
	color = effect_color
	effect_scale = burst_scale
	particle_amount = amount
	profile = burst_profile
	_configure()
	_particles.emitting = false
	_particles.restart()
	_particles.emitting = true
	var timer := get_tree().create_timer(duration + 0.2)
	timer.timeout.connect(queue_free)


func _configure() -> void:
	var mat := ParticleProcessMaterial.new()
	var quad_size: float = 0.1 * effect_scale
	var energy: float = VfxParticleBuilder.ENERGY_NORMAL

	match profile:
		Profile.ICE:
			# Skyrim frost bolt impact — crisp, brief, settles fast
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.2 * effect_scale
			mat.direction = Vector3(0.0, 0.2, 0.0)
			mat.spread = 55.0
			mat.initial_velocity_min = 0.4 * effect_scale
			mat.initial_velocity_max = 1.4 * effect_scale
			mat.gravity = Vector3(0.0, -1.8, 0.0)
			mat.scale_min = 0.06 * effect_scale
			mat.scale_max = 0.14 * effect_scale
			mat.angular_velocity_min = -1.5
			mat.angular_velocity_max = 1.5
			color = SpellPalette.FROST_HIT
			particle_amount = mini(particle_amount, 12)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
			duration = minf(duration, 0.45)
		Profile.SPARK:
			# Short force burst — disarm / ember snuff
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
			mat.direction = Vector3(0.0, 0.3, 0.0)
			mat.spread = 55.0
			mat.initial_velocity_min = 1.8 * effect_scale
			mat.initial_velocity_max = 4.0 * effect_scale
			mat.gravity = Vector3(0.0, -5.0, 0.0)
			mat.scale_min = 0.03 * effect_scale
			mat.scale_max = 0.08 * effect_scale
			color = SpellPalette.FORCE_SPARK.lerp(color, 0.2)
			particle_amount = mini(particle_amount, 10)
			energy = VfxParticleBuilder.ENERGY_NORMAL
			duration = minf(duration, 0.28)
		Profile.GHOST:
			# Skyrim illusion — soft, slow, barely there
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.35 * effect_scale
			mat.direction = Vector3(0.0, 1.0, 0.0)
			mat.spread = 35.0
			mat.initial_velocity_min = 0.08 * effect_scale
			mat.initial_velocity_max = 0.35 * effect_scale
			mat.gravity = Vector3(0.0, 0.12, 0.0)
			mat.scale_min = 0.08 * effect_scale
			mat.scale_max = 0.16 * effect_scale
			color = SpellPalette.ILLUSION.lerp(color, 0.35)
			particle_amount = mini(particle_amount, 14)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
			quad_size = 0.12 * effect_scale
		Profile.SHIMMER:
			# HP disillusionment — inward settle
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			mat.emission_ring_radius = 0.55 * effect_scale
			mat.emission_ring_height = 0.12 * effect_scale
			mat.emission_ring_inner_radius = 0.45 * effect_scale
			mat.direction = Vector3(0.0, -0.2, 0.0)
			mat.spread = 25.0
			mat.initial_velocity_min = 0.15 * effect_scale
			mat.initial_velocity_max = 0.5 * effect_scale
			mat.gravity = Vector3.ZERO
			mat.scale_min = 0.05 * effect_scale
			mat.scale_max = 0.11 * effect_scale
			color = SpellPalette.ILLUSION_SOFT
			particle_amount = mini(particle_amount, 12)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
		Profile.BLINK:
			# Apparition collapse — tight wisp, not explosion
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.12 * effect_scale
			mat.direction = Vector3(0.0, 0.5, 0.0)
			mat.spread = 40.0
			mat.initial_velocity_min = 0.6 * effect_scale
			mat.initial_velocity_max = 1.8 * effect_scale
			mat.gravity = Vector3(0.0, 0.3, 0.0)
			mat.scale_min = 0.04 * effect_scale
			mat.scale_max = 0.1 * effect_scale
			color = SpellPalette.APPARITION
			particle_amount = mini(particle_amount, 10)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
			duration = minf(duration, 0.3)
		Profile.KILLING:
			# Elden Ring death curse — heavy outward wisps
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.25 * effect_scale
			mat.direction = Vector3(0.0, 0.6, 0.0)
			mat.spread = 140.0
			mat.initial_velocity_min = 1.2 * effect_scale
			mat.initial_velocity_max = 3.5 * effect_scale
			mat.gravity = Vector3(0.0, -3.5, 0.0)
			mat.scale_min = 0.08 * effect_scale
			mat.scale_max = 0.2 * effect_scale
			color = SpellPalette.DEATH_WISP
			particle_amount = mini(particle_amount, 18)
			energy = VfxParticleBuilder.ENERGY_CURSE
			quad_size = 0.14 * effect_scale
			duration = minf(duration, 0.65)
		Profile.WARM:
			# Lumos — gentle rising motes
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.1 * effect_scale
			mat.direction = Vector3(0.0, 1.0, 0.0)
			mat.spread = 40.0
			mat.initial_velocity_min = 0.2 * effect_scale
			mat.initial_velocity_max = 0.7 * effect_scale
			mat.gravity = Vector3(0.0, -0.15, 0.0)
			mat.scale_min = 0.06 * effect_scale
			mat.scale_max = 0.12 * effect_scale
			color = SpellPalette.LUMOS_WARM
			particle_amount = mini(particle_amount, 10)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
		Profile.SWAP:
			# Elden Ring gravity swap — arcane ring pulse
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			mat.emission_ring_radius = 0.4 * effect_scale
			mat.emission_ring_height = 0.08 * effect_scale
			mat.emission_ring_inner_radius = 0.28 * effect_scale
			mat.direction = Vector3(0.0, 1.0, 0.0)
			mat.spread = 120.0
			mat.initial_velocity_min = 0.8 * effect_scale
			mat.initial_velocity_max = 2.2 * effect_scale
			mat.gravity = Vector3(0.0, -0.6, 0.0)
			mat.scale_min = 0.06 * effect_scale
			mat.scale_max = 0.13 * effect_scale
			color = SpellPalette.GRAVITY_SWAP.lerp(color, 0.3)
			particle_amount = mini(particle_amount, 14)
			energy = VfxParticleBuilder.ENERGY_NORMAL
			duration = minf(duration, 0.4)
		Profile.RING:
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			mat.emission_ring_radius = 0.22 * effect_scale
			mat.emission_ring_height = 0.05 * effect_scale
			mat.emission_ring_inner_radius = 0.14 * effect_scale
			mat.direction = Vector3(0.0, 1.0, 0.0)
			mat.spread = 160.0
			mat.initial_velocity_min = 0.6 * effect_scale
			mat.initial_velocity_max = 1.8 * effect_scale
			mat.gravity = Vector3(0.0, -0.4, 0.0)
			mat.scale_min = 0.05 * effect_scale
			mat.scale_max = 0.1 * effect_scale
			particle_amount = mini(particle_amount, 10)
			energy = VfxParticleBuilder.ENERGY_SUBTLE
		_:
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			mat.emission_sphere_radius = 0.15 * effect_scale
			mat.direction = Vector3(0.0, 1.0, 0.0)
			mat.spread = 80.0
			mat.initial_velocity_min = 0.5 * effect_scale
			mat.initial_velocity_max = 1.5 * effect_scale
			mat.gravity = Vector3(0.0, -1.5, 0.0)
			mat.scale_min = 0.05 * effect_scale
			mat.scale_max = 0.11 * effect_scale
			particle_amount = mini(particle_amount, 10)
			energy = VfxParticleBuilder.ENERGY_SUBTLE

	mat.color = color
	var explosiveness: float = 0.35 if profile == Profile.GHOST else 0.9
	VfxParticleBuilder.apply_common(_particles, particle_amount, duration, true, explosiveness)
	_particles.process_material = mat
	_particles.draw_pass_1 = VfxParticleBuilder.make_quad_pass(quad_size)
	_particles.material_override = VfxParticleBuilder.make_particle_material(color, energy)
