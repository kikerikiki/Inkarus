extends Node
class_name LevelManager

var time_seconds: float = 0.0
var finished := false

@export var world_id: int = 0
@export var level_id: int = 1
@export var rules: LevelRules

# optional
var ink_used: float = 0.0
var echoes_spawned: int = 0

func _process(delta: float) -> void:
	if finished:
		return
	time_seconds += delta

func mark_finished() -> void:
	finished = true
