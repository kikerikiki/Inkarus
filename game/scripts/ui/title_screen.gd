class_name TitleScreen
extends Control

## Titelbildschirm: das Titel-Artwork (backgroundInky, enthält Logo und Figur)
## vollständig sichtbar als Fit-Width-Band auf tintendunklem Grund — der
## Portrait-Vollcrop würde Logo und Figur zerschneiden. Darunter zwei
## Tusche-Buttons. Mehr nicht.

const BG_TEX := "res://textures/other/backgroundInky.png"
const COLOR_INK_DEEP := Color(0.07, 0.065, 0.06)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = COLOR_INK_DEEP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var art := TextureRect.new()
	art.texture = load(BG_TEX) as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 720 breit -> 405 hoch, im oberen Drittel (unter der 15 %-Deko-Zone)
	art.set_anchors_preset(Control.PRESET_TOP_WIDE)
	art.offset_top = 170
	art.offset_bottom = 170 + 405
	add_child(art)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -180
	box.offset_right = 180
	box.offset_top = -400
	box.offset_bottom = -110
	add_child(box)

	var play := UiKit.button("Spielen", Vector2(360, 128), 40, true)
	play.pressed.connect(func() -> void:
		# Beim ersten Start erzählt die Bildfolge „intro“, wer Inky ist.
		if Story.seen("intro"):
			SceneFade.change_scene(WorldMap.SCENE)
		else:
			StorySequence.pending = "intro"
			StorySequence.next_scene = WorldMap.SCENE
			SceneFade.change_scene("res://scenes/ui/story_sequence.tscn"))
	box.add_child(play)

	var settings := UiKit.button("Einstellungen", Vector2(360, 104), 26)
	settings.pressed.connect(func() -> void:
		SettingsMenu.return_scene = "res://scenes/ui/title_screen.tscn"
		SceneFade.change_scene("res://scenes/ui/settings_menu.tscn"))
	box.add_child(settings)
