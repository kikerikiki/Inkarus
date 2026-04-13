## Child node of the [FadeOutNode].[br]
## Adds an automatically collected navigation back stack (like the back button on a phone)
## and is able to navigate back "to the previous scene" using string paths.
@tool
@icon("res://addons/coldrock-toolbox/icons/sprBackstackNode.png")
class_name BackstackNode
extends FadeOutNode


## The shared history of visited scene paths across the entire game.
static var backstack:Array[String] = []

## Set the navigation behavior of this node:[br][br]
## [param Forward] navigates to [member switch_to] and does [b]not[/b] record the current scene 
## in the backstack.[br][br]
## [param Forward & Record] also navigates to [member switch_to] [b]and[/b] records the current
## scene in the backstack. The new scene can use [param Go Back] to navigate back to this current
## scene.[br][br]
## [param Go Back] Navigates back to the latest scene in the backstack.[br]
## [color=orange]NOTE:[/color] If the backstack is empty and you try to [param Go Back], nothing will happen.
@export_enum("Forward", "Forward & Record", "Go Back") var navigate:int = 1:
	set(v):
		navigate = v
		match v:
			0: _record_in_backstack = false; _step_backwards = false
			1: _record_in_backstack = true ; _step_backwards = false
			2: _record_in_backstack = false; _step_backwards = true


var _record_in_backstack:bool = true
var _step_backwards:bool = false


## Executes the fade and scene switch.[br]
## [param target_scene_path] overrides the exported switch_to property if provided.
func transit(target_scene_path:String = "") -> void:
	if _record_in_backstack and not _step_backwards:
		_store_current_scene()
	if _step_backwards and can_go_back():
		go_back()
	elif not _step_backwards:
		super.transit(target_scene_path)


func _store_current_scene() -> void:
	var current_scene_path:=get_tree().current_scene.scene_file_path
	if not current_scene_path.is_empty():
		backstack.push_back(current_scene_path)


## If there is at least one stored scene path in the backstack, this returns [code]true[/code].
func can_go_back() -> bool:
	return not backstack.is_empty()


## Pops the last room from the backstack and transitions back to it using the fade effect.
func go_back() -> void:
	if backstack.is_empty():
		push_warning("Backstack is empty! Cannot go back.")
		return
	var previous_room_path:String = backstack.pop_back()
	super.transit(previous_room_path)


## Removes all entries from the backstack.
func clear_history() -> void:
	backstack.clear()
