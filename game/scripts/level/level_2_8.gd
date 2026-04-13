extends Node2D

@export var world_id: int = 2
@export var level_id: int = 8

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI

# Referenz auf die falsche Tür
@onready var exit_door_2 = $ExitDoor2 

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	
	Ink.register(hud, player, gameoverui)
	
	# Fata Morgana Logik für ExitDoor2
	_make_door_fake()

func _make_door_fake() -> void:
	if exit_door_2:
		# 1. Physikalisch deaktivieren (Wichtig!)
		# Wir schalten das Monitoring aus, damit sie keine Körper mehr erkennt
		if exit_door_2 is Area2D:
			exit_door_2.monitoring = false
			exit_door_2.monitorable = false
		
		# Falls es ein StaticBody ist, deaktivieren wir die CollisionShape
		for child in exit_door_2.get_children():
			if child is CollisionShape2D or child is CollisionPolygon2D:
				child.set_deferred("disabled", true)
		

		
		print("DEBUG: ExitDoor2 ist nun eine Fata Morgana (deaktiviert).")
