class_name SkinSelect
extends Control

## Farben für Inky. Vorerst reine Farbvarianten (Daten: res://data/skins.json),
## freigeschaltet über Gesamtsterne. Jede Karte zeigt Inky in der Farbe und,
## solange sie gesperrt ist, wie viele Sterne noch fehlen.

const BG_TEX := "res://textures/bg/NotebookBackground.png"

var grid: GridContainer
var info: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.cover_background(load(BG_TEX) as Texture2D, Color(1.04, 1.03, 1.0)))

	var title := Label.new()
	title.text = "Farben"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 150
	add_child(title)

	info = Label.new()
	info.name = "Info"
	info.text = "Du hast %d Sterne." % GameState.total_stars()
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.7))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	info.offset_top = 206
	add_child(info)

	grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	grid.anchor_left = 0.5
	grid.anchor_right = 0.5
	grid.offset_left = -292
	grid.offset_right = 292
	grid.offset_top = 270
	add_child(grid)
	for skin: Dictionary in Skins.all():
		var card := SkinCard.new()
		card.skin_id = str(skin["id"])
		card.custom_minimum_size = Vector2(280, 230)
		card.chosen.connect(_on_chosen)
		grid.add_child(card)

	var back := UiKit.button("Zurück", Vector2(240, 96), 24)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -120
	back.offset_right = 120
	back.offset_top = -152
	back.offset_bottom = -56
	back.pressed.connect(func() -> void: SceneFade.change_scene(WorldMap.SCENE))
	add_child(back)

func _on_chosen(id: String) -> void:
	if not Skins.select(id):
		info.text = "Noch %d Sterne bis %s." % [Skins.stars_missing(id), Skins.get_skin(id)["name"]]
		SoundBank.play("reject")
		return
	info.text = "%s gewählt." % Skins.get_skin(id)["name"]
	SoundBank.play("ui_tap")
	for card in grid.get_children():
		card.queue_redraw()

## Eine Farbkarte: Vorschau, Name, Schwelle. Gezeichnet; die Vorschau ist ein
## echter Inky in der Farbe.
class SkinCard:
	extends Control

	signal chosen(id: String)

	var skin_id := ""
	var _press := Vector2.ZERO
	var _pressed := false

	func _ready() -> void:
		var inky := InkySprite.build(110.0, skin_id)
		inky.position = Vector2(custom_minimum_size.x * 0.5, 150)
		if not Skins.is_unlocked(skin_id):
			inky.modulate.a = 0.4
		add_child(inky)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed:
				_press = event.position
				_pressed = true
			elif _pressed:
				_pressed = false
				if _press.distance_to(event.position) < 24.0:
					chosen.emit(skin_id)

	func _draw() -> void:
		var ink := UiKit.COLOR_INK
		var open := Skins.is_unlocked(skin_id)
		var active := str(Skins.current()["id"]) == skin_id
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.12))
		draw_rect(rect, Color(0.99, 0.975, 0.93, 0.95 if open else 0.6))
		draw_rect(rect, UiKit.COLOR_ACCENT if active else Color(ink, 0.9 if open else 0.3), false,
			6.0 if active else 3.0)
		# Farbtupfer oben links
		draw_circle(Vector2(30, 30), 14.0, Color(Skins.color_of(skin_id), 1.0 if open else 0.4))
		var font := get_theme_default_font()
		var name := str(Skins.get_skin(skin_id)["name"])
		var ts := font.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
		draw_string(font, Vector2((size.x - ts.x) * 0.5, 186), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
			Color(ink, 1.0 if open else 0.45))
		var sub := "gewählt" if active else ("frei" if open else "noch %d Sterne" % Skins.stars_missing(skin_id))
		var ss := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
		draw_string(font, Vector2((size.x - ss.x) * 0.5, 214), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
			UiKit.COLOR_ACCENT if active else Color(ink, 0.65))
