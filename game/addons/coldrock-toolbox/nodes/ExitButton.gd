## Offers a codeless way to exit the game.[br]
## There is an [color=orange]async[/color] signal [signal exit_requested]
## available which allows you to hook into and present the user some
## "Are you sure" dialog if you need it.[br]
## See [AwaitableEventArgs] for implementation details.
@icon("res://addons/coldrock-toolbox/icons/sprExitButton.png")
class_name ExitButton
extends Button

## Emitted when the button is pressed. 
## See [AwaitableEventArgs] for implementation details.[br]
## The [param e] has this data available:[br]
## - [param cancel]:[code]bool[/code] default [code]false[/code].[br]
## Set e.cancel = true to abort the quit.[br]
## [color=orange]NOTE:[/color] Do not forget to call [method done], even when you do [i]not[/i] cancel!
signal exit_requested(e: AwaitableEventArgs)

var _have_fadeout := false

func _ready() -> void:
	if G.is_editor_context:
		return
	pressed.connect(_on_pressed)
	for c in get_children():
		if c is FadeOutNode:
			c.fade_finished.connect(_quit_now)
			_have_fadeout = true
			break


func _on_pressed() -> void:
	disabled = true
	var e := AwaitableEventArgs.new({"cancel": false})
	await e.emit_and_await(exit_requested)
	if e.cancel:
		disabled = false
		return
	if !_have_fadeout:
		_quit_now()


func _quit_now() -> void:
	get_tree().quit.call_deferred()
