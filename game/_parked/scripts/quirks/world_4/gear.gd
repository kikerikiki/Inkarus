extends Node2D
class_name Gear

signal rotation_changed(angle: float)
signal gear_stopped
signal gear_resumed

@export var radius: float = 40.0
@export var tooth_count: int = 8
@export var tooth_depth: float = 10.0
@export var rotation_speed: float = 1.0  # Rad/Sek, negativ = andersrum
@export var connected_gears: Array[NodePath] = []

var is_blocked: bool = false
var _current_angle: float = 0.0

@onready var particles = $BlockParticles if has_node("BlockParticles") else null

func _ready():
	add_to_group("gears")
	_build_collision()
	$Area2D.body_entered.connect(_on_body_entered)

func _build_collision():
	var col = $Area2D/CollisionShape2D
	var shape = CircleShape2D.new()
	shape.radius = radius + tooth_depth
	col.shape = shape

func _on_body_entered(body: Node2D):
	# Nur Statuen blockieren (ink_objects aber NICHT echo – Echos sind noch nass)
	if body.is_in_group("ink_objects") or body.is_in_group("echo"):
		block()

func _process(delta: float):
	if is_blocked:
		return
	_current_angle += rotation_speed * delta
	rotation = _current_angle
	rotation_changed.emit(_current_angle)
	for path in connected_gears:
		var gear = get_node_or_null(path)
		if gear and gear.has_method("_sync_rotation"):
			# Gleiche Geschwindigkeit weitergeben, nur Richtung umkehren
			gear._sync_rotation(-rotation_speed, delta)

func _sync_rotation(speed: float, delta: float):
	if is_blocked:
		return
	_current_angle += speed * delta
	rotation = _current_angle
	for path in connected_gears:
		var gear = get_node_or_null(path)
		if gear and gear.has_method("_sync_rotation"):
			gear._sync_rotation(-speed, delta)

func block():
	if is_blocked:
		return
	is_blocked = true
	gear_stopped.emit()
	if particles:
		particles.emitting = true
	var tween = create_tween()
	tween.tween_property(self, "position", position + Vector2(3, 0), 0.05)
	tween.tween_property(self, "position", position + Vector2(-3, 0), 0.05)
	tween.tween_property(self, "position", position + Vector2(2, 0), 0.05)
	tween.tween_property(self, "position", position, 0.05)

func unblock():
	if not is_blocked:
		return
	is_blocked = false
	gear_resumed.emit()
	if particles:
		particles.emitting = false

func _draw():
	_draw_gear(tooth_count, radius, tooth_depth, Color(0.6, 0.6, 0.65))

func _draw_gear(teeth: int, r: float, depth: float, col: Color):
	var points: PackedVector2Array = []
	var steps = teeth * 4
	for i in range(steps):
		var t = float(i) / steps
		var angle = t * TAU
		var on_tooth = (i % 4) < 2
		var current_r = r + depth if on_tooth else r
		points.append(Vector2(cos(angle) * current_r, sin(angle) * current_r))
	draw_colored_polygon(points, col)
	draw_circle(Vector2.ZERO, r * 0.35, Color(0.3, 0.3, 0.35))
	for i in range(4):
		var angle = i * TAU / 4
		draw_line(
			Vector2(cos(angle) * r * 0.35, sin(angle) * r * 0.35),
			Vector2(cos(angle) * r * 0.8, sin(angle) * r * 0.8),
			Color(0.4, 0.4, 0.45), 4.0
		)
