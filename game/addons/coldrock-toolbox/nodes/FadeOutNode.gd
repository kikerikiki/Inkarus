## Scene Transition controller to perform fade-out of a scene.[br]
## All mouse input is immediately stopped when the button is clicked
## (it creates a hidden toplevel [CanvasLayer] with a [ColorRect] in it,
## which sets mouse_filter to STOP).
@tool
@icon("res://addons/coldrock-toolbox/icons/sprFadeOutNode.png")
class_name FadeOutNode
extends Node


## Emitted right before the fade transition starts.
signal fade_started

## Emitted right before this scene gets [method queue_free]'d.
signal fade_finished

## Optional: Target button to auto-connect to. If null, it checks the parent.[br]
## If the parent is not a [BaseButton], you have to call [method execute] to start the
## fading. This is for screens with many buttons where you want to host only one central
## FadeOutNode.
@export var connect_to:BaseButton:
	set(value):
		connect_to = value
		if is_inside_tree():
			_setup_connection()

## Choose the scene to switch to when the button is pressed.[br]
## Uses lazy-loading to prevent memory bloat and chain-loading.
@export_file("*.tscn") var switch_to:String = ""

## The time in seconds it takes to fade to black before switching.[br]
## Set to 0.0 for an instant switch.
@export_range(0.0, 2.0, 0.1, "or_greater") var fade_out_time:float = 0.3

## If true, pauses the entire SceneTree during the transition.[br]
## Prevents global Input polling in _process loops.
@export var pause_gameplay:bool = false


var _layer:CanvasLayer
var _fader:ColorRect
var _connected_button:BaseButton = null


func _notification(what:int) -> void:
	if what == Node.NOTIFICATION_PARENTED:
		_setup_connection()
	elif what == Node.NOTIFICATION_UNPARENTED:
		_clear_connection()


func _create_mouse_stop_layer() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = RenderingServer.CANVAS_LAYER_MAX
	_fader = ColorRect.new()
	_fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fader.color = Color(0.0, 0.0, 0.0, 0.0)
	_fader.mouse_filter = Control.MOUSE_FILTER_STOP
	_fader.focus_mode = Control.FOCUS_ALL
	_layer.add_child(_fader)
	get_tree().root.add_child(_layer)
	G.lock_focus_to(_fader)


func _setup_connection() -> void:
	_clear_connection()
	var target:BaseButton = connect_to if connect_to != null else get_parent() as BaseButton
	if target != null:
		if !target.pressed.is_connected(transit):
			target.pressed.connect(transit)
		_connected_button = target


func _clear_connection() -> void:
	if _connected_button != null && _connected_button.pressed.is_connected(transit):
		_connected_button.pressed.disconnect(transit)
	_connected_button = null


func _fade_to_black() -> void:
	fade_started.emit()
	if pause_gameplay:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	var tween:=create_tween()
	tween.tween_property(_fader, "color:a", 1.0, fade_out_time)
	await tween.finished
	if pause_gameplay:
		get_tree().paused = false
		process_mode = Node.PROCESS_MODE_INHERIT


## [color=orange]awaitable[/color][br]
## Executes the fade and scene switch.[br]
## [param target_scene_path] overrides the exported switch_to property if provided.
func transit(target_scene_path:String = "") -> void:
	if G.is_editor_context:
		return
	var final_target:String = target_scene_path if !target_scene_path.is_empty() else switch_to
	if fade_out_time > 0.0:
		_create_mouse_stop_layer()
		await _fade_to_black()
		await get_tree().process_frame
	fade_finished.emit()
	if _layer:
		_layer.queue_free()
	if !final_target.is_empty():
		get_tree().change_scene_to_file.call_deferred(final_target)
