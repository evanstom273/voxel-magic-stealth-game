extends Node3D
class_name ExtinguishableLight

@export var starts_lit: bool = true
@export var sound_radius: float = 4.0
@export var sound_intensity: float = 0.25

var is_lit: bool = true

var _lights: Array[Light3D] = []
var _emissive_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("extinguishable_lights")
	_collect_lights()
	_collect_emissive_meshes()
	is_lit = starts_lit
	_apply_lit_state()


func extinguish() -> bool:
	if not is_lit:
		return false
	is_lit = false
	_apply_lit_state()
	var bus: Node = get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", global_position, sound_radius, sound_intensity, "extinguish", self)
	return true


func relight() -> void:
	is_lit = true
	_apply_lit_state()


func _apply_lit_state() -> void:
	for light: Light3D in _lights:
		light.visible = is_lit
	for mesh: MeshInstance3D in _emissive_meshes:
		var mat: StandardMaterial3D = mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null:
			continue
		mat.emission_enabled = is_lit
		mat.emission_energy_multiplier = 1.4 if is_lit else 0.0
		mesh.visible = is_lit


func _collect_lights() -> void:
	_collect_lights_recursive(self)


func _collect_lights_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Light3D:
			_lights.append(child as Light3D)
		_collect_lights_recursive(child)


func _collect_emissive_meshes() -> void:
	_collect_mesh_recursive(self)


func _collect_mesh_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			var mesh: MeshInstance3D = child as MeshInstance3D
			var mat: StandardMaterial3D = mesh.get_surface_override_material(0) as StandardMaterial3D
			if mat != null and mat.emission_enabled:
				_emissive_meshes.append(mesh)
		_collect_mesh_recursive(child)
