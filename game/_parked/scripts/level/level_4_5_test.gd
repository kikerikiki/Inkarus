extends Node2D

@export var world_id: int = 4
@export var level_id: int = 95

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	player.grid_snap_enabled = true
