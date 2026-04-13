## Static manager class for handling fullscreen popup scenes with standardized animations,
## stacking, and input blocking.[br][br]
## Here is an example, how to use the [param PopupBox]:
## [codeblock]
## # Example 1: Show a popup and wait for close
## await PopupBox.show_async("res://path/to/your/scene.tscn")
##
## # Example 2: Show a fire-and-forget popup without waiting
## PopupBox.show("res://path/to/your/scene.tscn")
##
## # Example 3: Hide visible popups before showing a new one.
## # NOTE: If you don't know, how many popups are currently stacked,
## #       use the hide_all* methods, to be on the safe side!
## await PopupBox.hide_all_async()
## PopupBox.show("res://path/to/your/scene.tscn")
## [/codeblock]
class_name PopupBox
extends RefCounted


## The maximum layer allowed for popups to ensure MsgBox (Window) stays on top.
const BASE_LAYER = 99

## Internal stack tracking all currently active popup wrappers (CanvasLayers).
static var _stack: Array[CanvasLayer] = []


## Returns true if at least one popup is currently displayed.
static func is_popup_shown() -> bool:
	# Check if the stack contains any active popup wrappers
	return not _stack.is_empty()


## Manually shifts all popup layers down (e.g., to make room for a MsgBox).
static func shift_stack_down(amount: int = 1) -> void:
	# Subtract the amount from every layer in the stack
	for p in _stack:
		p.layer -= amount


## Manually shifts all popup layers back up, capped at the BASE_LAYER.
static func shift_stack_up(amount: int = 1) -> void:
	# Re-calculate the stack to ensure the topmost is at BASE_LAYER again
	_recalculate_layers()


## Displays a popup scene from the given path.
static func show(path: String, on_closed: Callable = Callable(), anim_time: float = 0.3, darkening_intensity: float = 0.4) -> void:
	# Initialize the popup and attach the callback for synchronous notification
	var wrapper := _show_internal(path, anim_time, darkening_intensity)
	if wrapper and on_closed.is_valid():
		wrapper.set_meta("on_closed", on_closed)


## [color=orange]awaitable[/color][br]
## Displays a popup scene and waits until it is fully removed from the scene tree.
static func show_async(path: String, anim_time: float = 0.3, darkening_intensity: float = 0.4) -> void:
	# Initialize the popup and wait for the specific scene node to exit the tree
	var wrapper := _show_internal(path, anim_time, darkening_intensity)
	if not wrapper:
		return
	var content := wrapper.get_meta("content_node") as Node
	if content:
		await content.tree_exited


## Dismisses the topmost popup in the stack.
static func hide() -> void:
	# Trigger the hidden internal logic without awaiting the result
	_hide_internal(false)


## [color=orange]awaitable[/color][br]
## Dismisses the topmost popup in the stack and waits for the fade-out animation to finish.
static func hide_async() -> void:
	# Trigger and await the fade-out and cleanup process
	await _hide_internal(true)


## Dismisses all popups without waiting for their fade-out animation.
static func hide_all() -> void:
	# Trigger the hidden internal logic without awaiting the result
	while not _stack.is_empty():
		_hide_internal(false)


## [color=orange]awaitable[/color][br]
## Dismisses all popups one-by-waiting, awaiting all the close animations.
static func hide_all_async() -> void:
	# Trigger and await the fade-out and cleanup process
	while not _stack.is_empty():
		await _hide_internal(true)


static func _show_internal(path: String, anim_time: float = 0.3, darkening: float = 0.4) -> CanvasLayer:
	# 1. Resource Loading
	var scene_res := load(path)
	if not scene_res:
		push_error("PopupBox: Could not load scene at path: " + path)
		return null
	# 2. Wrapper Construction
	var wrapper := CanvasLayer.new()
	wrapper.set_meta("anim_time", anim_time)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(wrapper)
	_stack.append(wrapper)
	# Re-calculate all layers to ensure the new one is at BASE_LAYER (99)
	_recalculate_layers()
	# 3. Background Blocker Setup
	var blocker := ColorRect.new()
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	blocker.color = Color(0, 0, 0, 0)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.gui_input.connect(func(event): if event is InputEventMouse or event is InputEventKey: blocker.accept_event())
	wrapper.add_child(blocker)
	# 4. Content Layout Setup
	var layout := Control.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(layout)
	var content := scene_res.instantiate() as Control
	if not content:
		push_error("PopupBox: Root node of " + path + " must be a Control node.")
		return wrapper
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.add_child(content)
	wrapper.set_meta("content_node", content)
	# 5. Animation Setup and Pivot Calibration
	content.modulate.a = 0.0
	content.scale = Vector2(0.8, 0.8)
	var initial_size: Vector2 = tree.root.get_visible_rect().size
	content.pivot_offset = initial_size / 2
	content.resized.connect(func(): content.pivot_offset = content.size / 2)
	var tween := wrapper.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(blocker, "color:a", darkening, anim_time).set_trans(Tween.TRANS_SINE)
	tween.tween_property(content, "modulate:a", 1.0, anim_time)
	tween.tween_property(content, "scale", Vector2.ONE, anim_time)
	return wrapper


static func _hide_internal(is_async: bool) -> void:
	# Validate stack state
	if _stack.is_empty():
		return
	var wrapper := _stack.pop_back()
	var base_time: float = wrapper.get_meta("anim_time") if wrapper.has_meta("anim_time") else 0.3
	var fade_out_time := base_time * 0.8
	var blocker := wrapper.get_child(0) as ColorRect
	var layout := wrapper.get_child(1) as Control
	var content := layout.get_child(0) as Control
	content.pivot_offset = content.size / 2
	# Execute Fade-Out Tween
	var tween:Tween = wrapper.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(blocker, "color:a", 0.0, fade_out_time)
	tween.tween_property(content, "modulate:a", 0.0, fade_out_time)
	tween.tween_property(content, "scale", Vector2(0.8, 0.8), fade_out_time)
	# Determine execution path
	if is_async:
		await tween.finished
	else:
		tween.finished.connect(wrapper.queue_free)
	# Shift remaining popups back up to BASE_LAYER
	_recalculate_layers()
	# Cleanup and Notification
	if is_async:
		wrapper.queue_free()
	if wrapper.has_meta("on_closed"):
		var cb = wrapper.get_meta("on_closed") as Callable
		if cb.is_valid():
			cb.call()


static func _recalculate_layers() -> void:
	# Standardize all layers relative to the BASE_LAYER (99)
	# The newest popup (end of stack) always sits on BASE_LAYER
	var layer_cursor = BASE_LAYER
	for i in range(_stack.size() - 1, -1, -1):
		_stack[i].layer = layer_cursor
		layer_cursor -= 1
