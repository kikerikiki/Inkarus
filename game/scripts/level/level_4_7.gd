extends Node2D
@export var world_id: int = 4
@export var level_id: int = 7
@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var magnetic_field = $MagneticField
@onready var magnetic_field2 = $MagneticField2
@onready var pressure_plate = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2
@onready var pressure_plate3 = $PressurePlate3
@onready var pressure_plate4 = $PressurePlate4
@onready var exit_door = $ExitDoor

var _plate1_pressed: bool = false
var _plate2_pressed: bool = false
var _plate3_pressed: bool = false
var _plate4_pressed: bool = false

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	player.grid_snap_enabled = true

	magnetic_field.set_active(false)
	magnetic_field2.set_active(false)
	magnetic_field.max_radius = 99999.0
	magnetic_field2.max_radius = 99999.0

	# Exit Door verstecken
	exit_door.visible = false
	exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)

	pressure_plate.toggled.connect(_on_plate1_toggled)
	pressure_plate2.toggled.connect(_on_plate2_toggled)
	pressure_plate3.toggled.connect(_on_plate3_toggled)
	pressure_plate4.toggled.connect(_on_plate4_toggled)

func _on_plate1_toggled(is_pressed: bool):
	_plate1_pressed = is_pressed
	magnetic_field.set_active(is_pressed)

func _on_plate2_toggled(is_pressed: bool):
	_plate2_pressed = is_pressed
	magnetic_field2.set_active(is_pressed)

func _on_plate3_toggled(is_pressed: bool):
	_plate3_pressed = is_pressed
	_check_exit()

func _on_plate4_toggled(is_pressed: bool):
	_plate4_pressed = is_pressed
	_check_exit()

func _check_exit():
	if _plate3_pressed and _plate4_pressed:
		exit_door.visible = true
		exit_door.get_node("CollisionShape2D").set_deferred("disabled", false)
		var tween = create_tween()
		exit_door.modulate.a = 0.0
		tween.tween_property(exit_door, "modulate:a", 1.0, 0.5)
	else:
		exit_door.visible = false
		exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)

func _process(delta: float) -> void:
	if _plate1_pressed:
		magnetic_field.grow(delta)
	else:
		magnetic_field.shrink(delta)
	if _plate2_pressed:
		magnetic_field2.grow(delta)
	else:
		magnetic_field2.shrink(delta)
