extends AnimatableBody2D

var ink_weight : float = 0.0
@onready var ink_visual = $InkVisual

func _ready():
	# Wir verbinden das Signal der Area2D
	$InkDetector.body_entered.connect(_on_ink_detector_body_entered)
	_update_visuals()

func _on_ink_detector_body_entered(body: Node):
	# Prüfen, ob das Objekt ein Echo ist (Gruppe "echo" im Echo-Script zuweisen!)
	if body.is_in_group("ink_objects"):
		ink_weight += 1.0
		_update_visuals()
		
		# Echo-Effekt: Partikel oder einfach löschen
		if body.has_method("dissolve"):
			body.dissolve()
		else:
			body.queue_free()

func _update_visuals():
	# Die Tinte wächst visuell nach oben
	var tween = create_tween()
	# Wir skalieren die Höhe des ColorRects basierend auf dem Gewicht
	tween.tween_property(ink_visual, "size:y", ink_weight * 15.0, 0.3).set_trans(Tween.TRANS_ELASTIC)

func drain_ink():
	ink_weight = 0.0
	_update_visuals()
