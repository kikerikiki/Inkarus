class_name SkinReveal
extends VBoxContainer

## Lauf S1, Strang 4 / Lauf S2, A2: „Neuer Skin: Asche“. Ein Block mit dem
## getragenen Inky, der zum neu freigeschalteten Skin wechselt (SkinChange), und
## dem Namen. Mehrere neue Skins laufen nacheinander.
##
## `claim(ids, false)` merkt alle vor der Vorführung als gezeigt und speichert sofort; angezogen wird erst auf
## „Wechseln“. Die Vorführung beginnt beim bisherigen Skin (`setup(ids, from)`). So geht nichts verloren, egal
## wie der Spieler den Bildschirm verlässt (Zurück, App schließen): Der Skin ist frei und in der Auswahl.
##
## Zwei Orte:
##   Siegbildschirm   LevelHud.show_level_end ruft `claim` beim Aufbau und hängt den
##                    Block unter die Sterne (`pending_for_win`).
##   Weltkarte        `show_pending(parent, sequence)` als eigene Karte, direkt nach der
##                    Bildfolge am Ende von Welt 3 (der Frosch) und Welt 4 (Erstes Licht).
## Ein Tipp irgendwo überspringt den laufenden Wechsel (und blättert zum nächsten).
##
## Lauf N14, B3 / N15, A9: An beiden Orten (`ask`) trägt `claim` nichts von selbst: Ist ein Skin gezeichnet,
## fragen „Wechseln“ (sofort anlegen) und „Behalten“ (der bisherige bleibt) darunter, und erst danach (`finished`)
## erscheinen die Knöpfe des Siegbildschirms bzw. „Weiter“ der Karte. Mehrere neue Skins: die Frage für jeden
## nacheinander. Verlässt der Spieler den Bildschirm vorher (App zu), gilt „Behalten“; der Skin ist gezeigt und in der Skin-Auswahl frei.

signal finished
## Ein Wechsel ist zu Ende (auch übersprungen): der Skin, der jetzt zu sehen ist.
signal worn(id: String)

## Höhe der Figur im Block (Pixel).
var hero_height := 130.0
var ids: Array[String] = []

var change: SkinChange
var name_label: Label
## Lauf N6: „Wähle ihn in der Skin-Auswahl.“ unter dem Namen, wenn der Skin nicht von selbst angezogen wird.
var pick_label: Label
var hero_box: Control
## Der Skin, bei dem die Vorführung beginnt (der bisher getragene).
var from_id := ""
## Lauf N14, B3: fragt nach jedem gezeichneten Skin „Wechseln“ / „Behalten“.
var ask := false
var choice_row: HBoxContainer
var switch_button: Button
var keep_button: Button
## id -> "switch" | "keep": die Antworten (für Tests)
var answers: Dictionary = {}
signal _answered
var _waiting := false
signal _tapped
var _started := false
## Breite, ab der „Neuer Skin: Name“ auf zwei Zeilen umbricht (Pixel der Bühne).
const NAME_WIDE := 400.0

## Skins, die ein Siegbildschirm zeigt: frei, noch nicht gezeigt, und nicht der
## Frosch vor seiner Bildfolge (die läuft NACH dem Siegbildschirm; dort zeigt
## `show_pending` ihn danach).
static func pending_for_win() -> Array[String]:
	var out: Array[String] = []
	for id: String in Skins.newly_unlocked():
		if not _waits_for_sequence(id):
			out.append(id)
	return out

## Hängt die Freischaltung des Skins an einer Bildfolge, die erst noch kommt?
static func _waits_for_sequence(id: String) -> bool:
	var d := GameState.skin_def(id)
	if not d.has("bildfolge"):
		return false
	var seq := str(d["bildfolge"])
	return not Story.seen(seq) and not Story.frames(seq).is_empty()

## Trägt die Skins `list` sofort: alle gelten als gezeigt, der letzte (der sich anlegen lässt) ist angezogen,
## alles gespeichert. Gibt den bisher getragenen Skin zurück (Anfang der Vorführung).
## Lauf N14: `wear` = false (Siegbildschirm): nichts wird angezogen, die Wahl trifft der Spieler (Wechseln / Behalten).
static func claim(list: Array[String], wear_now := true) -> String:
	var before := Skins.current_id()
	for id: String in list:
		GameState.mark_skin_shown(id)
	if not wear_now:
		return before
	# Lauf N6: Neun Leben (`anlegen: false`) wird gezeigt, aber nicht angezogen: Man wählt ihn selbst.
	var wear := ""
	for id: String in list:
		if Skins.wear_on_unlock(id):
			wear = id
	if wear != "":
		Skins.select(wear)
	return before

func setup(skin_ids: Array[String], from := "") -> void:
	ids = skin_ids
	from_id = from

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_CENTER
	hero_box = Control.new()
	hero_box.name = "Hero"
	hero_box.clip_contents = false    # Wolke und Rauch ragen über die Figur hinaus
	hero_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change = SkinChange.new()
	change.height = hero_height
	hero_box.custom_minimum_size = Vector2(0.0, change.box_height())
	hero_box.add_child(change)
	hero_box.resized.connect(_place)
	add_child(hero_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	name_label = Label.new()
	name_label.name = "Name"
	name_label.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	name_label.add_theme_font_size_override("font_size", 28)
	name_label.add_theme_color_override("font_color", UiKit.COLOR_INK)
	name_label.text = " "
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	pick_label = Label.new()
	pick_label.name = "Wahl"
	pick_label.add_theme_font_size_override("font_size", 22)
	pick_label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.75))
	pick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_label.visible = false
	add_child(pick_label)
	choice_row = HBoxContainer.new()
	choice_row.name = "Wahl_Knoepfe"
	choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_row.add_theme_constant_override("separation", 26)
	choice_row.visible = false
	add_child(choice_row)
	switch_button = UiKit.button("SKIN_SWITCH", Vector2(250, 84), 34, true)
	switch_button.name = "Switch"
	choice_row.add_child(switch_button)
	keep_button = UiKit.button("SKIN_KEEP", Vector2(250, 84), 34, false)
	keep_button.name = "Keep"
	choice_row.add_child(keep_button)
	_place()
	change.hold(from_id if from_id != "" else Skins.current_id())

func _place() -> void:
	change.position = Vector2(hero_box.size.x * 0.5, hero_box.size.y - SkinChange.RESERVE_DOWN * hero_height)

## Beginnt nach `delay` Sekunden und zeigt alle Skins nacheinander. Endet mit
## `finished` nach dem letzten Wechsel.
func run(delay := 0.0) -> void:
	if _started:
		return
	_started = true
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	for i in ids.size():
		if not is_inside_tree():
			return
		var id := ids[i]
		name_label.text = name_text(id)
		pick_label.visible = not ask and not Skins.wear_on_unlock(id)
		pick_label.text = Lang.t("SKIN_PICK_HINT") if pick_label.visible else " "
		await change.change_to(id)
		if not is_inside_tree():
			return
		if ask:
			await _ask(id)
			if not is_inside_tree():
				return
		else:
			worn.emit(id)
		if i < ids.size() - 1:
			await _pause(1.6)
	finished.emit()

## Lauf N14, B3: Wechseln oder Behalten für den gerade gezeichneten Skin `id`; kehrt nach der Antwort zurück.
func _ask(id: String) -> void:
	choice_row.visible = true
	var on_switch := func() -> void:
		if not Skins.select(id):
			return
		answers[id] = "switch"
		_answered.emit()
	var on_keep := func() -> void:
		answers[id] = "keep"
		_answered.emit()
	switch_button.pressed.connect(on_switch, CONNECT_ONE_SHOT)
	keep_button.pressed.connect(on_keep, CONNECT_ONE_SHOT)
	await _answered
	if switch_button.pressed.is_connected(on_switch):
		switch_button.pressed.disconnect(on_switch)
	if keep_button.pressed.is_connected(on_keep):
		keep_button.pressed.disconnect(on_keep)
	if not is_inside_tree():
		return
	choice_row.visible = false
	if answers.get(id, "") == "switch":
		worn.emit(id)

## „Neuer Skin: Name“. Ein langer Name (Gefaltete Hoffnung, Lauf T7) bricht auf
## zwei Zeilen um, die Schrift bleibt gleich groß.
func name_text(id: String) -> String:
	var full := Lang.t("SKIN_NEW") % Skins.display_name(id)
	var font := name_label.get_theme_font("font")
	var fs := name_label.get_theme_font_size("font_size")
	if font != null and font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > NAME_WIDE:
		return Lang.t("SKIN_NEW_WRAPPED") % Skins.display_name(id)
	return full

## Wartet `sec` Sekunden oder auf einen Tipp.
func _pause(sec: float) -> void:
	_waiting = true
	var timer := get_tree().create_timer(sec)
	timer.timeout.connect(func() -> void: _tapped.emit())
	await _tapped
	_waiting = false

func _input(event: InputEvent) -> void:
	var press := false
	if event is InputEventScreenTouch:
		press = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		press = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if not press:
		return
	if change != null and change.is_running():
		change.skip()
	elif _waiting:
		_tapped.emit()

# ---------------------------------------------------------------- Karte

## Zeigt die noch nicht gezeigten freien Skins, die an einer Bildfolge hängen
## (Weltkarte, nach der Bildfolge `sequence` am Ende von Welt 3: der Frosch, Welt 4: Erstes Licht, Lauf N5), als eigene Karte über `parent`. Lauf N15, A9: Dieselbe Frage wie am Levelende
## („Wechseln“ / „Behalten“); erst danach erscheint „Weiter“, und darauf wartet die Funktion. Ohne solche Skins
## kehrt sie sofort zurück. Die Skins gelten schon beim Öffnen als gezeigt (nichts geht verloren, wenn die App
## bei der Frage geschlossen wird), angezogen wird erst auf „Wechseln“.
static func show_pending(parent: Node, sequence: String) -> void:
	var list: Array[String] = []
	for id: String in Skins.newly_unlocked():
		if str(GameState.skin_def(id).get("bildfolge", "")) == sequence:
			list.append(id)
	if list.is_empty():
		return
	# Sofort merken: schließt der Spieler die App bei der Frage, gilt „Behalten“.
	var from := claim(list, false)
	var layer := Overlay.new()
	layer.name = "SkinReveal"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 60
	parent.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.06, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	SafeArea.watch(center, func() -> void:
		SafeArea.fit([center], SafeArea.insets(SafeArea.view_of(center))))
	var panel := UiKit.PaperCard.new("levelende", 630.0)
	panel.name = "Card"
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var reveal := SkinReveal.new()
	reveal.hero_height = 190.0
	reveal.ask = true
	reveal.setup(list, from)
	box.add_child(reveal)
	var next := UiKit.button("BTN_CONTINUE", Vector2(290, 92), 36, true)
	next.name = "Continue"
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.pressed.connect(func() -> void:
		layer.closed.emit()
		layer.queue_free())
	box.add_child(next)
	next.visible = false   # Lauf N15, A9: erst nach der Antwort, wie am Siegbildschirm
	reveal.finished.connect(func() -> void: next.visible = true)
	reveal.run(0.5)
	await layer.closed

class Overlay:
	extends Control
	signal closed
