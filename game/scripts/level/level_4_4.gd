extends Node2D
@export var world_id: int = 4
@export var level_id: int = 4
@export var rotation_speed: float = 1.0  # Rad/Sek, negativ = andersrum

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var forbidden_zone = $Forbidden_Zone

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

func _process(delta: float) -> void:
	forbidden_zone.rotation += rotation_speed * delta
