extends RefCounted
class_name SpellContext

var caster: Node3D
var camera: Camera3D
var hit_point: Vector3 = Vector3.ZERO
var hit_normal: Vector3 = Vector3.UP
var collider: Object = null
var hit_distance: float = 0.0
var has_hit: bool = false


func get_collider_node() -> Node:
	if collider is Node:
		return collider as Node
	return null
