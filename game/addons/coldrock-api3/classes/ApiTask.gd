## A task is a scheduled request.[br]
## This class derives from ApiRequest and adds the
## [param repeats] and [param interval] members.
@tool
class_name ApiTask
extends ApiRequest

## Emitted right before the Api request will be started
signal on_tick_starting()
## Emitted right after the Api request returned.[br]
## The success argument contains the [code]response.success[/code] value.
signal on_tick_completed(success:bool)

## How often to repeat this (-1=forever).
var repeats  := -1
## Interval in seconds.
var interval := 10.0
## The finished-callback to be invoked when the request is finished.
var callback:Callable
## Holds whether the last tick of this task was successful
var last_tick_success := false

var _timeout := 0.0
var _paused := false
var _cancel_requested := false
var _ignore_invalid_callback := false

func _init(
	target_url:String, 
	params:Dictionary, 
	finished_callback:Callable,
	repeat:int = -1, 
	interval_secs:float = 10.0
) -> void:
	super._init(target_url, params)
	callback	= finished_callback
	repeats 	= repeat
	interval 	= interval_secs
	priority	= 1 # tasks always run immediate when fired


## Re-schedule (and reset the wait time) of this task.
func reschedule(
	repeat:int = -1, 
	interval_secs:float = 10.0,
	fire_immediately:bool = false
) -> void:
	repeats  = repeat
	interval = interval_secs
	_timeout = 0.0
	_paused  = false
	if fire_immediately: fire()


## Cancel this task. It will not fire again, even when the
## timeout should be reached in the same frame.
func cancel() -> void:
	if (_cancel_requested):
		return
	_cancel_requested = true
	call_deferred("_cancel_now")


## Pause this task. Continue it by calling [method resume].
func pause() -> void:
	_paused = true


## Resume a previously paused task.
func resume(fire_immediately:bool = false) -> void:
	if !_paused: 
		return
	_paused = false
	if fire_immediately:
		fire()


## Set the paused state of this task.
func set_paused(paused:bool) -> void:
	_paused = paused


## Retrieve whether the task is currently active or not.
func is_paused() -> bool:
	return _paused


func _cancel_now() -> void:
	if !is_instance_valid(Api):
		return # happens on game-end
	Api.write_log("Task '%s' cancelled"%url)
	Api.tasks.erase(self)


func _tick(delta:float) -> void:
	if (_paused):
		return
	_timeout += delta
	if (_timeout >= interval):
		await fire()


## Fire (= launch the underlying request) this task now.
func fire() -> void:
	if (_cancel_requested || _paused || G.is_editor_context):
		return
	_timeout = max(0.0, _timeout - interval)
	on_tick_starting.emit()
	var res := await enqueue().finished as ApiResult
	last_tick_success = res.success
	on_tick_completed.emit(last_tick_success)
	if !callback.is_valid():
		if !_ignore_invalid_callback:
			repeats = 0
			call_deferred("cancel")
		return
	callback.call(res)
	if repeats > 0:
		repeats -= 1
		if repeats == 0: call_deferred("cancel")
