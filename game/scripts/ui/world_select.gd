class_name WorldSelect
extends Control

## Weltauswahl: eine Karte pro Welt (Kartenbild, Name, Sterne-Fortschritt),
## gesperrte Welten sichtbar, aber abgedunkelt. Portrait, daumenfreundlich:
## Karten mittig, Zurück unten, nichts Wichtiges in den oberen 15 %.

const BG_TEX := "res://textures/bg/NotebookBackground.png"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.cover_background(load(BG_TEX) as Texture2D, Color(1.04, 1.03, 1.0)))

	var title := Label.new()
	title.text = "Welt wählen"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 200
	add_child(title)

	var scroll := ScrollContainer.new()
	scroll.name = "WorldScroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 48
	scroll.offset_right = -48
	scroll.offset_top = 280
	scroll.offset_bottom = -148
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "WorldCards"
	box.add_theme_constant_override("separation", 36)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	for w in LevelCatalog.worlds():
		box.add_child(_card(w))

	var back := UiKit.button("Zurück", Vector2(240, 96), 24)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -120
	back.offset_right = 120
	back.offset_top = -120
	back.offset_bottom = -24
	back.pressed.connect(func() -> void:
		SceneFade.change_scene("res://scenes/ui/title_screen.tscn"))
	add_child(back)

func _card(world: int) -> Control:
	var unlocked := WorldInfo.is_unlocked(world)
	var card := Button.new()
	card.custom_minimum_size = Vector2(440, 330)
	card.focus_mode = Control.FOCUS_NONE
	card.disabled = not unlocked
	var sb := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled"]:
		card.add_theme_stylebox_override(st, sb)

	var pic := TextureRect.new()
	pic.texture = WorldInfo.card_of(world)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_bottom = -76
	card.add_child(pic)

	var name_label := Label.new()
	name_label.text = WorldInfo.name_of(world)
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", UiKit.COLOR_INK)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name_label.offset_top = -76
	name_label.offset_bottom = -40
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_label)

	var stars := WorldInfo.stars_of(world)
	var bar := UiKit.ProgressInk.new()
	bar.value = float(stars.x) / maxf(1.0, float(stars.y))
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 90
	bar.offset_right = -90
	bar.offset_top = -36
	bar.offset_bottom = 0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bar)

	if unlocked:
		card.pressed.connect(func() -> void:
			LevelSelect.current_world = world
			SceneFade.change_scene("res://scenes/ui/level_select.tscn"))
	else:
		# sichtbar, aber abgedunkelt
		card.modulate = Color(0.45, 0.45, 0.45, 0.9)
	return card
