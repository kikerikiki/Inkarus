extends Gear
class_name GearMissingTooth

signal tooth_filled

@export var missing_tooth_index: int = 0

var _tooth_filled: bool = false
var _fill_area: Area2D
var _fill_grace: bool = false

func _ready():
	super._ready()
	_build_fill_area()
	is_blocked = true

func _build_fill_area():
	_fill_area = Area2D.new()
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = tooth_depth * 1.5
	col.shape = shape
	var angle = (float(missing_tooth_index) / tooth_count) * TAU
	var gap_pos = Vector2(cos(angle), sin(angle)) * (radius + tooth_depth * 0.5)
	_fill_area.position = gap_pos
	_fill_area.add_child(col)
	add_child(_fill_area)
	_fill_area.collision_mask = $Area2D.collision_mask
	_fill_area.body_entered.connect(_on_fill_area_body_entered)

func _on_body_entered(body: Node2D):
	if not _tooth_filled:
		return
	if _fill_grace:
		return  # Schutzzeit aktiv → kein Block
	super._on_body_entered(body)

func _on_fill_area_body_entered(body: Node2D):
	if _tooth_filled:
		return
	if body.is_in_group("echo") or body.is_in_group("ink_objects"):
		_tooth_filled = true
		_fill_grace = true
		tooth_filled.emit()
		queue_redraw()
		if body.has_method("dissolve"):
			body.dissolve()
		else:
			body.queue_free()
		unblock()
		# Nach 1 Sekunde Schutzzeit aufheben
		await get_tree().create_timer(1.0).timeout
		_fill_grace = false

func _draw():
	_draw_gear_with_gap()

func _draw_gear_with_gap():
	var teeth = tooth_count
	var r = radius
	var depth = tooth_depth
	var col_normal = Color(0.6, 0.6, 0.65)
	var points: PackedVector2Array = []
	var steps = teeth * 4
	for i in range(steps):
		var t = float(i) / steps
		var angle = t * TAU
		var tooth_idx = i / 4
		var on_tooth = (i % 4) < 2
		var is_missing = (tooth_idx == missing_tooth_index)
		var current_r: float
		if is_missing and not _tooth_filled:
			current_r = r - depth * 0.3
		else:
			current_r = r + depth if on_tooth else r
		points.append(Vector2(cos(angle) * current_r, sin(angle) * current_r))
	draw_colored_polygon(points, col_normal)

	# Lücke markieren
	if not _tooth_filled:
		var gap_angle = (float(missing_tooth_index) / teeth) * TAU
		var gx = cos(gap_angle) * (r + depth * 0.5)
		var gy = sin(gap_angle) * (r + depth * 0.5)
		draw_circle(Vector2(gx, gy), depth * 0.6, Color(0.8, 0.1, 0.1, 0.7))
		draw_circle(Vector2(gx, gy), depth * 0.4, Color(1.0, 0.2, 0.2, 0.5))
	else:
		var gap_angle = (float(missing_tooth_index) / teeth) * TAU
		var gx = cos(gap_angle) * (r + depth * 0.5)
		var gy = sin(gap_angle) * (r + depth * 0.5)
		draw_circle(Vector2(gx, gy), depth * 0.6, Color(0.05, 0.05, 0.1, 1.0))

	# Innenkreis + Speichen
	draw_circle(Vector2.ZERO, r * 0.35, Color(0.3, 0.3, 0.35))
	for i in range(4):
		var angle = i * TAU / 4
		draw_line(
			Vector2(cos(angle) * r * 0.35, sin(angle) * r * 0.35),
			Vector2(cos(angle) * r * 0.8, sin(angle) * r * 0.8),
			Color(0.4, 0.4, 0.45), 4.0
		)
