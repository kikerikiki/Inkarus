extends CharacterBody2D
class_name FlattenedEcho

@export var gravity = 500.0

func _ready():
	add_to_group("ink_objects")
	add_to_group("echo")

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0

	move_and_slide()
