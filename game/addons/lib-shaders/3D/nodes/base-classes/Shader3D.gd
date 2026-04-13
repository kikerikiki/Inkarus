## Base class for 3D shaders that apply an effect via material_overlay.
## Provides a unified interface for dynamic reparenting and recursive material application.
@tool
@icon("res://addons/lib-shaders/icons/spr3DShader.png")
class_name Shader3D
extends Node3D

## Master switch to enable or disable the shader effect.
@export var active: bool = true:
	set(v): active = v; _update_active_state()
## Manipulates the depth sorting. Higher values force the object to render IN FRONT of others.
@export var sorting_offset: float = 0.0:
	set(v):
		sorting_offset = v
		_update_sorting_offset_recursive(self)

@export_group("Editor Utilities")
## If [code]true[/code], automatically scans for late-added nodes in the editor [color=orange]at design time only[/color].[br]
## [b]In most scenes you will not need to enable this![/b][br]
## [color=orange]Use it when:[/color][br]
## You add a deeper hierarchy to this shader than just direct children, like
## adding [Node3D] "folders" for "Monsters", "Items" or "Hero" subgroups.[br]
## The shader can only auto-detect direct children being added to it.[br]
## Adding nodes [i]inside[/i] those sub-folders later requires [member auto_scan] to be [code]true[/code].
@export var auto_scan: bool = false:
	set(v): auto_scan = v; _update_process_state()
## Click this to force a re-evaluation of all children manually.
@export var force_refresh: bool = false:
	set(v):
		if v: _full_refresh()
		force_refresh = false


var _scan_counter: int = 0
var _scan_threshold: int = 60
var _origin_map: Dictionary = {}
var _material: ShaderMaterial


func _ready() -> void:
	_setup_shader()
	_connect_signals()
	_update_active_state()
	_update_process_state()
	_update_sorting_offset_recursive(self)

func _update_process_state() -> void:
	if Engine.is_editor_hint() and auto_scan:
		set_process(true)
		_scan_threshold = randi_range(60, 75) # random interval to avoid spikes
	else:
		set_process(false)


func _process(_delta: float) -> void:
	_scan_counter += 1
	if _scan_counter >= _scan_threshold:
		_scan_counter = 0
		_scan_threshold = randi_range(60, 75) # randomize next timer
		if _needs_refresh_recursive(self):
			_full_refresh()


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		if what == Node.NOTIFICATION_EDITOR_PRE_SAVE:
			_remove_overlay_recursive(self)
		elif what == Node.NOTIFICATION_EDITOR_POST_SAVE:
			if active:
				_apply_overlay_recursive(self)


func _connect_signals() -> void:
	if not child_entered_tree.is_connected(_on_child_entered):
		child_entered_tree.connect(_on_child_entered)
	if not child_exiting_tree.is_connected(_on_child_exiting):
		child_exiting_tree.connect(_on_child_exiting)


func _exit_tree() -> void:
	_remove_overlay_recursive(self)


func _setup_shader() -> void:
	if not _material:
		_material = ShaderMaterial.new()
		var s := _get_shader()
		if s:
			_material.shader = s
	_update_params()


func _get_shader() -> Shader:
	push_error(get_script().get_global_name(), ": _get_shader() must be overridden!")
	return null


#region render management
func _update_active_state() -> void:
	if active:
		_apply_overlay_recursive(self)
		_update_sorting_offset_recursive(self)
	else:
		_remove_overlay_recursive(self)
		_reset_sorting_offset_recursive(self)


func _update_sorting_offset_recursive(node: Node) -> void:
	if node is Shader3D and node != self:
		return
	if node is GeometryInstance3D:
		if not node.has_meta("_shader3d_orig_offset"):
			node.set_meta("_shader3d_orig_offset", node.sorting_offset)
		node.sorting_offset = sorting_offset
	for child in node.get_children():
		_update_sorting_offset_recursive(child)


func _reset_sorting_offset_recursive(node: Node) -> void:
	if node is Shader3D and node != self:
		return
	if node is GeometryInstance3D:
		if node.has_meta("_shader3d_orig_offset"):
			node.sorting_offset = node.get_meta("_shader3d_orig_offset")
			node.remove_meta("_shader3d_orig_offset")
	for child in node.get_children():
		_reset_sorting_offset_recursive(child)
#endregion

#region child management
func _on_child_entered(node: Node) -> void:
	if not is_node_ready():
		return
	if active:
		_apply_overlay_recursive(node)
	_update_sorting_offset_recursive(node)


func _on_child_exiting(node: Node) -> void:
	if not _origin_map.has(node.get_instance_id()):
		_remove_overlay_recursive(node)
	_reset_sorting_offset_recursive(node)


## Adds a 3D node and forces it to use this shader's material_overlay.
func add_node(node: Node3D) -> void:
	if not node or node.get_parent() == self:
		return
	_origin_map[node.get_instance_id()] = {
		"parent": node.get_parent(),
		"index": node.get_index()
	}
	node.reparent(self)
	if active:
		_apply_overlay_recursive(node)


## Removes a node and restores it to its original parent and position.
func remove_node(node: Node3D) -> void:
	var id := node.get_instance_id()
	if not _origin_map.has(id):
		push_warning("Shader3D: Cannot remove node '%s'. No origin data found." % node.name)
		return
	var data: Dictionary = _origin_map[id]
	var original_parent: Node = data["parent"]
	_remove_overlay_recursive(node)
	node.reparent(original_parent)
	original_parent.move_child(node, data["index"])
	_origin_map.erase(id)
#endregion

#region material management
## [color=orange]OVERRIDE THIS[/color] to change how the material is applied 
## (e.g., [member material_override] instead of [member material_overlay]).[br]
## The default will use [member material_overlay] and apply a simple new [ShaderMaterial] without texture.
func _apply_shader_to_node(node: GeometryInstance3D) -> void:
	node.material_overlay = _material # Fallback Standard-Behavior


func _apply_overlay_recursive(node: Node) -> void:
	if not active or not is_instance_valid(_material):
		return
	if node is Shader3D and node != self:
		return
	if node is GeometryInstance3D:
		var is_valid = true
		if node is MeshInstance3D and node.mesh == null:
			is_valid = false
		if node is Sprite3D and node.texture == null:
			is_valid = false
		if is_valid:
			_backup_material(node)
			_apply_shader_to_node(node)
	for child in node.get_children():
		_apply_overlay_recursive(child)


func _remove_overlay_recursive(node: Node) -> void:
	if node is Shader3D and node != self:
		return
	if node is GeometryInstance3D:
		_restore_material(node)
	for child in node.get_children():
		_remove_overlay_recursive(child)


func _backup_material(node: GeometryInstance3D) -> void:
	if node.material_overlay is ShaderMaterial and node.material_overlay.shader == _material.shader:
		return
	if not node.has_meta("_shader3d_backed_up"):
		node.set_meta("_shader3d_backed_up", true)
		node.set_meta("_shader3d_overlay", node.material_overlay)
		node.set_meta("_shader3d_override", node.material_override)
		node.set_meta("_shader3d_texture", _get_underlying_texture(node))


func _restore_material(node: GeometryInstance3D) -> void:
	if node.has_meta("_shader3d_backed_up"):
		node.material_overlay = node.get_meta("_shader3d_overlay")
		node.material_override = node.get_meta("_shader3d_override")
		node.remove_meta("_shader3d_backed_up")
		node.remove_meta("_shader3d_overlay")
		node.remove_meta("_shader3d_override")
		node.remove_meta("_shader3d_texture")


## Utility for subclasses to easily extract the original texture of a node
func get_original_texture(node:GeometryInstance3D) -> Texture2D:
	if node.has_meta("_shader3d_texture"):
		return node.get_meta("_shader3d_texture")
	return null


func _get_underlying_texture(node: GeometryInstance3D) -> Texture2D:
	if node is Sprite3D:
		return node.texture
	elif node is MeshInstance3D and node.mesh:
		#var mat = node.mesh.surface_get_material(0)
		var mat = node.get_surface_override_material(0)
		if not mat and node.mesh:
			mat = node.mesh.surface_get_material(0)
		if mat and "albedo_texture" in mat:
			return mat.albedo_texture
	return null
#endregion

#region shader parameter management
## [color=orange]OVERRIDE THIS:[/color][br]Apply all exported properties to the passed material.
func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	pass

func _update_params() -> void:
	if is_instance_valid(_material):
		_apply_parameters(_material)
	_broadcast_params_recursive(self)


func _broadcast_params_recursive(node: Node) -> void:
	if node is Shader3D and node != self:
		return
	if node is GeometryInstance3D:
		if node.material_overlay is ShaderMaterial and node.material_overlay.shader == _material.shader:
			_apply_parameters(node.material_overlay, node)
		if node.material_override is ShaderMaterial and node.material_override.shader == _material.shader:
			_apply_parameters(node.material_override, node)
	for child in node.get_children():
		_broadcast_params_recursive(child)


func _full_refresh() -> void:
	_remove_overlay_recursive(self)
	_update_active_state()


func _needs_refresh_recursive(node: Node) -> bool:
	if node is Shader3D and node != self:
		return false
	if node is GeometryInstance3D:
		var id = node.get_instance_id()
		var has_body = false
		if node is MeshInstance3D and node.mesh != null:
			has_body = true
		elif node is Sprite3D and node.texture != null:
			has_body = true
		if has_body:
			if not node.has_meta("_shader3d_backed_up"):
				return true
			var current_tex = _get_underlying_texture(node)
			if current_tex != node.get_meta("_shader3d_texture"):
				return true
			var current_override = node.material_override
			if current_override != null and (not current_override is ShaderMaterial or current_override.shader != _material.shader):
				return true
	for child in node.get_children():
		if _needs_refresh_recursive(child):
			return true
	return false
#endregion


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
