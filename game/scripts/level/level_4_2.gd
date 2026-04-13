extends Node2D
@export var world_id: int = 4
@export var level_id: int = 2
@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var forbidden_zone = $Forbidden_Zone
@onready var forbidden_zone2 = $Forbidden_Zone2
@onready var pressure_plate = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2
@onready var pressure_plate3 = $PressurePlate3
@onready var pressure_plate4 = $PressurePlate4

var _zone1_base_rot: float
var _zone2_base_rot: float
var _zone1_start_rot: float
var _zone2_start_rot: float

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	_zone1_base_rot = forbidden_zone.rotation
	_zone2_base_rot = forbidden_zone2.rotation
	_zone1_start_rot = _zone1_base_rot
	_zone2_start_rot = _zone2_base_rot
	
	pressure_plate.toggled.connect(_on_plate_toggled)
	pressure_plate2.toggled.connect(_on_plate2_toggled)
	pressure_plate3.toggled.connect(_on_plate3_toggled)
	pressure_plate4.toggled.connect(_on_plate4_toggled)

func _on_plate_toggled(is_pressed: bool):
	if is_pressed:
		_zone1_start_rot = _zone1_base_rot + deg_to_rad(45.0)
		_zone2_start_rot = _zone2_base_rot + deg_to_rad(45.0)
	else:
		_zone1_start_rot = _zone1_base_rot
		_zone2_start_rot = _zone2_base_rot
	_rotate_zones(_zone1_start_rot, _zone2_start_rot)

func _on_plate2_toggled(is_pressed: bool):
	if is_pressed:
		_rotate_zones(_zone1_start_rot - deg_to_rad(45.0),
					  _zone2_start_rot - deg_to_rad(45.0))
	else:
		_rotate_zones(_zone1_start_rot, _zone2_start_rot)

func _on_plate3_toggled(is_pressed: bool):
	if is_pressed:
		_rotate_zones(forbidden_zone.rotation - deg_to_rad(45.0),
					  forbidden_zone2.rotation - deg_to_rad(45.0))
	else:
		_rotate_zones(_zone1_start_rot, _zone2_start_rot)
	
func _on_plate4_toggled(is_pressed: bool):
	if is_pressed:
		_rotate_zones(forbidden_zone.rotation - deg_to_rad(45.0),
					  forbidden_zone2.rotation - deg_to_rad(45.0))
	else:
		_rotate_zones(_zone1_start_rot, _zone2_start_rot)

func _rotate_zones(target1: float, target2: float):
	var tween = create_tween().set_parallel(true)
	tween.tween_property(forbidden_zone, "rotation", target1, 1.5)\
		.set_trans(Tween.TRANS_SINE)
	tween.tween_property(forbidden_zone2, "rotation", target2, 1.5)\
		.set_trans(Tween.TRANS_SINE)
