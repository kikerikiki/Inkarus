## Performs a soft fade-in on a scene.[br]
## You don't need to care about rendering order. This node places itself on top
## of the render queue.
## All input (mouse and keyboard) is locked while the fade animation is running.
@icon("res://addons/coldrock-toolbox/icons/sprFadeInNode.png")
class_name FadeInNode
extends CanvasLayer


const SETTING_LOADING_SCENE:String = "coldrock/toolbox/loading_screen_scene"

static var _scaling_applied:bool = false


## Emitted right before the fade transition starts.[br]
## Use this to synchronize with the fade animation, like starting audio fade-in.
signal fade_started

## Emitted when the loading screen scene is instantiated and added to the tree.[br]
## The scene can use this to connect to progress bars or text labels on the loading screen.
signal loading_screen_ready(loading_screen:Node)


## The time in seconds it takes to fade from black to transparent.[br]
## Drop this node anywhere in your scene. It will clean itself up.
@export_range(0.0, 2.0, 0.1, "or_greater") var fade_in_time:float = 0.3

## If true, pauses the entire SceneTree during the transition.[br]
## Prevents global Input polling in _process loops.
@export var pause_gameplay:bool = false

@export_group("Loading Screen")
## If true, checks the ProjectSettings for a loading screen scene,
## instantiates it, and waits for a manual call to [method dismiss_loading_screen] before fading.
@export var use_loading_screen:bool = false

## The minimum time in seconds the loading screen remains visible,
## even if background tasks finish earlier. Useful for pacing and building anticipation.
@export_range(0.0, 5.0, 0.1, "or_greater") var min_visible_time:float = 0.5

## Optional: A node that will trigger the dismissal of the loading screen automatically.
@export var dismiss_on:Node

## Optional: The name of the signal on the [member dismiss_on] node that triggers the dismissal.
@export var dismiss_signal:String


var _rect:ColorRect
var _loading_screen:Node
var _show_time_msec:int = 0
var _is_dismissing:bool = false


func _ready() -> void:
	if !_scaling_applied:
		G.check_content_scaling()
		_scaling_applied = true
	layer = RenderingServer.CANVAS_LAYER_MAX
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_rect.focus_mode = Control.FOCUS_ALL
	if pause_gameplay:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	if use_loading_screen:
		var ls_path:String = ProjectSettings.get_setting(SETTING_LOADING_SCENE, "")
		if ls_path != "":
			var ls_pack:=load(ls_path) as PackedScene
			if ls_pack:
				_loading_screen = ls_pack.instantiate()
				if pause_gameplay:
					_loading_screen.process_mode = Node.PROCESS_MODE_ALWAYS
				add_child(_loading_screen)
				_show_time_msec = Time.get_ticks_msec()
				loading_screen_ready.emit.call_deferred(_loading_screen)
				_connect_auto_dismiss()
		else:
			push_warning("FadeInNode: use_loading_screen is true, but no path is configured in ProjectSettings.")
	add_child(_rect)
	G.lock_focus_to(_rect)
	fade_started.emit()
	if _loading_screen:
		await _fade_to(0.0)
	else:
		await _fade_to(0.0)
		_finish_and_free()


func _connect_auto_dismiss() -> void:
	if !dismiss_on || dismiss_signal.is_empty():
		return
	if !dismiss_on.has_signal(dismiss_signal):
		push_warning("FadeInNode: Node '%s' does not have signal '%s'." % [dismiss_on.name, dismiss_signal])
		return
	var sig_args:int = 0
	for sig:Dictionary in dismiss_on.get_signal_list():
		if sig["name"] == dismiss_signal:
			sig_args = sig["args"].size()
			break
	var cb:=Callable(self, "dismiss_loading_screen")
	if sig_args > 0:
		cb = cb.unbind(sig_args)
	dismiss_on.connect(dismiss_signal, cb)


## Gets a pointer to the loading screen's root node or [code]null[/code], if none is set.[br]
## Typical usage for this is, to find the progress bar in the loading screen through:
## [codeblock]
## var ls:Node = %fade_in_node.get_loading_screen()
## var progressbar = G.find_children(lg, "ProgressBar")
## # Now you can set the value of the progressbar
## progressbar.value = 0
## [/codeblock]
func get_loading_screen() -> Node:
	return _loading_screen


## Searches the loading screen scene for a control of type [ProgressBar] and returns it.[br]
## Optionally you may specify an index to return the nth [ProgressBar] of the scene.[br]
## If no loading screen is defined or the loading screen doesn't contain a [ProgressBar],[br]
## [code]null[/code] is returned.
func get_progress_bar(index:int = 0) -> ProgressBar:
	var rv:ProgressBar = null
	if _loading_screen != null:
		var bars := G.find_children(_loading_screen, ProgressBar)
		if bars.size() > index:
			rv = bars[index]
	return rv

## [color=orange]awaitable[/color][br]
## Must be called by the scene script when background tasks are finished
## and [member use_loading_screen] is set to true.
func dismiss_loading_screen() -> void:
	if !use_loading_screen || _is_dismissing:
		return
	_is_dismissing = true
	var elapsed:float = (Time.get_ticks_msec() - _show_time_msec) / 1000.0
	if elapsed < min_visible_time:
		await get_tree().create_timer(min_visible_time - elapsed).timeout
	if _loading_screen:
		await _fade_to(1.0)
		_loading_screen.queue_free()
		_loading_screen = null
	await _fade_to(0.0)
	_finish_and_free()


func _fade_to(target_alpha:float) -> Signal:
	var tween:=create_tween()
	tween.tween_property(_rect, "color:a", target_alpha, fade_in_time)
	return tween.finished


func _finish_and_free() -> void:
	if pause_gameplay:
		get_tree().paused = false
	queue_free()
