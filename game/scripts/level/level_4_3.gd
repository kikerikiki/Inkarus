extends Node2D
@export var world_id: int = 4
@export var level_id: int = 3

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var moveable_blocks = $MoveableBlocks
@onready var moveable_blocks2 = $MoveableBlocks2
@onready var gear = %Gear

@onready var gear4 = %Gear4
@onready var forbidden_zone = $Forbidden_Zone

@export var rotation_duration: float = 1.5

var _tween1: Tween
var _tween2: Tween

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	_start_rotations()
	gear.gear_stopped.connect(_on_gear_stopped)
	gear4.gear_stopped.connect(_on_gear4_stopped)

func _start_rotations():
	_tween1 = create_tween().set_loops()
	_tween1.tween_property(moveable_blocks, "rotation_degrees", 0.0, rotation_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween1.tween_property(moveable_blocks, "rotation_degrees", 90.0, rotation_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_tween2 = create_tween().set_loops()
	_tween2.tween_property(moveable_blocks2, "rotation_degrees", 0.0, rotation_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween2.tween_property(moveable_blocks2, "rotation_degrees", -90.0, rotation_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_gear_stopped():
	# Tweens stoppen → Brücke bleibt wo sie ist
	if _tween1:
		_tween1.kill()
	if _tween2:
		_tween2.kill()
func _on_gear4_stopped():
	forbidden_zone.visible = false
	# CollisionShape deaktivieren damit sie nicht mehr tötet
	forbidden_zone.get_node("CollisionShape2D").set_deferred("disabled", true)
