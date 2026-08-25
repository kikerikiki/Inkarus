extends Area2D

@export var kill_ink_amount: float = 99999.0  # genug für sofort 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is Player:
		Ink.damage(kill_ink_amount)   # triggert dein Ink.game_over bei 0
