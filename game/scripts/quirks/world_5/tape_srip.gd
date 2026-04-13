@tool
extends Area2D
class_name TapeStrip

@export_enum("Horizontal", "Vertical") var orientation: String = "Horizontal"
@export var length: float = 120.0
@export var thickness: float = 8.0
@export var player_slow_mult: float = 0.2
@export var escape_speed: float = 30.0

var _stuck_bodies: Array = []
var _player_in_strip: bool = false
var _player_ref: Node = null

func _ready() -> void:
	if Engine.is_editor_hint():
		_build_collision()
		queue_redraw()
		return
	_build_collision()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _build_collision() -> void:
	var col = $CollisionShape2D
	var shape = RectangleShape2D.new()
	if orientation == "Horizontal":
		shape.size = Vector2(length, thickness)
	else:
		shape.size = Vector2(thickness, length)
	col.shape = shape

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_strip = true
		_player_ref = body
		body.speed_mult = player_slow_mult
		body.gravity_disabled = true
		body.velocity.y = 0.0
		return
	# CardboardEnemy verlangsamen
	if body is CardboardEnemy:
		body.set_slowed(true)
		return
	if body.is_in_group("echo") or (body.is_in_group("ink_objects") and not body.is_in_group("echo")):
		_stick_body(body)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_strip = false
		_player_ref = null
		body.speed_mult = 1.0
		body.gravity_disabled = false
		return
	# CardboardEnemy wieder normal
	if body is CardboardEnemy:
		body.set_slowed(false)
		return
	_stuck_bodies.erase(body)

func _stick_body(body: Node2D) -> void:
	if body in _stuck_bodies:
		return
	_stuck_bodies.append(body)
	if body is RigidBody2D:
		body.freeze = true
		body.linear_velocity = Vector2.ZERO
		body.angular_velocity = 0.0
		if orientation == "Horizontal":
			body.global_position.y = global_position.y
		else:
			body.global_position.x = global_position.x

func _physics_process(delta: float) -> void:
	for body in _stuck_bodies.duplicate():
		if not is_instance_valid(body):
			_stuck_bodies.erase(body)
			continue
		if body is RigidBody2D:
			body.linear_velocity = Vector2.ZERO
			body.angular_velocity = 0.0

	if _player_in_strip and is_instance_valid(_player_ref):
		var player = _player_ref
		var down_pressed = Input.is_action_pressed("move_down")
		var up_pressed = Input.is_action_pressed("move_up")

		if orientation == "Horizontal":
			player.velocity.x = move_toward(player.velocity.x, 0.0, 800.0 * delta)
			if down_pressed:
				player.velocity.y = move_toward(player.velocity.y, escape_speed, 200.0 * delta)
			elif up_pressed:
				player.velocity.y = move_toward(player.velocity.y, -escape_speed, 200.0 * delta)
			else:
				player.velocity.y = 0.0
		else:
			player.velocity.y = 0.0
			if down_pressed:
				player.velocity.x = move_toward(player.velocity.x, escape_speed, 200.0 * delta)
			elif up_pressed:
				player.velocity.x = move_toward(player.velocity.x, -escape_speed, 200.0 * delta)
			else:
				player.velocity.x = 0.0

func _draw() -> void:
	var w = length if orientation == "Horizontal" else thickness
	var h = thickness if orientation == "Horizontal" else length
	var hx = -w * 0.5
	var hy = -h * 0.5

	draw_rect(Rect2(hx + 1, hy + 1, w, h), Color(0, 0, 0, 0.2))
	draw_rect(Rect2(hx, hy, w, h), Color(0.95, 0.90, 0.60, 0.75))
	draw_rect(Rect2(hx + 2, hy + 1, w - 4, 2), Color(1, 1, 1, 0.4))
	draw_rect(Rect2(hx, hy, w, h), Color(0.7, 0.65, 0.35, 0.9), false, 1.0)

	var stripe_col = Color(0.8, 0.75, 0.45, 0.3)
	if orientation == "Horizontal":
		var steps = int(w / 10)
		for i in range(steps):
			var sx = hx + i * 10
			draw_line(Vector2(sx, hy), Vector2(sx + h, hy + h), stripe_col, 1.0)
	else:
		var steps = int(h / 10)
		for i in range(steps):
			var sy = hy + i * 10
			draw_line(Vector2(hx, sy), Vector2(hx + w, sy + w), stripe_col, 1.0)
