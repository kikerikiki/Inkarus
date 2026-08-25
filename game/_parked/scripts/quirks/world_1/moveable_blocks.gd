extends AnimatableBody2D
class_name MoveableBlocks

@export var up_offset: float = 64.0
@export var duration: float = 0.35

var _start_pos: Vector2
var _tween: Tween
var _is_up := false

func _ready() -> void:
	_start_pos = position

func set_pressed(pressed: bool) -> void:
	var target := _start_pos + Vector2(0, -up_offset) if pressed else _start_pos
	_move_to(target)
	_is_up = pressed

func _move_to(target: Vector2) -> void:
	if is_instance_valid(_tween):
		_tween.kill()

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", target, duration)
