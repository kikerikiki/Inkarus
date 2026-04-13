@tool
extends AnimatableBody2D
class_name CardboardPlatform

signal torn

@export var plat_width: float = 120.0
@export var plat_height: float = 12.0
@export var max_bend: float = 18.0
@export var bend_speed: float = 0.4
@export var recover_speed: float = 0.25
@export var tear_threshold: float = 0.85
@export var tear_time: float = 1.2
@export var wet_tear_mult: float = 2.5
@export var splinter_count: int = 8
@export var collision_segments: int = 5

const C_DRY_LIGHT  = Color(0.88, 0.72, 0.52)
const C_DRY_MID    = Color(0.76, 0.58, 0.38)
const C_DRY_DARK   = Color(0.58, 0.42, 0.26)
const C_WET_LIGHT  = Color(0.55, 0.38, 0.22)
const C_WET_MID    = Color(0.38, 0.24, 0.12)
const C_WET_DARK   = Color(0.22, 0.12, 0.06)
const C_STRIPE     = Color(0.64, 0.48, 0.30, 0.6)
const C_CRACK      = Color(0.20, 0.10, 0.04, 0.9)
const C_TAPE       = Color(0.92, 0.86, 0.56, 0.85)
const C_SHADOW     = Color(0.0,  0.0,  0.0,  0.20)

var _bend: float = 0.0
var _wet: float = 0.0
var _tear_timer: float = 0.0
var _is_torn: bool = false
var _bodies_on: Array = []
var _crack_positions: Array = []
var _segment_shapes: Array = []

@onready var _area: Area2D = $DetectArea

func _ready() -> void:
	if Engine.is_editor_hint():
		_build_collision()
		queue_redraw()
		return
	_build_collision()
	_generate_cracks()
	_area.monitoring = true
	_area.collision_mask = 0xFFFFFFFF
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	queue_redraw()

func _build_collision() -> void:
	# Alte Segmente entfernen
	for s in _segment_shapes:
		if is_instance_valid(s):
			s.queue_free()
	_segment_shapes.clear()

	# DetectArea Shape
	if has_node("DetectArea"):
		var acol = $DetectArea/CollisionShape2D
		var ashape = RectangleShape2D.new()
		ashape.size = Vector2(plat_width, plat_height + 20)
		acol.shape = ashape

	# Segmentierte Collision Shapes
	var seg_w = plat_width / collision_segments
	for i in range(collision_segments):
		var col = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(seg_w - 1.0, plat_height)
		col.shape = shape
		add_child(col)
		_segment_shapes.append(col)

func _update_collision_bend() -> void:
	var hw = plat_width * 0.5
	var seg_w = plat_width / collision_segments
	var bend_px = _bend * max_bend

	for i in range(_segment_shapes.size()):
		var col = _segment_shapes[i] as CollisionShape2D
		if not is_instance_valid(col):
			continue

		var t = (float(i) + 0.5) / collision_segments
		var x = -hw + t * plat_width
		var sag = bend_px * 4.0 * t * (1.0 - t)

		# Tangenten-Winkel der Parabel
		var dt = 1.0 / collision_segments
		var t_next = clamp(t + dt * 0.5, 0.0, 1.0)
		var t_prev = clamp(t - dt * 0.5, 0.0, 1.0)
		var sag_next = bend_px * 4.0 * t_next * (1.0 - t_next)
		var sag_prev = bend_px * 4.0 * t_prev * (1.0 - t_prev)
		var slope = (sag_next - sag_prev) / seg_w
		var angle = atan(slope)

		col.position = Vector2(x, sag)
		col.rotation = angle

func _generate_cracks() -> void:
	_crack_positions.clear()
	for i in range(4):
		_crack_positions.append(randf_range(-plat_width * 0.4, plat_width * 0.4))

func _on_body_entered(body: Node2D) -> void:
	if body not in _bodies_on:
		_bodies_on.append(body)
	if body.is_in_group("echo"):
		_wet = min(_wet + 0.4, 1.0)

func _on_body_exited(body: Node2D) -> void:
	_bodies_on.erase(body)

func _get_load() -> float:
	var total := 0.0
	for body in _bodies_on.duplicate():
		if not is_instance_valid(body):
			_bodies_on.erase(body)
			continue
		if body.is_in_group("player"):
			total += 1.0
		elif body.is_in_group("echo"):
			total += 0.6
		elif body.is_in_group("ink_objects"):
			total += 0.8
	return clamp(total, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _is_torn:
		return

	var load = _get_load()

	if _wet > 0.0 and load == 0.0:
		_wet = max(_wet - 0.05 * delta, 0.0)

	if load > 0.01:
		_bend = min(_bend + bend_speed * load * delta, 1.0)
	else:
		_bend = max(_bend - recover_speed * delta, 0.0)

	if _bend >= tear_threshold:
		var speed_mult = wet_tear_mult if _wet > 0.3 else 1.0
		_tear_timer += delta * speed_mult
		if _tear_timer >= tear_time:
			_tear()
	else:
		_tear_timer = max(_tear_timer - delta * 0.5, 0.0)

	_update_collision_bend()
	queue_redraw()

func _tear() -> void:
	if _is_torn:
		return
	_is_torn = true
	torn.emit()

	var parent = get_parent()
	for i in range(splinter_count):
		parent.add_child(_make_splinter(i))

	await get_tree().create_timer(0.05).timeout
	queue_free()

func _make_splinter(index: int) -> RigidBody2D:
	var s = RigidBody2D.new()
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	var sw = plat_width / splinter_count
	var sh = plat_height * randf_range(0.5, 1.2)
	shape.size = Vector2(sw * randf_range(0.6, 1.0), sh)
	col.shape = shape
	s.add_child(col)

	var t = (float(index) + 0.5) / splinter_count
	var bend_px = _bend * max_bend
	var sag = bend_px * 4.0 * t * (1.0 - t)
	s.global_position = global_position + Vector2(
		-plat_width * 0.5 + (plat_width / splinter_count) * index + (plat_width / splinter_count) * 0.5,
		sag
	)
	s.gravity_scale = 1.2

	var splinter_col = C_WET_MID.lerp(C_DRY_MID, 1.0 - _wet)
	var splinter_size = shape.size

	# Inline draw via _draw override nicht möglich auf dynamischen Nodes
	# Stattdessen: einfaches ColorRect-ähnliches via MeshInstance2D wäre ideal
	# Hier: wir nutzen ein Label als Placeholder – in Praxis Sprite ersetzen
	var dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.5, -0.3)).normalized()
	s.linear_velocity = dir * randf_range(80, 220)
	s.angular_velocity = randf_range(-4.0, 4.0)

	var timer = Timer.new()
	timer.wait_time = randf_range(0.8, 1.5)
	timer.one_shot = true
	timer.autostart = true
	s.add_child(timer)
	timer.timeout.connect(func(): if is_instance_valid(s): s.queue_free())

	return s

func _draw() -> void:
	if _is_torn:
		return

	var hw = plat_width * 0.5
	var hh = plat_height * 0.5
	var bend_px = _bend * max_bend

	var col_l = C_DRY_LIGHT.lerp(C_WET_LIGHT, _wet)
	var col_m = C_DRY_MID.lerp(C_WET_MID, _wet)
	var col_d = C_DRY_DARK.lerp(C_WET_DARK, _wet)

	var seg = 12
	var top_pts = PackedVector2Array()
	var bot_pts = PackedVector2Array()

	for i in range(seg + 1):
		var t = float(i) / seg
		var x = -hw + t * plat_width
		var sag = bend_px * 4.0 * t * (1.0 - t)
		top_pts.append(Vector2(x, -hh + sag))
		bot_pts.append(Vector2(x,  hh + sag))

	# Schatten
	var shadow_pts = PackedVector2Array()
	for p in top_pts:
		shadow_pts.append(p + Vector2(2, 3))
	for i in range(bot_pts.size() - 1, -1, -1):
		shadow_pts.append(bot_pts[i] + Vector2(2, 3))
	draw_colored_polygon(shadow_pts, C_SHADOW)

	# Haupt-Polygon
	var main_pts = PackedVector2Array()
	for p in top_pts:
		main_pts.append(p)
	for i in range(bot_pts.size() - 1, -1, -1):
		main_pts.append(bot_pts[i])
	draw_colored_polygon(main_pts, col_m)

	# Rillen
	var stripe_steps = int(plat_width / 9)
	for i in range(stripe_steps):
		var t = float(i) / stripe_steps + 0.5 / stripe_steps
		var x = -hw + t * plat_width
		var sag = bend_px * 4.0 * t * (1.0 - t)
		draw_line(Vector2(x, -hh + sag + 1), Vector2(x, hh + sag - 1), C_STRIPE, 0.8)

	# Kanten
	draw_polyline(top_pts, col_l, 2.0)
	draw_polyline(bot_pts, col_d, 1.0)

	# Risse
	if _bend > 0.5:
		var crack_alpha = (_bend - 0.5) / 0.5
		for cx in _crack_positions:
			var t = (cx + hw) / plat_width
			var sag = bend_px * 4.0 * t * (1.0 - t)
			var crack_col = Color(C_CRACK.r, C_CRACK.g, C_CRACK.b, crack_alpha * C_CRACK.a)
			var p0 = Vector2(cx, -hh * 0.3 + sag)
			var p1 = Vector2(cx + randf_range(-3, 3), sag)
			var p2 = Vector2(cx + randf_range(-3, 3), hh * 0.3 + sag)
			draw_polyline([p0, p1, p2], crack_col, 1.5)

	# Tape
	if _bend < tear_threshold:
		var mid_sag = bend_px * 4.0 * 0.5 * 0.5
		draw_rect(Rect2(-18, -hh + mid_sag, 36, plat_height * 0.6), C_TAPE)

	# Rand
	draw_polyline(top_pts + PackedVector2Array([bot_pts[-1]]), col_d, 1.0)
