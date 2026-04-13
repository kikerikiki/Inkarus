## Base class for shaders that apply an effect to a combined group of canvas items.
## Uses a CanvasGroup to merge children before applying the shader material, 
## preventing overlapping alpha artifacts.
@tool
@icon("res://addons/lib-shaders/icons/spr2DGroupShader.png")
class_name GroupShader
extends CanvasGroup

## Master switch to enable or disable the shader effect at runtime or in the editor.
@export var active: bool = true:
	set(v): active = v; _update_active_state()


var _origin_map: Dictionary = {}
var _base_material: ShaderMaterial
var _last_scale: float = -1.0
var _scale_aware:bool = true

func _ready() -> void:
	_setup_shader()
	_update_active_state()
	_update_visibility()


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
	self.material = _base_material if active else null
	for child in get_children():
		if child is CanvasItem:
			child.use_parent_material = false 
			child.material = null
	#if active and _base_material:
		#material = _base_material
	#else:
		#material = null


## Adds a node and ensures visibility.[br]
## Temporarily reparents a CanvasItem to this group to apply the shader effect.
## [param node] The CanvasItem to be grouped.
func add_node(node: CanvasItem) -> void:
	if not node or node.get_parent() == self:
		return
	_origin_map[node.get_instance_id()] = {
		"parent": node.get_parent(),
		"index": node.get_index()
	}
	visible = true
	node.reparent(self)


## Removes a node and hides the layer if it was the last child.[br]
## Restores the CanvasItem to its original parent and tree position.
## [param node] The CanvasItem to remove.
func remove_node(node: CanvasItem) -> void:
	var id := node.get_instance_id()
	if not _origin_map.has(id):
		push_warning(get_script().get_global_name(), ": Cannot remove node '%s'. It was placed at design-time and has no original parent to return to." % node.name)
		return
	var data: Dictionary = _origin_map[id]
	var original_parent: Node = data["parent"]
	node.reparent(original_parent)
	original_parent.move_child(node, data["index"])
	_origin_map.erase(id)
	_update_visibility()


## [color=orange]awaitable[/color][br]
## Virtual generic trigger to start shader animations. Empty in base class.
func trigger() -> void:
	push_warning(get_script().get_global_name(), ": trigger() is not implemented in this shader")
	await get_tree().process_frame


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


## Return the size of the backbuffer that is needed to draw all
## children. This includes the [member fit_margin].[br]
func get_backbuffer_rect() -> Rect2:
	var rect = Rect2()
	var first = true
	for child in get_children():
		if child is CanvasItem:
			var child_rect = child.get_transform() * child.get_rect()
			if first:
				rect = child_rect
				first = false
			else:
				rect = rect.merge(child_rect)
	if not first:
		rect = rect.grow(fit_margin)
	return rect
