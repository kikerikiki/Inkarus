extends Area2D
class_name ForbiddenZone

@export var line_width: float = 3.0
@export var line_length: float = 200.0
@export var glow_color: Color = Color(1.0, 0.1, 0.1, 1.0)

var _pulse_alpha: float = 1.0
var _pulse_tween: Tween

func _ready():
	body_entered.connect(_on_body_entered)
	_start_pulse()
	_sync_collision()

func _sync_collision():
	var col = $CollisionShape2D
	if col.shape is RectangleShape2D:
		(col.shape as RectangleShape2D).size = Vector2(line_length, line_width * 4.0)

func _draw():
	draw_line(
		Vector2(-line_length * 0.5, 0),
		Vector2(line_length * 0.5, 0),
		Color(glow_color.r, glow_color.g, glow_color.b, _pulse_alpha),
		line_width
	)
	draw_line(
		Vector2(-line_length * 0.5, 0),
		Vector2(line_length * 0.5, 0),
		Color(glow_color.r, glow_color.g, glow_color.b, _pulse_alpha * 0.3),
		line_width * 4.0
	)
	draw_line(
		Vector2(-line_length * 0.5, 0),
		Vector2(line_length * 0.5, 0),
		Color(glow_color.r, glow_color.g, glow_color.b, _pulse_alpha * 0.1),
		line_width * 10.0
	)

func _start_pulse():
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_method(func(a): _pulse_alpha = a; queue_redraw(), 1.0, 0.4, 0.6)\
		.set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_method(func(a): _pulse_alpha = a; queue_redraw(), 0.4, 1.0, 0.6)\
		.set_trans(Tween.TRANS_SINE)

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		Ink.damage(99999.0)
		return

	if body.is_in_group("ink_objects") and not body.is_in_group("echo"):
		return

	if body.is_in_group("echo"):
		if body.get("is_wet") == true:
			body.queue_free()
		return
