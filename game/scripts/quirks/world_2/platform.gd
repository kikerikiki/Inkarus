@tool # Damit man die Änderung sofort im Editor sieht
extends StaticBody2D

var _shape_cache: Shape2D = null

@export var collision_enabled: bool = true:
	set(value):
		collision_enabled = value
		_update_collision()

@onready var collision_shape = $CollisionShape2D

func _ready() -> void:
	_update_collision()
				 


func _update_collision() -> void:
	if not is_instance_valid(collision_shape):
		return
	if collision_enabled:
		if _shape_cache != null:
			collision_shape.shape = _shape_cache
	else:
		if collision_shape.shape != null:
			_shape_cache = collision_shape.shape
			collision_shape.shape = null
