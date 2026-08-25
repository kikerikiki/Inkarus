extends Node2D
@export var world_id: int = 4
@export var level_id: int = 5

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var magnetic_field = $MagneticField
@onready var magnetic_field2 = $MagneticField2
@onready var pressure_plate = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2

var _plate1_pressed: bool = false
var _plate2_pressed: bool = false

@onready var exit_door = $ExitDoor
@onready var exit_plat = $Platform
@onready var pressure_plate4 = $PressurePlate4
@onready var pressure_plate5 = $PressurePlate5
@onready var pressure_plate6 = $PressurePlate6
@onready var pressure_plate7 = $PressurePlate7

var _plates_state = {
	"plate4": false,
	"plate5": false,
	"plate6": false,
	"plate7": false,
}

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	magnetic_field.set_active(false)
	magnetic_field2.set_active(false)
	magnetic_field.max_radius = 99999.0  
	magnetic_field2.max_radius = 99999.0

	pressure_plate.toggled.connect(_on_plate1_toggled)
	pressure_plate2.toggled.connect(_on_plate2_toggled)
	
	exit_door.visible = false
	exit_plat.visible = false
	exit_door.get_node("CollisionShape2D").disabled = true
	exit_plat.get_node("CollisionShape2D").disabled = true

	pressure_plate4.toggled.connect(func(p): _on_unlock_plate_toggled("plate4", p))
	pressure_plate5.toggled.connect(func(p): _on_unlock_plate_toggled("plate5", p))
	pressure_plate6.toggled.connect(func(p): _on_unlock_plate_toggled("plate6", p))
	pressure_plate7.toggled.connect(func(p): _on_unlock_plate_toggled("plate7", p))


func _on_plate1_toggled(is_pressed: bool):
	_plate1_pressed = is_pressed
	magnetic_field.set_active(is_pressed)

func _on_plate2_toggled(is_pressed: bool):
	_plate2_pressed = is_pressed
	magnetic_field2.set_active(is_pressed)

func _process(delta: float) -> void:
	if _plate1_pressed:
		magnetic_field.grow(delta)
	else:
		magnetic_field.shrink(delta)

	if _plate2_pressed:
		magnetic_field2.grow(delta)
	else:
		magnetic_field2.shrink(delta)
		
func _on_unlock_plate_toggled(key: String, is_pressed: bool):
	_plates_state[key] = is_pressed  # nicht nur true setzen
	if _plates_state.values().all(func(v): return v == true):
		_reveal_exit(true)
	else:
		_reveal_exit(false)

func _reveal_exit(show: bool):
	if show:
		exit_door.visible = true
		exit_plat.visible = true
		exit_door.get_node("CollisionShape2D").set_deferred("disabled", false)
		exit_plat.get_node("CollisionShape2D").set_deferred("disabled", false)
		exit_door.modulate.a = 0.0
		exit_plat.modulate.a = 0.0
		var tween = create_tween().set_parallel(true)
		tween.tween_property(exit_door, "modulate:a", 1.0, 0.5)
		tween.tween_property(exit_plat, "modulate:a", 1.0, 0.5)
	else:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(exit_door, "modulate:a", 0.0, 0.5)
		tween.tween_property(exit_plat, "modulate:a", 0.0, 0.5)
		tween.chain().tween_callback(func():
			exit_door.visible = false
			exit_plat.visible = false
			exit_door.get_node("CollisionShape2D").set_deferred("disabled", true)
			exit_plat.get_node("CollisionShape2D").set_deferred("disabled", true)
		)
