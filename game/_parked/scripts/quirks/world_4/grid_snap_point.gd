extends Area2D
class_name GridSnapPoint

@export var enabled: bool = true

@onready var point_light = $PointLight2D

var _player_nearby: bool = false
var _pulse_tween: Tween
var _current_alpha: float = 0.3
var _current_radius: float = 10.0

func _ready():
	add_to_group("grid_snap_points")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _draw():
	# Äußerer Ring
	draw_arc(Vector2.ZERO, _current_radius, 0, TAU, 32,
		Color(0.27, 0.53, 1.0, _current_alpha), 2.0)
	# Innerer Punkt
	draw_circle(Vector2.ZERO, 4.0,
		Color(0.5, 0.75, 1.0, _current_alpha))
	# Kreuz-Markierung
	var s = _current_radius * 0.4
	draw_line(Vector2(-s, 0), Vector2(s, 0),
		Color(0.5, 0.75, 1.0, _current_alpha * 0.6), 1.0)
	draw_line(Vector2(0, -s), Vector2(0, s),
		Color(0.5, 0.75, 1.0, _current_alpha * 0.6), 1.0)

func _set_visual(alpha: float, _radius: float):
	_current_alpha = alpha
	_current_radius = _radius
	queue_redraw()

func _on_body_entered(body: Node2D):
	if not enabled:
		return
	if body.is_in_group("player"):
		_player_nearby = true
		_start_pulse()

func _on_body_exited(body: Node2D):
	if body.is_in_group("player"):
		_player_nearby = false
		_stop_pulse()

func _start_pulse():
	point_light.enabled = true
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_method(
		func(a): _set_visual(a, 12.0), 0.4, 1.0, 0.4)\
		.set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_method(
		func(a): _set_visual(a, 10.0), 1.0, 0.4, 0.4)\
		.set_trans(Tween.TRANS_SINE)

func _stop_pulse():
	if _pulse_tween:
		_pulse_tween.kill()
	point_light.enabled = false
	_set_visual(0.3, 10.0)

func is_available() -> bool:
	return enabled

func set_enabled(value: bool):
	enabled = value
	if not value:
		if _pulse_tween:
			_pulse_tween.kill()
		_set_visual(0.08, 10.0)
		point_light.enabled = false
	else:
		_set_visual(0.3, 10.0)
