extends Node2D

@export var world_id: int = 3
@export var level_id: int = 7

@export var lamp_move_right: float = 375.0  
@export var lamp_move_left: float = 300.0
@export var lamp_move_right_plate3: float = 100.0 
@export var lamp_move_duration: float = 2.0 

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var desk_lamp = $DeskLamp
@onready var pressure_plate  = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2
@onready var pressure_plate3 = $PressurePlate3
@onready var exit_door = $ExitDoor

var _lamp_base_x: float
var _lamp_tween: Tween

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	_lamp_base_x = desk_lamp.position.x

	exit_door.visible = false
	if exit_door.has_node("CollisionShape2D"):
		exit_door.get_node("CollisionShape2D").disabled = true

	pressure_plate.toggled.connect(_on_plate1_toggled)
	pressure_plate2.toggled.connect(_on_plate2_toggled)
	pressure_plate3.toggled.connect(_on_plate3_toggled)

func _move_lamp_to(target_x: float):
	if _lamp_tween:
		_lamp_tween.kill()
	_lamp_tween = create_tween()
	_lamp_tween.tween_property(desk_lamp, "position:x", target_x, lamp_move_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_plate1_toggled(is_pressed: bool):
	if is_pressed:
		_move_lamp_to(_lamp_base_x + lamp_move_right)
	else:
		_move_lamp_to(_lamp_base_x)

func _on_plate2_toggled(is_pressed: bool):
	if is_pressed:
		_move_lamp_to(_lamp_base_x - lamp_move_left)
	else:
		_move_lamp_to(_lamp_base_x)

func _on_plate3_toggled(is_pressed: bool):
	if is_pressed:
		_move_lamp_to(_lamp_base_x + lamp_move_right_plate3)
		_reveal_exit()
	else:
		_move_lamp_to(_lamp_base_x)

func _reveal_exit():
	exit_door.visible = true
	if exit_door.has_node("CollisionShape2D"):
		exit_door.get_node("CollisionShape2D").disabled = false
	exit_door.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(exit_door, "modulate:a", 1.0, 0.8)
