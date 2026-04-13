extends Node2D

@export var world_id: int = 1
@export var level_id: int = 2

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI

@onready var plate1 = $PressurePlate
@onready var plate2 = $PressurePlate2
@onready var exit_door = $ExitDoor

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	exit_door.visible = false
	exit_door.modulate.a = 0
	exit_door.monitoring = false 
	
	plate1.body_entered.connect(func(b): _on_plate_changed(b, "Plate 1", "Entered"))
	plate1.body_exited.connect(func(b): _on_plate_changed(b, "Plate 1", "Exited"))
	plate2.body_entered.connect(func(b): _on_plate_changed(b, "Plate 2", "Entered"))
	plate2.body_exited.connect(func(b): _on_plate_changed(b, "Plate 2", "Exited"))

func _on_plate_changed(body: Node, plate_name: String, event_type: String) -> void:
	_check_plates_logic.call_deferred()

func _check_plates_logic() -> void:
	var count = 0
	
	var bodies1 = plate1.get_overlapping_bodies()
	if bodies1.size() > 0:
		count += 1
		var names = []
		for b in bodies1: names.append(b.name)
		print("DEBUG [Logic]: Plate 1 belegt durch: ", names)
	else:
		print("DEBUG [Logic]: Plate 1 ist LEER")

	var bodies2 = plate2.get_overlapping_bodies()
	if bodies2.size() > 0:
		count += 1
		var names = []
		for b in bodies2: names.append(b.name)
		print("DEBUG [Logic]: Plate 2 belegt durch: ", names)
	else:
		print("DEBUG [Logic]: Plate 2 ist LEER")
	
	print("DEBUG [Logic]: Gesamt-Counter: %d / 2" % count)
	
	# Logik-Ausführung
	if count == 2:
		if not exit_door.visible:
			print("DEBUG [Action]: Öffne Tür!")
			_reveal_door_animation()
	else:
		if exit_door.visible:
			print("DEBUG [Action]: Schließe Tür!")
			_hide_door_animation()

func _reveal_door_animation() -> void:
	exit_door.visible = true
	exit_door.monitoring = true 
	
	var tween = create_tween()
	tween.tween_property(exit_door, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	
	exit_door.scale = Vector2(0.5, 0.5)
	tween.parallel().tween_property(exit_door, "scale", Vector2(1.0, 1.0), 0.5).set_ease(Tween.EASE_OUT)

func _hide_door_animation() -> void:
	exit_door.monitoring = false
	var tween = create_tween()
	tween.tween_property(exit_door, "modulate:a", 0.0, 0.4)
	tween.finished.connect(func(): exit_door.visible = false)
