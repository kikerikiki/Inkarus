## Base class for global, full-screen post-processing effects (e.g., Shockwaves).
## Inherits from ColorRect to cover the entire viewport and sample the screen texture.
@tool
@icon("res://addons/lib-shaders/icons/spr2DPostProcessingShader.png")
class_name PostProcessingShader
extends ColorRect

## Master switch to enable or disable the global post-processing effect.
@export var active: bool = true:
	set(v): active = v; _update_active_state()


var _base_material: ShaderMaterial
var _last_scale: float = -1.0
var _scale_aware:bool = true


func _ready() -> void:
	color = Color(1.0, 1.0, 1.0, 0.0) 
	mouse_filter = Control.MOUSE_FILTER_IGNORE 
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_mode = 1 # 'Anchors' - overrides container constraints
	_setup_shader()
	_update_active_state()


func _process(_delta: float) -> void:
	if not is_inside_tree(): return
	_update_zoom()


func _setup_shader() -> void:
	if not _base_material:
		_base_material = ShaderMaterial.new()
		var s := _get_shader()
		if s:
			_base_material.shader = s
	_update_params()


## [color=orange]OVERRIDE THIS[/color][br]Return the preloaded Shader resource.
func _get_shader() -> Shader:
	push_error(get_script().get_global_name(), ": _get_shader() must be overridden!")
	return null


## [color=orange]OVERRIDE THIS:[/color][br]Apply all exported properties to the _base_material.
func _update_params() -> void:
	pass


func _update_active_state() -> void:
	set_process(active and _scale_aware)
	if active and _base_material:
		material = _base_material
	else:
		material = null


func _update_zoom() -> void:
	var view = get_viewport()
	if not view: 
		return
	var current_scale = view.global_canvas_transform.get_scale().x
	if not is_equal_approx(current_scale, _last_scale):
		_last_scale = current_scale
		if is_instance_valid(_base_material):
			_base_material.set_shader_parameter("canvas_scale", current_scale)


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
