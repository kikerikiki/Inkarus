class_name SkinSelect
extends Control

## Skins für Inky (Daten: res://data/skins.json, Reihenfolge wie dort), frei über
## Gesamtsterne oder, beim Frosch, mit dem Ende von Welt 3. Jede Karte zeigt einen
## echten Inky im Stand (InkySprite.build: Skin-Shader, Effekte, Träne), den Namen
## und, solange sie gesperrt ist, was fehlt. Lauf S1: keine Vorschaubilder mehr.
## Strang 4 (Skin-Wechsel) hängt sich an `SkinSelect._on_chosen` und an
## `SkinCard.inky` (der Sprite der Karte).

var grid: GridContainer
var info: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Music.play_menu()
	add_child(UiKit.menu_background())

	var title := Label.new()
	title.text = "Skins"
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
	UiKit.star_before(info)
	add_child(info)

	# In der Reihenfolge der Daten. Die Liste scrollt, es dürfen beliebig viele werden.
	var list := ScrollContainer.new()
	list.name = "List"
	list.set_anchors_preset(Control.PRESET_FULL_RECT)
	list.offset_top = 256
	list.offset_bottom = -250      # über der Tinte unten rechts und frei vom Knopf
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(list)
	var wrap := CenterContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(wrap)
	grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 20)
	wrap.add_child(grid)
	for skin: Dictionary in Skins.all():
		var card := SkinCard.new()
		card.skin_id = str(skin["id"])
		card.custom_minimum_size = Vector2(280, 290)
		card.chosen.connect(_on_chosen)
		grid.add_child(card)

	var back := UiKit.button("Zurück", Vector2(276, 96), 30)   # Umriss: daneben liegt Tinte
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -138
	back.offset_right = 138
	back.offset_top = -152
	back.offset_bottom = -56
	back.pressed.connect(func() -> void: SceneFade.change_scene(WorldMap.SCENE))
	add_child(back)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([title, info, list, back], SafeArea.push(SafeArea.view_of(self), Vector4(130, 56, 40, 40))))

func _on_chosen(id: String) -> void:
	if not Skins.select(id):
		if Skins.stars_needed(id) < 0:
			info.text = "%s: %s." % [Skins.get_skin(id)["name"], Skins.missing_text(id)]
		else:
			info.text = "%s bis %s." % [Skins.missing_text(id), Skins.get_skin(id)["name"]]
		SoundBank.play("reject")
		return
	info.text = "%s gewählt." % Skins.get_skin(id)["name"]
	SoundBank.play("ui_tap")
	for card in grid.get_children():
		card.queue_redraw()

## Ein Skin: Inky im Stand mit Skin und Effekten, Name, darunter die Bedingung
## (gesperrt) oder der Haken (gewählt). Gesperrt: Inky blass, Schloss davor.
class SkinCard:
	extends Control

	signal chosen(id: String)

	const FIGURE := 128.0           # Höhe der Figur
	const FEET := Vector2(0.5, 205.0)   # Fußpunkt: Anteil der Breite, y in Pixeln
	var skin_id := ""
	var inky: AnimatedSprite2D
	var _press := Vector2.ZERO
	var _pressed := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		inky = InkySprite.build(FIGURE, skin_id)
		inky.position = Vector2(custom_minimum_size.x * FEET.x, FEET.y)
		inky.show_behind_parent = true
		add_child(inky)
		_dim()

	## Gesperrt: Inky blass und grau. (Skins.all_free: Werkzeuge zeigen alles.)
	func _dim() -> void:
		inky.modulate = Color.WHITE if Skins.is_unlocked(skin_id) else Color(0.55, 0.55, 0.6, 0.55)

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
		_dim()
		if not open:
			var lock := UiKit.menu_tex("skins/skin_gesperrt_auflage")
			draw_texture_rect(lock, Rect2(Vector2(size.x * 0.5 + 18.0, 98.0), Vector2(120, 120)), false)
		var font := load(UiKit.BUTTON_FONT) as Font
		var name := str(Skins.get_skin(skin_id)["name"])
		_text(font, name, 26, 236.0, Color(ink, 1.0 if open else 0.7))
		if active:
			draw_texture_rect(UiKit.icon("haken", false), Rect2(size.x * 0.5 - 22, 242, 44, 44), false)
			draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), UiKit.COLOR_ACCENT, false, 4.0)
		elif not open:
			var cost := Skins.condition_text(skin_id)
			_text(font, cost, 21, 266.0, Color(ink, 0.75))
			if Skins.stars_needed(skin_id) >= 0:
				var w := font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
				draw_texture_rect(WorldMap.star_tex(1, true), Rect2((size.x - w) * 0.5 - 38.0, 240.0, 36, 36), false)

	func _text(font: Font, text: String, fs: int, y: float, color: Color) -> void:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - w) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
