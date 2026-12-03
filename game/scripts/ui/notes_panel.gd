class_name NotesPanel
extends Control

## "Notizen": alle bisher gesehenen Erklärkarten zum Nachschlagen. Ein
## Overlay, kein Szenenwechsel — damit es aus dem Pausemenü eines laufenden
## Levels und von der Karte aus gleich funktioniert.

signal closed

## Reiter: "karten" (Erklärkarten) oder "geschichte" (Fetzen und Bildfolgen).
var tab := "karten"
var _scroll: ScrollContainer
var _box: VBoxContainer
var _count: Label
var _tab_buttons: Dictionary = {}

func _ready() -> void:
	# Im Baum gesetzt: Anker UND Abstände, sonst bleibt die Größe 0.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := UiKit.menu_background()
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var title := Label.new()
	title.text = "Notizen"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 76
	add_child(title)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 18)
	tabs.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tabs.offset_top = 134
	tabs.offset_bottom = 212
	add_child(tabs)
	for entry: Array in [["karten", "Karten"], ["geschichte", "Geschichte"]]:
		var b := UiKit.button(entry[1], Vector2(250, 78), 26)
		b.name = "Tab_" + str(entry[0])
		b.pressed.connect(show_tab.bind(str(entry[0])))
		tabs.add_child(b)
		_tab_buttons[entry[0]] = b

	_count = Label.new()
	_count.name = "Count"
	_count.add_theme_font_size_override("font_size", 20)
	_count.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.6))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_count.offset_top = 246
	add_child(_count)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = 284
	_scroll.offset_bottom = -176
	_scroll.offset_left = 60
	_scroll.offset_right = -40
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	var back := UiKit.button("Zurück", Vector2(276, 96), 30)   # Umriss: daneben liegt Tinte
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -138
	back.offset_right = 138
	back.offset_top = -152
	back.offset_bottom = -56
	back.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	add_child(back)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([title, tabs, _count, _scroll, back],
			SafeArea.push(SafeArea.view_of(self), Vector4(76, 56, 40, 40))))
	show_tab(tab)

func show_tab(name: String) -> void:
	tab = name
	for key: String in _tab_buttons:
		UiKit.set_filled(_tab_buttons[key] as Button, key == tab)
	if _box != null:
		_scroll.remove_child(_box)
		_box.queue_free()
	_box = VBoxContainer.new()
	_box.name = "Cards" if tab == "karten" else "Story"
	_box.add_theme_constant_override("separation", 14)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_box)
	_scroll.scroll_vertical = 0
	if tab == "karten":
		_fill_cards()
	else:
		_fill_story()

func _fill_cards() -> void:
	var seen := 0
	for id in Notes.ids():
		if GameState.note_seen(id):
			seen += 1
	_count.text = "%d von %d entdeckt" % [seen, Notes.ids().size()]
	# Gesehene Karten zuerst in Lernreihenfolge; Unbekanntes nur als Platzhalter.
	for id in Notes.ids():
		if GameState.note_seen(id):
			_box.add_child(NoteCard.new(id))
	if seen < Notes.ids().size():
		_box.add_child(NoteCard.new("", true))

## Die herausgerissene Seite, pro Welt eine: Gefundene Fetzen stehen an ihrer
## Stelle, fehlende sind eine Risslücke mit der Levelnummer. Darunter die
## Bildfolgen, die schon zu sehen waren.
func _fill_story() -> void:
	_count.text = "%d von %d Fetzen gefunden" % [Story.found_count(), Story.total_count()]
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		var ids := Story.levels_in_text_order(w)
		if ids.is_empty():
			continue
		var page := TornPage.new()
		page.name = "Page%d" % w
		page.world = w
		page.level_ids = ids
		_box.add_child(page)
	var any := false
	for seq: String in Story.SEQUENCES:
		if not Story.seen(seq):
			continue
		if not any:
			var head := Label.new()
			head.text = "Bildfolgen"
			head.add_theme_font_size_override("font_size", 26)
			head.add_theme_color_override("font_color", UiKit.COLOR_INK)
			_box.add_child(head)
			any = true
		var b := UiKit.button(str(Story.SEQUENCE_TITLES.get(seq, seq)), Vector2(420, 92), 28, false, "Seq_" + seq)
		b.name = "Seq_" + seq
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void: StorySequence.play(self, seq))
		_box.add_child(b)

## Eine zerrissene Seite: 13 Zeilen, jede ein Fetzen oder eine Lücke.
class TornPage:
	extends PanelContainer
	var world := 1
	var level_ids: Array[String] = []

	func _ready() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.985, 0.975, 0.94)
		sb.border_color = Color(UiKit.COLOR_INK, 0.55)
		sb.set_border_width_all(2)
		sb.set_content_margin_all(22)
		sb.content_margin_top = 30
		add_theme_stylebox_override("panel", sb)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		add_child(col)
		var head := Label.new()
		head.text = "Welt %d — %s" % [world, WorldInfo.name_of(world)]
		head.add_theme_font_size_override("font_size", 24)
		head.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.7))
		col.add_child(head)
		for id in level_ids:
			var line := Label.new()
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.custom_minimum_size = Vector2(520, 0)
			if Story.scrap_found(id):
				line.name = "Scrap_" + id
				line.text = Story.scrap_text(id)
				line.add_theme_font_size_override("font_size", 24)
				line.add_theme_color_override("font_color", UiKit.COLOR_INK)
			else:
				line.name = "Gap_" + id
				var n := LevelCatalog.number_of(id)
				var where := "Level %d" % n
				if LevelCatalog.type_of(id) == "boss":
					where = "Abschlusslevel"
				elif LevelCatalog.type_of(id) == "bonus":
					where = "Bonuslevel"
				line.text = "~ ~ ~ ~ ~   %s   ~ ~ ~ ~ ~" % where
				line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				line.add_theme_font_size_override("font_size", 20)
				line.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.32))
			col.add_child(line)

	func _draw() -> void:
		# Risskante oben: gezackte Linie über den Rand.
		var pts := PackedVector2Array()
		var x := 0.0
		var i := 0
		while x <= size.x:
			pts.append(Vector2(x, 6.0 + 7.0 * WallPainter._h01(world, i, 5)))
			x += 16.0
			i += 1
		pts.append(Vector2(size.x, 0))
		pts.append(Vector2(0, 0))
		draw_colored_polygon(pts, Color(0.93, 0.91, 0.86))
