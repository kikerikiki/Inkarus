class_name TitleScreen
extends Control

## Titelbildschirm auf das Nötigste: Spielen, Einstellungen, fertig.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

	var title := Label.new()
	title.text = "Inkarus"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 240
	add_child(title)

	var sub := Label.new()
	sub.text = "Tales of Ink"
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", COLOR_ACCENT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 360
	add_child(sub)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 28)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -160
	box.offset_right = 160
	box.offset_top = -420
	box.offset_bottom = -120
	add_child(box)

	var play := _button("Spielen", 40)
	play.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn"))
	box.add_child(play)

	var settings := _button("Einstellungen", 26)
	settings.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/settings_menu.tscn"))
	box.add_child(settings)

func _button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 110)
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_PAPER)
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.72, 0.78, 0.86, 0.35), 1.0)
		y += 72.0
	# Tintenklecks als Logo-Ersatz
	draw_circle(Vector2(size.x * 0.5, 180), 46, COLOR_INK)
	draw_circle(Vector2(size.x * 0.5 + 34, 150), 14, COLOR_INK)
	draw_circle(Vector2(size.x * 0.5 - 40, 160), 8, COLOR_INK)
