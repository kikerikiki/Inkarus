class_name PlaytestPanel
extends Control

## Lauf Playtest: Das Notizfeld auf dem Papier-Look (nur Debug-Build). Es öffnet
## aus dem Pausenmenü, hält den Zug-Stand fest, wie er beim Antippen war, und
## schreibt auf „Speichern“ einen Eintrag an `playtest_notizen.txt`. „Teilen“
## gibt die Datei an den System-Teilen-Dialog (Android) oder zeigt den Ordner.
##
## Es füllt den ganzen Bildschirm und fängt jede Eingabe ab (nichts geht ans Spiel).
## Die Karte liegt im sicheren Bereich und über der Handy-Tastatur: Ist sie
## offen, schrumpft der nutzbare Bereich, die Karte wird kompakt und rückt hoch.

signal closed

## Nur für Tests: Höhe der Tastatur in Bühnen-Einheiten (-1 = die echte).
static var keyboard_sim := -1.0

const CARD_WIDTH := 660.0

var snap: Dictionary = {}
var edit: LineEdit
var status: Label
var info: Label
var save_btn: Button
var share_btn: Button
var cancel_btn: Button
var card: UiKit.PaperCard
var _head: Label
var _saved_now := false    # Der jetzige Text steht schon in der Datei
var _saved_any := false

func _ready() -> void:
	name = "PlaytestPanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.08, 0.07, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	card = UiKit.PaperCard.new("dialog", CARD_WIDTH)
	card.name = "NoteCard"
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)

	_head = _label("Notiz", 40, 1.0)
	_head.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	box.add_child(_head)
	info = _label(_summary(), 22, 0.7)
	info.name = "Info"
	box.add_child(info)

	edit = LineEdit.new()
	edit.name = "Text"
	edit.placeholder_text = "Was ist aufgefallen? (darf leer bleiben)"
	edit.max_length = PlaytestNotes.MAX_TEXT
	edit.clear_button_enabled = true
	edit.custom_minimum_size = Vector2(0, 76)
	edit.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	edit.add_theme_font_size_override("font_size", 26)
	edit.add_theme_color_override("font_color", UiKit.COLOR_INK)
	edit.add_theme_color_override("font_placeholder_color", Color(UiKit.COLOR_INK, 0.45))
	edit.add_theme_color_override("caret_color", UiKit.COLOR_INK)
	var field := StyleBoxFlat.new()
	field.bg_color = Color(1, 1, 1, 0.55)
	field.set_border_width_all(2)
	field.border_color = Color(UiKit.COLOR_INK, 0.7)
	field.set_corner_radius_all(14)
	field.content_margin_left = 16
	field.content_margin_right = 16
	edit.add_theme_stylebox_override("normal", field)
	edit.add_theme_stylebox_override("focus", field)
	edit.text_changed.connect(func(_t: String) -> void: _saved_now = false)
	edit.text_submitted.connect(func(_t: String) -> void: edit.release_focus())
	# Auf dem Handy öffnet die Tastatur ausdrücklich, sobald das Feld den Fokus hat
	# (nicht jedes System tut es von selbst) und geht mit dem Fokus wieder weg.
	edit.focus_entered.connect(_show_keyboard)
	edit.focus_exited.connect(func() -> void:
		if OS.has_feature("mobile"):
			DisplayServer.virtual_keyboard_hide())
	box.add_child(edit)

	status = _label("", 22, 0.85)
	status.name = "Status"
	status.visible = false
	box.add_child(status)

	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	save_btn = _button("Speichern", true)
	save_btn.pressed.connect(save)
	share_btn = _button("Teilen", false)
	share_btn.pressed.connect(share)
	cancel_btn = _button("Abbrechen", false)
	cancel_btn.pressed.connect(close)
	for b in [save_btn, share_btn, cancel_btn]:
		row.add_child(b)
	_layout()

## Nicht an `has_feature(FEATURE_VIRTUAL_KEYBOARD)` gebunden: Der Emulator meldet
## eine Hardware-Tastatur und damit „keine“ virtuelle.
func _show_keyboard() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.virtual_keyboard_show(edit.text, edit.get_global_rect(),
			DisplayServer.KEYBOARD_TYPE_DEFAULT, PlaytestNotes.MAX_TEXT)

func _label(text: String, size_px: int, alpha: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, alpha))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(300, 0)
	return l

func _button(text: String, filled: bool) -> Button:
	var b := UiKit.button(text, Vector2(172, 88), 26, filled)
	b.name = text
	return b

## Kurzfassung dessen, was der Eintrag festhält.
func _summary() -> String:
	if snap.is_empty():
		return ""
	var life := "tot" if bool(snap["dead"]) else "lebend"
	return "%s, Raum %d von %d\n%s, Tinte %d von %d, %s" % [snap["room"],
		snap["room_no"], snap["room_count"], PlaytestNotes.moves_noun(int(snap["count"])),
		int(snap["spent"]), int(snap["budget"]), life]

## Vor dem Einhängen aufrufen: der Zug-Stand zum Zeitpunkt des Antippens.
func setup(p_snap: Dictionary) -> void:
	snap = p_snap

# ---------------------------------------------------------------- Layout

## Höhe der Tastatur in Bühnen-Einheiten (0 = keine).
func keyboard_height() -> float:
	if keyboard_sim >= 0.0:
		return keyboard_sim
	if not OS.has_feature("mobile"):
		return 0.0
	var px := DisplayServer.virtual_keyboard_get_height()
	if px <= 0:
		return 0.0
	var view := SafeArea.view_of(self)
	return float(px) * view.x / maxf(float(DisplayServer.window_get_size().x), 1.0)

## Der Bereich, in dem die Karte liegen darf: sicherer Bereich ohne Tastatur.
func usable_area() -> Rect2:
	var view := SafeArea.view_of(self)
	var area := SafeArea.rect(view)
	var kb := keyboard_height()
	if kb > 0.0:
		area.size.y = minf(area.end.y, view.y - kb) - area.position.y
	return area

func _layout() -> void:
	var kb := keyboard_height()
	# Mit Tastatur wird es eng: die Kurzfassung und der Rest werden kleiner.
	var compact := kb > 0.0
	info.visible = not compact and info.text != ""
	var area := usable_area()
	card.size = card.get_combined_minimum_size()
	var x := area.position.x + (area.size.x - card.size.x) * 0.5
	var y := area.position.y + maxf(8.0, (area.size.y - card.size.y) * 0.5)
	card.position = Vector2(x, y)

func _process(_delta: float) -> void:
	_layout()

## Rechteck der Karte auf der Bühne (Tests).
func card_rect() -> Rect2:
	return Rect2(card.position, card.size)

# ---------------------------------------------------------------- Aktionen

func _say(text: String) -> void:
	status.text = text
	status.visible = text != ""

## Schreibt den Eintrag. Rückgabe: ob er in der Datei steht. Schlägt es fehl,
## bleibt der Text im Feld, die Meldung steht sichtbar da, und der Eintrag liegt
## in der Zwischenablage.
func save() -> bool:
	var entry := PlaytestNotes.format_entry(snap, edit.text, GameState.test_active())
	var err := PlaytestNotes.append_entry(entry)
	print("[playtest] Speichern: ", "ok" if err == "" else err)
	if err != "":
		DisplayServer.clipboard_set(entry)
		_say("Nicht gespeichert: %s. Text bleibt im Feld, Eintrag liegt in der Zwischenablage." % err)
		return false
	_saved_now = true
	_saved_any = true
	_say("Gespeichert (Eintrag %d in %s)." % [PlaytestNotes.entry_count(), PlaytestNotes.FILE_NAME])
	edit.clear()
	_saved_now = false
	cancel_btn.text = "Schließen"
	return true

func share() -> void:
	if edit.text.strip_edges() != "" and not _saved_now:
		if not save():
			return
	var r := PlaytestNotes.share()
	print("[playtest] Teilen: ", r)
	var how := str(r["how"])
	if not bool(r["ok"]):
		_say("Teilen ging nicht: %s" % r["error"])
		return
	var lead := ""
	if _saved_any:
		lead = "Gespeichert. "
	match how:
		"android_file": _say(lead + "Teilen-Dialog offen, die Datei hängt dran.")
		"android_text": _say(lead + "Datei-Link ging nicht, der Inhalt geht als Text raus.")
		"folder": _say(lead + "Ordner mit %s geöffnet." % PlaytestNotes.FILE_NAME)
		_: _say(lead + "Inhalt liegt in der Zwischenablage.")

func close() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.virtual_keyboard_hide()
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
