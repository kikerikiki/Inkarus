## A simple button that shows itself as "X" icon and calls [code]PopupBox.hide()[/code] when clicked.
@tool
@icon("res://addons/coldrock-toolbox/icons/sprPopupCloseXButton.png")
class_name PopupCloseXButton
extends PopupCloseButton

func _ready() -> void:
	icon = load("res://addons/coldrock-toolbox/icons/sprX16.png")
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flat = true
