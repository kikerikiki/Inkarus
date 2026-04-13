## A bridge node that forces 2D shaders and CanvasGroups into the UI layout flow.
## It calculates the combined bounding box of its 2D children, reports the size 
## to the UI, and aligns the 2D elements to the top-left corner (0, 0), 
## behaving exactly like a standard Control node.
@tool
@icon("res://addons/lib-shaders/icons/spr2DShaderContainer.png")
class_name ShaderContainer
extends Container

## [color=orangered]Performance Critical[/color][br]
## 2D nodes do not automatically notify their UI parents when they animate or scale.[br]
## Enable this [i]only[/i] if any of the [Node2D] based children is actively
## changing its size/position every frame [i]and[/i] you want the entire UI tree to react to those changes!
@export var auto_update_size: bool = false:
	set(v):
		auto_update_size = v
		_update_process_state()


## Automatically applies truncation (ellipsis) to Buttons/Labels and 
## ignore-size to TextureRects inside the shader, preventing them from 
## breaking the UI layout boundaries.
@export var auto_trim_controls: bool = true:
	set(v):
		auto_trim_controls = v
		if is_inside_tree():
			_apply_auto_trim(self)


var _last_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	_update_process_state()
	child_entered_tree.connect(func(n): 
		if auto_trim_controls: _apply_auto_trim(self)
		_trigger_layout_update()
	)
	child_exiting_tree.connect(func(_n): _trigger_layout_update())


func _update_process_state() -> void:
	set_process(G.is_editor_context or auto_update_size)


func _process(_delta: float) -> void:
	var bounds = _calculate_2d_bounds()
	if bounds.size != _last_size or bounds.position.length_squared() > 0.1:
		_trigger_layout_update()


func _trigger_layout_update() -> void:
	update_minimum_size()
	queue_sort()


func _get_minimum_size() -> Vector2:
	_last_size = _calculate_2d_bounds().size
	return _last_size


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_align_2d_elements()


func _apply_auto_trim(parent_node: Node) -> void:
	if not auto_trim_controls:
		return
	for child in parent_node.get_children():
		if child is Control:
			child.set_anchors_preset(Control.PRESET_TOP_LEFT)
			if child is Button or child is Label:
				child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			elif child is TextureRect:
				if child.expand_mode == TextureRect.EXPAND_KEEP_SIZE:
					child.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			elif child is RichTextLabel:
				child.autowrap_mode = TextServer.AUTOWRAP_WORD
		_apply_auto_trim(child)


func _align_2d_elements() -> void:
	var bounds = _calculate_2d_bounds()
	var offset = -bounds.position
	if offset.length_squared() < 0.1:
		return
	for child in get_children():
		if child is Node2D:
			child.position += offset


func _calculate_2d_bounds() -> Rect2:
	return _get_tree_rect(self)


func _get_tree_rect(parent_node: Node) -> Rect2:
	var total_rect := Rect2()
	var has_valid_bounds := false
	for child in parent_node.get_children():
		if not (child is Node2D or child is Control):
			continue
		var local_rect := Rect2()
		var is_valid := false
		if child is Sprite2D:
			local_rect = child.get_rect()
			is_valid = true
		elif child is Control:
			local_rect = Rect2(Vector2.ZERO, child.size)
			is_valid = true
		var children_rect = _get_tree_rect(child)
		if children_rect.has_area() or children_rect.size != Vector2.ZERO:
			if is_valid:
				local_rect = local_rect.merge(children_rect)
			else:
				local_rect = children_rect
				is_valid = true
		if is_valid and child is CanvasGroup:
			var m = child.fit_margin
			local_rect.position -= Vector2(m, m)
			local_rect.size += Vector2(m * 2, m * 2)
		if is_valid:
			var c_trans: Transform2D
			if child is Node2D:
				c_trans = child.transform
			elif child is Control:
				c_trans = child.get_transform()
			var transformed_rect = c_trans * local_rect
			if not has_valid_bounds:
				total_rect = transformed_rect
				has_valid_bounds = true
			else:
				total_rect = total_rect.merge(transformed_rect)
	return total_rect if has_valid_bounds else Rect2()
