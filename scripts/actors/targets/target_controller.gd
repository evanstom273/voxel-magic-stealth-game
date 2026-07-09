extends CharacterBody3D
class_name TargetController

@onready var _receiver: NPCSpellReceiver = $SpellReceiver


func _ready() -> void:
	if _receiver != null:
		_receiver.is_armed = false


func _physics_process(_delta: float) -> void:
	move_and_slide()
