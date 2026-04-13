extends Node2D
class_name Eraser

@export var damage_amount: float = 25.0
@export var damage_cooldown: float = 0.5
@export var erase_ink_objects := true

@onready var area: Area2D = $Area2D

var _can_hit := true

func _ready() -> void:
	area.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not _can_hit:
		return

	# 1) Player = Ink Schaden
	if body is Player:
		Ink.damage(damage_amount)
		_start_cooldown()
		return

	# 2) Echo/Statue/etc löschen
	if erase_ink_objects and body.is_in_group("ink_objects"):
		# optional: kleine FX / Sound hier
		body.queue_free()
		_start_cooldown()

func _start_cooldown() -> void:
	_can_hit = false
	await get_tree().create_timer(damage_cooldown).timeout
	_can_hit = true
