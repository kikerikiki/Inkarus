extends Node2D
@export var world_id: int = 4
@export var level_id: int = 6

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI

@onready var platform1 = $Platform
@onready var platform2 = $Platform2
@onready var platform3 = $Platform3
@onready var gear1 = $gear_missing_tooth
@onready var gear2 = $gear_missing_tooth2
@onready var gear3 = $gear_missing_tooth3

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	# Gear → Platform verbinden
	gear1.rotation_changed.connect(_on_gear1_rotation)
	gear2.rotation_changed.connect(_on_gear2_rotation)
	gear3.rotation_changed.connect(_on_gear3_rotation)

	gear1.gear_stopped.connect(func(): pass)  # Plattform bleibt wo sie ist
	gear2.gear_stopped.connect(func(): pass)
	gear3.gear_stopped.connect(func(): pass)
	
	$Platform/CollisionShape2D.one_way_collision = false
	$Platform2/CollisionShape2D.one_way_collision = false
	$Platform3/CollisionShape2D.one_way_collision = false
	

func _on_gear1_rotation(angle: float):
	platform1.rotation = angle

func _on_gear2_rotation(angle: float):
	platform2.rotation = angle

func _on_gear3_rotation(angle: float):
	platform3.rotation = angle
