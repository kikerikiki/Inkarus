extends Node2D

@export var world_id: int = 3
@export var level_id: int = 6

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var pressure_plate = $PressurePlate
@onready var desk_lamp = $CanvasLayer2/DeskLamp

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	pressure_plate.toggled.connect(_on_plate_toggled)

func _on_plate_toggled(is_pressed: bool):
	if is_pressed:
		desk_lamp.start_swinging()
	else:
		desk_lamp.stop_swinging()
