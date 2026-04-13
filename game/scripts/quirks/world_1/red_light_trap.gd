extends Node2D

@export_group("Bewegungs-Einstellungen")
## Bestimmt, ob die Plattform horizontal (links/rechts) oder vertikal (hoch/runter) fährt
@export var horizontal: bool = true
## Wie weit die Plattform von der Startposition aus fährt (in Pixeln)
@export var distance: float = 100.0
## Wie schnell die Bewegung ist
@export var speed: float = 2.0

var _start_pos: Vector2
var _time: float = 0.0

func _ready() -> void:
	# Wir speichern die Position beim Start als Ankerpunkt
	_start_pos = position

func _process(delta: float) -> void:
	_time += delta
	
	# Berechnung des Offsets mit Sinus (Wert zwischen -1 und 1)
	var offset = sin(_time * speed) * distance
	
	if horizontal:
		# Bewegung auf der X-Achse
		position.x = _start_pos.x + offset
	else:
		# Bewegung auf der Y-Achse
		position.y = _start_pos.y + offset
