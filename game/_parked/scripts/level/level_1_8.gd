extends Node2D

@export var world_id: int = 1
@export var level_id: int = 8
@export var required_ink: int = 3

# Die Tiles, die bei 3 Tinte verschwinden sollen
var tiles_to_remove: Array[Vector2i] = [
	Vector2i(17, 30),
	Vector2i(17, 29),
	Vector2i(17, 28),
	Vector2i(17, 27)
]

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI

# Referenzen auf die Container und Tilemap
@onready var ink_container = $InkContainer
@onready var ink_container_2 = $InkContainer2 
@onready var tile_map = $World1TileSet 

# Referenzen für die Fallen und Druckplatten
@onready var pressure_plate_1 = $PressurePlate
@onready var pressure_plate_2 = $PressurePlate2
@onready var pressure_plate_3 = $PressurePlate3
@onready var red_light_trap_3 = $RedLightTrap3
@onready var exit_door = $GlowShader/ExitDoor

# Variablen für die Logik
var _just_teleported: bool = false
var _door_revealed: bool = false

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	# 1. Falle am Anfang deaktivieren
	if red_light_trap_3:
		red_light_trap_3.visible = false
		red_light_trap_3.process_mode = Node.PROCESS_MODE_DISABLED
	
	# 2. Tür am Anfang verstecken für die Animation
	if exit_door:
		exit_door.visible = false
		exit_door.modulate.a = 0
		exit_door.process_mode = Node.PROCESS_MODE_DISABLED
	
	# 3. Signale für Druckplatten verbinden
	if pressure_plate_3:
		pressure_plate_3.body_entered.connect(_on_pressure_plate_3_body_entered)
	
	# Signale für das Tür-Rätsel (Platte 1 & 2)
	if pressure_plate_1:
		pressure_plate_1.body_entered.connect(_check_exit_condition)
		pressure_plate_1.body_exited.connect(_check_exit_condition)
	if pressure_plate_2:
		pressure_plate_2.body_entered.connect(_check_exit_condition)
		pressure_plate_2.body_exited.connect(_check_exit_condition)
	
	# 4. Logik für die Tiles & Portal
	if ink_container:
		ink_container.ink_level_changed.connect(_on_ink_container_changed)
		ink_container.body_entered.connect(_on_container_1_entered)
	
	if ink_container_2:
		ink_container_2.body_entered.connect(_on_container_2_entered)

# --- TÜR RÄTSEL LOGIK ---

func _check_exit_condition(_body: Node = null) -> void:
	if _door_revealed: return # Verhindert, dass die Animation mehrfach startet
	
	# Wir prüfen, ob auf BEIDEN Platten aktuell jemand steht (Player oder Echo)
	var p1_active = pressure_plate_1.get_overlapping_bodies().filter(func(b): return b is Player or b.is_in_group("actors")).size() > 0
	var p2_active = pressure_plate_2.get_overlapping_bodies().filter(func(b): return b is Player or b.is_in_group("actors")).size() > 0
	
	if p1_active and p2_active:
		_reveal_door_animation()

func _reveal_door_animation() -> void:
	_door_revealed = true
	exit_door.visible = true
	exit_door.process_mode = Node.PROCESS_MODE_INHERIT
	
	# Die gewünschte Animation aus deinem Beispiel
	exit_door.scale = Vector2(0.5, 0.5)
	var tween = create_tween()
	
	# Einblenden
	tween.tween_property(exit_door, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	
	# Parallel dazu aufploppen (Elastic Scale)
	tween.parallel().tween_property(exit_door, "scale", Vector2(1.0, 1.0), 0.8)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	
	print("Rätsel gelöst: ExitDoor erscheint!")

# --- FALLEN LOGIK ---

func _on_pressure_plate_3_body_entered(body: Node) -> void:
	if body is Player or body.is_in_group("actors"):
		if red_light_trap_3:
			red_light_trap_3.visible = true
			red_light_trap_3.process_mode = Node.PROCESS_MODE_INHERIT
			print("Falle 3 aktiviert!")

# --- TILE LOGIK ---

func _on_ink_container_changed(current_amount: int) -> void:
	if current_amount >= required_ink:
		_animate_tile_removal()

func _animate_tile_removal() -> void:
	if tiles_to_remove.is_empty():
		return
		
	for coords in tiles_to_remove:
		_spawn_dust(coords)
		tile_map.set_cell(0, coords, -1)
		await get_tree().create_timer(0.1).timeout
	
	tiles_to_remove.clear()

func _spawn_dust(coords: Vector2i) -> void:
	print("Tile weg bei: ", coords)

# --- PORTAL LOGIK ---

func _on_container_1_entered(body: Node) -> void:
	if body is Player and not _just_teleported:
		_do_teleport(player, ink_container_2)

func _on_container_2_entered(body: Node) -> void:
	if body is Player and not _just_teleported:
		_do_teleport(player, ink_container)

func _do_teleport(target_player: Player, destination: Area2D) -> void:
	if not is_instance_valid(target_player) or target_player.is_queued_for_deletion():
		return
		
	_just_teleported = true
	var tween = create_tween()
	tween.tween_property(target_player, "modulate:a", 0.0, 0.1)
	target_player.set_deferred("global_position", destination.global_position)
	tween.tween_property(target_player, "modulate:a", 1.0, 0.1)
	await get_tree().create_timer(0.6).timeout
	_just_teleported = false
