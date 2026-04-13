extends Area2D
class_name InkContainer

signal ink_level_changed(current_amount: int)

var current_ink: int = 0
@onready var fill_sprite = $FillLevel # Ein Sprite im Fass, das hochwandert

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("ink_objects"): # Echo oder Statue
		_add_ink(3) # Echos geben 3 Einheiten (dein Geheimnis!)
		body.queue_free() # Echo wird konsumiert
	
	# Falls du eine Mechanik hast, mit der der Player direkt Tinte opfert:
	# if body is Player and Input.is_action_just_pressed("sacrifice"):
	#     _add_ink(1)

func _add_ink(amount: int) -> void:
	current_ink += amount
	ink_level_changed.emit(current_ink)
	
	# Visuelles Feedback: Das Fass füllt sich
	var tween = create_tween()
	var target_scale = clamp(float(current_ink) / 6.0, 0.0, 1.2)
	tween.tween_property(fill_sprite, "scale:y", target_scale, 0.5)
