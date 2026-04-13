extends Node2D

@export var world_id: int = 2
@export var level_id: int = 7

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var pressure_plate = $PressurePlate
@onready var boulder = $Boulder

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	if boulder is RigidBody2D:
		boulder.freeze = true
		boulder.body_entered.connect(_on_boulder_collided)
	
	pressure_plate.body_entered.connect(_on_pressure_plate_triggered)

func _on_pressure_plate_triggered(body: Node) -> void:
	if body is Player or body.is_in_group("ink_objects") or body.is_in_group("actors"):
		if boulder is RigidBody2D and boulder.freeze:
			boulder.set_deferred("freeze", false)
			await get_tree().create_timer(1.0).timeout
			if is_instance_valid(boulder):
				boulder.apply_central_impulse(Vector2(1500, 0))

func _on_boulder_collided(body: Node) -> void:
	if body is CollisionObject2D:
		# Prüfen ob Bit 7 (Layer 7) aktiv ist
		if body.collision_layer & (1 << 6):
			print("Eraser zerstört!")
			body.queue_free()
