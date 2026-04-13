## A full-screen vignette effect that darkens the edges of the screen.
## Supports built-in animations for elegant scene transitions or low-health pulsing.
@tool
@icon("res://addons/lib-shaders/icons/spr2DVignetteShader.png")
class_name VignetteShader
extends PostProcessingShader

signal fade_finished

## The color of the vignette (e.g., pure black for shadows, red for damage).
@export var vignette_color: Color = Color.BLACK:
	set(v): vignette_color = v; _update_params()
## The base maximum opacity of the vignette edge.
@export_range(0.0, 1.0) var outer_alpha: float = 1.0:
	set(v): outer_alpha = v; _update_params()
## The size of the clear inner circle.
@export_range(0.0, 2.0) var inner_radius: float = 0.5:
	set(v): inner_radius = v; _update_params()
## The thickness of the soft gradient edge.
@export_range(0.0, 2.0) var fade_width: float = 0.5:
	set(v): fade_width = v; _update_params()
## If true, the vignette follows the screen aspect ratio (oval). If false, it enforces a perfect circle.
@export var keep_aspect: bool = false:
	set(v): keep_aspect = v; _update_params()

@export_group("Fade Animation")
## If true, trigger_fade() will animate the vignette. Mutually exclusive with pulsar_active.
@export var fade_active: bool = false:
	set(v): stop_animation(); fade_active = v
## 'FadeOut' closes the vignette to pure color. 'FadeIn' opens it from pure color to the base settings.
@export_enum("FadeOut", "FadeIn") var fade_direction: String = "FadeOut"
## The duration of the transition animation in seconds.
@export var fade_time: float = 1.0
## Optional curve to control the easing of the animation.
@export var fade_curve: Curve

@export_group("Pulsar Animation")
## If active, the vignette animates rhythmically (e.g., for low health). Mutually exclusive with fade_active.
@export var pulsar_active: bool = false:
	set(v): stop_animation(); pulsar_active = v; _evaluate_pulsar()
## How many full pulse cycles occur per second.
@export var pulse_frequency: float = 1.0:
	set(v): pulse_frequency = v; _evaluate_pulsar()
## The min/max outer alpha values during the pulse.
@export var pulse_alpha: Vector2 = Vector2(0.6, 0.9):
	set(v): pulse_alpha = v; _evaluate_pulsar()
## The min/max inner radius values during the pulse.
@export var pulse_radius: Vector2 = Vector2(0.9, 1.0):
	set(v): pulse_radius = v; _evaluate_pulsar()
## The min/max fade width values during the pulse.
@export var pulse_fade: Vector2 = Vector2(0.5, 0.5):
	set(v): pulse_fade = v; _evaluate_pulsar()


var _is_animating: bool = false
var _fade_tween: Tween
var _pulse_tween: Tween


func _ready() -> void:
	super._ready()
	if not resized.is_connected(_update_aspect_ratio):
		resized.connect(_update_aspect_ratio)
	_evaluate_pulsar()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Vignette.gdshader")


func _update_aspect_ratio() -> void:
	var mat := _base_material as ShaderMaterial
	if mat and is_inside_tree():
		var aspect = size.x / size.y if size.y > 0 else 1.0
		mat.set_shader_parameter("aspect_ratio", aspect)


func _update_params() -> void:
	if _is_animating or pulsar_active: return
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("vignette_color", vignette_color)
		mat.set_shader_parameter("outer_alpha", outer_alpha)
		mat.set_shader_parameter("inner_radius", inner_radius * 0.5)
		mat.set_shader_parameter("fade_width", fade_width * 0.5)
		mat.set_shader_parameter("keep_aspect", keep_aspect)
		_update_aspect_ratio()


## [color=orange]awaitable[/color][br]
## Triggers the scene transition animation if 'fade_active' is true.
func trigger_fade() -> void:
	if not fade_active or pulsar_active:
		push_warning("VignetteShader: trigger_fade() called, but fade_active is false or pulsar is running.")
		G.wait_for_scene(self)
		return
		
	if _fade_tween: _fade_tween.kill()
	if _pulse_tween: _pulse_tween.kill()
		
	_is_animating = true
	_update_aspect_ratio()
	
	var start_progress: float
	var end_progress: float
	var closed_radius := -fade_width
	var open_radius := inner_radius
	
	if fade_direction == "FadeOut":
		start_progress = 0.0
		end_progress = 1.0
	else:
		start_progress = 1.0
		end_progress = 0.0
		
	_fade_tween = create_tween()
	_fade_tween.tween_method(_animate_fade_step.bind(open_radius, closed_radius), start_progress, end_progress, fade_time)
	_fade_tween.finished.connect(_on_fade_finished)
	await fade_finished


## [color=orange]awaitable[/color][br]
## Start the pulsar animated effect.
func trigger_pulsar() -> void:
	pulsar_active = true


func _animate_fade_step(progress: float, open_rad: float, closed_rad: float) -> void:
	var curved_progress = progress
	if fade_curve:
		curved_progress = fade_curve.sample(progress)
	var current_radius = lerp(open_rad, closed_rad, curved_progress)
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("inner_radius", current_radius)
		# Ensure alpha and fade_width are solid during screen transitions
		mat.set_shader_parameter("outer_alpha", outer_alpha)
		mat.set_shader_parameter("fade_width", fade_width * 0.5)


func _on_fade_finished() -> void:
	_is_animating = false
	fade_finished.emit()


func _evaluate_pulsar() -> void:
	if _pulse_tween: _pulse_tween.kill()
	
	if pulsar_active and active and _base_material:
		_is_animating = true
		_update_aspect_ratio()
		
		var mat := _base_material as ShaderMaterial
		var half_freq:float = (1.0 / max(0.001, pulse_frequency)) * 0.5
		
		# Set initial state to MIN values
		mat.set_shader_parameter("outer_alpha", pulse_alpha.x)
		mat.set_shader_parameter("inner_radius", pulse_radius.x * 0.5)
		mat.set_shader_parameter("fade_width", pulse_fade.x * 0.5)
		
		_pulse_tween = create_tween().set_loops()
		
		# Animate to MAX values
		_pulse_tween.tween_property(mat, "shader_parameter/outer_alpha", pulse_alpha.y, half_freq).from(pulse_alpha.x)
		_pulse_tween.parallel().tween_property(mat, "shader_parameter/inner_radius", pulse_radius.y * 0.5, half_freq).from(pulse_radius.x * 0.5)
		_pulse_tween.parallel().tween_property(mat, "shader_parameter/fade_width", pulse_fade.y * 0.5, half_freq).from(pulse_fade.x * 0.5)
		
		# Animate back to MIN values
		_pulse_tween.tween_property(mat, "shader_parameter/outer_alpha", pulse_alpha.x, half_freq)
		_pulse_tween.parallel().tween_property(mat, "shader_parameter/inner_radius", pulse_radius.x * 0.5, half_freq)
		_pulse_tween.parallel().tween_property(mat, "shader_parameter/fade_width", pulse_fade.x * 0.5, half_freq)
	else:
		_is_animating = false
		_update_params()


var _stopping:bool = false
## [color=orange]awaitable[/color][br]
## Immediately stops any running animations (fade or pulse) 
## and returns the shader to its default parameters.
func stop_animation() -> void:
	if _stopping:
		return
	_stopping = true
	if _fade_tween:   _fade_tween.kill()
	if _pulse_tween:  _pulse_tween.kill()
	_is_animating     = false
	if fade_active:   fade_active = false
	if pulsar_active: pulsar_active = false
	_update_params()
	_stopping = false
