extends Node2D

@export var world_id: int = 1
@export var level_id: int = 3

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var exit_door = $ExitDoor

# Wir sammeln alle Druckplatten in einem Array
var pressure_plates = []

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	# Tür initial verstecken
	exit_door.visible = false
	exit_door.modulate.a = 0
	exit_door.scale = Vector2.ZERO
	
	# Automatisch alle PressurePlates im Level finden und verbinden
	for child in get_children():
		if child is PressurePlate:
			pressure_plates.append(child)
			child.toggled.connect(_on_plate_toggled)

func _on_plate_toggled(_is_pressed: bool) -> void:
	# Wir prüfen bei jeder Änderung, ob ALLE Platten aktiv sind
	var all_active = true
	for plate in pressure_plates:
		if not plate._pressed: # Wir greifen auf deine Variable aus dem Plate-Script zu
			all_active = false
			break
	
	if all_active and not exit_door.visible:
		_reveal_door_animation()

func _reveal_door_animation() -> void:
	exit_door.visible = true
	var tween = create_tween()
	
	# Erscheinen & Aufploppen
	tween.set_parallel(true)
	tween.tween_property(exit_door, "modulate:a", 1.0, 0.5)
	tween.tween_property(exit_door, "scale", Vector2(1.0, 1.0), 0.8)\
		.set_trans(Tween.TRANS_ELASTIC)\
		.set_ease(Tween.EASE_OUT)
	
	# Kleiner Kamera-Effekt, damit man es merkt
	_screen_shake()

func _screen_shake() -> void:
	var camera = get_viewport().get_camera_2d()
	if camera:
		var tween = create_tween()
		for i in range(5):
			tween.tween_property(camera, "offset", Vector2(randf_range(-5, 5), randf_range(-5, 5)), 0.05)
		tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)
