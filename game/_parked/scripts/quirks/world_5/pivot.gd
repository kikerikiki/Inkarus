extends Node2D
 
func _draw() -> void:
	var waage = get_parent() as WobbleWaage
	if waage == null:
		return
	waage._draw_pivot_content(self)
