class_name SettingsMenu
extends Control

## Einstellungen, reduziert auf das, was der Prototyp braucht:
## Fortschritt löschen (mit Bestätigung) und zurück.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)

var _confirm_armed := false
var wipe_btn: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

	var title := Label.new()
	title.text = "Einstellungen"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 60
	add_child(title)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -180
	box.offset_right = 180
	box.offset_top = -120
	box.offset_bottom = 120
	add_child(box)

	var stars := Label.new()
	stars.text = "Gesammelte Sterne: %d" % GameState.total_stars()
	stars.add_theme_font_size_override("font_size", 24)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stars)

	wipe_btn = Button.new()
	wipe_btn.text = "Fortschritt löschen"
	wipe_btn.custom_minimum_size = Vector2(360, 96)
	wipe_btn.add_theme_font_size_override("font_size", 24)
	wipe_btn.focus_mode = Control.FOCUS_NONE
	wipe_btn.pressed.connect(_on_wipe)
	box.add_child(wipe_btn)

	var back := Button.new()
	back.text = "Zurück"
	back.custom_minimum_size = Vector2(360, 96)
	back.add_theme_font_size_override("font_size", 24)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn"))
	box.add_child(back)

func _on_wipe() -> void:
	if not _confirm_armed:
		_confirm_armed = true
		wipe_btn.text = "Wirklich? Nochmal tippen"
		return
	GameState.wipe()
	_confirm_armed = false
	wipe_btn.text = "Fortschritt gelöscht"
	wipe_btn.disabled = true

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_PAPER)
