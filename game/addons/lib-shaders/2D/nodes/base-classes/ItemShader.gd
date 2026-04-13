## Base class for shaders that apply an effect to individual, localized items.
## Inherits from Node2D and forces its children to use its material without merging them.
@tool
@icon("res://addons/lib-shaders/icons/spr2DItemShader.png")
class_name ItemShader
extends Node2D

## Master switch to enable or disable the shader effect at runtime or in the editor.
@export var active: bool = true:
	set(v): active = v; _update_active_state()


var _origin_map: Dictionary = {}
var _base_material: ShaderMaterial
var _last_scale: float = -1.0
var _scale_aware:bool = true


func _ready() -> void:
	_setup_shader()
	_prepare_design_time_children()
	_update_active_state()
	_update_visibility()
	_connect_signals()


func _process(_delta: float) -> void:
	if not is_inside_tree(): return
	_update_zoom()


func _connect_signals() -> void:
	if G.is_editor_context:
		if not child_entered_tree.is_connected(_on_child_entered_tree):
			child_entered_tree.connect(_on_child_entered_tree)
		if not child_exiting_tree.is_connected(_on_child_exiting_tree):
			child_exiting_tree.connect(_on_child_exiting_tree)


func _prepare_design_time_children() -> void:
	for child in get_children():
		if child is CanvasItem and not _origin_map.has(child.get_instance_id()):
			child.use_parent_material = active


func _on_child_entered_tree(node: Node) -> void:
	if node is CanvasItem and not _origin_map.has(node.get_instance_id()):
		node.use_parent_material = active
		_update_visibility()


func _on_child_exiting_tree(node: Node) -> void:
	if G.is_editor_context:
		if node is CanvasItem and not _origin_map.has(node.get_instance_id()):
			node.use_parent_material = false
		_update_visibility.call_deferred()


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
	for id in _origin_map:
		var node := instance_from_id(id) as CanvasItem
		if node:
			node.use_parent_material = active
	_prepare_design_time_children()


## Adds a node and forces it to use this layer's material if active.[br]
## [param node] The CanvasItem to be processed.
func add_node(node: CanvasItem) -> void:
	if not node or node.get_parent() == self:
		return
	# Register BEFORE reparenting so _on_child_entered_tree ignores it
	_origin_map[node.get_instance_id()] = {
		"parent": node.get_parent(),
		"index": node.get_index(),
		"use_parent_mat": node.use_parent_material
	}
	visible = true
	node.reparent(self)
	node.use_parent_material = active


## Removes a node and restores its [i]exact[/i] original material state.[br]
## [param node] The CanvasItem to remove.
func remove_node(node: CanvasItem) -> void:
	var id := node.get_instance_id()
	if not _origin_map.has(id):
		push_warning(get_script().get_global_name(), ": Cannot remove node '%s'. It was placed at design-time and has no original parent to return to." % node.name)
		return
	var data: Dictionary = _origin_map[id]
	var original_parent: Node = data["parent"]
	node.use_parent_material = data["use_parent_mat"]
	node.reparent(original_parent)
	original_parent.move_child(node, data["index"])
	_origin_map.erase(id)
	_update_visibility()


## [color=orange]awaitable[/color][br]
## Virtual generic trigger to start shader animations. Empty in base class.
func trigger() -> void:
	push_warning(get_script().get_global_name(), ": trigger() is not implemented in this shader")
	await G.wait_for_scene(self)


## [color=orange]awaitable[/color][br]
## Virtual generic stop function for running shader animations. Empty in base class.
func stop_animation() -> void:
	push_warning(get_script().get_global_name(), ": stop_animation() is not implemented in this shader")
	await G.wait_for_scene(self)


func _update_visibility() -> void:
	if not G.is_editor_context:
		visible = get_child_count() > 0


func _update_zoom() -> void:
	var view = get_viewport()
	if not view: 
		return
	var current_scale = view.global_canvas_transform.get_scale().x
	if not is_equal_approx(current_scale, _last_scale):
		_last_scale = current_scale
		if is_instance_valid(_base_material):
			_base_material.set_shader_parameter("canvas_scale", current_scale)
