extends Node
class_name GuardRoaming

enum State {
	IDLE,
	ROAMING,
	INVESTIGATING,
	SUSPICIOUS,
	ALERTED,
	CHASING,
	ATTACKING,
	SEARCHING,
	DISABLED,
}

@export var zone_path: NodePath
@export var roam_speed: float = 2.0
@export var roam_stop_distance: float = 0.6
@export var chase_speed: float = 4.5
@export var search_speed: float = 3.0
@export var attack_range: float = 1.6
@export var attack_damage: float = 18.0
@export var attack_cooldown: float = 1.1
@export var search_duration: float = 4.0
@export var lose_sight_delay: float = 1.25
@export var suspicious_duration: float = 1.0
@export var idle_wait_min: float = 2.0
@export var idle_wait_max: float = 6.0
@export_range(0.0, 1.0, 0.05) var look_pause_chance: float = 0.5
@export var look_angle_range: float = 60.0
@export var investigate_wait_duration: float = 3.0
@export var obstacle_probe_distance: float = 1.4
@export_range(0.2, 1.5, 0.05) var max_step_down: float = 0.95
@export_range(0.2, 1.0, 0.05) var max_step_up: float = 0.42
@export var stuck_time_threshold: float = 1.2
@export var search_stuck_time_threshold: float = 2.5
@export var stuck_move_threshold: float = 0.3
@export var unreachable_chase_delay: float = 1.0
@export var debug_log_states: bool = false
@export var show_state_label: bool = false
@export var debug_draw_destination: bool = false
@export_range(3.0, 20.0, 0.5) var turn_speed: float = 10.0
@export_range(3.0, 24.0, 0.5) var combat_turn_speed: float = 14.0

var last_known_position: Vector3 = Vector3.ZERO

var _zone: GuardZone
var _receiver: NPCSpellReceiver
var _vision: GuardVision
var _body: CharacterBody3D
var _state_label: Label3D
var _debug_marker: MeshInstance3D
var _visor_mesh: MeshInstance3D
var _visor_material: StandardMaterial3D
var _exclude_rids: Array[RID] = []

var _state: State = State.IDLE
var _roam_destination: Vector3 = Vector3.ZERO
var _idle_timer: float = 0.0
var _investigate_wait_timer: float = 0.0
var _search_timer: float = 0.0
var _lose_sight_timer: float = 0.0
var _suspicious_timer: float = 0.0
var _attack_timer: float = 0.0
var _has_roam_destination: bool = false
var _look_tween: Tween
var _stuck_origin: Vector3 = Vector3.ZERO
var _stuck_elapsed: float = 0.0
var _chase_target: Node3D
var _player_visible: bool = false
var _suspicious_point: Vector3 = Vector3.ZERO
var _unreachable_chase_timer: float = 0.0
var _had_combat_memory: bool = false


func _ready() -> void:
	_body = _find_body()
	_receiver = _body.get_node_or_null("SpellReceiver") as NPCSpellReceiver
	_vision = _body.get_node_or_null("GuardVision") as GuardVision
	_state_label = _body.get_node_or_null("DebugStateLabel") as Label3D
	_debug_marker = _body.get_node_or_null("DebugDestination") as MeshInstance3D
	_visor_mesh = _body.get_node_or_null("ForwardVisor") as MeshInstance3D
	if _visor_mesh != null:
		_visor_material = _visor_mesh.get_surface_override_material(0) as StandardMaterial3D
	if _body is CollisionObject3D:
		_exclude_rids = [(_body as CollisionObject3D).get_rid()]
	if zone_path != NodePath():
		_zone = get_node_or_null(zone_path) as GuardZone
	if _receiver != null:
		_receiver.investigate_started.connect(_on_investigate_started)
		_receiver.paralyse_changed.connect(_on_paralyse_changed)
	if _vision != null:
		_vision.player_detected.connect(_on_player_detected)
		_vision.player_visible.connect(_on_player_visible)
		_vision.player_lost.connect(_on_player_lost)
	_stuck_origin = _body.global_position if _body != null else Vector3.ZERO
	if _zone != null:
		_pick_roam_destination()
	_idle_timer = randf_range(idle_wait_min, idle_wait_max)
	_set_state(State.IDLE)
	_update_debug_label()
	_update_debug_marker()
	_update_visor_color()


func _physics_process(delta: float) -> void:
	if _body == null or _receiver == null:
		return

	if not _receiver.is_alive:
		_set_state(State.DISABLED)
		_body.velocity = Vector3.ZERO
		_reset_stuck_tracking()
		_update_debug_label()
		_update_visor_color()
		return

	if _receiver.is_paralysed:
		_set_state(State.DISABLED)
		_body.velocity = Vector3.ZERO
		_reset_stuck_tracking()
		_update_debug_label()
		_update_visor_color()
		return

	if _state == State.ATTACKING:
		_process_attacking(delta)
	elif _receiver.is_investigating:
		_process_investigating(delta)
	elif _state == State.CHASING:
		_process_chasing(delta)
	elif _state == State.SEARCHING:
		_process_searching(delta)
	elif _state == State.SUSPICIOUS:
		_process_suspicious(delta)
	elif _idle_timer > 0.0:
		_process_idle(delta)
	else:
		_process_roaming(delta)

	_update_debug_label()
	_update_debug_marker()
	_update_visor_color()


func is_in_combat() -> bool:
	return _state == State.CHASING or _state == State.ATTACKING


func is_attacking() -> bool:
	return _state == State.ATTACKING


func get_state() -> State:
	return _state


func notify_suspicious_sound(world_position: Vector3) -> void:
	if is_attacking():
		return
	_suspicious_point = world_position
	_suspicious_timer = suspicious_duration
	_receiver.investigate_point(world_position)
	_set_state(State.SUSPICIOUS)


func _process_attacking(delta: float) -> void:
	_set_state(State.ATTACKING)
	_body.velocity = Vector3.ZERO
	_reset_stuck_tracking()
	var player: Node3D = _get_chase_player()
	if player == null:
		_begin_search(last_known_position)
		return
	_face_toward_position(player.global_position, delta)
	if _horizontal_distance_to(player.global_position) > attack_range * 1.2:
		_set_state(State.CHASING)
		return
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	var vitals: PlayerVitals = player.get_node_or_null("PlayerVitals") as PlayerVitals
	if vitals != null:
		vitals.take_damage(attack_damage)


func _process_chasing(delta: float) -> void:
	_set_state(State.CHASING)
	var player: Node3D = _get_chase_player()
	if player == null:
		_begin_search(last_known_position)
		return
	if _player_visible:
		last_known_position = player.global_position
		_lose_sight_timer = lose_sight_delay
		if not _is_player_reachable_on_foot(player):
			_unreachable_chase_timer += delta
			_face_toward_position(player.global_position, delta)
			_body.velocity = Vector3.ZERO
			if _unreachable_chase_timer >= unreachable_chase_delay:
				_begin_search(last_known_position)
			return
		_unreachable_chase_timer = 0.0
		if _horizontal_distance_to(player.global_position) <= attack_range:
			_set_state(State.ATTACKING)
			return
		_move_toward(player.global_position, chase_speed, attack_range * 0.8, delta, false)
		_face_toward_position(player.global_position, delta)
		if _horizontal_distance_to(player.global_position) <= attack_range:
			_set_state(State.ATTACKING)
		return
	_lose_sight_timer = maxf(_lose_sight_timer - delta, 0.0)
	if _lose_sight_timer <= 0.0:
		_begin_search(last_known_position)
		return
	if _move_toward(last_known_position, chase_speed, roam_stop_distance, delta):
		_body.velocity = Vector3.ZERO


func _process_searching(delta: float) -> void:
	_set_state(State.SEARCHING)
	if _player_visible and _chase_target != null:
		_set_state(State.CHASING)
		return
	if not _move_toward(last_known_position, search_speed, roam_stop_distance, delta):
		return
	_body.velocity = Vector3.ZERO
	_reset_stuck_tracking()
	_face_toward_position(last_known_position, delta)
	if _search_timer <= 0.0:
		_search_timer = search_duration
		_play_look_around()
	_search_timer = maxf(_search_timer - delta, 0.0)
	if _search_timer > 0.0:
		return
	_finish_search()


func _process_suspicious(delta: float) -> void:
	_set_state(State.SUSPICIOUS)
	_body.velocity = Vector3.ZERO
	_face_toward_position(_suspicious_point, delta)
	_suspicious_timer = maxf(_suspicious_timer - delta, 0.0)
	if _suspicious_timer > 0.0:
		return
	if _receiver.is_investigating:
		_set_state(State.INVESTIGATING)
	else:
		_start_idle_wait()


func _process_roaming(_delta: float) -> void:
	_set_state(State.ROAMING)
	if _zone == null:
		_body.velocity = Vector3.ZERO
		_reset_stuck_tracking()
		return
	if not _has_roam_destination:
		_pick_roam_destination()
	if not _has_roam_destination:
		_body.velocity = Vector3.ZERO
		_reset_stuck_tracking()
		return
	if _move_toward(_roam_destination, roam_speed, roam_stop_distance, _delta):
		_reset_stuck_tracking()
		_start_idle_wait()


func _process_idle(delta: float) -> void:
	_set_state(State.IDLE)
	_body.velocity = Vector3.ZERO
	_reset_stuck_tracking()
	_idle_timer = maxf(_idle_timer - delta, 0.0)
	if _idle_timer <= 0.0:
		_pick_roam_destination()


func _process_investigating(delta: float) -> void:
	_set_state(State.INVESTIGATING)
	var target: Vector3 = _receiver.get_investigate_point()
	var stop_distance: float = _receiver.investigate_stop_distance
	if not _move_toward(target, _receiver.investigate_speed, stop_distance, delta):
		_investigate_wait_timer = 0.0
		return
	_body.velocity = Vector3.ZERO
	_reset_stuck_tracking()
	_face_toward_position(target, delta)
	if _investigate_wait_timer <= 0.0:
		_investigate_wait_timer = investigate_wait_duration
	_investigate_wait_timer -= delta
	if _investigate_wait_timer <= 0.0:
		_receiver.finish_investigation()
		_pick_roam_destination()
		_start_idle_wait()


func _move_toward(target: Vector3, speed: float, stop_distance: float, delta: float, face_movement: bool = true) -> bool:
	if not _body.is_on_floor():
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0
		return false
	var world: World3D = _get_world()
	var grounded_target: Vector3 = RaycastUtils.sample_ground_position(world, target, _exclude_rids)
	if RaycastUtils.horizontal_distance(_body.global_position, grounded_target) <= stop_distance:
		_body.velocity = Vector3.ZERO
		return true
	var to_target: Vector3 = grounded_target - _body.global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.001:
		_body.velocity = Vector3.ZERO
		return true
	var preferred: Vector3 = to_target.normalized()
	var direction: Vector3 = RaycastUtils.find_steering_direction(
		_body.global_position,
		preferred,
		obstacle_probe_distance,
		_exclude_rids,
		world,
		max_step_down,
		max_step_up
	)
	if direction.length_squared() < 0.001:
		_body.velocity = Vector3.ZERO
		_update_stuck_tracking(delta)
		return false
	RaycastUtils.apply_floor_aligned_velocity(_body, direction, speed)
	if face_movement:
		_face_direction(direction, delta)
	_update_stuck_tracking(delta)
	return false


func _on_player_detected(player: Node3D) -> void:
	if is_in_combat():
		return
	_chase_target = player
	last_known_position = player.global_position
	_player_visible = true
	_lose_sight_timer = lose_sight_delay
	if _receiver.is_investigating:
		_receiver.finish_investigation()
	if _look_tween != null:
		_look_tween.kill()
	_set_state(State.ALERTED)
	_set_state(State.CHASING)


func _on_player_visible(player: Node3D) -> void:
	_player_visible = true
	_chase_target = player
	if _state == State.CHASING or _state == State.ATTACKING or _state == State.SEARCHING:
		last_known_position = player.global_position
		_lose_sight_timer = lose_sight_delay


func _on_player_lost() -> void:
	_player_visible = false
	if _state == State.CHASING:
		_lose_sight_timer = minf(_lose_sight_timer, lose_sight_delay)


func _begin_search(position: Vector3) -> void:
	last_known_position = position
	_search_timer = 0.0
	_chase_target = null
	_player_visible = false
	_unreachable_chase_timer = 0.0
	if _vision != null:
		_vision.reset_detection()
	_set_state(State.SEARCHING)


func _finish_search() -> void:
	_chase_target = null
	_player_visible = false
	_receiver.finish_investigation()
	_pick_roam_destination()
	_start_idle_wait()


func _get_chase_player() -> Node3D:
	if _chase_target != null and is_instance_valid(_chase_target):
		return _chase_target
	return get_tree().get_first_node_in_group("player") as Node3D


func _horizontal_distance_to(target: Vector3) -> float:
	return RaycastUtils.horizontal_distance(_body.global_position, target)


func _is_player_reachable_on_foot(player: Node3D) -> bool:
	var world: World3D = _get_world()
	if world == null or player == null:
		return true
	return RaycastUtils.has_walkable_ground_path(
		_body.global_position,
		player.global_position,
		_exclude_rids,
		world,
		max_step_up,
		max_step_down
	)


func _face_toward_position(target: Vector3, delta: float) -> void:
	var flat: Vector3 = target - _body.global_position
	flat.y = 0.0
	_face_direction(flat, delta)


func _update_stuck_tracking(delta: float) -> void:
	_stuck_elapsed += delta
	var moved: float = _body.global_position.distance_to(_stuck_origin)
	if moved >= stuck_move_threshold:
		_stuck_origin = _body.global_position
		_stuck_elapsed = 0.0
		return
	if _stuck_elapsed < _get_stuck_time_threshold():
		return
	_handle_stuck()


func _get_stuck_time_threshold() -> float:
	if _state == State.SEARCHING:
		return search_stuck_time_threshold
	return stuck_time_threshold


func _handle_stuck() -> void:
	if debug_log_states and _body != null:
		print("%s stuck — repicking destination" % _body.name)
	_reset_stuck_tracking()
	if _state == State.SEARCHING:
		_play_look_around()
		return
	if _receiver.is_investigating:
		_receiver.finish_investigation()
	if _state == State.CHASING:
		_begin_search(last_known_position)
		return
	_pick_roam_destination()
	_idle_timer = randf_range(0.5, 1.5)


func _reset_stuck_tracking() -> void:
	if _body != null:
		_stuck_origin = _body.global_position
	_stuck_elapsed = 0.0


func _start_idle_wait() -> void:
	_idle_timer = randf_range(idle_wait_min, idle_wait_max)
	if randf() <= look_pause_chance:
		_play_look_around()


func _play_look_around() -> void:
	if _look_tween != null:
		_look_tween.kill()
	var offset: float = randf_range(-look_angle_range, look_angle_range)
	_look_tween = create_tween()
	_look_tween.tween_property(_body, "rotation_degrees:y", _body.rotation_degrees.y + offset, 0.6)
	_look_tween.tween_property(_body, "rotation_degrees:y", _body.rotation_degrees.y, 0.6)


func _pick_roam_destination() -> void:
	if _zone == null or _body == null:
		_has_roam_destination = false
		return
	_roam_destination = _zone.get_roam_destination(
		_body.global_position,
		_get_world(),
		_exclude_rids,
		true
	)
	_has_roam_destination = true
	_reset_stuck_tracking()


func _get_world() -> World3D:
	if _body == null:
		return null
	return _body.get_world_3d()


func _on_investigate_started(_world_position: Vector3) -> void:
	if is_attacking():
		_receiver.finish_investigation()
		return
	if _state == State.CHASING:
		_chase_target = null
		_player_visible = false
		_unreachable_chase_timer = 0.0
	_idle_timer = 0.0
	_investigate_wait_timer = 0.0
	_reset_stuck_tracking()
	if _look_tween != null:
		_look_tween.kill()


func _on_paralyse_changed(is_paralysed: bool) -> void:
	if is_paralysed:
		_had_combat_memory = _state == State.CHASING or _state == State.ATTACKING or _state == State.SEARCHING
		_chase_target = null
		_player_visible = false
		return
	if not _receiver.is_alive:
		return
	if _had_combat_memory and last_known_position != Vector3.ZERO:
		_had_combat_memory = false
		_begin_search(last_known_position)
		return
	_had_combat_memory = false
	_finish_search()
	_pick_roam_destination()
	_start_idle_wait()


func _set_state(new_state: State) -> void:
	if _state == new_state:
		return
	_state = new_state
	if debug_log_states and _body != null:
		print("%s state -> %s" % [_body.name, State.keys()[new_state]])


func _face_direction(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.001:
		return
	# Godot forward is -Z; atan2(x, z) alone points the back of the capsule at the target.
	var target_yaw: float = atan2(-direction.x, -direction.z)
	var speed: float = combat_turn_speed if is_in_combat() or _state == State.SUSPICIOUS else turn_speed
	_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, speed * delta)


func _update_debug_label() -> void:
	if _state_label == null:
		return
	_state_label.visible = show_state_label
	if show_state_label:
		_state_label.text = State.keys()[_state]


func _update_debug_marker() -> void:
	if _debug_marker == null:
		return
	var show_marker: bool = debug_draw_destination and _has_roam_destination
	if _state == State.SEARCHING:
		_debug_marker.visible = true
		_debug_marker.global_position = last_known_position + Vector3.UP * 0.5
		return
	_debug_marker.visible = show_marker and _state == State.ROAMING
	if _debug_marker.visible:
		_debug_marker.global_position = _roam_destination + Vector3.UP * 0.5


func _update_visor_color() -> void:
	if _visor_material == null:
		return
	var color: Color = Color(0.2, 0.85, 0.35, 0.85)
	match _state:
		State.INVESTIGATING, State.SUSPICIOUS, State.SEARCHING:
			color = Color(0.95, 0.82, 0.2, 0.9)
		State.ALERTED, State.CHASING, State.ATTACKING:
			color = Color(0.95, 0.2, 0.2, 0.95)
		State.DISABLED:
			color = Color(0.45, 0.45, 0.45, 0.5)
	_visor_material.albedo_color = color
	_visor_material.emission_enabled = true
	_visor_material.emission = color
	_visor_material.emission_energy_multiplier = 1.2


func _find_body() -> CharacterBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is CharacterBody3D:
			return current as CharacterBody3D
		current = current.get_parent()
	return null
