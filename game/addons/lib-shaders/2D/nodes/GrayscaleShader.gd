## Converts the colors of individual canvas items to grayscale based on luminance.
@tool
@icon("res://addons/lib-shaders/icons/spr2DGrayscaleShader.png")
class_name GrayscaleShader
extends ItemShader

## Blend factor between the original color (0.0) and full grayscale (1.0).
@export_range(0.0, 1.0) var strength: float = 1.0:
	set(v): strength = v; _update_params()


func _init() -> void:
	_scale_aware = false


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Grayscale.gdshader")


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("strength", strength)
