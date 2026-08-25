extends Area2D

func _ready() -> void:
	add_to_group("ladder")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	print("entered")
	if body is Player:
		body.set_on_ladder(true)

func _on_body_exited(body: Node) -> void:
	if body is Player:
		body.set_on_ladder(false)
