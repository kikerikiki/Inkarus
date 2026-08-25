extends Area2D

@export var closed_sprite: Texture2D
@export var open_sprite: Texture2D

@export var end_ui_path: NodePath
@export var level_manager_path: NodePath

@onready var sprite = $Sprite2D
@onready var detection_area = $DetectionArea
@onready var portal_particles = $CPUParticles2D

var _lm: LevelManager
var _ui: LevelEndUI

func _ready() -> void:
	sprite.texture = closed_sprite
	portal_particles.emitting = false
	_lm = get_node(level_manager_path) as LevelManager
	_ui = get_node(end_ui_path) as LevelEndUI
	detection_area.body_entered.connect(_on_nearby)
	detection_area.body_exited.connect(_on_left)
	body_entered.connect(_on_body_entered)

func _on_nearby(body):
	if body.is_in_group("player"):
		sprite.texture = open_sprite
		portal_particles.emitting = true

func _on_left(body):
	if body.is_in_group("player"):
		sprite.texture = closed_sprite
		portal_particles.emitting = false

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_lm.mark_finished()
	_ui.open(_lm.time_seconds, _lm.ink_used, _lm.echoes_spawned)
