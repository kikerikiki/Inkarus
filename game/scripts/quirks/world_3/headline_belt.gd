extends StaticBody2D

@export var speed: float = 100.0
@export_enum("Left", "Right") var direction: String = "Right"
@export var belt_width: float = 404.0
@export var belt_height: float = 80.0
@export var loop_speed: float = 120.0

@onready var belt_sprite = $BeltSprite
@onready var detection_area = $DetectionArea

var _looping_bodies: Dictionary = {}
var _area_y_offsets: Dictionary = {}

func _ready():
	belt_sprite.material = belt_sprite.material.duplicate()
	_update_settings()
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)
	detection_area.area_entered.connect(_on_area_entered)

func _get_surface_y() -> float:
	var col = $CollisionShape2D
	if col.shape is RectangleShape2D:
		var half_h = (col.shape as RectangleShape2D).size.y * 0.5
		return col.global_position.y - half_h * global_scale.y
	return global_position.y

func _on_body_entered(body: Node2D):
	if body in _looping_bodies:
		return
	if not (body is RigidBody2D or body is CharacterBody2D or body is AnimatableBody2D):
		return
	_start_loop(body)

func _on_body_exited(body: Node2D):
	pass

func _on_area_entered(area: Area2D):
	if area in _looping_bodies:
		return
	_area_y_offsets[area] = area.global_position.y - _get_surface_y()
	_start_loop(area)

func _start_loop(body: Node2D):
	var surface_y = _get_surface_y()
	var bottom_y  = _get_surface_y() + belt_height * global_scale.y
	var left_x    = global_position.x
	var right_x   = global_position.x + belt_width * global_scale.x

	var top_left     = Vector2(left_x,  surface_y)
	var top_right    = Vector2(right_x, surface_y)
	var bottom_right = Vector2(right_x, bottom_y)
	var bottom_left  = Vector2(left_x,  bottom_y)

	var waypoints: Array
	if direction == "Right":
		waypoints = [top_right, bottom_right, bottom_left, top_left]
	else:
		waypoints = [top_left, bottom_left, bottom_right, top_right]

	if body is RigidBody2D:
		if not body.is_in_group("ink_objects"):
			body.freeze = true
	elif body is AnimatableBody2D:
		body.sync_to_physics = false

	var tween = create_tween()
	var prev = body.global_position
	for wp in waypoints:
		var dist = prev.distance_to(wp)
		var duration = max(dist / loop_speed, 0.05)
		tween.tween_property(body, "global_position", wp, duration)\
			.set_trans(Tween.TRANS_LINEAR)
		prev = wp

	tween.tween_callback(func():
		if body is RigidBody2D:
			if not body.is_in_group("ink_objects"):
				body.freeze = false
				body.linear_velocity = Vector2.ZERO
		elif body is AnimatableBody2D:
			body.sync_to_physics = true
		_area_y_offsets.erase(body)
		_looping_bodies.erase(body)
		if body is Area2D:
			if detection_area.overlaps_area(body):
				_start_loop(body)
		else:
			if detection_area.overlaps_body(body):
				_start_loop(body)
	)

	_looping_bodies[body] = tween

func _physics_process(delta):
	var dir_val = 1.0 if direction == "Right" else -1.0
	var target_vel = Vector2(speed * dir_val, 0)

	for body in detection_area.get_overlapping_bodies():
		if body is RigidBody2D:
			if body in _looping_bodies:
				continue
			var diff = target_vel - body.linear_velocity
			body.apply_central_force(diff * body.mass * 15.0)
		elif body is AnimatableBody2D:
			if body in _looping_bodies:
				continue
			body.global_position.x += speed * dir_val * delta
		elif body is CharacterBody2D:
			if body in _looping_bodies:
				continue
			body.global_position.x += speed * dir_val * delta

	for area in detection_area.get_overlapping_areas():
		if area in _looping_bodies:
			continue
		area.global_position.x += speed * dir_val * delta
		var y_offset = _area_y_offsets.get(area, 0.0)
		area.global_position.y = _get_surface_y() + y_offset

func _update_settings():
	var dir_val = 1.0 if direction == "Right" else -1.0
	constant_linear_velocity = Vector2(speed * dir_val, 0)

	var mat = belt_sprite.material as ShaderMaterial
	if mat:
		var shader_speed = (speed / 1000.0) * dir_val
		mat.set_shader_parameter("scroll_speed", shader_speed)

func change_direction(new_dir: String):
	direction = new_dir
	_update_settings()
