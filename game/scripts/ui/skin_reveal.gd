class_name SkinReveal
extends VBoxContainer

## Lauf S1, Strang 4: „Neuer Skin: Asche“. Ein Block mit dem getragenen Inky,
## der zum neu freigeschalteten Skin wechselt (SkinChange), dem Namen und einem
## kleinen Knopf „Anziehen“. Mehrere neue Skins laufen nacheinander. Der
## getragene Skin bleibt, bis jemand „Anziehen“ drückt. Nach jedem Wechsel
## gilt der Skin als gezeigt (`GameState.mark_skin_shown`).
##
## Zwei Orte:
##   Siegbildschirm   LevelHud.show_level_end hängt den Block unter die Sterne
##                    (`pending_for_win`).
##   Weltkarte        `show_pending(parent, sequence)` als eigene Karte, zum Beispiel nach
##                    der Bildfolge am Ende von Welt 3 (der Frosch).
## Der Block hält nichts auf: Knöpfe darunter gelten sofort, ein Tipp
## irgendwo überspringt den laufenden Wechsel (und blättert zum nächsten).

signal finished

## Höhe der Figur im Block (Pixel).
var hero_height := 130.0
var ids: Array[String] = []

var change: SkinChange
var name_label: Label
var wear_button: Button
var hero_box: Control
var _shown := ""
var _waiting := false
signal _tapped
var _started := false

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

func setup(skin_ids: Array[String]) -> void:
	ids = skin_ids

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
	row.add_child(name_label)
	wear_button = UiKit.button("Anziehen", Vector2(176, 62), 24)
	wear_button.name = "Wear"
	wear_button.visible = false
	wear_button.pressed.connect(_wear)
	row.add_child(wear_button)
	_place()
	change.hold(Skins.current_id())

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
		_shown = id
		name_label.text = "Neuer Skin: %s" % str(Skins.get_skin(id)["name"])
		wear_button.visible = false
		await change.change_to(id)
		if not is_inside_tree():
			return
		GameState.mark_skin_shown(id)
		wear_button.visible = Skins.current_id() != id
		if i < ids.size() - 1:
			await _pause(1.6)
	finished.emit()

## Wartet `sec` Sekunden oder auf einen Tipp.
func _pause(sec: float) -> void:
	_waiting = true
	var timer := get_tree().create_timer(sec)
	timer.timeout.connect(func() -> void: _tapped.emit())
	await _tapped
	_waiting = false

func _wear() -> void:
	if _shown == "" or not Skins.select(_shown):
		return
	SoundBank.play("ui_tap")
	wear_button.visible = false
	name_label.text = "%s getragen" % str(Skins.get_skin(_shown)["name"])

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
		var pos: Vector2 = (event as InputEventMouse).position if event is InputEventMouse else (event as InputEventScreenTouch).position
		if not wear_button.visible or not wear_button.get_global_rect().has_point(pos):
			_tapped.emit()

# ---------------------------------------------------------------- Karte

## Zeigt die noch nicht gezeigten freien Skins, die an einer Bildfolge hängen
## (Weltkarte, nach der Bildfolge `sequence` am Ende von Welt 3: der Frosch), als eigene Karte über `parent` und wartet auf
## „Weiter“. Ohne solche Skins kehrt es sofort zurück. Mit „Weiter“ gelten sie
## als gezeigt.
static func show_pending(parent: Node, sequence: String) -> void:
	var list: Array[String] = []
	for id: String in Skins.newly_unlocked():
		if str(GameState.skin_def(id).get("bildfolge", "")) == sequence:
			list.append(id)
	if list.is_empty():
		return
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
	reveal.setup(list)
	box.add_child(reveal)
	var next := UiKit.button("Weiter", Vector2(290, 92), 36, true)
	next.name = "Continue"
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.pressed.connect(func() -> void:
		for id: String in list:
			GameState.mark_skin_shown(id)
		layer.closed.emit()
		layer.queue_free())
	box.add_child(next)
	reveal.run(0.5)
	await layer.closed

class Overlay:
	extends Control
	signal closed
