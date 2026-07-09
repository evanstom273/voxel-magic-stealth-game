extends Control
class_name RadarDisplay

@export var radar_range: float = 22.0
@export var blip_size: float = 4.0
@export var pulse_interval: float = 3.5
@export var reveal_duration: float = 1.0
@export var ring_expand_duration: float = 0.5

var _player: Node3D
var _pulse_timer: float = 0.0
var _reveal_timer: float = 0.0
var _ring_timer: float = 0.0
var _snapshot_blips: Array[Dictionary] = []


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node3D
	_pulse_timer = pulse_interval
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D

	_pulse_timer += delta
	if _pulse_timer >= pulse_interval:
		_pulse_timer = 0.0
		_trigger_pulse()

	if _reveal_timer > 0.0:
		_reveal_timer = maxf(_reveal_timer - delta, 0.0)
	if _ring_timer > 0.0:
		_ring_timer = maxf(_ring_timer - delta, 0.0)

	if _reveal_timer > 0.0 or _ring_timer > 0.0:
		queue_redraw()


func _trigger_pulse() -> void:
	_snapshot_blips = _capture_blips()
	_reveal_timer = reveal_duration
	_ring_timer = ring_expand_duration
	queue_redraw()


func _capture_blips() -> Array[Dictionary]:
	var blips: Array[Dictionary] = []
	if _player == null:
		return blips

	var player_pos: Vector3 = _player.global_position
	var basis_inverse: Basis = _player.global_transform.basis.inverse()
	var scale: float = (minf(size.x, size.y) * 0.5 - 6.0) / radar_range

	_collect_group_blips(blips, player_pos, basis_inverse, scale, &"guards", Color(1.0, 0.35, 0.35, 0.95))
	_collect_group_blips(blips, player_pos, basis_inverse, scale, &"targets", Color(1.0, 0.82, 0.2, 0.95))
	_collect_group_blips(blips, player_pos, basis_inverse, scale, &"decoys", Color(0.45, 0.75, 1.0, 0.55), 3.0)
	return blips


func _collect_group_blips(
	blips: Array[Dictionary],
	player_pos: Vector3,
	basis_inverse: Basis,
	scale: float,
	group_name: StringName,
	color: Color,
	size_override: float = -1.0
) -> void:
	for node: Node in get_tree().get_nodes_in_group(group_name):
		if not node is Node3D:
			continue
		var body: Node3D = node as Node3D
		if group_name == &"guards":
			var receiver: NPCSpellReceiver = body.get_node_or_null("SpellReceiver") as NPCSpellReceiver
			if receiver != null and not receiver.is_alive:
				continue

		var delta: Vector3 = body.global_position - player_pos
		delta.y = 0.0
		if delta.length() > radar_range:
			continue

		var local_offset: Vector3 = basis_inverse * delta
		var radar_offset: Vector2 = Vector2(local_offset.x, local_offset.z) * scale
		var blip_size_value: float = blip_size if size_override < 0.0 else size_override
		blips.append({
			"offset": radar_offset,
			"color": color,
			"size": blip_size_value,
		})


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return

	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 6.0
	if radius <= 1.0:
		return

	draw_circle(center, radius, Color(0.05, 0.08, 0.12, 0.78))

	var ring_boost: float = 1.0
	if _ring_timer > 0.0:
		ring_boost = 1.0 + (1.0 - _ring_timer / ring_expand_duration) * 0.5
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.35, 0.55, 0.75, 0.65 * ring_boost), 2.0)
	draw_arc(center, radius * 0.5, 0.0, TAU, 32, Color(0.35, 0.55, 0.75, 0.22), 1.0)

	if _ring_timer > 0.0 and ring_expand_duration > 0.0:
		var ring_progress: float = 1.0 - (_ring_timer / ring_expand_duration)
		var expand_radius: float = radius * ring_progress
		var ring_alpha: float = (1.0 - ring_progress) * 0.7
		draw_arc(center, expand_radius, 0.0, TAU, 48, Color(0.4, 0.85, 1.0, ring_alpha), 2.5)

	if _player == null:
		return

	var tip: Vector2 = center + Vector2(0.0, -radius * 0.2)
	var left: Vector2 = center + Vector2(-radius * 0.12, -radius * 0.02)
	var right: Vector2 = center + Vector2(radius * 0.12, -radius * 0.02)
	var forward_wedge: PackedVector2Array = PackedVector2Array([tip, left, right])
	if forward_wedge.size() >= 3:
		draw_colored_polygon(forward_wedge, Color(0.4, 0.85, 1.0, 0.22))
	draw_circle(center, maxf(radius * 0.07, 3.5), Color(0.4, 0.9, 1.0, 0.95))

	if _reveal_timer <= 0.0:
		return

	var blip_alpha: float = clampf(_reveal_timer / reveal_duration, 0.0, 1.0) if reveal_duration > 0.0 else 1.0
	for blip: Dictionary in _snapshot_blips:
		var radar_offset: Vector2 = blip.get("offset", Vector2.ZERO) as Vector2
		var blip_pos: Vector2 = center + radar_offset
		if blip_pos.distance_to(center) > radius:
			blip_pos = center + (blip_pos - center).normalized() * radius
		var color: Color = blip.get("color", Color.WHITE) as Color
		color.a *= blip_alpha
		var blip_radius: float = blip.get("size", blip_size) as float
		draw_circle(blip_pos, blip_radius, color)
