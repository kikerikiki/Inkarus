extends Area2D

@export var wind_force := 800.0

var _wind_bodies: Array[Node] = []
var _cached_wind: Vector2

func _ready():
	_cached_wind = Vector2.RIGHT.rotated(rotation) * wind_force
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta):
	for body in _wind_bodies:
		body.apply_wind(_cached_wind)

func _on_body_entered(body):
	if body.has_method("apply_wind"):
		_wind_bodies.append(body)
		body.apply_wind(_cached_wind)

func _on_body_exited(body):
	_wind_bodies.erase(body)
	if body.has_method("apply_wind"):
		body.apply_wind(Vector2.ZERO)
