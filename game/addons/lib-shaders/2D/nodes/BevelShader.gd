@tool
## Adds a directional 2D bevel or emboss effect (highlight and shadow) to grouped items.
## Can dynamically track a Node2D to simulate real-time lighting angles.
@icon("res://addons/lib-shaders/icons/spr2DBevelShader.png")
class_name BevelShader
extends GroupShader

## Defines the type of light.[br][br]
## [code]Sunlight[/code]: Ambience light mode from a specified fixed angle,
## all rays are parallel, no distance falloff, no radius, no position.[br]
## If you set a [member light_source], only [member rotation] of the object is used
## to determine the light angle.[br]
## [b]To simulate a 'sun':[/b]
## - Rotate the object.[br]
## - [b]Sunrise is in the East (left):[/b] Start at [code]180°[/code] (in code: [member rotation_degrees]).[br]
## - [b]Animate it down to [code]0°[/code] (right)[/b]: This is [b]sunset in the West[/b].[br]
## - [b]Simulate the sun light strength:[/b] [code]90°[/code] is highnoon, brightest light.[br]
## - [b]Animate the [member intensity] through:[/b] [code]intensity = sin(rotation)[/code].[br][br]
## [code]Spotlight[/code]: The [member position] of the [member light_source] (or the [member spotlight_position] in the
## [i]Static Light[/i] section if no [member light_source] is set) defines the origin of the light source.[br]
## All reflections/bevels are calculated for this position, resulting in a natural lighting of the scene.
## The [member radius] determines the strength of
## the light rays that hit an object based on its distance from the [member light_source].
@export_enum("Sunlight", "Spotlight") var light_mode: int = 0:
	set(v): 
		light_mode = v; 
		_last_world_scale = -1.0 # Force update on next frame
		_update_light_direction()

@export_group("Dynamic Light")
## Tracks a Node2D/Control. Overrides static settings.
@export var light_source: CanvasItem:
	set(v): light_source = v; set_process(v != null); _update_light_direction()
## Local offset to the light source (e.g. to the flame).
@export var inner_offset: Vector2 = Vector2.ZERO:
	set(v): inner_offset = v; _update_light_direction()
## How far the spotlight reaches (Spotlight mode only).
@export var radius: float = 1920.0:
	set(v): radius = v; _update_params()

@export_group("Static Light")
## [color=orange][b]SPOTLIGHT MODE ONLY[/b][/color][br]
## Fixed position in world space.[br]
## [code]0/0[/code] is the top left corner of the screen.[br]
## [color=orange]NOTE:[/color] The 'static light' settings are ignored if a [member light_source] is set!
@export var spotlight_position: Vector2 = Vector2.ZERO:
	set(v): spotlight_position = v; _update_light_direction()
## [color=orange][b]SUNLIGHT MODE ONLY[/b][/color][br]
## Fixed angle in degrees.[br]
## [code]  0°[/code] = From Right (Cartesian zero) and counter-clockwise from there:[br]
## [code] 90°[/code] = From Top.[br]
## [code]180°[/code] = From Left.[br]
## [code]270°[/code] = From Bottom.[br]
## [color=orange]NOTE:[/color] The 'static light' settings are ignored if a [member light_source] is set!
@export_range(0.0, 360.0) var sun_angle: float = 135.0:
	set(v): sun_angle = v; _update_light_direction()

@export_group("")
## The color and base opacity of the edge facing the light source.
@export var light_color: Color = Color(1.0, 1.0, 1.0, 0.8):
	set(v): light_color = v; _update_params()
## The color and base opacity of the edge facing away from the light.
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.8):
	set(v): shadow_color = v; _update_params()
## The width of the bevel/emboss effect in pixels.
@export var thickness: float = 4.0:
	set(v): thickness = v; _update_params()
## The number of sampling steps. Higher values create smoother gradients but cost more performance.[br]
## The sweet spot between performance and optical perfection is the range [code]4..8[/code].
@export_range(1, 16) var softness: int = 4:
	set(v): softness = v; _update_params()
## Shifts the bevel edge inward, away from the object's actual transparent borders.
@export var inner_distance: float = 0.0:
	set(v): inner_distance = v; _update_params()
## Defines the minimum (x) and maximum (y) intensity. Useful for animating day/night cycles.
@export var intensity_range: Vector2 = Vector2(0.0, 1.0):
	set(v): intensity_range = v; _update_params()
## A multiplier for the overall strength of the effect, mapped to the [member intensity_range].
@export var intensity: float = 1.0:
	set(v): intensity = v; _update_params()
## If true, renders the dark shadow on the opposite side of the light. If false, only highlights are drawn.
@export var use_shadow: bool = true:
	set(v): use_shadow = v; _update_params()


var _last_light_pos:Vector2
var _last_self_pos:Vector2
var _last_rot:float
var _last_world_scale:float
var _current_scale:float
var _current_pos:Vector2
var _current_rot:float
var _self_pos:Vector2


func _ready() -> void:
	super._ready()
	_update_light_direction()


func _update_active_state() -> void:
	super._update_active_state()
	set_process(active)


func _process(_delta: float) -> void:
	if not is_inside_tree(): return
	var view = get_viewport()
	var canvas_transform = view.global_canvas_transform
	var cur_scale = canvas_transform.get_scale().x * global_scale.x
	var cur_world_pos = spotlight_position
	var cur_rot = 0.0
	if light_source:
		var light_trans = light_source.get_global_transform()
		cur_world_pos = light_source.global_position + (inner_offset * light_trans.get_scale())
		cur_rot = light_trans.get_rotation()
	var cur_screen_pos = canvas_transform * cur_world_pos
	var cur_self_pos = canvas_transform * global_position
	if (not cur_screen_pos.is_equal_approx(_last_light_pos) or 
		not cur_self_pos.is_equal_approx(_last_self_pos) or 
		not is_equal_approx(cur_scale, _last_world_scale) or 
		not is_equal_approx(cur_rot, _last_rot)
	):
		_update_light_direction()
		_last_light_pos   = cur_screen_pos
		_last_self_pos    = cur_self_pos
		_last_world_scale = cur_scale
		_last_rot         = cur_rot


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Bevel.gdshader")


func _update_params() -> void:
	var mat := _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("light_color", light_color)
		mat.set_shader_parameter("shadow_color", shadow_color)
		mat.set_shader_parameter("thickness", thickness)
		mat.set_shader_parameter("inner_distance", inner_distance)
		mat.set_shader_parameter("intensity", lerp(intensity_range.x, intensity_range.y, intensity))
		mat.set_shader_parameter("use_shadow", use_shadow)
		mat.set_shader_parameter("softness", softness)
		mat.set_shader_parameter("light_radius", radius)


func _update_light_direction() -> void:
	var mat := _base_material as ShaderMaterial
	if not mat or not is_inside_tree(): return
	var view = get_viewport()
	var canvas_transform = view.global_canvas_transform
	var current_scale = canvas_transform.get_scale().x * global_scale.x
	mat.set_shader_parameter("canvas_scale", current_scale)
	if light_mode == 0: # SUNLIGHT
		mat.set_shader_parameter("is_point_light", false)
		var angle = sun_angle
		if light_source:
			# Sunlight uses the ROTATION of the light source
			angle = rad_to_deg(light_source.get_global_transform().get_rotation())
		var rad = deg_to_rad(angle)
		mat.set_shader_parameter("manual_dir", Vector2(cos(rad), -sin(rad)))
	else: # SPOTLIGHT
		mat.set_shader_parameter("is_point_light", true)
		var world_pos: Vector2
		if light_source:
			var light_trans = light_source.get_global_transform()
			world_pos = light_source.global_position + (inner_offset * light_trans.get_scale())
		else:
			world_pos = spotlight_position
		var screen_pos = canvas_transform * world_pos
		var viewport_size = Vector2(view.get_visible_rect().size)
		mat.set_shader_parameter("light_uv", screen_pos / viewport_size)
