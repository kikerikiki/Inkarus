@tool 
extends Node2D

@export_multiline var tutorial_text: String = "":
	set(value):
		tutorial_text = value
		if is_inside_tree():
			$Label.text = value

@export var note_color: Color = Color("ffff88")

func _ready() -> void:
	$Label.text = tutorial_text
	$Sprite2D.modulate = note_color
	
	if not Engine.is_editor_hint(): 
		rotation_degrees = randf_range(-5, 5)
		_animate_float()

func _animate_float() -> void:
	var tween = create_tween().set_loops()
	tween.tween_property(self, "position:y", position.y + 4, 2.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:y", position.y, 2.0).set_trans(Tween.TRANS_SINE)
