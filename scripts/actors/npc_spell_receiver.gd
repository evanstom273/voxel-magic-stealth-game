extends Node
class_name NPCSpellReceiver

signal investigate_started(world_position: Vector3)
signal paralyse_changed(is_paralysed: bool)
signal disarmed
signal eliminated

const WEAPON_SCENE := preload("res://scenes/props/WeaponPlaceholder.tscn")

@export var is_armed: bool = true
@export var investigate_speed: float = 2.0
@export var investigate_stop_distance: float = 0.75

var is_paralysed: bool = false
var is_alive: bool = true
var is_investigating: bool = false

var _investigate_point: Vector3 = Vector3.ZERO
var _paralyse_timer: Timer
var _body: CharacterBody3D
var _status_tween: Tween


func _ready() -> void:
	_body = _find_body_parent()
	_paralyse_timer = Timer.new()
	_paralyse_timer.one_shot = true
	_paralyse_timer.timeout.connect(_on_paralyse_timeout)
	add_child(_paralyse_timer)


func investigate_point(world_position: Vector3) -> void:
	if not is_alive or is_paralysed:
		return
	if _is_guard_attacking():
		return
	_investigate_point = world_position
	is_investigating = true
	investigate_started.emit(world_position)


func get_investigate_point() -> Vector3:
	return _investigate_point


func finish_investigation() -> void:
	is_investigating = false
	if _body != null:
		_body.velocity = Vector3.ZERO


func apply_paralyse(duration: float, color: Color = Color(0.55, 0.35, 1.0, 1.0)) -> void:
	if not is_alive:
		return
	is_paralysed = true
	is_investigating = false
	if _body != null:
		_body.velocity = Vector3.ZERO
	_show_paralyse_fx(color, duration)
	_paralyse_timer.start(duration)
	paralyse_changed.emit(true)


func disarm() -> void:
	if not is_alive or not is_armed:
		return
	is_armed = false
	if _body != null:
		var weapon: Node3D = WEAPON_SCENE.instantiate() as Node3D
		_body.get_parent().add_child(weapon)
		weapon.global_position = _body.global_position + Vector3(0.2, 0.1, 0.0)
	disarmed.emit()


func eliminate(color: Color = Color(1.0, 0.15, 0.35, 1.0)) -> void:
	if not is_alive:
		return
	is_alive = false
	is_investigating = false
	is_paralysed = false
	_clear_paralyse_fx()
	if _body != null:
		_body.velocity = Vector3.ZERO
		for child in _body.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = true
		_play_eliminate_fx(color)
	eliminated.emit()


func _show_paralyse_fx(_color: Color, duration: float) -> void:
	_clear_paralyse_fx()
	if _body == null:
		return
	SpellVfx.attach_frozen_status(_body, Vector3(0.0, 1.0, 0.0), duration)


func _play_eliminate_fx(color: Color) -> void:
	var mesh: MeshInstance3D = _body.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh == null:
		return

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.02, 0.02, 1.0)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 5.0
	mesh.set_surface_override_material(0, mat)

	if _status_tween != null:
		_status_tween.kill()

	_status_tween = create_tween()
	_status_tween.set_parallel(true)
	_status_tween.tween_property(mesh, "rotation_degrees:x", 90.0, 0.35).set_ease(Tween.EASE_IN)
	_status_tween.tween_property(mesh, "position:y", mesh.position.y - 0.45, 0.35).set_ease(Tween.EASE_IN)
	_status_tween.tween_method(_set_mesh_emission.bind(mesh), 5.0, 0.5, 1.2)


func _set_mesh_emission(energy: float, mesh: MeshInstance3D) -> void:
	if mesh == null:
		return
	var mat: StandardMaterial3D = mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat != null:
		mat.emission_energy_multiplier = energy


func _clear_paralyse_fx() -> void:
	if _status_tween != null:
		_status_tween.kill()
		_status_tween = null
	for child: Node in _body.get_children() if _body != null else []:
		if child is ParticleStatusVfx:
			child.queue_free()


func _on_paralyse_timeout() -> void:
	is_paralysed = false
	_clear_paralyse_fx()
	paralyse_changed.emit(false)


func _find_body_parent() -> CharacterBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is CharacterBody3D:
			return current as CharacterBody3D
		current = current.get_parent()
	return null


func _is_guard_attacking() -> bool:
	if _body == null:
		return false
	for child: Node in _body.get_children():
		if child is GuardRoaming:
			return (child as GuardRoaming).is_attacking()
	return false
