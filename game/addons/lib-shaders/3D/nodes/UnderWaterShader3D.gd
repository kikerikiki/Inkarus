## Distorts 3D plane children in an undulating pattern to simulate underwater swimming.
## [color=orange]NOTE:[/color] Replaces the base material of children using material_override!
@tool
@icon("res://addons/lib-shaders/icons/spr3DUnderwaterShader.png")
class_name UnderwaterShader3D
extends Shader3D

@export var speed: float = 1.5:
	set(v): speed = v; _update_params()
@export_range(0.0, 100.0) var strength: float = 2.0:
	set(v): strength = v; _update_params()
@export_range(1.0, 50.0) var waves: float = 4.0:
	set(v): waves = v; _update_params()
@export_enum("Horizontal", "Vertical") var alignment: String = "Horizontal":
	set(v): alignment = v; _update_params()
@export var flow_speed: float = 0.0:
	set(v): flow_speed = v; _update_params()
@export var tint: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(v): tint = v; _update_params()
@export var fallback_texture: Texture2D:
	set(v): fallback_texture = v; _update_params()
## How many meters down before the object becomes completely invisible/tinted?
@export var max_diffuse_depth: float = 10.0:
	set(v): max_diffuse_depth = v; _update_params()
## The color the object assumes as it gets deeper.
@export var deep_water_color: Color = Color(0.05, 0.2, 0.4, 1.0):
	set(v): deep_water_color = v; _update_params()


var _water_surface:WaterShader3D = null


func _init() -> void:
	auto_scan = true


func _enter_tree() -> void:
	_water_surface = G.find_parent(self, WaterShader3D)
	if _water_surface and _water_surface.has_method("register_underwater_node"):
		_water_surface.register_underwater_node(self)
	update_configuration_warnings()


func _exit_tree() -> void:
	if _water_surface and _water_surface.has_method("unregister_underwater_node"):
		_water_surface.unregister_underwater_node(self)
	super._exit_tree()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not G.find_parent(self, WaterShader3D):
		warnings.append("Must be a child node of a WaterShader3D node!")
	return warnings


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Underwater3D.gdshader")


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("waves", waves)
	mat.set_shader_parameter("alignment", 0 if alignment == "Horizontal" else 1)
	mat.set_shader_parameter("flow_speed", flow_speed)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("use_depth_fade", _water_surface != null)
	mat.set_shader_parameter("max_depth", max_diffuse_depth)
	mat.set_shader_parameter("deep_water_color", deep_water_color)
	if _water_surface != null:
		mat.set_shader_parameter("water_surface_y", _water_surface.global_position.y)


func _apply_shader_to_node(node: GeometryInstance3D) -> void:
	var unique_mat = _material.duplicate()
	var found_texture = get_original_texture(node)
	if found_texture:
		unique_mat.set_shader_parameter("albedo_texture", found_texture)
	else:
		unique_mat.set_shader_parameter("albedo_texture", fallback_texture)
	unique_mat.set_shader_parameter("random_phase", randf() * 1000.0)
	node.material_override = unique_mat


func update_surface_y(new_y: float) -> void:
	if is_instance_valid(_material):
		_material.set_shader_parameter("water_surface_y", new_y)
	_broadcast_surface_y_recursive(self, new_y)


func _broadcast_surface_y_recursive(node: Node, new_y: float) -> void:
	if node is GeometryInstance3D:
		var mat = node.material_override
		if mat is ShaderMaterial and mat.shader == _material.shader:
			mat.set_shader_parameter("water_surface_y", new_y)
	for child in node.get_children():
		_broadcast_surface_y_recursive(child, new_y)
