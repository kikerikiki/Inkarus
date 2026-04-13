## Distorts grouped canvas items in an undulating sine-wave pattern to simulate underwater refraction.
@tool
@icon("res://addons/lib-shaders/icons/spr2DWaterShader.png")
class_name WaterShader
extends GroupShader

## How fast the waves animate over time.
@export var speed: float = 1.5:
	set(v): speed = v; _update_params()
## The intensity of the UV displacement.
@export_range(0.0, 32.0) var strength: float = 2.0:
	set(v): strength = v; _update_params()
## The number or frequency of wave peaks.
@export_range(1.0, 50.0) var waves: float = 4.0:
	set(v): waves = v; _update_params()
## Direction of the waves (Horizontal or Vertical).
@export_enum("Horizontal", "Vertical") var alignment: String = "Horizontal":
	set(v): alignment = v; _update_params()
## Flow direction and speed in pixels per second (0.0 = static, < 0 = flows left, > 0 = flows right).
## [color=orange]NOTE:[/color] Vertical mode only!
@export var flow_speed:float = 0.0:
	set(v): flow_speed = v; _update_params()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Water.gdshader")


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("speed", speed)
		mat.set_shader_parameter("strength", strength)
		mat.set_shader_parameter("waves", waves)
		mat.set_shader_parameter("alignment", 0 if alignment == "Horizontal" else 1)
		mat.set_shader_parameter("flow_speed", flow_speed)
