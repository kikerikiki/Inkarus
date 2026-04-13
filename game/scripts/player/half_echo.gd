extends RigidBody2D
class_name HalfEcho

@export var lifetime: float = 2.0
@export var gravity_scale_new: float = 1.0
@export var dry_time: float = 1.0
@export var half_statue_scene: PackedScene

@export var start_damp: float = 0.2
@export var end_damp: float = 12.0
@export var end_gravity_scale: float = 0.15

@onready var anim = $Sprite2D

var facing_sign := 1
var _t: float = 0.0
var is_wet: bool = true

func _ready():
	gravity_scale = gravity_scale_new
	linear_damp = start_damp
	angular_damp = start_damp
	add_to_group("echo")
	add_to_group("ink_objects")

func set_facing(sign_dir: int):
	facing_sign = 1 if sign_dir >= 0 else -1
	if anim:
		anim.flip_h = (facing_sign == -1)
		anim.flip_v = (facing_sign == -1)

func _physics_process(delta: float):
	_t += delta

	var p = clampf(_t / maxf(0.001, dry_time), 0.0, 1.0)
	linear_damp = lerp(start_damp, end_damp, p)
	angular_damp = lerp(start_damp, end_damp, p)
	gravity_scale = lerp(gravity_scale_new, end_gravity_scale, p)

	if _t >= dry_time:
		_dry()

func _dry():
	if not is_wet:
		return
	is_wet = false

	if half_statue_scene == null:
		queue_free()
		return

	_spawn_half_statue.call_deferred()

func _spawn_half_statue():
	var statue = half_statue_scene.instantiate() as Node2D
	var parent = get_parent()
	if parent:
		parent.add_child(statue)
		statue.global_transform = global_transform
		if statue.has_method("set_facing"):
			statue.set_facing(facing_sign)
	queue_free()
