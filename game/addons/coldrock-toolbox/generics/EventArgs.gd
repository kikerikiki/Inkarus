## Named like the .net pendant, this class is exactly, what the name suggests:[br]
## A generic argument for signals.[br]
## Godot signals are "one way tickets", there is no standard way to implement 
## a feedback loop, to [i]react[/i] to a signal or [i]send some answer back[/i].
## By simply declaring your signal with an [EventArgs] argument, you open that door.[br][br]
## [b]Dynamic Fields for Signals[/b][br]
## You may add any number of fields, even complex types like Dictionaries to any EventArgs instance.[br][br]
## [b]Implement it your way[/b][br]
## Internally, the EventArgs override the magic [code]_get[/code] and [code]_set[/code] base functions of Godot,
## which allow to manage the internal Dictionary of members in the class.[br]
## Feel free to use any syntax that fits your personal style the best:
## [codeblock]
## # Define the struct through the constructor
## var e := EventArgs.new({"id": 100, "cancel": false})
## mysignal.emit(e)
## [/codeblock]
## [codeblock]
## # Define the members explicitly
## var e := EventArgs.new()
## e.id     = 100
## e.cancel = false
## mysignal.emit(e)
## [/codeblock]
## [codeblock]
## # Define the members by name
## var e := EventArgs.new()
## e["id"]     = 100
## e["cancel"] = false
## mysignal.emit(e)
## [/codeblock]
## [br]Example: Ask the user to quit the game.[br]
## You could declare a [code]cancel[/code] member in the
## event args to allow the game to abort the exit (after showing a "Quit? Yes/No" dialog).[br]
## It would look like this:
## [codeblock]
## # Emitting with EventArgs
## var e := EventArgs.new({"id": 100, "cancel": false})
## mysignal.emit(e)
## if not e.cancel:
## 	# do something
## 
## 
## # The Receiver
## func on_mysignal(e:EventArgs)
##    # do something
##    var success = check_id(e.id)  # The "id" is defined by the sender, see above
##    if not success:
## 	   e.cancel = true # Communicate back to the emitter
## [/codeblock]
## [br][color=orange]ATTENTION:[/color] Signals in Godot are [b]strictly synchronous![/b][br]
## You may not launch any coroutines/async operations to [code]await[/code] some result![br]
## Godot's event engine would simply only pause your receiver code, but continue to send
## the signal to all other receivers and, finally, the sender of the signal will immediately
## continue processing.
class_name EventArgs
extends RefCounted

var _data: Dictionary = {}

## Construct [EventArgs] with a specified [Dictionary].[br]
## This gets invoked when you use [code]var e := EventArgs.new({...})[/code].
func _init(initial_data: Dictionary = {}):
	_data = initial_data

## Set the specified [param key] to [param value].
func set_value(key: String, value: Variant) -> EventArgs:
	_data[key] = value
	return self

## Retrieve the value stored at [param key] or the [param default] if it does not exist.
func get_value(key: String, default: Variant = null) -> Variant:
	return _data.get(key, default)

## Test whether a specific [param key] exists in this [EventArgs] instance.
func has_value(key: String) -> bool:
	return _data.has(key)

# Implicit member assign magic methods
func _set(prop: StringName, value: Variant) -> bool:
	_data[prop] = value
	return true

func _get(prop: StringName) -> Variant:
	return _data.get(prop)


# Debugger integration
func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append({
		"name": "Event Data",
		"type": TYPE_NIL,
		"usage": PROPERTY_USAGE_CATEGORY
	})
	for key in _data.keys():
		list.append({
			"name": str(key),
			"type": typeof(_data[key]),
			"usage": PROPERTY_USAGE_DEFAULT
		})
	return list


func _to_string() -> String:
	return "EventArgs%s" % str(_data)
