## A 3D Shader Node that applies a dynamic, procedural water material to its children.
@tool
@icon("res://addons/lib-shaders/icons/spr3DWaterShader.png")
class_name WaterShader3D
extends Shader3D

## The base color and transparency (Alpha) of the water.
@export var albedo: Color = Color(0.1, 0.4, 0.8, 0.9):
	set(v): albedo = v; _update_params()
## The metallic reflection value (0.0 to 1.0).
@export_range(0.0, 1.0) var metallic: float = 0.0:
	set(v): metallic = v; _update_params()
## The roughness value of the water surface. Lower values make it more reflective.
@export_range(0.0, 1.0) var roughness: float = 0.01:
	set(v): roughness = v; _update_params()

## The primary normal map. If left empty, a procedural water noise will be generated automatically.
@export var normal_map1: Texture2D:
	set(v): normal_map1 = v; _update_params()
## The secondary normal map. If left empty, a procedural water noise will be generated automatically.
@export var normal_map2: Texture2D:
	set(v): normal_map2 = v; _update_params()

## The flow direction of the primary normal map.
@export var direction1: Vector2 = Vector2(1.0, 0.0):
	set(v): direction1 = v; _update_params()
## The flow speed of the primary normal map.
@export_range(0.0, 1.0) var scroll_speed1: float = 0.05:
	set(v): scroll_speed1 = v; _update_params()
## The flow direction of the secondary normal map.
@export var direction2: Vector2 = Vector2(0.0, 1.0):
	set(v): direction2 = v; _update_params()
## The flow speed of the secondary normal map.
@export_range(0.0, 1.0) var scroll_speed2: float = 0.05:
	set(v): scroll_speed2 = v; _update_params()


var _underwater_nodes: Array[UnderwaterShader3D] = []


func _ready() -> void:
	if not normal_map1:
		normal_map1 = _create_default_noise(1337, 0.015)
	if not normal_map2:
		normal_map2 = _create_default_noise(1701, 0.02)
	set_notify_transform(true)
	super._ready()


func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_notify_underwater_agents()

func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Water3D.gdshader")


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	mat.set_shader_parameter("albedo", albedo)
	mat.set_shader_parameter("metallic", metallic)
	mat.set_shader_parameter("roughness", roughness)
	if normal_map1: 
		mat.set_shader_parameter("normal_map1", normal_map1)
	if normal_map2: 
		mat.set_shader_parameter("normal_map2", normal_map2)
	mat.set_shader_parameter("direction1", direction1)
	mat.set_shader_parameter("scroll_speed1", scroll_speed1)
	mat.set_shader_parameter("direction2", direction2)
	mat.set_shader_parameter("scroll_speed2", scroll_speed2)


func _apply_shader_to_node(node: GeometryInstance3D) -> void:
	node.material_override = _material


func _create_default_noise(seed_val: int, freq: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.frequency = freq
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 2.0
	tex.noise = noise
	return tex


func register_underwater_node(node: Node) -> void:
	if not _underwater_nodes.has(node):
		_underwater_nodes.append(node)
		if node.has_method("update_surface_y"):
			node.update_surface_y(global_position.y)


func unregister_underwater_node(node: Node) -> void:
	_underwater_nodes.erase(node)


func _notify_underwater_agents() -> void:
	var current_y = global_position.y
	for node in _underwater_nodes:
		if is_instance_valid(node) and node.has_method("update_surface_y"):
			node.update_surface_y(current_y)
