## Applies a digital glitch and screen tearing effect to grouped canvas items.
@tool
@icon("res://addons/lib-shaders/icons/spr2DGlitchShader.png")
class_name GlitchShader
extends GroupShader

## If active, a new random seed is generated every time the scene is loaded or F5 is pressed.
@export var random_seed: bool = true:
	set(v):
		random_seed = v
		if random_seed:
			_randomize_seed()
		_update_params()
## The current seed value. Overwritten automatically if 'random_seed' is enabled.
@export var seed: float = 0.0:
	set(v): seed = v; _update_params()
## The maximum horizontal displacement of the glitch lines (0.0-1.0 percent value).
@export var strength: float = 0.05:
	set(v): strength = v; _update_params()
## The frequency/speed at which the glitch pattern updates (time multiplier).
@export var speed: float = 10.0:
	set(v): speed = v; _update_params()
## The probability (0.0 to 1.0) of a glitch occurring at any given time step.
@export_range(0.0, 1.0) var chance: float = 0.25:
	set(v): chance = v; _update_params()
## Minimum and maximum height of the glitch bars (0.05 = 5% of the screen height).
@export var height: Vector2 = Vector2(0.02, 0.08):
	set(v): height = v; _update_params()
## Minimum and maximum number of horizontal stripes that glitch simultaneously.
@export var count: Vector2 = Vector2(2.0, 6.0):
	set(v): count = v; _update_params()


func _ready() -> void:
	if random_seed:
		_randomize_seed()
	super._ready()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Glitch.gdshader")


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("strength", strength)
		mat.set_shader_parameter("speed", speed)
		mat.set_shader_parameter("chance", chance)
		mat.set_shader_parameter("height", height)
		mat.set_shader_parameter("count", count)
		mat.set_shader_parameter("seed", seed)


func _randomize_seed() -> void:
	seed = randf() * 12345.6
	notify_property_list_changed()
