extends Node2D

@export var world_id: int = 3
@export var level_id: int = 4

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var desk_lamp = $DeskLamp

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	desk_lamp.start_swinging()
