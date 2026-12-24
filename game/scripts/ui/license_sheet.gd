class_name LicenseSheet
extends Control

## Lauf N14, A6 / N15, A10: Textblatt „Lizenzen“ (aus den Einstellungen). Schlichtes Papier, die Lizenztexte
## zum Scrollen, unten „Zurück“. Reihenfolge: Godot, Caveat Brush, Reenie Beanie (die Dateien, wie geliefert,
## nicht übersetzt), dann die mit Godot gebauten Bibliotheken, wie die Engine sie liefert
## (`Engine.get_copyright_info`, `Engine.get_license_info`). Der Text ist sehr lang: Er steht in Stücken
## (ein Label je Stück), das erste Bild zeigt den Anfang, der Rest kommt in den nächsten Bildern. Reine Darstellung.

signal closed

## [Überschrift (Eigenname), Datei]
const FILES := [
	["Godot Engine", "res://fonts/Godot_LICENSE.txt"],
	["Caveat Brush", "res://fonts/OFL_Caveat_Brush.txt"],
	["Reenie Beanie", "res://fonts/OFL_Reenie_Beanie.txt"],
]
## Ungefähre Größe eines Stücks (Zeichen), Stücke beim Öffnen und Zeit je folgendem Bild.
const CHUNK := 1500
const FIRST_CHUNKS := 3
const BUDGET_USEC := 4000
const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)

var title_label: Label
var scroll: ScrollContainer
## Die Stücke untereinander (ein Label je Stück).
var body: VBoxContainer
var back_btn: Button
var _chunks := PackedStringArray()
var _added := 0

static var _text := ""

static func read_text() -> String:
	if _text != "":
		return _text
	var parts := PackedStringArray()
	for entry: Array in FILES:
		if FileAccess.file_exists(str(entry[1])):
			var t := FileAccess.get_file_as_string(str(entry[1])).replace("\r\n", "\n").strip_edges()
			parts.append("%s\n\n%s" % [entry[0], t])
	parts.append_array(_libraries())
	_text = "\n\n\n".join(parts)
	return _text

## Die Bibliotheken der Engine: je Bibliothek die Urheber und der Name der Lizenz, danach jeder Lizenztext einmal.
static func _libraries() -> PackedStringArray:
	var out := PackedStringArray()
	for info: Dictionary in Engine.get_copyright_info():
		var lines := PackedStringArray([str(info.get("name", ""))])
		for part: Dictionary in info.get("parts", []):
			for c: Variant in part.get("copyright", []):
				lines.append("© " + str(c))
			lines.append(str(part.get("license", "")))
		out.append("\n".join(lines))
	var licenses: Dictionary = Engine.get_license_info()
	for key: String in licenses:
		out.append("%s\n\n%s" % [key, str(licenses[key]).strip_edges()])
	return out

## Teilt an Leerzeilen (notfalls an Zeilenenden) in Stücke von etwa CHUNK Zeichen; zusammengesetzt mit
## Zeilenumbruch ergibt sich wieder der ganze Text.
static func split_text(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := PackedStringArray()
	var size := 0
	for line: String in text.split("\n"):
		cur.append(line)
		size += line.length() + 1
		if size >= CHUNK and (line.strip_edges() == "" or size >= CHUNK * 2):
			out.append("\n".join(cur))
			cur.clear()
			size = 0
	if not cur.is_empty():
		out.append("\n".join(cur))
	return out

## Steht schon der ganze Text?
func complete() -> bool:
	return _added >= _chunks.size()

func _add_chunk() -> void:
	var label := Label.new()
	label.text = _chunks[_added]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", COLOR_INK)
	body.add_child(label)
	_added += 1

func _process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	while not complete() and Time.get_ticks_usec() - t0 < BUDGET_USEC:
		_add_chunk()
	if complete():
		set_process(false)

func _ready() -> void:
	name = "LicenseSheet"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = COLOR_PAPER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 110.0
	col.offset_bottom = -50.0
	col.offset_left = 40.0
	col.offset_right = -40.0
	col.add_theme_constant_override("separation", 20)
	add_child(col)
	title_label = Label.new()
	title_label.name = "Titel"
	title_label.text = Lang.t("SET_LICENSES")
	title_label.add_theme_font_size_override("font_size", 40)
	title_label.add_theme_color_override("font_color", COLOR_INK)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title_label)
	scroll = ScrollContainer.new()
	scroll.name = "Blatt"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	body = VBoxContainer.new()
	body.name = "Text"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	scroll.add_child(body)
	_chunks = split_text(read_text())
	for i in mini(FIRST_CHUNKS, _chunks.size()):
		_add_chunk()
	back_btn = UiKit.button("BTN_BACK", Vector2(360, 84), 30, true)
	back_btn.name = "Zurueck"
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.pressed.connect(close)
	col.add_child(back_btn)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([col], SafeArea.push(SafeArea.view_of(self), Vector4(110, 50, 40, 40))))

func close() -> void:
	SoundBank.play("ui_tap")
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		close()
