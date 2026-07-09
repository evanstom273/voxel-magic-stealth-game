extends Node
class_name PlayerConsumables

signal estus_changed(count: int)
signal ashen_changed(count: int)
signal use_failed(reason: String)

@export var estus_charges: int = 3
@export var ashen_charges: int = 4
@export var estus_heal_amount: float = 40.0
@export var ashen_fp_restore_amount: float = 30.0
@export var use_cooldown: float = 0.5

var _vitals: PlayerVitals
var _cooldown_timer: float = 0.0


func _ready() -> void:
	_vitals = _find_vitals()
	set_process_unhandled_input(true)
	estus_changed.emit(estus_charges)
	ashen_changed.emit(ashen_charges)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use_estus"):
		try_use_estus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_ashen_estus"):
		try_use_ashen_estus()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)


func try_use_estus() -> bool:
	if _vitals == null:
		use_failed.emit("Vitals not ready")
		return false
	if _cooldown_timer > 0.0:
		use_failed.emit("Flask cooling down")
		return false
	if estus_charges <= 0:
		use_failed.emit("No Estus flasks left")
		return false
	if _vitals.is_hp_full():
		use_failed.emit("HP already full")
		return false

	estus_charges -= 1
	_vitals.restore_hp(estus_heal_amount)
	_cooldown_timer = use_cooldown
	estus_changed.emit(estus_charges)
	return true


func try_use_ashen_estus() -> bool:
	if _vitals == null:
		use_failed.emit("Vitals not ready")
		return false
	if _cooldown_timer > 0.0:
		use_failed.emit("Flask cooling down")
		return false
	if ashen_charges <= 0:
		use_failed.emit("No Ashen Estus left")
		return false
	if _vitals.is_fp_full():
		use_failed.emit("FP already full")
		return false

	ashen_charges -= 1
	_vitals.restore_fp(ashen_fp_restore_amount)
	_cooldown_timer = use_cooldown
	ashen_changed.emit(ashen_charges)
	return true


func _find_vitals() -> PlayerVitals:
	var current: Node = get_parent()
	if current == null:
		return null
	return current.get_node_or_null("PlayerVitals") as PlayerVitals
