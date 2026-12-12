class_name StorySequence
extends Control

## Eine Bildfolge der Geschichte: Bilder nacheinander, je eine optionale
## Textzeile, Tap geht weiter, „Überspringen“ beendet alles. Das Tempo
## bestimmt der Spieler. Läuft als Overlay über jeder Szene
## (`StorySequence.play`) oder als eigene Szene (`story_sequence.tscn` mit
## `pending` und `next_scene`).
##
## Seit Lauf T6 (B6): Folgen ohne Text, je ein Bild (900×1560) pro
## Bildschirm, die Zahl der Bilder steht in story.json (`bildfolgen`). Die
## Bilder kommen später (`textures/geschichte/<folge>/NN.png`). Fehlt eine
## Datei, steht dort ein leeres Blatt mit der Nummer, im Seitenverhältnis des
## Bildes. Hier wird kein Bild erfunden.

signal finished

static var pending := ""
static var next_scene := "res://scenes/ui/world_map.tscn"

var sequence := ""
var index := -1
var _frames: Array = []
var _picture: Control
var _caption: Label
var _counter: Label
var _busy := false

static func play(parent: Node, name: String) -> StorySequence:
	var seq := StorySequence.new()
	seq.sequence = name
	seq.z_index = 50
	parent.add_child(seq)
	return seq

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Music.hold_quiet(self)   # Bildfolgen: Musik der Welt, 6 dB leiser
	if sequence == "":
		sequence = pending
		pending = ""
		finished.connect(func() -> void: SceneFade.change_scene(next_scene))
	_frames = Story.frames(sequence)
	var bg := UiKit.menu_background()
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.gui_input.connect(_on_input)
	add_child(bg)

	_picture = Control.new()
	_picture.name = "Picture"
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.offset_top = 120
	_picture.offset_bottom = -190   # ohne Text (T6): das Bild reicht bis über „Überspringen“
	_picture.offset_left = 40
	_picture.offset_right = -40
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -350
	_caption.offset_bottom = -236
	_caption.offset_left = 50
	_caption.offset_right = -50
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.add_theme_color_override("font_color", UiKit.COLOR_INK)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)

	_counter = Label.new()
	_counter.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_counter.offset_top = 70
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter.add_theme_font_size_override("font_size", 20)
	_counter.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.6))
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_counter)

	var skip := UiKit.button("Überspringen", Vector2(260, 90), 26)
	skip.name = "Skip"
	skip.anchor_left = 0.5
	skip.anchor_right = 0.5
	skip.anchor_top = 1.0
	skip.anchor_bottom = 1.0
	skip.offset_left = -130
	skip.offset_right = 130
	skip.offset_top = -156
	skip.offset_bottom = -66
	skip.pressed.connect(_finish)
	add_child(skip)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([_picture, _caption, _counter, skip],
			SafeArea.push(SafeArea.view_of(self), Vector4(70, 66, 40, 40))))

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	advance()

func _on_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventScreenTouch:
		tap = not (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tap = not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if tap:
		advance()

## Nächstes Bild, mit weicher Blende. Nach dem letzten endet die Folge.
func advance() -> void:
	if _busy:
		return
	if index + 1 >= _frames.size():
		_finish()
		return
	index += 1
	_busy = true
	var frame: Dictionary = _frames[index]
	var tw := create_tween()
	if index > 0:
		tw.tween_property(_picture, "modulate:a", 0.0, 0.18)
		tw.parallel().tween_property(_caption, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void: _show(frame))
	tw.tween_property(_picture, "modulate:a", 1.0, 0.28)
	tw.parallel().tween_property(_caption, "modulate:a", 1.0, 0.28)
	tw.tween_callback(func() -> void: _busy = false)

func _show(frame: Dictionary) -> void:
	for child in _picture.get_children():
		child.queue_free()
	var path := str(frame.get("image", ""))
	if path != "" and ResourceLoader.exists(path):
		var rect := TextureRect.new()
		rect.texture = load(path)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.add_child(rect)
	else:
		var ph := Placeholder.new()
		ph.number = int(frame.get("number", index + 1))
		ph.set_anchors_preset(Control.PRESET_FULL_RECT)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.add_child(ph)
	_caption.text = str(frame.get("text", ""))
	_counter.text = "%d / %d" % [index + 1, _frames.size()]

func is_placeholder() -> bool:
	return _picture.get_child_count() > 0 and _picture.get_child(0) is Placeholder

func _finish() -> void:
	if is_queued_for_deletion():
		return
	Story.mark_seen(sequence)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())

## Platzhalter für ein Bild, das noch fehlt (Lauf T6, B6): ein leeres Blatt
## im Seitenverhältnis 900×1560, mittig, mit der Nummer des Bildes. Kein
## Motiv, keine Beschreibung.
class Placeholder:
	extends Control
	var number := 0
	func sheet_rect() -> Rect2:
		var ratio := Story.IMAGE_SIZE.x / Story.IMAGE_SIZE.y
		var h := size.y
		var w := h * ratio
		if w > size.x:
			w = size.x
			h = w / ratio
		return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))
	func _draw() -> void:
		var r := sheet_rect()
		draw_rect(r, Color(0.99, 0.985, 0.965))
		draw_rect(r, Color(UiKit.COLOR_INK, 0.35), false, 2.0)
		var font := ThemeDB.fallback_font
		var fs := int(clampf(r.size.x * 0.16, 28.0, 96.0))
		var text := str(number)
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(r.get_center().x - tw * 0.5, r.get_center().y + fs * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiKit.COLOR_INK, 0.45))
