extends Node2D
@export var world_id: int = 5
@export var level_id: int = 4

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var pressure_plate = $PressurePlate
@onready var exit_door = $ExitDoor

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	exit_door.visible = false
	exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)

	pressure_plate.toggled.connect(_on_plate_toggled)

func _on_plate_toggled(is_pressed: bool) -> void:
	if is_pressed:
		exit_door.visible = true
		exit_door.get_node("CollisionShape2D").set_deferred("disabled", false)
		exit_door.modulate.a = 0.0
		var tween = create_tween()
		tween.tween_property(exit_door, "modulate:a", 1.0, 0.4)
	else:
		var tween = create_tween()
		tween.tween_property(exit_door, "modulate:a", 0.0, 0.4)
		tween.tween_callback(func():
			exit_door.visible = false
			exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)
		)
