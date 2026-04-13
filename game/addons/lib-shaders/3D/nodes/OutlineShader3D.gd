@tool
@icon("res://addons/lib-shaders/icons/spr3DOutlineShader.png")
## A 3D Shader Node that applies a spatial outline with optional Pulsar animation.
class_name OutlineShader3D
extends Shader3D

## The color and opacity of the outline.
@export var color: Color = Color.BLACK:
	set(v): color = v; _update_params()
## The thickness of the outline in 3D meters. (0.02 = 2cm)
@export var width: float = 0.02:
	set(v): width = v; _update_params()

@export_group("Pulsar")
## If active, the outline animates between two colors and widths over time.
@export var pulsar: bool = false:
	set(v): pulsar = v; _evaluate_pulsar()
## How many full pulse cycles occur per second.
@export var frequency: float = 0.5:
	set(v): frequency = v; _evaluate_pulsar()
## The base color of the pulse cycle.
@export var color_1: Color = Color.BLACK:
	set(v): color_1 = v; _evaluate_pulsar()
## The peak color of the pulse cycle.
@export var color_2: Color = Color.RED:
	set(v): color_2 = v; _evaluate_pulsar()
## The base line width (meters) of the pulse cycle.
@export var width_1: float = 0.01:
	set(v): width_1 = v; _evaluate_pulsar()
## The peak line width (meters) of the pulse cycle.
@export var width_2: float = 0.02:
	set(v): width_2 = v; _evaluate_pulsar()


var _pulse_tween: Tween


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Outline3D.gdshader")


func _update_active_state() -> void:
	super._update_active_state()
	_evaluate_pulsar()


func _exit_tree() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	super._exit_tree()


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	if not pulsar:
		mat.set_shader_parameter("color", color)
		mat.set_shader_parameter("width", width)


func _evaluate_pulsar() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	if pulsar and is_instance_valid(_material):
		_material.set_shader_parameter("color", color_1)
		_material.set_shader_parameter("width", width_1)
		_pulse_tween = create_tween().set_loops()
		var half_freq := (1.0 / frequency) * 0.5
		_pulse_tween.tween_property(_material, "shader_parameter/color", color_2, half_freq).from(color_1)
		_pulse_tween.parallel().tween_property(_material, "shader_parameter/width", width_2, half_freq).from(width_1)
		_pulse_tween.tween_property(_material, "shader_parameter/color", color_1, half_freq)
		_pulse_tween.parallel().tween_property(_material, "shader_parameter/width", width_1, half_freq)
	else:
		_update_params()


## [color=orange]awaitable[/color][br]
## Starts the pulsar animation.
func trigger() -> void:
	if not pulsar: pulsar = true


var _stopping:bool = false
## [color=orange]awaitable[/color][br]
## Immediately stops any running animations
## and returns the shader to its default parameters.
func stop_animation() -> void:
	if _stopping:
		return
	_stopping = true
	if pulsar: pulsar = false
	_stopping = false
