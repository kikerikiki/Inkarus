class_name NotesPanel
extends Control

## "Notizen": alle bisher gesehenen Erklärkarten zum Nachschlagen. Ein
## Overlay, kein Szenenwechsel — damit es aus dem Pausemenü eines laufenden
## Levels und von der Karte aus gleich funktioniert.

signal closed

func _ready() -> void:
	# Im Baum gesetzt: Anker UND Abstände, sonst bleibt die Größe 0.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.91, 0.86, 0.98)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "Notizen"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 96
	add_child(title)

	var seen := 0
	for id in Notes.ids():
		if GameState.note_seen(id):
			seen += 1
	var count := Label.new()
	count.name = "Count"
	count.text = "%d von %d entdeckt" % [seen, Notes.ids().size()]
	count.add_theme_font_size_override("font_size", 20)
	count.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.6))
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.set_anchors_preset(Control.PRESET_TOP_WIDE)
	count.offset_top = 150
	add_child(count)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 196
	scroll.offset_bottom = -176
	scroll.offset_left = 60
	scroll.offset_right = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "Cards"
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	# Gesehene Karten zuerst in Lernreihenfolge; Unbekanntes nur als Platzhalter.
	for id in Notes.ids():
		if GameState.note_seen(id):
			box.add_child(NoteCard.new(id))
	if seen < Notes.ids().size():
		box.add_child(NoteCard.new("", true))

	var back := UiKit.button("Zurück", Vector2(240, 96), 24)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -120
	back.offset_right = 120
	back.offset_top = -152
	back.offset_bottom = -56
	back.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	add_child(back)
