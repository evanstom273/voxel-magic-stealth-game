extends Node3D
class_name StatusAuraVfx

@export var duration: float = 5.0
@export var color: Color = Color(0.45, 0.75, 1.0, 0.35)
@export var effect_scale: float = 1.0

var _mesh: MeshInstance3D
var _tween: Tween
var _lifetime_timer: Timer


func attach_to(parent: Node3D, local_offset: Vector3, effect_color: Color, effect_duration: float, aura_scale: float) -> void:
	color = effect_color
	duration = effect_duration
	effect_scale = aura_scale
	parent.add_child(self)
	position = local_offset
	_build_mesh()
	_start_pulse()

	_lifetime_timer = Timer.new()
	_lifetime_timer.one_shot = true
	_lifetime_timer.wait_time = duration
	_lifetime_timer.timeout.connect(queue_free)
	add_child(_lifetime_timer)
	_lifetime_timer.start()


func _build_mesh() -> void:
	_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55 * effect_scale
	torus.outer_radius = 0.72 * effect_scale
	_mesh.mesh = torus
	_mesh.rotation_degrees.x = 90.0
	add_child(_mesh)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.28)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.set_surface_override_material(0, mat)


func _start_pulse() -> void:
	_tween = create_tween()
	_tween.set_loops()
	_tween.tween_method(_set_emission, 1.2, 2.8, 0.7)
	_tween.tween_method(_set_emission, 2.8, 1.2, 0.7)


func _set_emission(energy: float) -> void:
	if _mesh == null:
		return
	var mat: StandardMaterial3D = _mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat != null:
		mat.emission_energy_multiplier = energy
