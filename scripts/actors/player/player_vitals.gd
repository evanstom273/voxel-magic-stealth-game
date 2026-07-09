extends Node
class_name PlayerVitals

signal hp_changed(current: float, maximum: float)
signal fp_changed(current: float, maximum: float)
signal died

@export var max_hp: float = 100.0
@export var max_fp: float = 100.0

var current_hp: float = 100.0
var current_fp: float = 100.0


func _ready() -> void:
	current_hp = max_hp
	current_fp = max_fp
	hp_changed.emit(current_hp, max_hp)
	fp_changed.emit(current_fp, max_fp)


func spend_fp(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if current_fp < amount:
		return false
	current_fp -= amount
	fp_changed.emit(current_fp, max_fp)
	return true


func restore_fp(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var before: float = current_fp
	current_fp = minf(current_fp + amount, max_fp)
	var restored: float = current_fp - before
	if restored > 0.0:
		fp_changed.emit(current_fp, max_fp)
	return restored


func take_damage(amount: float) -> void:
	if amount <= 0.0 or current_hp <= 0.0:
		return
	current_hp = maxf(current_hp - amount, 0.0)
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0.0:
		died.emit()


func restore_hp(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var before: float = current_hp
	current_hp = minf(current_hp + amount, max_hp)
	var restored: float = current_hp - before
	if restored > 0.0:
		hp_changed.emit(current_hp, max_hp)
	return restored


func is_fp_full() -> bool:
	return current_fp >= max_fp


func is_hp_full() -> bool:
	return current_hp >= max_hp


func can_afford_fp(amount: float) -> bool:
	return current_fp >= amount


func get_current_fp() -> float:
	return current_fp
