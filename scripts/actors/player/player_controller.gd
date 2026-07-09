extends CharacterBody3D
class_name PlayerController

## First-person movement for magical stealth. Hover any export in the Inspector for details.

@export_group("Speed")
## Base movement speed in metres per second while walking upright.
@export_range(1.0, 12.0, 0.1) var walk_speed: float = 4.0
## Speed multiplier applied when sprinting (Ctrl). Final speed = walk_speed × this.
@export_range(1.0, 2.0, 0.05) var sprint_multiplier: float = 1.45
## Speed multiplier while crouched (Shift). Lower = slower sneak.
@export_range(0.1, 1.0, 0.05) var crouch_multiplier: float = 0.38

@export_group("Movement Feel")
## Maximum walkable slope angle in degrees (ramps and stair treads).
@export_range(20.0, 60.0, 0.5) var floor_max_angle_degrees: float = 50.0
## How far below the feet Godot searches for floor when snapping (stairs need a bit more).
@export_range(0.05, 0.5, 0.01) var floor_snap_distance: float = 0.5
## How quickly horizontal speed drops to zero when you release movement keys. Higher = snappier stop.
@export_range(1.0, 60.0, 0.5) var ground_stop_rate: float = 38.0
## How quickly you can change direction while airborne. Lower = less air control.
@export_range(0.5, 20.0, 0.5) var air_acceleration: float = 3.5

@export_group("Look")
## Mouse look sensitivity. Degrees of rotation per pixel of mouse movement.
@export_range(0.01, 1.0, 0.01) var mouse_sensitivity: float = 0.1
## Gamepad right-stick look speed in degrees per second.
@export_range(10.0, 360.0, 1.0) var gamepad_look_speed: float = 90.0
## Maximum downward look angle in degrees (negative = look down).
@export_range(-89.0, -1.0, 0.5) var min_pitch_degrees: float = -80.0
## Maximum upward look angle in degrees.
@export_range(1.0, 89.0, 0.5) var max_pitch_degrees: float = 80.0
## Camera field of view in degrees when walking, standing, or idle.
@export_range(40.0, 90.0, 0.5) var base_fov: float = 65.0
## Camera FOV in degrees while sprinting and moving. Blends toward this from base_fov.
@export_range(40.0, 110.0, 0.5) var sprint_fov: float = 74.0
## How fast FOV blends between base and sprint. Higher = faster transition.
@export_range(1.0, 20.0, 0.5) var fov_lerp_speed: float = 9.0

@export_group("Stance")
## Total collision body height in metres when fully standing (feet at player origin).
@export_range(1.0, 3.0, 0.1) var standing_height: float = 2.0
## Total collision body height in metres when fully crouched. Affects cover and headroom checks.
@export_range(0.5, 2.0, 0.1) var crouch_height: float = 1.25
## Camera height in metres when standing. Independent of collision — controls eye level.
@export_range(1.0, 2.5, 0.05) var standing_eye_height: float = 1.78
## Camera height in metres when crouched. Raise this if the view feels too low.
@export_range(0.8, 2.0, 0.05) var crouch_eye_height: float = 1.45
## Radius of the capsule collision shape in metres.
@export_range(0.1, 1.0, 0.05) var capsule_radius: float = 0.35
## Seconds to tween between standing and crouched. Higher = slower, smoother transition.
@export_range(0.1, 1.0, 0.01) var crouch_duration: float = 0.42

@export_group("Input")
## Lock and hide the mouse cursor when the scene starts (FPS mode).
@export var capture_mouse_on_start: bool = true

var _head: Node3D
var _camera: Camera3D
var _collision_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _stance_tween: Tween
var _pitch_degrees: float = 0.0
var _current_height: float = 2.0
var _wants_crouch: bool = false
var is_concealed: bool = false

var _concealment_mesh: MeshInstance3D
var _concealment_timer: Timer
var _concealment_status: ParticleStatusVfx
var _sprint_noise_timer: float = 0.0


func get_crouch_blend() -> float:
	return inverse_lerp(standing_height, crouch_height, _current_height)


func get_detection_chest_height() -> float:
	var blend: float = get_crouch_blend()
	return lerpf(0.55, 1.0, 1.0 - blend)


func _ready() -> void:
	_head = get_node_or_null("Head") as Node3D
	_camera = get_node_or_null("Head/Camera3D") as Camera3D
	_collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	_concealment_mesh = get_node_or_null("ConcealmentDebug") as MeshInstance3D
	_concealment_timer = Timer.new()
	_concealment_timer.one_shot = true
	_concealment_timer.timeout.connect(_on_concealment_timeout)
	add_child(_concealment_timer)
	if _concealment_mesh != null:
		_concealment_mesh.visible = false
	if _collision_shape != null:
		_capsule = _collision_shape.shape as CapsuleShape3D
	_current_height = standing_height
	_apply_stance_height(_current_height)
	if _camera != null:
		_camera.fov = base_fov
	if capture_mouse_on_start:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_max_angle = deg_to_rad(floor_max_angle_degrees)
	floor_snap_length = floor_snap_distance
	floor_stop_on_slope = false
	floor_constant_speed = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.physical_keycode == Key.KEY_F11:
			GameSettings.toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_mouse_capture"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_rotate_look(motion.relative, mouse_sensitivity)


func _physics_process(delta: float) -> void:
	_update_crouch_state()

	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("movement"):
		_try_context_movement()

	var look_vec: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look_vec.length_squared() > 0.0:
		_rotate_look(look_vec * gamepad_look_speed * delta, 1.0)

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backwards")
	var move_dir: Vector3 = (global_transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var speed: float = walk_speed
	var crouch_blend: float = inverse_lerp(standing_height, crouch_height, _current_height)
	speed *= lerpf(1.0, crouch_multiplier, crouch_blend)
	if crouch_blend < 0.01 and Input.is_action_pressed("sprint"):
		speed *= sprint_multiplier

	var target_velocity: Vector2 = Vector2(move_dir.x, move_dir.z) * speed
	_apply_horizontal_movement(target_velocity, delta)
	_update_sprint_noise(delta, crouch_blend, input_vec.length_squared() > 0.001)
	_update_camera_fov(delta, crouch_blend, input_vec.length_squared() > 0.001)

	move_and_slide()
	if is_on_floor():
		velocity.y = 0.0


func _try_context_movement() -> void:
	# Future: contextual vault, mantle, climb (Hitman-style). Not implemented in MVP.
	pass


func _update_sprint_noise(delta: float, crouch_blend: float, is_moving: bool) -> void:
	if crouch_blend >= 0.01 or not Input.is_action_pressed("sprint") or not is_moving:
		_sprint_noise_timer = 0.0
		return
	_sprint_noise_timer -= delta
	if _sprint_noise_timer > 0.0:
		return
	_sprint_noise_timer = 0.45
	var bus: Node = get_node_or_null("/root/SoundEventBus")
	if bus != null and bus.has_method("emit_sound"):
		bus.call("emit_sound", global_position, 5.0, 0.2, "sprint", self)


func _update_camera_fov(delta: float, crouch_blend: float, is_moving: bool) -> void:
	if _camera == null:
		return

	var sprinting: bool = (
		crouch_blend < 0.01
		and Input.is_action_pressed("sprint")
		and is_moving
	)
	var target_fov: float = sprint_fov if sprinting else base_fov
	_camera.fov = lerpf(_camera.fov, target_fov, fov_lerp_speed * delta)


func _apply_horizontal_movement(target_velocity: Vector2, delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
		if target_velocity.length_squared() > 0.001:
			velocity.x = target_velocity.x
			velocity.z = target_velocity.y
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_stop_rate * delta)
			velocity.z = move_toward(velocity.z, 0.0, ground_stop_rate * delta)
	else:
		var current: Vector2 = Vector2(velocity.x, velocity.z)
		current = current.move_toward(target_velocity, air_acceleration * delta)
		velocity.x = current.x
		velocity.z = current.y


func _update_crouch_state() -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch")
	if wants_crouch:
		if not _wants_crouch:
			_wants_crouch = true
			_tween_stance_height(crouch_height)
	elif _wants_crouch and _has_headroom():
		_wants_crouch = false
		_tween_stance_height(standing_height)


func _tween_stance_height(target_height: float) -> void:
	if _stance_tween != null:
		_stance_tween.kill()

	_stance_tween = create_tween()
	_stance_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_stance_tween.set_ease(Tween.EASE_IN_OUT)
	_stance_tween.set_trans(Tween.TRANS_CUBIC)
	_stance_tween.tween_method(_apply_stance_height, _current_height, target_height, crouch_duration)


func _apply_stance_height(total_height: float) -> void:
	_current_height = total_height
	var stance_blend: float = inverse_lerp(crouch_height, standing_height, total_height)

	if _capsule != null:
		_capsule.radius = capsule_radius
		_capsule.height = maxf(total_height - capsule_radius * 2.0, 0.01)

	if _collision_shape != null:
		_collision_shape.position.y = total_height * 0.5

	if _head != null:
		_head.position.y = lerpf(crouch_eye_height, standing_eye_height, stance_blend)


func _has_headroom() -> bool:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3.UP * crouch_height
	var to: Vector3 = global_position + Vector3.UP * standing_height
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	return space_state.intersect_ray(query).is_empty()


func apply_concealment(duration: float) -> void:
	is_concealed = true
	if _concealment_mesh != null:
		_concealment_mesh.visible = false
	if _concealment_status != null:
		_concealment_status.queue_free()
		_concealment_status = null
	_concealment_status = SpellVfx.attach_shimmer_status(self, Vector3(0.0, 1.0, 0.0), duration)
	_concealment_timer.start(duration)


func _on_concealment_timeout() -> void:
	is_concealed = false
	if _concealment_status != null:
		_concealment_status.queue_free()
		_concealment_status = null
	if _concealment_mesh != null:
		_concealment_mesh.visible = false


func _rotate_look(relative: Vector2, sensitivity: float) -> void:
	rotate_y(deg_to_rad(-relative.x * sensitivity))

	_pitch_degrees = clampf(_pitch_degrees - relative.y * sensitivity, min_pitch_degrees, max_pitch_degrees)
	if _head != null:
		_head.rotation_degrees.x = _pitch_degrees
