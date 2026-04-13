## A 2D GroupShader that elegantly dissolves or spawns all its children using a burning effect.
@tool
@icon("res://addons/lib-shaders/icons/spr2DDissolveShader.png")
class_name DissolveShader
extends GroupShader

## Internal multiplier for organic, natural flame density.
const BASE_DENSITY: float = 4.0

## Emitted when the spawn/despawn animation finished.[br]
## [color=orange]NOTE:[/color] When you animate an object, make sure to connect
## to this signal and call [method remove_node] in the callback because with the
## next frame, the child will be reset to its initial state if it is still in the
## shader (i.e. if you 'despawn' it, it will become visible again and vice versa).
signal animation_finished

## The noise texture defining the burn pattern. Generated automatically if left empty.
@export var noise_texture: Texture2D:
	set(v): noise_texture = v; _update_params()
## Controls the density of the burn pattern. Higher values = more, smaller flames.
@export var noise_scale: float = 1.0:
	set(v): noise_scale = v; _update_params()
## If [code]true[/code], automatically adjusts the noise tiling to match the world-space size.[br]
## [color=orange]NOTE:[/color] [member noise_scale] is ignored, if this is [code]true[/code].
@export var auto_scale_noise: bool = true:
	set(v): auto_scale_noise = v; _update_params()
## The width of the burning edge.
@export_range(0.0, 1.0) var flame_range: float = 0.25:
	set(v): flame_range = v; _update_params()
## The inner color of the flame (closest to the burnt empty space, like the yellow core).
@export var color_1: Color = Color(1.0, 0.8, 0.0, 1.0):
	set(v): color_1 = v; _update_params()
## The middle color of the flame (the outer fire, like red/orange).
@export var color_2: Color = Color(1.0, 0.0, 0.0, 1.0):
	set(v): color_2 = v; _update_params()
## The outer color of the effect (fading into the smoke/gray effect, just before the texture).
@export var color_3: Color = Color(0.3, 0.3, 0.3, 1.0):
	set(v): color_3 = v; _update_params()
## How many pixels the fire is allowed to bleed organically outside the original sprite bounds.[br]
## Set to [code]0.0[/code] for a strict cut.[br]
## [color=orange]NOTE:[/color] CanvasGroup 'fit_margin' must be larger than this value!
@export_range(0.0, 64.0) var burn_over: float = 0.0:
	set(v): burn_over = v; _update_params()

@export_group("Animation")
## [param Despawn] burns the items away. [param Spawn] reveals them from the ashes.
@export_enum("Despawn", "Spawn") var animation_direction: String = "Despawn":
	set(v): animation_direction = v; _update_initial_state()
## Duration of the burn animation in seconds.
@export var animation_time: float = 1.0
## Optional curve to control the easing of the animation.
@export var animation_curve: Curve

@export_group("Editor Debug")
## Trigger this in the editor to test the animation immediately.
@export var animate_now: bool = false:
	set(v):
		if not _is_animating and G.is_editor_context and v:
			trigger()
		animate_now = v


var _is_animating: bool = false
var _tween: Tween


func _ready() -> void:
	if not noise_texture:
		noise_texture = _create_default_noise()
	super._ready()
	_update_initial_state()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Dissolve.gdshader")


func _update_initial_state() -> void:
	if _is_animating: 
		return
	var start_prog = 0.0 if animation_direction == "Despawn" else 1.0
	if is_instance_valid(_base_material):
		_base_material.set_shader_parameter("progress", start_prog)


func _update_params() -> void:
	if is_instance_valid(_base_material):
		_base_material.set_shader_parameter("noise_tex", noise_texture)
		_base_material.set_shader_parameter("flame_range", flame_range)
		_base_material.set_shader_parameter("color_1", color_1)
		_base_material.set_shader_parameter("color_2", color_2)
		_base_material.set_shader_parameter("color_3", color_3)
		_base_material.set_shader_parameter("burn_over", burn_over)
		_base_material.set_shader_parameter("noise_scale", _do_auto_scale_noise() * BASE_DENSITY)


func remove_node(node: CanvasItem) -> void:
	super.remove_node(node)
	if get_child_count() == 0:
		_update_initial_state()


func trigger() -> void:
	if _is_animating:
		G.wait_for_scene(self)
		return
	if _tween:
		_tween.kill()
		
	_is_animating = true
	var start_progress: float = 0.0
	var end_progress: float = 1.0
	
	if animation_direction == "Spawn":
		start_progress = 1.0
		end_progress = 0.0
		
	_tween = create_tween()
	_tween.tween_method(_animate_step, start_progress, end_progress, animation_time)
	_tween.finished.connect(_on_animation_finished)
	await animation_finished


func _animate_step(progress: float) -> void:
	var curved_progress = progress
	if animation_curve:
		curved_progress = animation_curve.sample(progress)
	if is_instance_valid(_base_material):
		_base_material.set_shader_parameter("progress", curved_progress)


func _on_animation_finished() -> void:
	_is_animating = false
	animate_now = false 
	notify_property_list_changed()
	animation_finished.emit()
	_update_initial_state()


func _create_default_noise() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	return tex

# gemini version
#func _do_auto_scale_noise() -> Vector2:
	#var total_rect := get_backbuffer_rect()
	#if total_rect.size.y < 0.01: 
		#return Vector2.ONE 
	#var aspect = total_rect.size.x / total_rect.size.y
	#var final_scale: Vector2
	#if auto_scale_noise:
		#var noise_size = noise_texture.get_size() if noise_texture else Vector2(512, 512)
		#final_scale = total_rect.size / noise_size
	#else:
		#final_scale = Vector2(aspect, 1.0) * noise_scale
	#return final_scale


func _do_auto_scale_noise() -> Vector2:
	var total_rect := get_backbuffer_rect()
	if total_rect.size.y < 0.01: 
		return Vector2.ONE 
	var aspect := total_rect.size.x / total_rect.size.y
	var final_scale: Vector2
	if auto_scale_noise:
		var noise_size = noise_texture.get_size() if noise_texture else Vector2(512, 512)
		final_scale = total_rect.size / noise_size
	else:
		final_scale = Vector2(aspect, 1.0) #* noise_scale
	var smaller := min(final_scale.x, final_scale.y)
	return Vector2(smaller, smaller) * noise_scale
