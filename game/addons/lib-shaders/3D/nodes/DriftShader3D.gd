## A 3D Shader Node that applies a drifting texture overlay (e.g., shields, holograms, scanning lines) 
## to all its GeometryInstance3D children.[br]
## This node uses a material_overlay to preserve the original materials of the children.
@tool
@icon("res://addons/lib-shaders/icons/spr3DDriftShader.png")
class_name DriftShader3D
extends Shader3D

## The texture to be drifted over the meshes.
@export var texture: Texture2D:
	set(v): texture = v; _update_params()

## Scaling of the drift texture. Values [code]> 1.0[/code] make it appear larger, [code]< 1.0[/code] smaller.
@export var uv_scale: Vector2 = Vector2(1.0, 1.0):
	set(v): uv_scale = v; _update_params()

## Direction and Speed. X: positive=Right, negative=Left | Y: positive=Down, negative=Up.[br]
## A speed of [code]1.0[/code] means "1.0 times the texture size per second".
@export var speed: Vector2 = Vector2(0.5, 0.0):
	set(v): speed = v; _update_params()

## Non-linear offset curve. X-Axis (0..1) represents time, Y-Axis (0..1) represents absolute UV-Offset.[br]
## When used, 'speed' acts as the directional multiplier for the curve values.
@export var drift_curve: Curve:
	set(v):
		if drift_curve and drift_curve.is_connected("changed", _update_params):
			drift_curve.disconnect("changed", _update_params)
		drift_curve = v
		if drift_curve:
			drift_curve.connect("changed", _update_params)
		_update_params()

## Color tint applied to the drift texture.
@export var tint: Color = Color.WHITE:
	set(v): tint = v; _update_params()

## Overall intensity (brightness/opacity) of the effect.
@export_range(0.0, 5.0) var intensity: float = 1.0:
	set(v): intensity = v; _update_params()

## The blending mode used to apply the texture over the original geometry.
@export_enum("MIX", "ADD", "SUBTRACT", "MULTIPLY") var mix_mode: int = 0:
	set(v): mix_mode = v; _update_params()


var _curve_tex: CurveTexture


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Drift3D.gdshader")


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	if not is_instance_valid(mat): 
		return
	if drift_curve:
		if not _curve_tex: _curve_tex = CurveTexture.new()
		_curve_tex.curve = drift_curve
		mat.set_shader_parameter("use_curve", true)
		mat.set_shader_parameter("curve_texture", _curve_tex)
	else:
		mat.set_shader_parameter("use_curve", false)
	mat.set_shader_parameter("drift_texture", texture)
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("intensity", intensity)
	mat.set_shader_parameter("mix_mode", int(mix_mode))
