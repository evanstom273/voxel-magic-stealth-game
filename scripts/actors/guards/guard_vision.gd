extends Node
class_name GuardVision

signal player_detected(player: Node3D)
signal player_visible(player: Node3D)
signal player_lost()
signal detection_changed(level: float)

@export var view_distance: float = 14.0
@export var view_angle_degrees: float = 85.0
@export var eye_height: float = 1.0
@export var detection_fill_rate: float = 0.85
@export var detection_decay_rate: float = 0.55
@export var debug_log_detection: bool = false
@export_range(0.5, 1.0, 0.05) var crouch_detection_multiplier: float = 0.85

var detection_level: float = 0.0
var player_in_sight: bool = false

var _body: CharacterBody3D
var _receiver: NPCSpellReceiver
var _exclude_rids: Array[RID] = []


func _ready() -> void:
	_body = _find_body()
	_receiver = _body.get_node_or_null("SpellReceiver") as NPCSpellReceiver if _body != null else null
	if _body is CollisionObject3D:
		_exclude_rids = [(_body as CollisionObject3D).get_rid()]


func _physics_process(delta: float) -> void:
	if _body == null or _receiver == null:
		return
	if not _receiver.is_alive or _receiver.is_paralysed:
		_reset_detection()
		return

	var player: Node3D = _find_player()
	if player == null:
		_decay_detection(delta)
		return

	var can_see: bool = _evaluate_player_visibility(player)
	if can_see:
		player_in_sight = true
		var rate_multiplier: float = _get_player_visibility_multiplier(player)
		var previous: float = detection_level
		detection_level = minf(detection_level + detection_fill_rate * rate_multiplier * delta, 1.0)
		if detection_level != previous:
			detection_changed.emit(detection_level)
		player_visible.emit(player)
		if detection_level >= 1.0 and previous < 1.0:
			if debug_log_detection:
				print("%s detected player" % _body.name)
			player_detected.emit(player)
	else:
		if player_in_sight:
			player_lost.emit()
		player_in_sight = false
		_decay_detection(delta)


func reset_detection() -> void:
	_reset_detection()


func _decay_detection(delta: float) -> void:
	if detection_level <= 0.0:
		return
	var previous: float = detection_level
	detection_level = maxf(detection_level - detection_decay_rate * delta, 0.0)
	if detection_level != previous:
		detection_changed.emit(detection_level)


func _reset_detection() -> void:
	if detection_level <= 0.0 and not player_in_sight:
		return
	detection_level = 0.0
	player_in_sight = false
	detection_changed.emit(detection_level)


func _evaluate_player_visibility(player: Node3D) -> bool:
	var visibility: PlayerVisibility = _find_player_visibility(player)
	if visibility != null and visibility.is_detection_blocked():
		return false

	var eye: Vector3 = _body.global_position + Vector3.UP * eye_height
	var chest: Vector3 = _get_player_chest_position(player)
	var forward: Vector3 = -_body.global_transform.basis.z
	if not VisionCone.is_in_horizontal_cone(eye, forward, chest, view_angle_degrees):
		return false

	var range_multiplier: float = 1.0
	if visibility != null:
		range_multiplier = visibility.get_range_multiplier()
	var effective_distance: float = view_distance * range_multiplier
	if VisionCone.horizontal_distance(eye, chest) > effective_distance:
		return false

	var player_exclude: Array[RID] = RaycastUtils.collect_collision_rids([player])
	var exclude: Array[RID] = _exclude_rids.duplicate()
	exclude.append_array(player_exclude)
	return RaycastUtils.has_line_of_sight(eye, chest, exclude, _body.get_world_3d())


func _get_player_visibility_multiplier(player: Node3D) -> float:
	var visibility: PlayerVisibility = _find_player_visibility(player)
	var multiplier: float = 1.0
	if visibility != null:
		multiplier = visibility.get_detection_rate_multiplier()
	if player is PlayerController:
		var blend: float = (player as PlayerController).get_crouch_blend()
		if blend > 0.01:
			multiplier *= lerpf(1.0, crouch_detection_multiplier, blend)
	return multiplier


func _get_player_chest_position(player: Node3D) -> Vector3:
	var height: float = 1.0
	if player is PlayerController:
		height = (player as PlayerController).get_detection_chest_height()
	return player.global_position + Vector3.UP * height


func _find_player() -> Node3D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player") as Node3D


func _find_player_visibility(player: Node3D) -> PlayerVisibility:
	return player.get_node_or_null("PlayerVisibility") as PlayerVisibility


func _find_body() -> CharacterBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is CharacterBody3D:
			return current as CharacterBody3D
		current = current.get_parent()
	return null
