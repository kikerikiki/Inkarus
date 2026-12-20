class_name LicenseSheet
extends Control

## Lauf N14, A6: Textblatt „Lizenzen“ (aus den Einstellungen). Schlichtes Papier, der Lizenztext
## der Schrift (SIL Open Font License) zum Scrollen, unten „Zurück“. Der Text ist die Datei, wie
## geliefert (nicht übersetzt). Reine Darstellung.

signal closed

const FILES := ["res://fonts/OFL_Caveat_Brush.txt"]
const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)

var title_label: Label
var scroll: ScrollContainer
var body: Label
var back_btn: Button

static func read_text() -> String:
	var parts := PackedStringArray()
	for f: String in FILES:
		if FileAccess.file_exists(f):
			parts.append(FileAccess.get_file_as_string(f).replace("\r\n", "\n").strip_edges())
	return "\n\n".join(parts)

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
	body = Label.new()
	body.name = "Text"
	body.text = read_text()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 22)
	body.add_theme_color_override("font_color", COLOR_INK)
	scroll.add_child(body)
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
