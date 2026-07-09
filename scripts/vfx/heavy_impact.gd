extends Node3D
class_name HeavyImpactVfx

var _curse: GPUParticles3D
var _ring: GPUParticles3D


func _ready() -> void:
	_curse = GPUParticles3D.new()
	_ring = GPUParticles3D.new()
	add_child(_curse)
	add_child(_ring)


func play(world_position: Vector3, effect_color: Color, effect_duration: float, impact_scale: float, amount: int) -> void:
	global_position = world_position
	var dark := SpellPalette.DEATH_CURSE
	var wisp := SpellPalette.DEATH_WISP.lerp(effect_color, 0.15)

	_configure_curse(wisp, dark, effect_duration, impact_scale, amount)
	_configure_ring(dark, effect_duration, impact_scale)

	_curse.emitting = false
	_curse.restart()
	_curse.emitting = true
	_ring.emitting = false
	_ring.restart()
	_ring.emitting = true

	var timer := get_tree().create_timer(effect_duration + 0.2)
	timer.timeout.connect(queue_free)


func _configure_curse(wisp_color: Color, dark_color: Color, effect_duration: float, impact_scale: float, amount: int) -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.2 * impact_scale
	mat.direction = Vector3(0.0, 0.5, 0.0)
	mat.spread = 130.0
	mat.initial_velocity_min = 1.0 * impact_scale
	mat.initial_velocity_max = 2.8 * impact_scale
	mat.gravity = Vector3(0.0, -4.0, 0.0)
	mat.scale_min = 0.07 * impact_scale
	mat.scale_max = 0.18 * impact_scale
	mat.color = wisp_color
	VfxParticleBuilder.apply_common(_curse, mini(amount, 16), effect_duration * 0.55, true, 0.95)
	_curse.process_material = mat
	_curse.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.12 * impact_scale)
	_curse.material_override = VfxParticleBuilder.make_particle_material(wisp_color, VfxParticleBuilder.ENERGY_CURSE)


func _configure_ring(dark_color: Color, effect_duration: float, impact_scale: float) -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat.emission_ring_radius = 0.35 * impact_scale
	mat.emission_ring_height = 0.06 * impact_scale
	mat.emission_ring_inner_radius = 0.22 * impact_scale
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 160.0
	mat.initial_velocity_min = 0.9 * impact_scale
	mat.initial_velocity_max = 2.2 * impact_scale
	mat.gravity = Vector3(0.0, -0.8, 0.0)
	mat.scale_min = 0.05 * impact_scale
	mat.scale_max = 0.12 * impact_scale
	mat.color = dark_color
	VfxParticleBuilder.apply_common(_ring, 12, effect_duration * 0.7, true, 0.85)
	_ring.process_material = mat
	_ring.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.1 * impact_scale)
	_ring.material_override = VfxParticleBuilder.make_particle_material(dark_color, VfxParticleBuilder.ENERGY_IMPACT)
