## Draws a colored outline around a combined group of canvas items.
@tool
@icon("res://addons/lib-shaders/icons/spr2DOutlineGroupShader.png")
class_name OutlineGroupShader
extends GroupShader

## The color and opacity of the outline.
@export var color: Color = Color.BLACK:
	set(v): color = v; _update_params()
## The thickness of the outline in pixels.
@export var width: float = 8.0:
	set(v): width = v; _update_params()
## If true, renders a soft anti-aliased edge. If false, renders a hard pixel-perfect edge.
@export var use_fading: bool = true:
	set(v): use_fading = v; _update_params()
	
@export_group("Pulsar System")
## If active, the outline animates between two colors and widths over time.
@export var pulsar: bool = false:
	set(v): pulsar = v; _evaluate_pulsar()
## How many full pulse cycles occur per second.
@export var frequency: float = 1.0:
	set(v): frequency = v; _evaluate_pulsar()
## The base color of the pulse cycle.
@export var color_1: Color = Color.BLACK:
	set(v): color_1 = v; _evaluate_pulsar()
## The peak color of the pulse cycle.
@export var color_2: Color = Color.RED:
	set(v): color_2 = v; _evaluate_pulsar()
## The base line width of the pulse cycle.
@export var strength_1: int = 4:
	set(v): strength_1 = v; _evaluate_pulsar()
## The peak line width of the pulse cycle.
@export var strength_2: int = 8:
	set(v): strength_2 = v; _evaluate_pulsar()


var _tween: Tween


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/OutlineGroup.gdshader")


func _update_active_state() -> void:
	super._update_active_state()
	_evaluate_pulsar()


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		if not pulsar:
			mat.set_shader_parameter("color", color)
			mat.set_shader_parameter("width", width)
		mat.set_shader_parameter("use_fading", use_fading)


func _evaluate_pulsar() -> void:
	if _tween:
		_tween.kill()
	if pulsar and active and _base_material:
		var mat := _base_material as ShaderMaterial
		mat.set_shader_parameter("color", color_1)
		mat.set_shader_parameter("width", float(strength_1))
		_tween = create_tween().set_loops()
		var half_freq := (1.0 / frequency) * 0.5
		_tween.tween_property(mat, "shader_parameter/color", color_2, half_freq).from(color_1)
		_tween.parallel().tween_property(mat, "shader_parameter/width", float(strength_2), half_freq).from(float(strength_1))
		_tween.tween_property(mat, "shader_parameter/color", color_1, half_freq)
		_tween.parallel().tween_property(mat, "shader_parameter/width", float(strength_1), half_freq)
	else:
		_update_params()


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
