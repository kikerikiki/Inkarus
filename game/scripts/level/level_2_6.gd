extends Node2D

@export var world_id: int = 2
@export var level_id: int = 6

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var sand_area = $SandArea 
@onready var tilemap = $World1TileSet

var area_cleared = false

# Definition des Bereichs (X: 7, Y: 12 bis 21)
const TARGET_X = 8
const START_Y = 11
const END_Y = 21

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	# Signal der PressurePlate verbinden
	if has_node("PressurePlate"):
		$PressurePlate.body_entered.connect(_on_pressure_plate_triggered)

func _on_pressure_plate_triggered(body: Node) -> void:
	# Wenn Player, Echo oder Statue die Platte berühren...
	if body is Player or body.is_in_group("ink_objects") or body.is_in_group("actors"):
		# ...und die Tiles noch da sind:
		if not area_cleared:
			_remove_tiles_permanently()

func _remove_tiles_permanently() -> void:
	area_cleared = true
	
	# Tiles im Bereich löschen
	for y in range(START_Y, END_Y + 1):
		tilemap.set_cell(0, Vector2i(TARGET_X, y), -1)
	
	# Sandfüllung starten
	if sand_area and sand_area.has_method("start_filling"):
		sand_area.start_filling()
	
	# Optional: Ein kleiner Sound oder Effekt hier?
	print("Falle ausgelöst! Tiles permanent entfernt.")
