extends Control
class_name DebugHUD

const SpellHotbarScript := preload("res://scripts/ui/spell_hotbar.gd")
const ResourceBarsScript := preload("res://scripts/ui/resource_bars.gd")

@onready var _status_label: Label = %StatusLabel
@onready var _spell_hotbar: PanelContainer = $SpellHotbar
@onready var _resource_bars: Control = $ResourceBars
@onready var _stealth_status: DetectionMeter = $StealthStatus
@onready var _settings_panel: GraphicsSettingsPanel = $GraphicsSettingsPanel
@onready var _settings_button: Button = %SettingsButton

var _status_clear_timer: Timer
var _settings_open: bool = false
var _mouse_was_captured: bool = true


func _ready() -> void:
	add_to_group("ui_hud")
	_status_clear_timer = Timer.new()
	_status_clear_timer.one_shot = true
	_status_clear_timer.wait_time = 2.5
	_status_clear_timer.timeout.connect(_clear_status)
	add_child(_status_clear_timer)

	if _settings_button != null:
		_settings_button.pressed.connect(_toggle_settings_panel)
	if _settings_panel != null:
		_settings_panel.closed.connect(_on_settings_closed)

	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var caster: PlayerSpellCaster = player.get_node_or_null("PlayerSpellCaster") as PlayerSpellCaster
	if caster == null:
		return
	if _spell_hotbar != null and _spell_hotbar.has_method("bind_caster"):
		_spell_hotbar.bind_caster(caster)
	if _resource_bars != null and _resource_bars.has_method("bind_player"):
		_resource_bars.bind_player(player)
	if _stealth_status != null and _stealth_status.has_method("bind_player"):
		_stealth_status.bind_player(player)
	caster.spell_cast_failed.connect(_on_status_message)
	var consumables: PlayerConsumables = player.get_node_or_null("PlayerConsumables") as PlayerConsumables
	if consumables != null:
		consumables.use_failed.connect(_on_status_message)


func show_mission_message(message: String, duration: float = 0.0) -> void:
	if _status_label == null:
		return
	_status_label.text = message
	if _status_clear_timer == null:
		return
	if duration > 0.0:
		_status_clear_timer.wait_time = duration
		_status_clear_timer.start()
	else:
		_status_clear_timer.stop()


func _on_status_message(reason: String) -> void:
	if _status_label == null:
		return
	_status_label.text = reason
	if _status_clear_timer != null:
		_status_clear_timer.start()


func _clear_status() -> void:
	if _status_label != null:
		_status_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_settings_panel()
		get_viewport().set_input_as_handled()


func _toggle_settings_panel() -> void:
	if _settings_panel == null:
		return
	if _settings_open:
		_close_settings_panel()
	else:
		_open_settings_panel()


func _open_settings_panel() -> void:
	_settings_open = true
	_mouse_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_settings_panel.open_panel()


func _close_settings_panel() -> void:
	_settings_open = false
	_settings_panel.close_panel()
	if _mouse_was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_settings_closed() -> void:
	_settings_open = false
	if _mouse_was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
