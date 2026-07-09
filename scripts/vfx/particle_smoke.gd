extends Node3D
class_name ParticleSmokeVfx

@export var duration: float = 1.0
@export var color: Color = Color(0.35, 0.35, 0.38, 0.8)
@export var effect_scale: float = 1.0
@export var particle_amount: int = 10

var _smoke: GPUParticles3D
var _sparks: GPUParticles3D


func _ready() -> void:
	_smoke = GPUParticles3D.new()
	_sparks = GPUParticles3D.new()
	add_child(_smoke)
	add_child(_sparks)


func play(world_position: Vector3, effect_color: Color, effect_duration: float, smoke_scale: float, amount: int) -> void:
	global_position = world_position
	duration = effect_duration
	color = effect_color
	effect_scale = smoke_scale
	particle_amount = amount
	_configure_smoke()
	_configure_sparks()
	_smoke.emitting = false
	_smoke.restart()
	_smoke.emitting = true
	_sparks.emitting = false
	_sparks.restart()
	_sparks.emitting = true
	var timer := get_tree().create_timer(duration + 0.25)
	timer.timeout.connect(queue_free)


func _configure_smoke() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.1 * effect_scale
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 28.0
	mat.initial_velocity_min = 0.25 * effect_scale
	mat.initial_velocity_max = 0.7 * effect_scale
	mat.gravity = Vector3(0.0, 0.5, 0.0)
	mat.scale_min = 0.12 * effect_scale
	mat.scale_max = 0.28 * effect_scale
	mat.color = SpellPalette.SMOKE_OUT
	var smoke_amount: int = mini(particle_amount, 10)
	VfxParticleBuilder.apply_common(_smoke, smoke_amount, duration, true, 0.7)
	_smoke.process_material = mat
	_smoke.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.18 * effect_scale)
	_smoke.material_override = VfxParticleBuilder.make_particle_material(SpellPalette.SMOKE_OUT, 0.5)


func _configure_sparks() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.06 * effect_scale
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 70.0
	mat.initial_velocity_min = 0.5 * effect_scale
	mat.initial_velocity_max = 1.5 * effect_scale
	mat.gravity = Vector3(0.0, -2.5, 0.0)
	mat.scale_min = 0.03 * effect_scale
	mat.scale_max = 0.07 * effect_scale
	mat.color = SpellPalette.EMBER_DIE
	VfxParticleBuilder.apply_common(_sparks, 5, duration * 0.35, true, 1.0)
	_sparks.process_material = mat
	_sparks.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.07 * effect_scale)
	_sparks.material_override = VfxParticleBuilder.make_particle_material(SpellPalette.EMBER_DIE, VfxParticleBuilder.ENERGY_SUBTLE)
