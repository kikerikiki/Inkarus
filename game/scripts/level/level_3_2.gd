extends Node2D

@export var world_id: int = 3
@export var level_id: int = 2

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var exit_door = $ExitDoor

@onready var platforms = [
	$RedactedPlatform,
	$RedactedPlatform2,
	$RedactedPlatform3,
	$RedactedPlatform4,
	$RedactedPlatform5,
	$RedactedPlatform6,
]

var total_platforms: int = 0
var soaked_platforms: int = 0

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	exit_door.visible = false
	if exit_door.has_node("CollisionShape2D"):
		exit_door.get_node("CollisionShape2D").disabled = true

	total_platforms = platforms.size()
	for p in platforms:
		p.soaked.connect(_on_platform_soaked)
	
	print("Warte auf ", total_platforms, " Plattformen")

func _on_platform_soaked():
	soaked_platforms += 1
	print("Aufgedeckt: ", soaked_platforms, "/", total_platforms)
	if soaked_platforms >= total_platforms:
		_reveal_exit()

func _reveal_exit():
	exit_door.visible = true
	if exit_door.has_node("CollisionShape2D"):
		exit_door.get_node("CollisionShape2D").disabled = false
	exit_door.modulate.a = 0
	var tw = create_tween()
	tw.tween_property(exit_door, "modulate:a", 1.0, 0.8)
	print("Alle Beweise vernichtet – Ausgang offen!")
