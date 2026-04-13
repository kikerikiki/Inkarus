## Pans the UV coordinates of a CanvasItem over time to create a continuous drift effect, [br]
## while optionally applying a perpendicular sine-wave motion to simulate buoyancy.
@tool
@icon("res://addons/lib-shaders/icons/spr2DDriftShader.png")
class_name DriftShader
extends ItemShader

## Direction of the drift (Horizontal or Vertical).
@export_enum("Horizontal", "Vertical") var orientation:int = 0:
	set(v): orientation = v; _update_params()

## Drift direction and speed in pixels per second.[br]
## Horizontal: <0 left, >0 right.[br]
## Vertical: <0 up, >0 down.
@export var speed:float = 10.0:
	set(v): speed = v; _update_params()

## Maximum perpendicular displacement in pixels (up/down for horizontal, left/right for vertical).
@export var amplitude:float = 5.0:
	set(v): amplitude = v; _update_params()

## Frequency of the sine-wave over time.
@export var frequency:float = 2.0:
	set(v): frequency = v; _update_params()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Drift.gdshader")


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("orientation", orientation)
		mat.set_shader_parameter("speed", speed)
		mat.set_shader_parameter("amplitude", amplitude)
		mat.set_shader_parameter("frequency", frequency)
