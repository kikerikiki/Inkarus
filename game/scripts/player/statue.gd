extends RigidBody2D
class_name Statue

@onready var anim = $Sprite2D
var facing_sign := 1

func _ready() -> void:
	# Gruppen zuweisen
	add_to_group("actors")
	add_to_group("ink_objects")
	add_to_group("statue")
	
	# PHYSIK-FIX: Schlafmodus deaktivieren
	sleeping = false
	can_sleep = false
	
	# Wir stellen den Freeze-Mode auf Kinematic, 
	# das wird von Areas (Druckplatten) viel besser erkannt als Static.
	freeze = true
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	
	# Da constant_linear_velocity nicht geht, triggern wir die 
	# Area2D manuell durch einen winzigen Impuls oder Positions-Update
	_wake_up_area()

func _wake_up_area() -> void:
	# Ein winziger Versatz (0.001 Pixel) reicht oft schon, 
	# damit die Area2D merkt: "Oh, hier ist ein neuer Body!"
	global_position.y += 0.001
	
	# Falls das nicht reicht, schubsen wir die Physik-Engine kurz an
	apply_central_impulse(Vector2.ZERO)

func set_facing(sign_dir: int) -> void:
	facing_sign = 1 if sign_dir >= 0 else -1
	if anim:
		anim.flip_h = (facing_sign == -1)

func dissolve() -> void:
	queue_free()
