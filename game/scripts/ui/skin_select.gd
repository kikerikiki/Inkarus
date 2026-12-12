class_name SkinSelect
extends Control

## Skins für Inky: erst die Farben, dann die Stile (Daten: res://data/skins.json),
## freigeschaltet über Gesamtsterne. Jede Karte zeigt Inky im Skin und,
## solange sie gesperrt ist, wie viele Sterne noch fehlen.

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

	# Erst die Farben, dann die Stile, in der Reihenfolge der Daten.
	# Die Liste scrollt, es dürfen beliebig viele werden.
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
		info.text = "Noch %d Sterne bis %s." % [Skins.stars_missing(id), Skins.get_skin(id)["name"]]
		SoundBank.play("reject")
		return
	info.text = "%s gewählt." % Skins.get_skin(id)["name"]
	SoundBank.play("ui_tap")
	for card in grid.get_children():
		card.queue_redraw()

## Ein Skin: Vorschaubild, Name, darunter die nötigen Sterne (gesperrt) oder
## der Haken (gewählt). Das Bild ist nur Vorschau, im Spiel färbt das Material.
class SkinCard:
	extends Control

	signal chosen(id: String)

	const PREVIEW := 206.0
	var skin_id := ""
	var _preview: Texture2D
	var _press := Vector2.ZERO
	var _pressed := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		set_process(InkyTraits.has_tear() and not ObjectArt.reduced())   # die Träne schimmert
		if ResourceLoader.exists(_preview_path()):
			_preview = load(_preview_path()) as Texture2D   # draw hält keine Referenz
		else:
			# Skin ohne Vorschaubild: ein echter Inky in seiner Farbe
			var inky := InkySprite.build(150.0, skin_id)
			inky.position = Vector2(custom_minimum_size.x * 0.5, 190)
			inky.show_behind_parent = true
			add_child(inky)

	func _process(_delta: float) -> void:
		if Skins.is_unlocked(skin_id):
			queue_redraw()

	func _preview_path() -> String:
		if Skins.is_style(skin_id):
			return str(Skins.get_skin(skin_id)["anim_dir"]) + "/vorschau.png"
		return UiKit.MENU_TEX + "skins/skin_%s.png" % skin_id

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
		var at := Vector2((size.x - PREVIEW) * 0.5, 0)
		var rect := Rect2(at, Vector2(PREVIEW, PREVIEW))
		if _preview != null:
			draw_texture_rect(_preview, rect, false)
		if not open:
			draw_texture_rect(UiKit.menu_tex("skins/skin_gesperrt_auflage"), rect, false)
		elif InkyTraits.has_tear():
			# Lauf T6, B2: die Träne in jedem Menü (Vorschaubild: Lage des Auges aus der Tabelle)
			InkyTraits.draw_on_preview(self, skin_id, rect)
		var font := load(UiKit.BUTTON_FONT) as Font
		var name := str(Skins.get_skin(skin_id)["name"])
		_text(font, name, 26, 236.0, Color(ink, 1.0 if open else 0.7))
		if active:
			draw_texture_rect(UiKit.icon("haken", false), Rect2(size.x * 0.5 - 22, 242, 44, 44), false)
			draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), UiKit.COLOR_ACCENT, false, 4.0)
		elif not open:
			var cost := "%d Sterne" % int(Skins.get_skin(skin_id)["stars"])
			_text(font, cost, 21, 266.0, Color(ink, 0.75))
			var w := font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			draw_texture_rect(WorldMap.star_tex(1, true), Rect2((size.x - w) * 0.5 - 38.0, 240.0, 36, 36), false)

	func _text(font: Font, text: String, fs: int, y: float, color: Color) -> void:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - w) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
