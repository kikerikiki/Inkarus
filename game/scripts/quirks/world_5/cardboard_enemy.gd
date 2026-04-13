@tool
extends CharacterBody2D
class_name CardboardEnemy

@export var travel_distance: float = 200.0
@export var speed: float = 60.0
@export var stun_time: float = 0.8
@export var rail_height: float = 8.0
@export var start_direction: float = 1.0
@export var tape_slow_mult: float = 0.15

const C_CARD_LIGHT  = Color(0.88, 0.72, 0.52)
const C_CARD_MID    = Color(0.76, 0.58, 0.38)
const C_CARD_DARK   = Color(0.58, 0.42, 0.26)
const C_RAIL        = Color(0.30, 0.22, 0.14)
const C_RAIL_BOLT   = Color(0.50, 0.38, 0.22)
const C_VISOR       = Color(0.15, 0.10, 0.05, 0.9)
const C_TAPE        = Color(0.92, 0.86, 0.56, 0.85)
const C_SHADOW      = Color(0.0, 0.0, 0.0, 0.22)
const C_LANCE       = Color(0.65, 0.48, 0.28)
const C_DAMAGE      = Color(1.0, 0.2, 0.1, 0.7)

var _dir: float = 1.0
var _start_pos: Vector2
var _stunned: bool = false
var _stun_timer: float = 0.0
var _damage_flash: float = 0.0
var _wobble: float = 0.0
var _speed_mult: float = 1.0

@onready var _hit_area: Area2D = $HitArea

func _ready() -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_dir = start_direction
	# Wenn links startend: start_pos um travel_distance verschieben
	# damit er die volle Strecke nach links fahren kann
	if _dir < 0:
		_start_pos = global_position - Vector2(travel_distance, 0)
	else:
		_start_pos = global_position
	_build_collision()
	_hit_area.monitoring = true
	_hit_area.collision_mask = 0xFFFFFFFF
	_hit_area.body_entered.connect(_on_hit_body_entered)
	add_to_group("actors")
	queue_redraw()

func set_slowed(value: bool) -> void:
	_speed_mult = tape_slow_mult if value else 1.0
	
func _build_collision() -> void:
	var col = $CollisionShape2D
	var shape = CapsuleShape2D.new()
	shape.radius = 12.0
	shape.height = 28.0
	col.shape = shape

	var hcol = $HitArea/CollisionShape2D
	var hshape = RectangleShape2D.new()
	hshape.size = Vector2(36, 40)
	hcol.shape = hshape

func _on_hit_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		Ink.damage(99999.0)

	elif body.is_in_group("echo"):
		if body.has_method("dissolve"):
			body.dissolve()
		else:
			body.queue_free()
		_stun()
		_damage_flash = 0.3

	elif body.is_in_group("ink_objects") and not body.is_in_group("echo"):
		body.queue_free()
		_stun()
		_damage_flash = 0.3

func _stun() -> void:
	_stunned = true
	_stun_timer = stun_time

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_wobble += delta * speed * 0.15
	_damage_flash = max(_damage_flash - delta * 2.0, 0.0)

	if _stunned:
		_stun_timer -= delta
		velocity = Vector2.ZERO
		if _stun_timer <= 0.0:
			_stunned = false
		queue_redraw()
		move_and_slide()
		return

	velocity.x = _dir * speed * _speed_mult
	velocity.y = 0.0

	# Umkehren – kein scale.x mehr
	var traveled = global_position.x - _start_pos.x
	if traveled >= travel_distance and _dir > 0:
		_dir = -1.0
	elif traveled <= 0.0 and _dir < 0:
		_dir = 1.0

	move_and_slide()
	queue_redraw()

func _draw() -> void:
	# Nur Grafik spiegeln – Collision bleibt unberührt
	if _dir < 0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))

	var wobble_y = sin(_wobble) * 1.5 if not _stunned else sin(_wobble * 3.0) * 3.0
	var base_col = C_CARD_MID if _damage_flash <= 0 else C_CARD_MID.lerp(C_DAMAGE, _damage_flash)

	# ── Räder ──
	for rx in [-10.0, 8.0]:
		draw_circle(Vector2(rx, 16 + wobble_y), 6.0, C_CARD_DARK)
		draw_circle(Vector2(rx, 16 + wobble_y), 4.0, C_CARD_MID)
		draw_circle(Vector2(rx, 16 + wobble_y), 1.5, C_CARD_LIGHT)
		for j in range(4):
			var angle = j * PI * 0.5 + _wobble
			draw_line(
				Vector2(rx, 16 + wobble_y),
				Vector2(rx + cos(angle) * 4.0, 16 + wobble_y + sin(angle) * 4.0),
				C_CARD_DARK, 1.0
			)

	# ── Wagen-Basis ──
	draw_rect(Rect2(-14 + 2, 6 + wobble_y, 28, 8), C_SHADOW.darkened(0.1))
	draw_rect(Rect2(-14, 5 + wobble_y, 28, 8), base_col)
	draw_line(Vector2(-14, 5 + wobble_y), Vector2(14, 5 + wobble_y), C_CARD_LIGHT, 1.5)

	# ── Torso ──
	draw_rect(Rect2(-10 + 2, -8 + wobble_y, 20, 14), C_SHADOW)
	draw_rect(Rect2(-10, -9 + wobble_y, 20, 14), base_col)
	draw_rect(Rect2(-8, -8 + wobble_y, 8, 5), C_CARD_LIGHT)
	draw_rect(Rect2(1, -8 + wobble_y, 8, 5), C_CARD_LIGHT)
	draw_line(Vector2(-10, -2 + wobble_y), Vector2(10, -2 + wobble_y), C_CARD_DARK, 1.0)
	draw_rect(Rect2(-1.5, -9 + wobble_y, 3, 14), C_TAPE)

	# ── Schultern ──
	draw_rect(Rect2(-13, -9 + wobble_y, 5, 5), base_col)
	draw_rect(Rect2(8, -9 + wobble_y, 5, 5), base_col)

	# ── Helm ──
	draw_rect(Rect2(-8 + 2, -24 + wobble_y, 16, 16), C_SHADOW)
	draw_rect(Rect2(-8, -25 + wobble_y, 16, 16), base_col)
	draw_rect(Rect2(-5, -22 + wobble_y, 10, 5), C_VISOR)
	draw_rect(Rect2(-5, -22 + wobble_y, 10, 1), C_CARD_DARK)
	for k in range(3):
		draw_rect(Rect2(-6 + k * 4, -29 + wobble_y, 3, 5), base_col)

	# ── Lanze ──
	draw_line(Vector2(-5, -12 + wobble_y), Vector2(28, -16 + wobble_y), C_LANCE, 3.0)
	var tip = Vector2(28, -16 + wobble_y)
	draw_colored_polygon(PackedVector2Array([
		tip,
		tip + Vector2(-6, 3),
		tip + Vector2(-6, -3)
	]), C_CARD_DARK)

	# ── Stun-Sterne ──
	if _stunned:
		for s_i in range(3):
			var star_angle = _wobble * 3.0 + s_i * TAU / 3.0
			var star_pos = Vector2(cos(star_angle) * 18, -30 + sin(star_angle) * 8 + wobble_y)
			draw_circle(star_pos, 3.0, Color(1.0, 0.9, 0.2))
			draw_circle(star_pos, 1.5, Color(1.0, 1.0, 0.6))
