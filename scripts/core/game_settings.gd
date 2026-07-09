extends Node

signal settings_changed

const SAVE_PATH := "user://game_settings.cfg"

enum WindowModeSetting { WINDOWED, BORDERLESS, FULLSCREEN }
enum QualityPreset { LOW, MEDIUM, HIGH }

const RESOLUTION_PRESETS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

var window_mode: int = WindowModeSetting.WINDOWED
var vsync_enabled: bool = true
var fps_cap: int = 0
var brightness: float = 1.0
var particles_enabled: bool = true
var glow_enabled: bool = true
var shadows_enabled: bool = true
var resolution_index: int = 2
var quality_preset: int = QualityPreset.MEDIUM

var _config := ConfigFile.new()


func _ready() -> void:
	load_settings()
	get_tree().scene_changed.connect(_on_scene_changed)
	get_tree().node_added.connect(_on_node_added)
	call_deferred("apply_all")


func _on_scene_changed() -> void:
	call_deferred("apply_all")


func load_settings() -> void:
	if _config.load(SAVE_PATH) != OK:
		return
	window_mode = int(_config.get_value("display", "window_mode", window_mode))
	vsync_enabled = bool(_config.get_value("display", "vsync_enabled", vsync_enabled))
	fps_cap = int(_config.get_value("display", "fps_cap", fps_cap))
	brightness = float(_config.get_value("display", "brightness", brightness))
	resolution_index = int(_config.get_value("display", "resolution_index", resolution_index))
	particles_enabled = bool(_config.get_value("graphics", "particles_enabled", particles_enabled))
	glow_enabled = bool(_config.get_value("graphics", "glow_enabled", glow_enabled))
	shadows_enabled = bool(_config.get_value("graphics", "shadows_enabled", shadows_enabled))
	quality_preset = int(_config.get_value("graphics", "quality_preset", quality_preset))


func save_settings() -> void:
	_config.set_value("display", "window_mode", window_mode)
	_config.set_value("display", "vsync_enabled", vsync_enabled)
	_config.set_value("display", "fps_cap", fps_cap)
	_config.set_value("display", "brightness", brightness)
	_config.set_value("display", "resolution_index", resolution_index)
	_config.set_value("graphics", "particles_enabled", particles_enabled)
	_config.set_value("graphics", "glow_enabled", glow_enabled)
	_config.set_value("graphics", "shadows_enabled", shadows_enabled)
	_config.set_value("graphics", "quality_preset", quality_preset)
	_config.save(SAVE_PATH)


func apply_all() -> void:
	_apply_window_mode()
	_apply_vsync()
	_apply_fps_cap()
	_apply_brightness()
	_apply_glow()
	_apply_shadows()
	settings_changed.emit()


func apply_quality_preset(preset: int) -> void:
	quality_preset = preset
	match preset:
		QualityPreset.LOW:
			particles_enabled = false
			glow_enabled = false
			shadows_enabled = false
		QualityPreset.MEDIUM:
			particles_enabled = true
			glow_enabled = true
			shadows_enabled = true
		QualityPreset.HIGH:
			particles_enabled = true
			glow_enabled = true
			shadows_enabled = true
	apply_all()
	save_settings()


func toggle_fullscreen() -> void:
	if window_mode == WindowModeSetting.FULLSCREEN:
		window_mode = WindowModeSetting.WINDOWED
	else:
		window_mode = WindowModeSetting.FULLSCREEN
	_apply_window_mode()
	save_settings()
	settings_changed.emit()


func get_window_mode_label(mode: int) -> String:
	match mode:
		WindowModeSetting.WINDOWED:
			return "Windowed"
		WindowModeSetting.BORDERLESS:
			return "Borderless"
		WindowModeSetting.FULLSCREEN:
			return "Fullscreen"
	return "Windowed"


func get_quality_label(preset: int) -> String:
	match preset:
		QualityPreset.LOW:
			return "Low"
		QualityPreset.MEDIUM:
			return "Medium"
		QualityPreset.HIGH:
			return "High"
	return "Medium"


func get_resolution_label(index: int) -> String:
	if index < 0 or index >= RESOLUTION_PRESETS.size():
		return "1920x1080"
	var size: Vector2i = RESOLUTION_PRESETS[index]
	return "%dx%d" % [size.x, size.y]


func _apply_window_mode() -> void:
	match window_mode:
		WindowModeSetting.FULLSCREEN:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		WindowModeSetting.BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			_apply_resolution()
		_:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_apply_resolution()


func _apply_resolution() -> void:
	if window_mode == WindowModeSetting.FULLSCREEN:
		return
	var index: int = clampi(resolution_index, 0, RESOLUTION_PRESETS.size() - 1)
	var size: Vector2i = RESOLUTION_PRESETS[index]
	DisplayServer.window_set_size(size)
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	DisplayServer.window_set_position((screen_size - size) / 2)


func _apply_vsync() -> void:
	var mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)


func _apply_fps_cap() -> void:
	Engine.max_fps = maxi(0, fps_cap)


func _apply_brightness() -> void:
	var env_node: WorldEnvironment = _find_world_environment()
	if env_node == null or env_node.environment == null:
		return
	env_node.environment.adjustment_enabled = true
	env_node.environment.adjustment_brightness = brightness


func _apply_glow() -> void:
	var env_node: WorldEnvironment = _find_world_environment()
	if env_node == null or env_node.environment == null:
		return
	env_node.environment.glow_enabled = glow_enabled


func _apply_shadows() -> void:
	for node: Node in get_tree().get_nodes_in_group("main_sun"):
		if node is DirectionalLight3D:
			(node as DirectionalLight3D).shadow_enabled = shadows_enabled


func _find_world_environment() -> WorldEnvironment:
	for node: Node in get_tree().get_nodes_in_group("world_environment"):
		if node is WorldEnvironment:
			return node as WorldEnvironment
	return null


func _on_node_added(node: Node) -> void:
	if node.is_in_group("world_environment") and node is WorldEnvironment:
		call_deferred("_apply_brightness")
		call_deferred("_apply_glow")
	elif node.is_in_group("main_sun") and node is DirectionalLight3D:
		call_deferred("_apply_shadows")
