## A simple button that calls [code]PopupBox.hide()[/code] when clicked.
@icon("res://addons/coldrock-toolbox/icons/sprPopupCloseButton.png")
class_name PopupCloseButton
extends Button

func _pressed() -> void:
	PopupBox.hide()
