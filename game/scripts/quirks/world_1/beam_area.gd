@tool
extends Area2D

@export var player_slow_mult := 0.55 
@export var echo_dry_mult := 4.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).speed_mult = player_slow_mult
	elif body is Echo:
		(body as Echo).dry_mult = echo_dry_mult

func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).speed_mult = 1.0
	elif body is Echo:
		(body as Echo).dry_mult = 1.0
