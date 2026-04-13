@tool
extends StaticBody2D
class_name InkAbsorber

@export var ink_dps: float = 8.0                  # Tinte pro Sekunde beim Spieler
@export var echo_dry_speed: float = 2.0            # Wie schnell Echos trocknen (dry_mult Reduktion)
@export var statue_damage_dps: float = 0.0         # Statuen werden optional beschädigt
@export var width: float = 120.0
@export var height: float = 16.0
@export var absorb_color: Color = Color(0.2, 0.08, 0.05)   # Dunkelbraun vollgesogen
@export var dry_color: Color = Color(0.76, 0.6, 0.42)      # Hellbeige trocken

var _absorption: float = 0.0   # 0.0 = trocken, 1.0 = vollgesogen
var _bodies_on_top: Array = []

@onready var col = $CollisionShape2D

func _ready() -> void:
	if Engine.is_editor_hint():
		_build_collision()
		return
	_build_collision()
	# Area2D für body detection
	var area = Area2D.new()
	var area_col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width, height + 4)
	area_col.shape = shape
	area_col.position = Vector2(0, -2)
	area.add_child(area_col)
	area.collision_layer = 0
	area.collision_mask = 0b11111  # alles
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _build_collision() -> void:
	if not has_node("CollisionShape2D"):
		return
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width, height)
	$CollisionShape2D.shape = shape

func _on_body_entered(body: Node2D) -> void:
	if not body in _bodies_on_top:
		_bodies_on_top.append(body)

func _on_body_exited(body: Node2D) -> void:
	_bodies_on_top.erase(body)
	if body.is_in_group("echo") and body.get("is_wet") == true:
		if "dry_mult" in body:
			body.dry_mult = 1.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return

	var prev_absorption := _absorption

	for body in _bodies_on_top.duplicate():
		if not is_instance_valid(body):
			_bodies_on_top.erase(body)
			continue

		# Spieler → Tinte absaugen
		if body.is_in_group("player"):
			Ink.damage(ink_dps * delta)
			_absorption = min(_absorption + (ink_dps * delta) / 100.0, 1.0)

		# Echo → schneller trocknen (Feuchtigkeit wird absorbiert)
		elif body.is_in_group("echo") and body.get("is_wet") == true:
			if body.has_method("set") and "dry_mult" in body:
				body.dry_mult = max(body.dry_mult - echo_dry_speed * delta, 0.1)
			_absorption = min(_absorption + 0.05 * delta, 1.0)

		# Statue → optional Schaden / bleibt einfach liegen
		elif body.is_in_group("ink_objects") and not body.is_in_group("echo"):
			if statue_damage_dps > 0.0:
				pass  # Statuen haben kein HP-System, ggf. queue_free nach Zeit
			_absorption = min(_absorption + 0.01 * delta, 1.0)

	if _absorption != prev_absorption:
		queue_redraw()

func _draw() -> void:
	var w = width
	var h = height
	var hx = -w * 0.5
	var hy = -h * 0.5

	# Basis-Farbe interpoliert zwischen trocken und vollgesogen
	var base_col = dry_color.lerp(absorb_color, _absorption)

	# Schatten
	draw_rect(Rect2(hx + 2, hy + 2, w, h), Color(0, 0, 0, 0.25))

	# Haupt-Körper
	draw_rect(Rect2(hx, hy, w, h), base_col)

	# Welliges Muster (Pappe-Optik) – horizontale Rillen
	var stripe_col = Color(base_col.r * 0.85, base_col.g * 0.85, base_col.b * 0.85, 1.0)
	var stripe_count = int(w / 12)
	for i in range(stripe_count):
		var sx = hx + i * 12
		draw_rect(Rect2(sx, hy + 2, 6, h - 4), stripe_col)

	# Tinte-Flecken wenn absorbiert
	if _absorption > 0.1:
		var ink_col = Color(0.05, 0.02, 0.08, _absorption * 0.7)
		draw_rect(Rect2(hx + 4, hy + 3, w * _absorption - 4, h - 6), ink_col)
		# Unregelmäßige Tinte-Ränder
		for i in range(int(_absorption * 5)):
			var spot_x = hx + (i * 17 % int(w))
			var spot_y = hy + 3
			draw_circle(Vector2(spot_x, spot_y + h * 0.3), 3.0 + i % 3, ink_col)

	# Rand
	draw_rect(Rect2(hx, hy, w, h), Color(base_col.r * 0.6, base_col.g * 0.6, base_col.b * 0.6), false, 1.5)

	# Oberkante leicht heller (Licht)
	draw_rect(Rect2(hx + 2, hy, w - 4, 3), Color(1, 1, 1, 0.15))
