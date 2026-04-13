## Contains helper functions that access the IDE (Editor) of Godot.[br]
## Mostly used in plugin development.
class_name IDE
extends Object

## [color=red]DO NOT INSTANTIATE THIS CLASS.[/color][br]
## This is a static utility class. Calling [code]IDE.new()[/code] will crash the game in debug mode.
func _init() -> void:
	push_error("FATAL: IDE is a static class and must not be instantiated!")
	assert(false, "Architecture Violation: Do not instantiate IDE. Use the static methods.")


## Returns the offset of the editor 2D-View in the IDE that contains the specified [Node].[br]
## [color=orange]NOTE:[/color] This will contain the distance to the "top left corner"
## of the 2D scene in the editor.[br]
## So, if you drag your scene 200 pixels to the right and down,[br]
## the returned [Vector2] contains [code]{200,200}[/code].
static func get_editor_view_offset(node:Node) -> Vector2:
	if not G.is_editor_context or not node.is_inside_tree():
		return Vector2.ZERO
	var view = node.get_viewport()
	if not view: 
		return Vector2.ZERO
	var gt = view.global_canvas_transform
	var top_left_corner = gt.origin
	return top_left_corner


## Returns the current scale of the editor 2D-View in the IDE that contains the specified [Node].[br]
## [color=orange]NOTE:[/color] [code]> 1.0[/code] is zoomed-in and [code]< 1.0[/code] is zoomed-out.[br]
## To recalculate absolute positions, you need to [i]divide through the scale, not multiply![/i]
static func get_editor_view_scale(node:Node) -> float:
	if not G.is_editor_context or not node.is_inside_tree():
		return 1.0
	var view = node.get_viewport()
	if not view: 
		return 1.0
	var scale = view.global_canvas_transform.get_scale().x
	return scale
