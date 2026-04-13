## A bridge node that forces 3D objects to behave like 2D objects.[br]
## Works together with [ShaderContainer] to even allow anchoring and alignment
## on 3D objects inside the UI tree.
@tool
@icon("res://addons/lib-shaders/icons/spr3DShaderStage.png")
class_name ShaderStage3D
extends SubViewportContainer


## [color=orangered]Performance Critical[/color][br]
## 3D nodes do not automatically notify their UI parents when they animate or scale.[br]
## Enable this [i]only[/i] if any of the [Node3D] based children is actively
## changing its size/position every frame [i]and[/i] you want the entire UI tree to react to those changes!
@export var auto_update_size: bool = false:
	set(v):
		auto_update_size = v
		_update_process_state()

## The absolute 2D pixel size of the generated Viewport.
@export var canvas_size: Vector2 = Vector2(256, 256):
	set(v):
		canvas_size = v
		_update_viewport_size()

## Shrinks the 3D object visually to leave transparent padding for 2D shaders 
@export var fit_margin: float = 16.0:
	set(v):
		fit_margin = v
		_frame_camera()

@export_enum("Isolated", "Inherited") 
var lighting_mode: int = 0:
	set(v):
		lighting_mode = v
		_update_lighting()

## The angle of the studio light in degrees (X=Pitch, Y=Yaw, Z=Roll).
## Default is (-45, 45, 0) for classic top-side lighting. 
## Try (45, 0, 0) for a spooky under-lighting effect!
@export var studio_light_angle: Vector3 = Vector3(-45, 45, 0):
	set(v):
		studio_light_angle = v
		if is_instance_valid(_studio_light):
			_studio_light.rotation_degrees = studio_light_angle

## Multisample Anti-Aliasing (MSAA) for 3D edges. 
## Higher values smooth out jagged pixels but cost more GPU performance.
@export var anti_aliasing: Viewport.MSAA = Viewport.MSAA_DISABLED:
	set(v):
		anti_aliasing = v
		if is_instance_valid(_viewport):
			_viewport.msaa_3d = anti_aliasing

## Which layers shall the shader camera see?
@export_flags_3d_render var cull_mask: int = 1:
	set(v):
		cull_mask = v
		if is_instance_valid(_camera):
			_camera.cull_mask = cull_mask


var _viewport: SubViewport
var _camera: Camera3D
var _studio_light: DirectionalLight3D


func _ready() -> void:
	_setup_internal_nodes()
	_update_viewport_size()
	if not G.is_editor_context:
		for child in get_children():
			if child != _viewport:
				child.reparent(_viewport, false)
		_frame_camera()
	_update_process_state()
	child_entered_tree.connect(_on_child_entered_stage)
	child_exiting_tree.connect(func(_n): _frame_camera())
	_viewport.child_entered_tree.connect(func(_n): _frame_camera())
	_viewport.child_exiting_tree.connect(func(_n): _frame_camera())


func _update_process_state() -> void:
	set_process(G.is_editor_context or auto_update_size)


func _setup_internal_nodes() -> void:
	if has_node("InternalViewport"):
		return
	_viewport = SubViewport.new()
	_viewport.name = "InternalViewport"
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = anti_aliasing
	_camera = Camera3D.new()
	_camera.cull_mask = cull_mask
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_studio_light = DirectionalLight3D.new()
	_studio_light.rotation_degrees = studio_light_angle
	_viewport.add_child(_camera)
	_viewport.add_child(_studio_light)
	add_child(_viewport, false, Node.INTERNAL_MODE_BACK)
	_update_lighting()


func _update_lighting() -> void:
	if not is_instance_valid(_viewport): 
		return
	if lighting_mode == 0: 
		_viewport.own_world_3d = not G.is_editor_context
		_studio_light.visible = true
	else: 
		_viewport.own_world_3d = false
		_studio_light.visible = false
	_frame_camera()


func _update_viewport_size() -> void:
	if not is_instance_valid(_viewport): return
	_viewport.size = canvas_size
	custom_minimum_size = canvas_size 
	size = canvas_size
	_frame_camera()


func _process(_delta: float) -> void:
	_frame_camera()


func _frame_camera() -> void:
	if not is_inside_tree() or not is_instance_valid(_camera) or not _camera.is_inside_tree(): 
		return
	var aabb = _get_combined_aabb()
	if aabb == null or aabb.size == Vector3.ZERO:
		return
	var center = aabb.get_center()
	var radius = aabb.size.length() * 0.5
	var fov_rad = deg_to_rad(_camera.fov)
	var distance = radius / sin(fov_rad / 2.0)
	var smallest_canvas_side = min(canvas_size.x, canvas_size.y)
	var effective_space = max(1.0, smallest_canvas_side - (fit_margin * 2.0))
	var margin_multiplier = smallest_canvas_side / effective_space
	distance *= margin_multiplier
	_camera.global_position = center + Vector3(0, 0, distance)
	_camera.look_at(center)


func _on_child_entered_stage(node: Node) -> void:
	if node == _viewport:
		return
	if not G.is_editor_context:
		node.call_deferred("reparent", _viewport, false)
	else:
		_frame_camera()


func _get_combined_aabb() -> Variant:
	var target_parent = _viewport if not G.is_editor_context else self
	return _get_aabb_recursive(target_parent)


func _get_aabb_recursive(node: Node) -> Variant:
	if node is Node3D and not node.is_inside_tree():
		return null
	var combined_aabb = null
	if node is GeometryInstance3D:
		var local_aabb = node.get_aabb()
		var global_aabb = _transform_aabb(local_aabb, node.global_transform)
		combined_aabb = global_aabb
	for child in node.get_children():
		var child_aabb = _get_aabb_recursive(child)
		if child_aabb != null:
			if combined_aabb == null:
				combined_aabb = child_aabb
			else:
				combined_aabb = combined_aabb.merge(child_aabb)
	return combined_aabb


func _transform_aabb(aabb: AABB, xform: Transform3D) -> AABB:
	var p = aabb.position
	var e = aabb.end
	var points = [
		xform * Vector3(p.x, p.y, p.z),
		xform * Vector3(p.x, p.y, e.z),
		xform * Vector3(p.x, e.y, p.z),
		xform * Vector3(p.x, e.y, e.z),
		xform * Vector3(e.x, p.y, p.z),
		xform * Vector3(e.x, p.y, e.z),
		xform * Vector3(e.x, e.y, p.z),
		xform * Vector3(e.x, e.y, e.z)
	]
	var min_p = points[0]
	var max_p = points[0]
	for pt in points:
		min_p = min_p.min(pt)
		max_p = max_p.max(pt)
	return AABB(min_p, max_p - min_p)
