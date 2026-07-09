extends Node3D
class_name WandViewmodel

const LUMOS_LIGHT_COLOR := Color(1.0, 0.95, 0.72, 1.0)
const LUMOS_EMISSION := Color(1.0, 0.92, 0.55, 1.0)

@onready var _tip: MeshInstance3D = $Tip
@onready var _tip_light: OmniLight3D = $TipLight

var _cast_tween: Tween
var _base_tip_emission: Color = Color(0.55, 0.25, 0.95, 1)
var _light_enabled: bool = false


func _ready() -> void:
	if _tip != null and _tip.get_surface_override_material(0) is StandardMaterial3D:
		_base_tip_emission = (_tip.get_surface_override_material(0) as StandardMaterial3D).emission
	if _tip_light != null:
		_tip_light.visible = false


func play_torch_pulse() -> void:
	if _cast_tween != null:
		_cast_tween.kill()

	_cast_tween = create_tween()
	_cast_tween.set_parallel(true)
	_cast_tween.tween_method(_set_tip_emission_energy, 3.2, 6.5, 0.12).set_ease(Tween.EASE_OUT)
	if _tip_light != null and _light_enabled:
		_cast_tween.tween_property(_tip_light, "light_energy", 4.5, 0.12).set_ease(Tween.EASE_OUT)
	_cast_tween.chain().tween_method(_set_tip_emission_energy, 6.5, 3.2, 0.35).set_ease(Tween.EASE_IN)
	if _tip_light != null and _light_enabled:
		_cast_tween.tween_property(_tip_light, "light_energy", 2.4, 0.35).set_ease(Tween.EASE_IN)


func play_cast_pulse() -> void:
	if _cast_tween != null:
		_cast_tween.kill()

	_cast_tween = create_tween()
	_cast_tween.set_parallel(true)
	_cast_tween.tween_property(self, "rotation_degrees:x", -12.0, 0.06).set_ease(Tween.EASE_OUT)
	_cast_tween.tween_method(_set_tip_emission_energy, 1.8, 4.5, 0.06)
	_cast_tween.chain().set_parallel(true)
	_cast_tween.tween_property(self, "rotation_degrees:x", -8.0, 0.12).set_ease(Tween.EASE_IN_OUT)
	var target_energy: float = 3.5 if _light_enabled else 1.8
	_cast_tween.tween_method(_set_tip_emission_energy, 4.5, target_energy, 0.12)


func set_torch_enabled(enabled: bool) -> void:
	_light_enabled = enabled
	if _tip_light != null:
		_tip_light.visible = enabled
		if enabled:
			_tip_light.light_color = LUMOS_LIGHT_COLOR
			_tip_light.light_energy = 2.4
			_tip_light.omni_range = 14.0
	_apply_tip_appearance()


func is_torch_enabled() -> bool:
	return _light_enabled


func get_tip_global_position() -> Vector3:
	if _tip != null:
		return _tip.global_position
	return global_position


func _apply_tip_appearance() -> void:
	if _tip == null:
		return
	var mat: StandardMaterial3D = _tip.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		return
	if _light_enabled:
		mat.emission = LUMOS_EMISSION
		mat.emission_energy_multiplier = 3.2
	else:
		mat.emission = _base_tip_emission
		mat.emission_energy_multiplier = 1.8


func _set_tip_emission_energy(energy: float) -> void:
	if _tip == null:
		return
	var mat: StandardMaterial3D = _tip.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		return
	mat.emission_energy_multiplier = energy
