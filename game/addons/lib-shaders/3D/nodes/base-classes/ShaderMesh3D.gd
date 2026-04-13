## Base class for volumetric 3D post-processing effects (e.g., Shockwaves).
## Inherits from MeshInstance3D to act as the exact spatial bounds of the effect.
@tool
@icon("res://addons/lib-shaders/icons/spr3DShaderMesh.png")
class_name ShaderMesh3D
extends MeshInstance3D

## Master switch to enable or disable the shader effect.
@export var active: bool = true:
	set(v): active = v; _update_active_state()


var _material: ShaderMaterial


func _ready() -> void:
	if not mesh:
		mesh = BoxMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_setup_shader()
	_update_active_state()


func _setup_shader() -> void:
	if not _material:
		_material = ShaderMaterial.new()
		var s := _get_shader()
		if s:
			_material.shader = s
	_update_params()


func _get_shader() -> Shader:
	push_error(get_script().get_global_name(), ": _get_shader() must be overridden!")
	return null


func _update_active_state() -> void:
	if active and is_instance_valid(_material):
		material_override = _material
	else:
		material_override = null


## [color=orange]OVERRIDE THIS:[/color][br]Apply all exported properties to the passed material.
func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	pass


func _update_params() -> void:
	if is_instance_valid(_material):
		_apply_parameters(_material)


## [color=orange]awaitable[/color][br]
## Virtual generic trigger to start global shader animations. Empty in base class.
func trigger() -> void:
	push_warning(get_script().get_global_name(), ": trigger() is not implemented in this shader")
	await G.wait_for_scene(self)


## [color=orange]awaitable[/color][br]
## Virtual generic stop function for running shader animations. Empty in base class.
func stop_animation() -> void:
	push_warning(get_script().get_global_name(), ": stop_animation() is not implemented in this shader")
	await G.wait_for_scene(self)
