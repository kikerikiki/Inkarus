extends Area2D
class_name MagneticField

signal activated
signal deactivated

@export_enum("Attract", "Repel") var mode: String = "Attract"
@export var force_strength: float = 300.0
@export var tear_strength: float = 800.0
@export var field_radius: float = 120.0
@export var active: bool = true

@export var base_radius: float = 120.0
@export var max_radius: float = 300.0
@export var grow_speed: float = 80.0
@export var shrink_speed: float = 60.0

@export var attract_color: Color = Color(0.2, 0.4, 1.0, 1.0)
@export var repel_color: Color = Color(1.0, 0.3, 0.1, 1.0)

var _pulse_alpha: float = 0.4
var _pulse_tween: Tween
var _bodies_in_field: Array = []

@onready var particles = $TearParticles if has_node("TearParticles") else null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_collision()
	if active:
		_start_pulse()
	else:
		_pulse_alpha = 0.05
		queue_redraw()

func _build_collision():
	var col = $CollisionShape2D
	# Shape direkt updaten statt neue erstellen – verhindert Overlap-Reset
	if col.shape is CircleShape2D:
		(col.shape as CircleShape2D).radius = field_radius
	else:
		var shape = CircleShape2D.new()
		shape.radius = field_radius
		col.shape = shape

func _on_body_entered(body: Node2D):
	if body.is_in_group("ink_objects") and not body.is_in_group("echo"):
		if body not in _bodies_in_field:
			_bodies_in_field.append(body)

func _on_body_exited(body: Node2D):
	_bodies_in_field.erase(body)

func _physics_process(delta: float):
	if not active:
		return
	var dir_mult = 1.0 if mode == "Attract" else -1.0
	for i in range(_bodies_in_field.size() - 1, -1, -1):
		var body = _bodies_in_field[i]
		if not is_instance_valid(body):
			_bodies_in_field.remove_at(i)
			continue
		var diff = global_position - body.global_position
		var dist = diff.length()
		if dist < 1.0:
			continue

		var falloff = clamp(1.0 - (dist / field_radius), 0.0, 1.0)
		var strength = force_strength * falloff

		if mode == "Attract" and dist < field_radius * 0.2 and force_strength >= tear_strength:
			_tear_statue(body)
			continue

		if body is RigidBody2D:
			# Wenn Statue fast im Zentrum: sanfte Richtung nach außen geben
			var direction: Vector2
			if dist < 5.0:
				# Zufällige Richtung nach außen wenn zu nah am Zentrum
				direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
			else:
				direction = diff / dist

			# Kraft auf max_move_per_frame begrenzen – kein Teleport
			var max_move = 8.0
			var move = direction * min(strength * delta, max_move) * dir_mult
			body.global_position += move

func _tear_statue(body: Node2D):
	_bodies_in_field.erase(body)
	if particles:
		var p = particles.duplicate() as CPUParticles2D
		get_parent().add_child(p)
		p.global_position = body.global_position
		p.emitting = true
		p.one_shot = true
		get_tree().create_timer(p.lifetime + 0.5).timeout.connect(func():
			if is_instance_valid(p): p.queue_free()
		)
	body.queue_free()

func set_active(value: bool):
	active = value
	if active:
		_start_pulse()
		activated.emit()
		# Bereits vorhandene Statuen im Radius erfassen
		await get_tree().physics_frame
		for body in get_overlapping_bodies():
			if body.is_in_group("ink_objects") and not body.is_in_group("echo"):
				if body not in _bodies_in_field:
					_bodies_in_field.append(body)
	else:
		if _pulse_tween:
			_pulse_tween.kill()
		_pulse_alpha = 0.05
		_bodies_in_field.clear()
		queue_redraw()
		deactivated.emit()

func toggle():
	set_active(not active)

func _start_pulse():
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_method(
		func(a): _pulse_alpha = a; queue_redraw(), 0.15, 0.5, 0.8
	).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_method(
		func(a): _pulse_alpha = a; queue_redraw(), 0.5, 0.15, 0.8
	).set_trans(Tween.TRANS_SINE)

func _draw():
	var col = attract_color if mode == "Attract" else repel_color
	if not active:
		col = Color(col.r, col.g, col.b, 0.08)
	draw_arc(Vector2.ZERO, field_radius,
		0, TAU, 64, Color(col.r, col.g, col.b, _pulse_alpha), 2.0)
	draw_arc(Vector2.ZERO, field_radius * 0.66,
		0, TAU, 48, Color(col.r, col.g, col.b, _pulse_alpha * 0.6), 1.5)
	draw_arc(Vector2.ZERO, field_radius * 0.33,
		0, TAU, 32, Color(col.r, col.g, col.b, _pulse_alpha * 0.3), 1.0)
	draw_circle(Vector2.ZERO, 6.0, Color(col.r, col.g, col.b, _pulse_alpha + 0.2))
	for i in range(6):
		var angle = i * TAU / 6
		var to   = Vector2(cos(angle), sin(angle)) * (field_radius * 0.55)
		var from = Vector2(cos(angle), sin(angle)) * (field_radius * (0.35 if mode == "Attract" else 0.75))
		draw_line(from, to, Color(col.r, col.g, col.b, _pulse_alpha * 0.8), 1.5)

func grow(delta: float):
	field_radius = min(field_radius + grow_speed * delta, max_radius)
	_build_collision()
	queue_redraw()

func shrink(delta: float):
	field_radius = max(field_radius - shrink_speed * delta, base_radius)
	_build_collision()
	queue_redraw()
