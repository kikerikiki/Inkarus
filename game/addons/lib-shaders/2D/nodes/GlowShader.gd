## Adds a glowing aura around grouped canvas items by blurring their alpha channel.
@tool
@icon("res://addons/lib-shaders/icons/spr2DGlowShader.png")
class_name GlowShader
extends GroupShader

## The RGB tint and base opacity of the glow.
@export var color: Color = Color(0.80, 0.75, 0.16, 1.0):
	set(v): color = v; _update_params()
## The spread/radius of the glow blur in pixels.
@export var width: float = 16.0:
	set(v): width = v; _update_params()
## Brightness multiplier for the glowing aura.
@export var intensity: float = 2.0:
	set(v): intensity = v; _update_params()

@export_group("Steam Animation")
## If active, the glow distorts and floats like hot steam or underwater plasma.
@export var steam: bool = false:
	set(v): steam = v; _update_params()
## How fast the steam waves animate over time.
@export var steam_speed: float = 4:
	set(v): steam_speed = v; _update_params()
## The intensity of the UV displacement for the steam.
@export_range(0.0, 100.0) var steam_strength: float = 2.0:
	set(v): steam_strength = v; _update_params()
## The number or frequency of wave peaks in the steam.
@export_range(1.0, 50.0) var steam_waves: float = 4.0:
	set(v): steam_waves = v; _update_params()
## Flow direction and speed in pixels per second (e.g., Vector2(0, -50) goes UP).
@export var steam_flow_speed: Vector2 = Vector2(0.0, -1.0):
	set(v): steam_flow_speed = v; _update_params()

@export_group("Pulsar System")
## If active, the intensity oscillates between two values over time.
@export var pulsar: bool = false:
	set(v): pulsar = v; _evaluate_pulsar()
## How many full pulse cycles (Hz) occur per second.
@export var frequency: float = 0.5:
	set(v): frequency = v; _evaluate_pulsar()
## The starting intensity for the pulse animation.
@export var intensity_1: float = 2.0:
	set(v): intensity_1 = v; _evaluate_pulsar()
## The peak intensity for the pulse animation.
@export var intensity_2: float = 4.0:
	set(v):
		intensity_2 = v
		_evaluate_pulsar()


var _tween: Tween


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Glow.gdshader")


func _update_active_state() -> void:
	super._update_active_state()
	_evaluate_pulsar()


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("color", color)
		mat.set_shader_parameter("width", width)
		mat.set_shader_parameter("steam", steam)
		mat.set_shader_parameter("speed", steam_speed)
		mat.set_shader_parameter("strength", steam_strength)
		mat.set_shader_parameter("waves", steam_waves)
		mat.set_shader_parameter("flow_speed", steam_flow_speed)
		if not pulsar:
			mat.set_shader_parameter("intensity", intensity)


func _evaluate_pulsar() -> void:
	if _tween:
		_tween.kill()
	if pulsar and active and _base_material:
		var mat := _base_material as ShaderMaterial
		mat.set_shader_parameter("intensity", float(intensity_1))
		_tween = create_tween().set_loops()
		var half_freq := (1.0 / frequency) * 0.5
		_tween.tween_property(mat, "shader_parameter/intensity", float(intensity_2), half_freq).from(float(intensity_1))
		_tween.tween_property(mat, "shader_parameter/intensity", float(intensity_1), half_freq)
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
