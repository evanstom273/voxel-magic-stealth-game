extends Node
class_name PlayerVisibility

@export var base_modifier: float = 1.0
@export var dark_modifier: float = 0.4
@export var bright_modifier: float = 1.25
@export var torch_modifier: float = 1.25
@export var concealment_multiplier: float = 0.0

var _body: CharacterBody3D
var _active_zone_modifier: float = 1.0
var _torch_on: bool = false
var _concealed: bool = false


func _ready() -> void:
	_body = _find_body()


func _physics_process(_delta: float) -> void:
	_update_torch_state()
	_update_concealment_state()
	_update_zone_modifier()


func get_range_multiplier() -> float:
	if _concealed:
		return concealment_multiplier
	var modifier: float = base_modifier * _active_zone_modifier
	if _torch_on:
		modifier *= torch_modifier
	return modifier


func get_detection_rate_multiplier() -> float:
	return get_range_multiplier()


func is_detection_blocked() -> bool:
	return _concealed and concealment_multiplier <= 0.01


func get_visibility_label() -> String:
	if _concealed:
		return "concealed"
	if _active_zone_modifier < 0.75:
		return "dark"
	if _active_zone_modifier > 1.1 or _torch_on:
		return "bright"
	return "normal"


func _update_torch_state() -> void:
	_torch_on = false
	if _body == null:
		return
	var wand: WandViewmodel = _body.get_node_or_null("Head/Camera3D/WandViewmodel") as WandViewmodel
	if wand != null:
		_torch_on = wand.is_torch_enabled()


func _update_concealment_state() -> void:
	_concealed = false
	if _body is PlayerController:
		_concealed = (_body as PlayerController).is_concealed


func _update_zone_modifier() -> void:
	_active_zone_modifier = 1.0
	if _body == null:
		return
	var best_priority: int = 0
	for node: Node in _body.get_tree().get_nodes_in_group("visibility_zones"):
		if node is VisibilityZone:
			var zone: VisibilityZone = node as VisibilityZone
			if not zone.overlaps_body(_body):
				continue
			var priority: int = _zone_priority(zone.zone_type)
			if priority >= best_priority:
				best_priority = priority
				_active_zone_modifier = _modifier_for_zone(zone.zone_type)


func _zone_priority(zone_type: VisibilityZone.ZoneType) -> int:
	match zone_type:
		VisibilityZone.ZoneType.BRIGHT:
			return 3
		VisibilityZone.ZoneType.DARK:
			return 2
		_:
			return 1


func _modifier_for_zone(zone_type: VisibilityZone.ZoneType) -> float:
	match zone_type:
		VisibilityZone.ZoneType.DARK:
			return dark_modifier
		VisibilityZone.ZoneType.BRIGHT:
			return bright_modifier
		_:
			return base_modifier


func _find_body() -> CharacterBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is CharacterBody3D:
			return current as CharacterBody3D
		current = current.get_parent()
	return null
