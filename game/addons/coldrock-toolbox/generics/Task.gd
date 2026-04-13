## A high-performance utility for background tasks in Godot.
## This class provides a wrapper around [WorkerThreadPool] to allow 
## await-similar syntax known from C# and easy result handling.
## [br][br]
## [color=orange]NOTE:[/color] This is a static utility class and should not be instantiated.
## [br]Author: [color=#4080FF]coldrock.games[/color] 2026
@tool
class_name Task
extends Object


static var _active_tasks:Array[AsyncTask] = []
static var _daemon:_TaskDaemon = null

## [color=red]DO NOT INSTANTIATE THIS CLASS.[/color][br]
## This is a static utility class. Calling [code]Task.new()[/code] will crash the game in debug mode.
func _init() -> void:
	push_error("FATAL: Task is a static class and must not be instantiated!")
	assert(false, "Architecture Violation: Do not instantiate Task. Use its static methods.")


#region Task
## Starts a simple background task at normal priority. 
## [br][br]
## [b]Arguments:[/b]
## [br]- [param task_func]: The [Callable] to run. Must accept the task object as its first argument.
## [br]- [param args]: Optional data to pass to the task.
## [br]- [param timeout_ms]: Optional time limit. 
## [br]- [param returns] An instance of [AsyncTask].
## There are two ways to await a background task:
## [b][br][br][color=lightblue]Example 1: fire-and-forget, just get the result[/color][/b][br][br]
## This is mainly used for shorter background calculations where you do not need to
## report the progress in a loading bar on screen and where you do not want to
## cancel the task.
## [codeblock]
## var res := await Task.run(func(_t): # you do not use the "_t" parameter
##    # Do some fancy stuff
##    return "Done!"
## ).finished    # await the "finished" signal directly
## print(res) # Prints "Done!"
## [/codeblock]
## [b][br][br][color=lightblue]Example 2: fine grained control, reporting and cancellation[/color][/b]
## [codeblock]
## var task := Task.run(func(t:Task.AsyncTask): # use t to report progress!
##    for i in 100
##        t.report_progress((i + 1) / 100)
##        if t.is_cancelled: # check if you should cancel
##            break
##    return "Done!"
## )
## task.progress.connect(my_progress_handler)
## var res = await task.finished # await the finished here
## print(res) # Prints "Done!"
## [/codeblock]
static func run(task_func:Callable, args:Variant = null, timeout_ms:int = -1) -> AsyncTask:
	return _run(task_func, args, timeout_ms, false)


## Starts a simple background task at [color=lightblue]high priority[/color].
## Details and code examples can be seen at [method run].
## [br][br][color=orange]NOTE: High priority tasks use all available CPU cores!
## [br]Using them excessively can impact overall computer behavior.[/color]
## [br][br]
static func run_high(task_func:Callable, args:Variant = null, timeout_ms:int = -1) -> AsyncTask:
	return _run(task_func, args, timeout_ms, true)


static func _run(task_func:Callable, args:Variant = null, timeout_ms:int = -1, high:bool = false) -> AsyncTask:
	_daemon = G.create_daemon(_TaskDaemon, "TaskDaemon")
	var task:=AsyncTask.new()
	var wrapper:=func() -> void:
		var rv:Variant
		if args == null:
			rv = task_func.call(task)
		elif args is Array:
			var combined_args:=[task]
			combined_args.append_array(args)
			rv = task_func.callv(combined_args)
		elif task_func.is_valid() and task.is_running:
			rv = task_func.call(task, args)
		task.report_progress.call_deferred(1.0)
		task._complete.call_deferred(rv)
	task.id = WorkerThreadPool.add_task(wrapper, high)
	_active_tasks.append(task)
	_setup_timeout(task, timeout_ms)
	return task


static func _setup_timeout(task:AsyncTask, timeout_ms:int) -> void:
	if timeout_ms > 0:
		var tree:=Engine.get_main_loop() as SceneTree
		if tree:
			tree.create_timer(timeout_ms / 1000.0).timeout.connect(task._on_timeout)


static func _unregister_task(task:AsyncTask) -> void:
	_active_tasks.erase(task)
#endregion


#region AsyncTask class
## Handle for a background task started via [method Task.run] or [method Task.run_high].
## [br][br]
## Provides signals and properties to monitor task status, 
## handle results, and request cancellation.
class AsyncTask extends RefCounted:
	
	## Emitted when the task completes, times out, or is cancelled.
	## [br][br]
	## [b]Arguments:[/b]
	## [br]- [param res]: The return value of the Task.
	signal finished(res:Variant)
	
	## Emitted when [method report_progress] is called within the task.
	## [br][br]
	## [b]Arguments:[/b]
	## [br]- [param value]: The current progress. Range is [color=lightblue]0..1[/color]
	## [br]- [param task]: The Task sending this Signal.
	signal progress(value:float, task:Task.AsyncTask)
	
	var _is_done:bool = false
	var _result:Variant
	
	## Custom marker variable for you free to use.[br]
	## Works like the [param tag] property of Windows Controls.
	## Not used internally.
	var tag:Variant
	
	## The internal ID assigned by the WorkerThreadPool.
	var id:int = -1
	
	## Returns [code]true[/code] if the task was terminated by a timeout.
	var is_timed_out:bool = false
	
	## Returns [code]true[/code] if [method cancel] was called. 
	## The task logic must check this property to stop execution.
	var is_cancelled:bool = false
	
	## Returns [code]true[/code] if the task is currently being processed.
	var is_running:bool:
		get:
			if _is_done:
				return false
			return !WorkerThreadPool.is_task_completed(id)


	## Profiles this task with a [StopWatch] to measure its execution time.[br]
	## The measurement is logged automatically when the task emits [signal finished].[br]
	## Returns [code]self[/code] for builder-pattern chaining.
	## [color=orange]NOTE:[/color] Automatically skips measurement entirely in release builds.[br]
	func measure(task_name:String = "AsyncTask") -> AsyncTask:
		if G.build.is_release:
			return self
		var watch:= StopWatch.new(task_name)
		var on_finished:= func(res:Variant = null) -> void:
			watch.checkpoint("finished successfully after", false)
		finished.connect(on_finished, CONNECT_ONE_SHOT)
		return self


	## Signals the task to stop. 
	## Sets [member is_cancelled] to [code]true[/code].
	func cancel() -> void:
		if _is_done:
			return
		is_cancelled = true
		_complete.call_deferred(null)


	## Updates the progress value and notifies listeners on the main thread.
	func report_progress(value:float) -> void:
		progress.emit.call_deferred(clampf(value, 0.0, 1.0), self)


	func _complete(res:Variant) -> void:
		if _is_done:
			return
		Task._unregister_task(self)
		_result = res
		_is_done = true
		finished.emit(_result)


	func _on_timeout() -> void:
		if _is_done:
			return
		Task._unregister_task(self)
		_is_done = true
		is_timed_out = true
		finished.emit(null)


	## Blocks the current thread until the task is finished. 
	## [br][b][color=red]Warning:[/color][/b] Do not use on the main thread!
	func wait() -> Variant:
		if !_is_done:
			WorkerThreadPool.wait_for_task_completion(id)
		return _result
#endregion


#region TaskDaemon class
## Internal daemon injected into the SceneTree to monitor 
## OS shutdown requests and block process termination until tasks are done.
class _TaskDaemon extends Node:
	
	const TASK_END_POLL_TIME :=0.1
	
	var max_quit_wait_secs   :=3.0
	var _is_in_shutdown      :=false


	func _enter_tree() -> void:
		get_tree().set_auto_accept_quit(false)


	func _input(event:InputEvent) -> void:
		if _is_in_shutdown:
			get_viewport().set_input_as_handled()


	func _notification(what:int) -> void:
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			_prepare_shutdown()


	func _prepare_shutdown() -> void:
		if _is_in_shutdown:
			return
		_is_in_shutdown = true
		if Task._active_tasks.size() > 0:
			await _wait_for_tasks()
		get_tree().quit()


	## [color=orange]awaitable[/color]
	func _wait_for_tasks() -> void:
		var wait_time:=0.0
		while Task._active_tasks.size() > 0 && wait_time < max_quit_wait_secs:
			var all_done:=true
			for t in Task._active_tasks:
				if !WorkerThreadPool.is_task_completed(t.id):
					all_done = false
					break
			if all_done:
				break
			await get_tree().create_timer(TASK_END_POLL_TIME).timeout
			wait_time += TASK_END_POLL_TIME
		if Task._active_tasks.size() > 0:
			for t in Task._active_tasks:
				if !WorkerThreadPool.is_task_completed(t.id):
					push_warning("Killing hanging task %d at game end"%t.id)
					t.cancel()
#endregion
