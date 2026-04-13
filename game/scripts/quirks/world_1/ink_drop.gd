extends Area2D

@export var ink_amount: float = 10.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

# Geschwindigkeit in Grad pro Sekunde (360 = eine volle Umdrehung)
@export var rotation_speed: float = 90.0 

func _process(delta: float) -> void:
	# rotation_degrees ist viel intuitiver als das normale 'rotation' (Radianten)
	rotation_degrees += rotation_speed * delta
	
func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.add_ink(ink_amount)

		$Sprite2D.visible = false
		$PickupBurst.restart()
		$PickupBurst.emitting = true

		await get_tree().create_timer(0.35).timeout
		queue_free()
