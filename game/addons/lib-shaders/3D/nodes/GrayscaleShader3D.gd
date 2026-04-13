## A 3D Shader Node that turns all its 3D children grayscale.
## Perfect for "petrification" curses, time-stop effects, or disabled items.
@tool
@icon("res://addons/lib-shaders/icons/spr3DGrayscaleShader.png") # Du brauchst ein neues Icon! ;)
class_name GrayscaleShader3D
extends Shader3D


## How strong the grayscale effect is (0.0 = original colors, 1.0 = full grayscale).
@export_range(0.0, 1.0, 0.01) var intensity: float = 1.0:
	set(v):
		intensity = v
		_update_params()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Grayscale3D.gdshader")


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	_material.set_shader_parameter("intensity", intensity)
