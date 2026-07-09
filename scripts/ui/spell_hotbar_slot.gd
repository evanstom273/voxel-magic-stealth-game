extends PanelContainer
class_name SpellHotbarSlot

@onready var _icon: TextureRect = %Icon
@onready var _key_label: Label = %KeyLabel
@onready var _cooldown: ColorRect = %CooldownOverlay
@onready var _selection: Panel = %SelectionBorder


func _ready() -> void:
	_cooldown.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cooldown.offset_left = 0.0
	_cooldown.offset_top = 0.0
	_cooldown.offset_right = 0.0
	_cooldown.offset_bottom = 0.0
	_selection.set_anchors_preset(Control.PRESET_FULL_RECT)
	_selection.offset_left = 0.0
	_selection.offset_top = 0.0
	_selection.offset_right = 0.0
	_selection.offset_bottom = 0.0


func setup(slot_index: int, icon: Texture2D) -> void:
	_key_label.text = str(slot_index + 1)
	_icon.texture = icon
	set_selected(false)
	set_cooldown_fraction(0.0)


func set_selected(selected: bool) -> void:
	_selection.visible = selected


func set_cooldown_fraction(remaining_fraction: float) -> void:
	var clamped: float = clampf(remaining_fraction, 0.0, 1.0)
	_cooldown.visible = clamped > 0.001
	if not _cooldown.visible:
		return
	_cooldown.anchor_top = 0.0
	_cooldown.anchor_bottom = clamped
	_cooldown.offset_top = 0.0
	_cooldown.offset_bottom = 0.0


func set_affordable(affordable: bool) -> void:
	if _icon == null:
		return
	_icon.modulate = Color(1.0, 1.0, 1.0, 1.0) if affordable else Color(0.45, 0.45, 0.45, 0.65)
