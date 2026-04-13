@tool
extends Node2D
class_name WobbleWaage

signal tipped_left
signal tipped_right
signal balanced

@export var beam_length: float = 200.0
@export var beam_height: float = 14.0
@export var platform_width: float = 60.0
@export var platform_height: float = 10.0
@export var max_angle: float = 55.0
@export var tip_angle: float = 45.0
@export var rotation_speed: float = 60.0
@export var return_speed: float = 30.0
@export var player_weight: float = 1.0
@export var echo_weight: float = 0.5
@export var statue_weight: float = 0.8

const C_CARDBOARD   = Color(0.76, 0.58, 0.38)
const C_CARDBOARD_D = Color(0.58, 0.42, 0.26)
const C_CARDBOARD_L = Color(0.88, 0.72, 0.52)
const C_STRIPE      = Color(0.64, 0.48, 0.30)
const C_PIVOT       = Color(0.40, 0.28, 0.16)
const C_TAPE        = Color(0.92, 0.86, 0.56, 0.85)
const C_SHADOW      = Color(0.0, 0.0, 0.0, 0.22)

var _current_angle: float = 0.0
var _is_tipped: bool = false
var _tip_tween: Tween

@onready var _pivot: Node2D = $Pivot
@onready var _left_area: Area2D = $Pivot/LeftArea
@onready var _right_area: Area2D = $Pivot/RightArea

func _ready() -> void:
	if Engine.is_editor_hint():
		if has_node("Pivot"):
			_position_children(get_node("Pivot"))
		queue_redraw()
		return

	_position_children(_pivot)

	_left_area.monitoring = true
	_left_area.monitorable = false
	_left_area.collision_mask = 0xFFFFFFFF

	_right_area.monitoring = true
	_right_area.monitorable = false
	_right_area.collision_mask = 0xFFFFFFFF

	queue_redraw()
	_pivot.queue_redraw()

func _position_children(pivot: Node2D) -> void:
	var half = beam_length * 0.5
	var py = -beam_height * 0.5 - platform_height * 0.5

	if pivot.has_node("BeamBody"):
		var beam = pivot.get_node("BeamBody")
		beam.position = Vector2.ZERO
		var col = beam.get_node("CollisionShape2D")
		var shape = RectangleShape2D.new()
		shape.size = Vector2(beam_length, beam_height)
		col.shape = shape

	if pivot.has_node("LeftPlatform"):
		var lp = pivot.get_node("LeftPlatform")
		lp.position = Vector2(-half + platform_width * 0.5, py)
		var col = lp.get_node("CollisionShape2D")
		var shape = RectangleShape2D.new()
		shape.size = Vector2(platform_width, platform_height)
		col.shape = shape

	if pivot.has_node("RightPlatform"):
		var rp = pivot.get_node("RightPlatform")
		rp.position = Vector2(half - platform_width * 0.5, py)
		var col = rp.get_node("CollisionShape2D")
		var shape = RectangleShape2D.new()
		shape.size = Vector2(platform_width, platform_height)
		col.shape = shape

	if pivot.has_node("LeftArea"):
		var la = pivot.get_node("LeftArea")
		la.position = Vector2(-half + platform_width * 0.5, py)
		var col = la.get_node("CollisionShape2D")
		var shape = RectangleShape2D.new()
		shape.size = Vector2(platform_width, platform_height + 24)
		col.shape = shape

	if pivot.has_node("RightArea"):
		var ra = pivot.get_node("RightArea")
		ra.position = Vector2(half - platform_width * 0.5, py)
		var col = ra.get_node("CollisionShape2D")
		var shape = RectangleShape2D.new()
		shape.size = Vector2(platform_width, platform_height + 24)
		col.shape = shape

func _get_weight(area: Area2D) -> float:
	var total := 0.0
	for body in area.get_overlapping_bodies():
		if body.is_in_group("player"):
			total += player_weight
		elif body.is_in_group("echo"):
			total += echo_weight
		elif body.is_in_group("ink_objects"):
			total += statue_weight
	return total

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _is_tipped:
		return

	var left_w = _get_weight(_left_area)
	var right_w = _get_weight(_right_area)
	var diff = right_w - left_w

	if abs(diff) < 0.01:
		if abs(_current_angle) > 0.1:
			_current_angle = move_toward(_current_angle, 0.0, return_speed * delta)
		else:
			_current_angle = 0.0
	else:
		_current_angle += diff * rotation_speed * delta
		_current_angle = clamp(_current_angle, -max_angle, max_angle)

	if abs(_current_angle) >= max_angle:
		_trigger_tip(sign(_current_angle) as int)
		return

	_pivot.rotation_degrees = _current_angle
	_check_player_slip()
	queue_redraw()
	_pivot.queue_redraw()

func _trigger_tip(dir: int) -> void:
	_is_tipped = true
	if _tip_tween:
		_tip_tween.kill()
	_tip_tween = create_tween()

	_tip_tween.tween_method(
		func(a: float):
			_current_angle = a
			_pivot.rotation_degrees = a
			queue_redraw()
			_pivot.queue_redraw(),
		_current_angle, float(dir) * max_angle, 0.25
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	if dir == -1:
		tipped_left.emit()
	else:
		tipped_right.emit()

	_tip_tween.tween_interval(1.2)
	_tip_tween.tween_method(
		func(a: float):
			_current_angle = a
			_pivot.rotation_degrees = a
			queue_redraw()
			_pivot.queue_redraw(),
		float(dir) * max_angle, 0.0, 0.7
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tip_tween.tween_callback(func():
		_is_tipped = false
		balanced.emit()
	)

func _check_player_slip() -> void:
	if abs(_current_angle) < tip_angle:
		return
	var slip_dir = sign(_current_angle)
	var area = _left_area if slip_dir > 0 else _right_area
	for body in area.get_overlapping_bodies():
		if body.is_in_group("player") and body is CharacterBody2D:
			body.velocity.x += slip_dir * 180.0
			body.velocity.y -= 40.0

# ── GRAFIK WobbleWaage (nur Pivot-Dreieck) ────────────────────────
func _draw() -> void:
	var pivot_pts = PackedVector2Array([
		Vector2(-12, 0), Vector2(12, 0), Vector2(0, 20)
	])
	draw_colored_polygon(pivot_pts, C_PIVOT)
	draw_polyline(pivot_pts + PackedVector2Array([pivot_pts[0]]), C_CARDBOARD_D, 1.5)
	draw_rect(Rect2(-14, -4, 28, 8), C_TAPE)
	draw_polyline([
		Vector2(-14,-4), Vector2(14,-4), Vector2(14,4),
		Vector2(-14,4), Vector2(-14,-4)
	], Color(0.7, 0.65, 0.35, 0.6), 1.0)

# ── GRAFIK Pivot Content (wird von pivot_draw.gd aufgerufen) ──────
func _draw_pivot_content(node: Node2D) -> void:
	var hw = beam_length * 0.5
	var hh = beam_height * 0.5
	var pw = platform_width
	var ph = platform_height
	var py = -hh - ph * 0.5

	# ── Balken Schatten ──
	node.draw_rect(Rect2(-hw + 2, -hh + 2, beam_length, beam_height), C_SHADOW)

	# ── Balken Körper ──
	node.draw_rect(Rect2(-hw, -hh, beam_length, beam_height), C_CARDBOARD)

	# Rillen
	for i in range(int(beam_length / 10)):
		var x = -hw + i * 10 + 5
		node.draw_line(Vector2(x, -hh + 2), Vector2(x, hh - 2), C_STRIPE, 0.8)

	# Oberkante
	node.draw_line(Vector2(-hw, -hh), Vector2(hw, -hh), C_CARDBOARD_L, 2.0)

	# Rand
	node.draw_polyline([
		Vector2(-hw, -hh), Vector2(hw, -hh),
		Vector2(hw, hh), Vector2(-hw, hh), Vector2(-hw, -hh)
	], C_CARDBOARD_D, 1.5)

	# Tape Mitte
	node.draw_rect(Rect2(-16, -hh - 2, 32, beam_height + 4), C_TAPE)
	node.draw_polyline([
		Vector2(-16, -hh-2), Vector2(16, -hh-2),
		Vector2(16, hh+2), Vector2(-16, hh+2), Vector2(-16, -hh-2)
	], Color(0.7, 0.65, 0.35, 0.6), 1.0)

	# ── Linke Plattform ──
	_draw_plat(node, Vector2(-hw + pw * 0.5, py), pw, ph)

	# ── Rechte Plattform ──
	_draw_plat(node, Vector2(hw - pw * 0.5, py), pw, ph)

func _draw_plat(node: Node2D, center: Vector2, pw: float, ph: float) -> void:
	var hpw = pw * 0.5
	var hph = ph * 0.5

	# Schatten
	node.draw_rect(Rect2(center.x - hpw + 2, center.y - hph + 2, pw, ph), C_SHADOW)

	# Körper
	node.draw_rect(Rect2(center.x - hpw, center.y - hph, pw, ph), C_CARDBOARD)

	# Rillen
	for i in range(int(pw / 8)):
		var x = center.x - hpw + i * 8 + 4
		node.draw_line(
			Vector2(x, center.y - hph + 1),
			Vector2(x, center.y + hph - 1),
			C_STRIPE, 0.8
		)

	# Oberkante
	node.draw_line(
		Vector2(center.x - hpw, center.y - hph),
		Vector2(center.x + hpw, center.y - hph),
		C_CARDBOARD_L, 1.5
	)

	# Rand
	node.draw_polyline([
		Vector2(center.x - hpw, center.y - hph),
		Vector2(center.x + hpw, center.y - hph),
		Vector2(center.x + hpw, center.y + hph),
		Vector2(center.x - hpw, center.y + hph),
		Vector2(center.x - hpw, center.y - hph)
	], C_CARDBOARD_D, 1.5)

	# Tape-Ecken
	for corner in [
		Vector2(center.x - hpw, center.y - hph),
		Vector2(center.x + hpw, center.y - hph),
		Vector2(center.x - hpw, center.y + hph),
		Vector2(center.x + hpw, center.y + hph)
	]:
		node.draw_circle(corner, 3.5, C_TAPE)
