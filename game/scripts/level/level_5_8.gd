extends Node2D
@export var world_id: int = 5
@export var level_id: int = 8

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var pressure_plate = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2
@onready var pressure_plate3 = $PressurePlate3
@onready var pressure_plate4 = $PressurePlate4
@onready var tape_strip4 = $TapeSrip4
@onready var tape_strip6 = $TapeSrip6
@onready var exit_door = $ExitDoor
@onready var tilemap = $World1TileSet
@onready var cardboard_platforms = [
	$CardboardPlatform2, $CardboardPlatform3, $CardboardPlatform4,
	$CardboardPlatform5, $CardboardPlatform6, $CardboardPlatform7,
	$CardboardPlatform8
]

var _plate1_pressed: bool = false
var _plate2_pressed: bool = false
var _plate3_pressed: bool = false
var _plate4_pressed: bool = false
var _revealed: bool = false
var _revealed2: bool = false

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	# Alles verstecken
	tape_strip4.visible = false
	tape_strip4.process_mode = Node.PROCESS_MODE_DISABLED
	tape_strip6.visible = false
	tape_strip6.process_mode = Node.PROCESS_MODE_DISABLED
	exit_door.visible = false
	exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)
	pressure_plate3.visible = false
	pressure_plate3.process_mode = Node.PROCESS_MODE_DISABLED
	pressure_plate4.visible = false
	pressure_plate4.process_mode = Node.PROCESS_MODE_DISABLED
	for plat in cardboard_platforms:
		plat.visible = false
		plat.process_mode = Node.PROCESS_MODE_DISABLED

	pressure_plate.toggled.connect(func(p): _plate1_pressed = p; _check1())
	pressure_plate2.toggled.connect(func(p): _plate2_pressed = p; _check1())
	pressure_plate3.toggled.connect(func(p): _plate3_pressed = p; _check2())
	pressure_plate4.toggled.connect(func(p): _plate4_pressed = p; _check2())

func _check1() -> void:
	if _plate1_pressed and _plate2_pressed and not _revealed:
		_revealed = true

		# Tiles entfernen
		tilemap.set_cell(0, Vector2i(19, 15), -1)
		tilemap.set_cell(0, Vector2i(20, 15), -1)
		tilemap.set_cell(0, Vector2i(21, 15), -1)

		# Alles einblenden
		var nodes_to_show = [tape_strip4, pressure_plate3, pressure_plate4] + cardboard_platforms
		for node in nodes_to_show:
			node.modulate.a = 0.0
			node.visible = true
			node.process_mode = Node.PROCESS_MODE_INHERIT

		var tween = create_tween().set_parallel(true)
		for node in nodes_to_show:
			tween.tween_property(node, "modulate:a", 1.0, 0.5)\
				.set_trans(Tween.TRANS_SINE)

func _check2() -> void:
	if _plate3_pressed and _plate4_pressed and not _revealed2:
		_revealed2 = true

		# Tiles entfernen
		tilemap.set_cell(0, Vector2i(19, 7), -1)
		tilemap.set_cell(0, Vector2i(19, 6), -1)
		tilemap.set_cell(0, Vector2i(20, 6), -1)
		tilemap.set_cell(0, Vector2i(21, 6), -1)
		tilemap.set_cell(0, Vector2i(21, 7), -1)

		# TapeStrip6 + ExitDoor einblenden
		for node in [tape_strip6, exit_door]:
			node.modulate.a = 0.0
			node.visible = true
			node.process_mode = Node.PROCESS_MODE_INHERIT

		exit_door.get_node("CollisionShape2D").set_deferred("disabled", false)

		var tween = create_tween().set_parallel(true)
		for node in [tape_strip6, exit_door]:
			tween.tween_property(node, "modulate:a", 1.0, 0.5)\
				.set_trans(Tween.TRANS_SINE)
