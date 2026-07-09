extends Node3D
class_name PlayerDecoy

@export var duration: float = 10.0
@export var attract_radius: float = 12.0
@export var attract_interval: float = 0.75

var _attract_timer: Timer
var _lifetime_timer: Timer
var _shimmer_tween: Tween
var _flicker_tween: Tween


func setup(
	world_position: Vector3,
	lifetime: float,
	radius: float,
	color: Color
) -> void:
	global_position = world_position
	duration = lifetime
	attract_radius = radius
	_apply_color(color)
	_attach_ghost_mist(color)
	_attract_guards()


func _attach_ghost_mist(color: Color) -> void:
	var mist := GPUParticles3D.new()
	add_child(mist)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.35
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 30.0
	mat.initial_velocity_min = 0.04
	mat.initial_velocity_max = 0.15
	mat.gravity = Vector3(0.0, 0.08, 0.0)
	mat.scale_min = 0.06
	mat.scale_max = 0.12
	var mist_color := SpellPalette.ILLUSION.lerp(color, 0.25)
	mat.color = mist_color
	VfxParticleBuilder.apply_common(mist, 6, 1.8, false, 0.0)
	mist.process_material = mat
	mist.draw_pass_1 = VfxParticleBuilder.make_quad_pass(0.1)
	mist.material_override = VfxParticleBuilder.make_particle_material(mist_color, VfxParticleBuilder.ENERGY_SUBTLE)
	mist.emitting = true


func _ready() -> void:
	_attract_timer = Timer.new()
	_attract_timer.wait_time = attract_interval
	_attract_timer.autostart = true
	_attract_timer.timeout.connect(_attract_guards)
	add_child(_attract_timer)

	_lifetime_timer = Timer.new()
	_lifetime_timer.one_shot = true
	_lifetime_timer.wait_time = duration
	_lifetime_timer.timeout.connect(_despawn)
	add_child(_lifetime_timer)
	_lifetime_timer.start()

	_start_shimmer()


func _attract_guards() -> void:
	for receiver: NPCSpellReceiver in SpellEffects.find_guards_in_radius(self, global_position, attract_radius):
		receiver.investigate_point(global_position)
	var bus: Node = get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", global_position, attract_radius * 0.75, 0.55, "decoy_pulse", self)


func _despawn() -> void:
	var root: Node = get_tree().current_scene
	var puff_pos: Vector3 = global_position + Vector3.UP * 1.0
	if root != null:
		SpellVfx.decoy_despawn(root, puff_pos, Color(0.5, 0.85, 1.0, 0.8))
	var bus: Node = get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", global_position, 6.0, 0.35, "decoy_end", self)
	queue_free()


func _apply_color(color: Color) -> void:
	var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh == null:
		return
	var mat := StandardMaterial3D.new()
	var illusion := SpellPalette.ILLUSION.lerp(color, 0.3)
	mat.albedo_color = Color(illusion.r, illusion.g, illusion.b, 0.42)
	mat.emission_enabled = true
	mat.emission = illusion
	mat.emission_energy_multiplier = 0.9
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.set_surface_override_material(0, mat)


func _start_shimmer() -> void:
	var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh == null:
		return
	_shimmer_tween = create_tween()
	_shimmer_tween.set_loops()
	_shimmer_tween.tween_method(_set_emission_energy.bind(mesh), 0.7, 1.2, 0.8)
	_shimmer_tween.tween_method(_set_emission_energy.bind(mesh), 1.2, 0.7, 0.8)

	_flicker_tween = create_tween()
	_flicker_tween.set_loops()
	_flicker_tween.tween_method(_set_alpha_flicker.bind(mesh), 0.32, 0.5, 0.6)
	_flicker_tween.tween_method(_set_alpha_flicker.bind(mesh), 0.5, 0.32, 0.6)


func _set_alpha_flicker(alpha: float, mesh: MeshInstance3D) -> void:
	if mesh == null:
		return
	var mat: StandardMaterial3D = mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat != null:
		mat.albedo_color.a = alpha


func _set_emission_energy(energy: float, mesh: MeshInstance3D) -> void:
	if mesh == null:
		return
	var mat: StandardMaterial3D = mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat != null:
		mat.emission_energy_multiplier = energy
