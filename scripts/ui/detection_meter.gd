extends Control
class_name DetectionMeter

@onready var _detection_bar: ProgressBar = %DetectionBar
@onready var _detection_label: Label = %DetectionLabel
@onready var _visibility_label: Label = %VisibilityLabel

var _player_visibility: PlayerVisibility
var _pulse_time: float = 0.0


func _ready() -> void:
	set_process(true)


func bind_player(player: Node) -> void:
	if player == null:
		return
	_player_visibility = player.get_node_or_null("PlayerVisibility") as PlayerVisibility


func _process(delta: float) -> void:
	_update_detection(delta)
	_update_visibility()


func _update_detection(delta: float) -> void:
	if _detection_bar == null:
		return
	var level: float = _get_max_detection_level()
	_detection_bar.value = level * 100.0
	var fill: StyleBoxFlat = _detection_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill != null:
		fill.bg_color = _color_for_level(level)
	if level >= 0.75:
		_pulse_time += delta * 6.0
		var pulse: float = 0.85 + sin(_pulse_time) * 0.15
		modulate.a = pulse
	else:
		_pulse_time = 0.0
		modulate.a = 1.0
	if _detection_label != null:
		if level <= 0.01:
			_detection_label.text = "Detection"
		elif level < 0.75:
			_detection_label.text = "Detection — noticed"
		else:
			_detection_label.text = "Detection — ALERT"


func _update_visibility() -> void:
	if _visibility_label == null:
		return
	if _player_visibility == null:
		_visibility_label.text = "Visibility: Normal"
		return
	var label: String = _player_visibility.get_visibility_label()
	_visibility_label.text = "Visibility: %s" % label.capitalize()


func _get_max_detection_level() -> float:
	var tree: SceneTree = get_tree()
	if tree == null:
		return 0.0
	var max_level: float = 0.0
	for node: Node in tree.get_nodes_in_group("guards"):
		var vision: GuardVision = node.get_node_or_null("GuardVision") as GuardVision
		if vision == null:
			continue
		max_level = maxf(max_level, vision.detection_level)
	return max_level


func _color_for_level(level: float) -> Color:
	if level < 0.35:
		return Color(0.2, 0.78, 0.35, 0.95)
	if level < 0.75:
		return Color(0.92, 0.78, 0.15, 0.95)
	return Color(0.92, 0.22, 0.18, 0.98)
