extends PanelContainer
class_name GraphicsSettingsPanel

signal closed

@onready var _window_mode: OptionButton = %WindowModeOption
@onready var _resolution: OptionButton = %ResolutionOption
@onready var _quality: OptionButton = %QualityOption
@onready var _fps_cap: OptionButton = %FpsCapOption
@onready var _vsync: CheckButton = %VsyncCheck
@onready var _brightness: HSlider = %BrightnessSlider
@onready var _particles: CheckButton = %ParticlesCheck
@onready var _glow: CheckButton = %GlowCheck
@onready var _shadows: CheckButton = %ShadowsCheck
@onready var _close_button: Button = %CloseButton

var _syncing: bool = false


func _ready() -> void:
	_populate_options()
	_connect_signals()
	_sync_from_settings()
	GameSettings.settings_changed.connect(_sync_from_settings)


func open_panel() -> void:
	visible = true
	_sync_from_settings()
	mouse_filter = Control.MOUSE_FILTER_STOP


func close_panel() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func _populate_options() -> void:
	_window_mode.clear()
	_window_mode.add_item("Windowed", GameSettings.WindowModeSetting.WINDOWED)
	_window_mode.add_item("Borderless", GameSettings.WindowModeSetting.BORDERLESS)
	_window_mode.add_item("Fullscreen", GameSettings.WindowModeSetting.FULLSCREEN)

	_resolution.clear()
	for i: int in GameSettings.RESOLUTION_PRESETS.size():
		_resolution.add_item(GameSettings.get_resolution_label(i), i)

	_quality.clear()
	_quality.add_item("Low", GameSettings.QualityPreset.LOW)
	_quality.add_item("Medium", GameSettings.QualityPreset.MEDIUM)
	_quality.add_item("High", GameSettings.QualityPreset.HIGH)

	_fps_cap.clear()
	_fps_cap.add_item("Uncapped", 0)
	_fps_cap.add_item("30", 30)
	_fps_cap.add_item("60", 60)
	_fps_cap.add_item("120", 120)
	_fps_cap.add_item("144", 144)


func _connect_signals() -> void:
	_window_mode.item_selected.connect(_on_window_mode_selected)
	_resolution.item_selected.connect(_on_resolution_selected)
	_quality.item_selected.connect(_on_quality_selected)
	_fps_cap.item_selected.connect(_on_fps_cap_selected)
	_vsync.toggled.connect(_on_vsync_toggled)
	_brightness.value_changed.connect(_on_brightness_changed)
	_particles.toggled.connect(_on_particles_toggled)
	_glow.toggled.connect(_on_glow_toggled)
	_shadows.toggled.connect(_on_shadows_toggled)
	_close_button.pressed.connect(close_panel)


func _sync_from_settings() -> void:
	_syncing = true
	_select_by_id(_window_mode, GameSettings.window_mode)
	_select_by_id(_resolution, GameSettings.resolution_index)
	_select_by_id(_quality, GameSettings.quality_preset)
	_select_by_id(_fps_cap, GameSettings.fps_cap)
	_vsync.button_pressed = GameSettings.vsync_enabled
	_brightness.value = GameSettings.brightness
	_particles.button_pressed = GameSettings.particles_enabled
	_glow.button_pressed = GameSettings.glow_enabled
	_shadows.button_pressed = GameSettings.shadows_enabled
	_resolution.disabled = GameSettings.window_mode == GameSettings.WindowModeSetting.FULLSCREEN
	_syncing = false


func _select_by_id(option: OptionButton, id: int) -> void:
	for i: int in option.item_count:
		if option.get_item_id(i) == id:
			option.select(i)
			return


func _save_and_apply() -> void:
	if _syncing:
		return
	GameSettings.apply_all()
	GameSettings.save_settings()


func _on_window_mode_selected(index: int) -> void:
	if _syncing:
		return
	GameSettings.window_mode = _window_mode.get_item_id(index)
	_resolution.disabled = GameSettings.window_mode == GameSettings.WindowModeSetting.FULLSCREEN
	_save_and_apply()


func _on_resolution_selected(index: int) -> void:
	if _syncing:
		return
	GameSettings.resolution_index = _resolution.get_item_id(index)
	_save_and_apply()


func _on_quality_selected(index: int) -> void:
	if _syncing:
		return
	GameSettings.apply_quality_preset(_quality.get_item_id(index))


func _on_fps_cap_selected(index: int) -> void:
	if _syncing:
		return
	GameSettings.fps_cap = _fps_cap.get_item_id(index)
	_save_and_apply()


func _on_vsync_toggled(enabled: bool) -> void:
	if _syncing:
		return
	GameSettings.vsync_enabled = enabled
	_save_and_apply()


func _on_brightness_changed(value: float) -> void:
	if _syncing:
		return
	GameSettings.brightness = value
	_save_and_apply()


func _on_particles_toggled(enabled: bool) -> void:
	if _syncing:
		return
	GameSettings.particles_enabled = enabled
	_save_and_apply()


func _on_glow_toggled(enabled: bool) -> void:
	if _syncing:
		return
	GameSettings.glow_enabled = enabled
	_save_and_apply()


func _on_shadows_toggled(enabled: bool) -> void:
	if _syncing:
		return
	GameSettings.shadows_enabled = enabled
	_save_and_apply()
