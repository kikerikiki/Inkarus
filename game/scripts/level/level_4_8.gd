extends Node2D
@export var world_id: int = 4
@export var level_id: int = 8
@export var forbidden_zone_rotation_speed: float = -1.0

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var gear1 = $gear_missing_tooth
@onready var gear2 = $gear_missing_tooth2
@onready var gear3 = $gear_missing_tooth3
@onready var pressure_plate = $PressurePlate
@onready var pressure_plate2 = $PressurePlate2
@onready var pressure_plate3 = $PressurePlate3
@onready var hydraulic_piston5 = $HydraulicPiston5
@onready var tilemap = $World1TileSet

var _gear1_running: bool = false
var _gear2_running: bool = false
var _gear3_running: bool = false
var _plate1_pressed: bool = false
var _plate2_pressed: bool = false
var _plate3_pressed: bool = false
var _fade_tween: Tween
var _zones: Array = []
var _rotating_zones: Array = []
var _piston5_revealed: bool = false

var _zone_names = ["Forbidden_Zone", "Forbidden_Zone2", "Forbidden_Zone3",
				   "Forbidden_Zone4", "Forbidden_Zone5", "Forbidden_Zone6",
				   "Forbidden_Zone7", "Forbidden_Zone8"]

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)

	hydraulic_piston5.visible = false
	hydraulic_piston5.process_mode = Node.PROCESS_MODE_DISABLED

	for zone_name in _zone_names:
		var node = get_node_or_null(zone_name)
		if node:
			_zones.append(node)

	# Zone 9-11 dauerhaft rotieren
	for i in range(9, 15 ):
		var zone = get_node_or_null("Forbidden_Zone%d" % i)
		if zone:
			_rotating_zones.append(zone)

	gear1.tooth_filled.connect(func(): _gear1_running = true; _check_state())
	gear2.tooth_filled.connect(func(): _gear2_running = true; _check_state())
	gear3.tooth_filled.connect(func(): _gear3_running = true; _check_state())
	gear1.gear_stopped.connect(func(): _gear1_running = false; _check_state())
	gear2.gear_stopped.connect(func(): _gear2_running = false; _check_state())
	gear3.gear_stopped.connect(func(): _gear3_running = false; _check_state())

	pressure_plate.toggled.connect(func(p): _plate1_pressed = p; _check_plates())
	pressure_plate2.toggled.connect(func(p): _plate2_pressed = p; _check_plates())
	pressure_plate3.toggled.connect(func(p): _plate3_pressed = p; _check_plates())

func _process(delta: float) -> void:
	for zone in _rotating_zones:
		zone.rotation += forbidden_zone_rotation_speed * delta

func _check_plates():
	if _plate1_pressed and _plate2_pressed and _plate3_pressed and not _piston5_revealed:
		_piston5_revealed = true
		_reveal_piston5()

func _reveal_piston5():
	tilemap.set_cell(0, Vector2i(1, 11), -1)
	tilemap.set_cell(0, Vector2i(2, 11), -1)
	hydraulic_piston5.modulate.a = 0.0
	hydraulic_piston5.visible = true
	hydraulic_piston5.process_mode = Node.PROCESS_MODE_INHERIT
	var tween = create_tween()
	tween.tween_property(hydraulic_piston5, "modulate:a", 1.0, 0.8)\
		.set_trans(Tween.TRANS_SINE)

func _check_state():
	_fade_zones(not (_gear1_running and _gear2_running and _gear3_running))

func _fade_zones(show: bool):
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	for zone in _zones:
		if show:
			zone.visible = true
			zone.get_node("CollisionShape2D").set_deferred("disabled", false)
		_fade_tween.tween_property(zone, "modulate:a",
			1.0 if show else 0.0, 1.5)\
			.set_trans(Tween.TRANS_SINE)
	if not show:
		_fade_tween.chain().tween_callback(func():
			for zone in _zones:
				zone.visible = false
				zone.get_node("CollisionShape2D").set_deferred("disabled", true)
		)
