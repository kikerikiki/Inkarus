extends Control

@export var target_scene: PackedScene
@export var settings_menu_scene: PackedScene

func _ready() -> void:
	SettingsMenu.load_saved_bindings()

func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_packed(target_scene)

func _on_options_button_pressed() -> void:
	if settings_menu_scene == null:
		push_warning("SettingsMenu scene not assigned on TitleScreen!")
		return
	var menu := settings_menu_scene.instantiate()
	add_child(menu)
