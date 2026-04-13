@tool
extends Area2D
class_name SandArea

@export_group("Spawner Einstellungen")
@export var fill_duration: float = 3.0
@export var fill_on_start: bool = false
@export var stream_speed: float = 0.4

@export_group("Physik Einstellungen")
@export var sink_speed: float = 30.0
@export var jump_damp: float = 0.6

@export_group("Schaden Einstellungen")
## Tinte pro Sekunde, die abgezogen wird
@export var damage_per_tick: float = 10.0
## Einmaliger Schaden beim ersten Berühren des Sandes
@export var contact_damage: float = 5.0

@onready var visual = $ColorRect        
@onready var sand_stream = $ColorRect2  
@onready var collision = $CollisionShape2D 

var full_collision_height: float = 0.0
var _bodies_in_sand: Array[Node] = []

func _ready() -> void:
	# Signale per Code verbinden
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	
	if Engine.is_editor_hint(): return
	
	# WICHTIG: Eigene Kopie der Form für dieses Level
	if collision.shape:
		collision.shape = collision.shape.duplicate()
	
	call_deferred("_prepare_sand")

func _prepare_sand() -> void:
	# 1. Visuelles Setup
	visual.pivot_offset = Vector2(visual.size.x / 2, visual.size.y)
	visual.scale.y = 0
	
	# 2. Strahl Setup
	sand_stream.pivot_offset = Vector2(sand_stream.size.x / 2, 0)
	sand_stream.scale.y = 0
	sand_stream.visible = false
	
	# 3. Kollisions Setup
	if collision.shape is RectangleShape2D:
		full_collision_height = collision.shape.size.y
		collision.shape.size.y = 0.1
		collision.position = Vector2.ZERO
	
	monitoring = false
	
	if fill_on_start:
		start_filling()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return

	if monitoring:
		_update_collision_to_match_sand()

		# Berechne die aktuelle Oberkante (global)
		var current_top = global_position.y - (visual.size.y * visual.scale.y * scale.y)

		# Alle Objekte in der Area informieren (gecachte Liste statt get_overlapping_bodies())
		for body in _bodies_in_sand:
			body.set_in_sand(true, current_top, sink_speed, jump_damp, damage_per_tick)

func _update_collision_to_match_sand() -> void:
	if collision.shape is RectangleShape2D:
		var current_height = full_collision_height * visual.scale.y
		collision.shape.size.y = current_height
		collision.position.y = -(current_height / 2)

func start_filling() -> void:
	if sand_stream.scale.y > 0.1: return
	sand_stream.visible = true
	var stream_tween = create_tween()
	stream_tween.tween_property(sand_stream, "scale:y", 1.0, stream_speed)\
		.set_trans(Tween.TRANS_EXPO)\
		.set_ease(Tween.EASE_IN)
	stream_tween.finished.connect(_on_stream_hit_bottom)

func _on_stream_hit_bottom() -> void:
	monitoring = true
	var fill_tween = create_tween()
	fill_tween.tween_property(visual, "scale:y", 1.0, fill_duration)\
		.set_trans(Tween.TRANS_SINE)
	
	fill_tween.finished.connect(func():
		var fade = create_tween()
		fade.tween_property(sand_stream, "modulate:a", 0.0, 0.5)
	)

func _on_body_entered(body: Node) -> void:
	if body.has_method("set_in_sand"):
		_bodies_in_sand.append(body)
		var current_top = global_position.y - (visual.size.y * visual.scale.y * scale.y)
		# Beim Betreten übergeben wir zusätzlich den contact_damage
		body.set_in_sand(true, current_top, sink_speed, jump_damp, damage_per_tick, contact_damage)

func _on_body_exited(body: Node) -> void:
	_bodies_in_sand.erase(body)
	if body.has_method("set_in_sand"):
		body.set_in_sand(false)
