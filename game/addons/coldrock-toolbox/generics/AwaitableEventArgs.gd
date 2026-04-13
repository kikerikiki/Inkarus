## Makes signal processing [color=orange]awaitable[/color].[br]
## This is a child class of the [EventArgs]. It allows you to create [i]async signals[/i].[br]
## The only thing to remember here is, that Godot does not natively support async signals, so you need to know one thing:[br]
## [color=lightblue]The receiver of the signal _must call_ the `.done()` function on the [param e:AwaitableEventArgs]
## or this signal will stall forever.[/color][br][br]
## Here is an implementation example:
## [codeblock]
## # Emitting with AwaitableEventArgs
## var e := AwaitableEventArgs.new({"id": 100, "cancel": false})
## await e.emit_and_wait(mysignal)  # Note the "await"!
## if not e.cancel:
## 	# do something
## 
## 
## # The Receiver (MUST CALL e.done()!)
## func on_mysignal(e:AwaitableEventArgs)
##    # do something
##    var success = await check_id(e.id)  # note "await": some long running thing
##    if not success:
## 	   e.cancel = true # Communicate back to the emitter
## 	   e.done()        # Notify the emitter. this MUST be called
## [/codeblock]
class_name AwaitableEventArgs
extends EventArgs

## Emitted when [method done] is called.
signal completed

## [color=orange]awaitable[/color][br]
## Safely emits [param sig]. If no connections exist, it returns immediately.[br]
## This prevents the game from stalling when a loop awaits a response that never comes.
func emit_and_await(sig:Signal) -> void:
	if sig.get_connections().is_empty():
		return
	sig.emit(self)
	await completed


## Call this in the consumer when processing is finished.
func done() -> void:
	completed.emit()
