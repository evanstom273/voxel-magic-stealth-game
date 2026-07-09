extends Control
class_name ResourceBars

const ESTUS_ICON := preload("res://assets/ui/icons/estus.svg")
const ASHEN_ICON := preload("res://assets/ui/icons/ashen_estus.svg")

@onready var _hp_bar: ProgressBar = %HpBar
@onready var _fp_bar: ProgressBar = %FpBar
@onready var _estus_icon: TextureRect = %EstusIcon
@onready var _estus_count: Label = %EstusCount
@onready var _ashen_icon: TextureRect = %AshenIcon
@onready var _ashen_count: Label = %AshenCount


func _ready() -> void:
	_estus_icon.texture = ESTUS_ICON
	_ashen_icon.texture = ASHEN_ICON


func bind_player(player: Node) -> void:
	if player == null:
		return
	var vitals: PlayerVitals = player.get_node_or_null("PlayerVitals") as PlayerVitals
	var consumables: PlayerConsumables = player.get_node_or_null("PlayerConsumables") as PlayerConsumables
	if vitals != null:
		vitals.hp_changed.connect(_on_hp_changed)
		vitals.fp_changed.connect(_on_fp_changed)
		_on_hp_changed(vitals.current_hp, vitals.max_hp)
		_on_fp_changed(vitals.current_fp, vitals.max_fp)
	if consumables != null:
		consumables.estus_changed.connect(_on_estus_changed)
		consumables.ashen_changed.connect(_on_ashen_changed)
		_on_estus_changed(consumables.estus_charges)
		_on_ashen_changed(consumables.ashen_charges)


func _on_hp_changed(current: float, maximum: float) -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = maximum
	_hp_bar.value = current


func _on_fp_changed(current: float, maximum: float) -> void:
	if _fp_bar == null:
		return
	_fp_bar.max_value = maximum
	_fp_bar.value = current


func _on_estus_changed(count: int) -> void:
	if _estus_count != null:
		_estus_count.text = str(count)


func _on_ashen_changed(count: int) -> void:
	if _ashen_count != null:
		_ashen_count.text = str(count)
