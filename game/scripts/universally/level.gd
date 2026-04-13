extends Node2D

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player

func _ready() -> void:
	Ink.register(hud, player)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
