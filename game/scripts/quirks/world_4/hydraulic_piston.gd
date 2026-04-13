extends Node2D
class_name HydraulicPiston

signal extended
signal retracted

@export_enum("Horiz_Right", "Horiz_Left", "Vert_Down", "Vert_Up") var direction: String = "Horiz_Right"
@export var extend_distance: float = 150.0
@export var extend_speed: float = 120.0
@export var retract_speed: float = 80.0
@export var pause_extended: float = 0.8
@export var pause_retracted: float = 1.2
@export var auto_loop: bool = true
@export var start_extended: bool = false

@export var piston_width: float = 60.0
@export var piston_length: float = 120.0

var _is_extended: bool = false
var _is_moving: bool = false
var _arm_base_pos: Vector2
var _tween: Tween
var _last_arm_pos: Vector2

@onready var arm = $Arm
@onready var housing = $Housing
@onready var crush_area = $Arm/CrushArea

const C_BASE      = Color(0.18, 0.28, 0.42)
const C_HIGHLIGHT = Color(0.45, 0.65, 0.90)
const C_DARK      = Color(0.08, 0.13, 0.22)
const C_ACCENT    = Color(0.55, 0.80, 1.00)
const C_RIVET     = Color(0.30, 0.50, 0.75)
const C_WARN      = Color(1.00, 0.55, 0.10)

func _ready():
	_setup_positions()  # _arm_base_pos = wo der Arm im Editor ist
	_build_collision()
	crush_area.monitoring = true
	crush_area.monitorable = true
	crush_area.add_to_group("crush_areas")
	_last_arm_pos = arm.position
	if start_extended:
		arm.position = _arm_base_pos + _get_dir() * extend_distance
		_is_extended = true
		_last_arm_pos = arm.position
	if auto_loop:
		_start_loop()

func _get_dir() -> Vector2:
	match direction:
		"Horiz_Right": return Vector2(1, 0)
		"Horiz_Left":  return Vector2(-1, 0)
		"Vert_Down":   return Vector2(0, 1)
		"Vert_Up":     return Vector2(0, -1)
	return Vector2(1, 0)

func _is_h() -> bool:
	return direction == "Horiz_Right" or direction == "Horiz_Left"

func _setup_positions():
	housing.position = Vector2.ZERO
	# NICHT mehr berechnen – einfach die aktuelle Editor-Position merken
	_arm_base_pos = arm.position


func _build_collision():
	var h = _is_h()
	var head_w = piston_length * 0.22
	var head_h = piston_length * 0.22

	var hcol = housing.get_node("CollisionShape2D")
	var hshape = RectangleShape2D.new()
	hshape.size = Vector2(piston_length * 0.5, piston_width) if h else Vector2(piston_width, piston_length * 0.5)
	hcol.shape = hshape

	var acol = arm.get_node("CollisionShape2D")
	var ashape = RectangleShape2D.new()
	ashape.size = Vector2(head_w, piston_width) if h else Vector2(piston_width, head_h)
	acol.shape = ashape
	var dir = _get_dir()
	acol.position = Vector2(dir.x * head_w * 0.5, 0) if h else Vector2(0, dir.y * head_h * 0.5)

	var ccol = crush_area.get_node("CollisionShape2D")
	var cshape = RectangleShape2D.new()
	if h:
		cshape.size = Vector2(8.0, piston_width * 0.7)
		crush_area.position = dir * (head_w + cshape.size.x * 0.5)
	else:
		cshape.size = Vector2(piston_width * 0.7, 8.0)
		crush_area.position = dir * (head_h + cshape.size.y * 0.5)
	ccol.shape = cshape

# ── Grafik + Crush + Statue carry ────────────────────────────────
func _physics_process(_delta):
	queue_redraw()

	# Arm-Delta berechnen (wie weit hat sich der Arm diese Frame bewegt)
	var arm_delta = arm.position - _last_arm_pos
	_last_arm_pos = arm.position

	if not _is_moving:
		return

	for body in crush_area.get_overlapping_bodies():
		if not body.is_in_group("player"):
			# Statue mitbewegen – exakt so weit wie der Arm
			if body.is_in_group("ink_objects") and not body.is_in_group("echo"):
				var push = arm_delta.dot(_get_dir())
				if push > 0:  # nur wenn Arm sich ausfährt
					body.global_position += arm_delta
			continue

		# Crush Check Spieler
		var hit_count = 0
		for area in get_tree().get_nodes_in_group("crush_areas"):
			if area == crush_area:
				continue
			if body in area.get_overlapping_bodies():
				hit_count += 1

		if hit_count == 0:
			continue

		var to_player = body.global_position - crush_area.global_position
		var moving_towards = to_player.dot(_get_dir()) > 0
		if moving_towards:
			Ink.damage(99999.0)
			return

func _draw():
	var w = piston_width
	var l = piston_length
	if _is_h():
		_draw_h(w, l)
	else:
		_draw_v(w, l)

func _draw_h(w: float, l: float):
	var dir = _get_dir().x
	var hw = l * 0.5
	var hx = -hw * 0.5
	var hy = -w * 0.5

	# Gehäuse
	draw_rect(Rect2(hx + 2, hy + 2, hw, w), Color(0,0,0,0.3))
	draw_rect(Rect2(hx, hy, hw, w), C_DARK)
	draw_rect(Rect2(hx + 2, hy + 2, hw - 4, 6), C_HIGHLIGHT)
	for i in range(3):
		var sx = hx + 8 + i * 12
		draw_rect(Rect2(sx, hy + 4, 4, w - 8), C_BASE)
	for i in range(2):
		var ry = hy + w * 0.25 + i * w * 0.5
		draw_circle(Vector2(hx + 8, ry), 3.5, C_RIVET)
		draw_circle(Vector2(hx + 8, ry), 2.0, C_HIGHLIGHT)
		draw_circle(Vector2(hx + hw - 8, ry), 3.5, C_RIVET)
		draw_circle(Vector2(hx + hw - 8, ry), 2.0, C_HIGHLIGHT)
	draw_rect(Rect2(hx, hy, hw, w), C_HIGHLIGHT, false, 1.5)

	var rod_h = w * 0.3
	var head_w = l * 0.22
	var arm_x = arm.position.x
	var housing_edge = hx + hw if dir > 0 else hx

	# Kopf-Position: mindestens an Gehäuse-Kante (nie darunter)
	var head_x: float
	if dir > 0:
		head_x = max(arm_x, housing_edge)
	else:
		head_x = min(arm_x - head_w, housing_edge - head_w)

	# Stange – von Gehäuse-Kante bis Kopf
	var rod_start: float
	var rod_end: float
	if dir > 0:
		rod_start = housing_edge
		rod_end = head_x
	else:
		rod_start = head_x + head_w
		rod_end = housing_edge

	var rod_len = max(abs(rod_end - rod_start), 0.0)
	if rod_len > 0:
		var rod_x = min(rod_start, rod_end)
		draw_rect(Rect2(rod_x, -rod_h * 0.5, rod_len, rod_h), C_BASE)
		draw_rect(Rect2(rod_x, -rod_h * 0.5, rod_len, rod_h * 0.3), C_HIGHLIGHT)

	# Kopf immer zeichnen
	draw_rect(Rect2(head_x + 2, hy + 2, head_w, w), Color(0,0,0,0.3))
	draw_rect(Rect2(head_x, hy, head_w, w), C_BASE)
	draw_rect(Rect2(head_x + 2, hy + 2, head_w - 4, 8), C_ACCENT)
	draw_rect(Rect2(head_x + 2, hy + 2, 4, w - 4), C_HIGHLIGHT)
	var sw = 6.0
	for i in range(4):
		if i % 2 == 0:
			draw_rect(Rect2(head_x + head_w - sw * 4 + i * sw, hy, sw, w), C_WARN)
	draw_rect(Rect2(head_x, hy, head_w, w), C_HIGHLIGHT, false, 1.5)

func _draw_v(w: float, l: float):
	var dir = _get_dir().y
	var hh = l * 0.5
	var hy = -hh * 0.5
	var hx = -w * 0.5

	draw_rect(Rect2(hx + 2, hy + 2, w, hh), Color(0,0,0,0.3))
	draw_rect(Rect2(hx, hy, w, hh), C_DARK)
	draw_rect(Rect2(hx + 2, hy + 2, 6, hh - 4), C_HIGHLIGHT)
	for i in range(3):
		var sy = hy + 8 + i * 12
		draw_rect(Rect2(hx + 4, sy, w - 8, 4), C_BASE)
	for i in range(2):
		var rx = hx + w * 0.25 + i * w * 0.5
		draw_circle(Vector2(rx, hy + 8), 3.5, C_RIVET)
		draw_circle(Vector2(rx, hy + 8), 2.0, C_HIGHLIGHT)
	draw_rect(Rect2(hx, hy, w, hh), C_HIGHLIGHT, false, 1.5)

	var rod_w = w * 0.3
	var head_h = l * 0.22
	var arm_y = arm.position.y
	var housing_edge = hy + hh if dir > 0 else hy
	var head_y: float
	if dir > 0:
		head_y = arm_y
	else:
		head_y = arm_y - head_h

	var rod_start: float
	var rod_end: float
	if dir > 0:
		rod_start = housing_edge
		rod_end = head_y
	else:
		rod_start = head_y + head_h
		rod_end = housing_edge

	var rod_len = max(abs(rod_end - rod_start), 2.0)
	var rod_y = min(rod_start, rod_end)
	draw_rect(Rect2(-rod_w * 0.5, rod_y, rod_w, rod_len), C_BASE)
	draw_rect(Rect2(-rod_w * 0.5, rod_y, rod_w * 0.3, rod_len), C_HIGHLIGHT)

	draw_rect(Rect2(hx + 2, head_y + 2, w, head_h), Color(0,0,0,0.3))
	draw_rect(Rect2(hx, head_y, w, head_h), C_BASE)
	draw_rect(Rect2(hx + 2, head_y + 2, 8, head_h - 4), C_ACCENT)
	draw_rect(Rect2(hx + 2, head_y + 2, w - 4, 4), C_HIGHLIGHT)
	var sh = 6.0
	for i in range(4):
		if i % 2 == 0:
			draw_rect(Rect2(hx, head_y + head_h - sh * 4 + i * sh, w, sh), C_WARN)
	draw_rect(Rect2(hx, head_y, w, head_h), C_HIGHLIGHT, false, 1.5)

# ── Loop ─────────────────────────────────────────────────────────
func _start_loop():
	if _is_moving: return
	if _is_extended:
		await get_tree().create_timer(pause_extended).timeout
		retract()
	else:
		await get_tree().create_timer(pause_retracted).timeout
		extend()

func extend():
	if _is_extended or _is_moving: return
	_is_moving = true
	var target = _arm_base_pos + _get_dir() * extend_distance
	var duration = arm.position.distance_to(target) / extend_speed
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(arm, "position", target, duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func():
		_is_extended = true
		_is_moving = false
		extended.emit()
		if auto_loop: _start_loop()
	)

func retract():
	if not _is_extended or _is_moving: return
	_is_moving = true
	var duration = extend_distance / retract_speed
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(arm, "position", _arm_base_pos, duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func():
		_is_extended = false
		_is_moving = false
		retracted.emit()
		if auto_loop: _start_loop()
	)

func _push_statue(body: Node2D):
	body.global_position += _get_dir() * -1.0 * 2.0

# ── Manuelle Steuerung ────────────────────────────────────────────
func activate():
	auto_loop = false
	extend()

func deactivate():
	auto_loop = false
	retract()

func set_auto(value: bool):
	auto_loop = value
	if value and not _is_moving:
		_start_loop()
