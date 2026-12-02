class_name NoteCard
extends Control

## Eine Erklärkarte: Papierzettel mit Zeichnung, Name und einem Satz (Texte:
## res://data/notes.json, Zeichnungen: textures/notes/<id>.png). Zwei Formen:
## hoch (Zeichnung über dem Text, im Raum) und breit (kleine Zeichnung neben
## dem Titel, Notizen-Bildschirm). Nur Darstellung; frisst keine Eingaben.
## Eine Karte ohne Zeichnung zeigt ihr gezeichnetes Symbol.

const LIST_WIDTH := 600.0
const TALL_WIDTH := 300.0
const TALL_SMALL := 228.0      # drei Karten nebeneinander
const ART_DIR := "res://textures/notes/%s.png"
const ART_RATIO := 300.0 / 480.0
const DANGER := Color(0.72, 0.15, 0.12)

var note_id := ""
var unknown := false   # noch nicht gesehen (Notizen-Bildschirm)
var tall := false
var _width := LIST_WIDTH
var _art: Texture2D
var _art_rect := Rect2()

func _init(p_id: String = "", p_unknown: bool = false, p_tall: bool = false,
		width: float = 0.0) -> void:
	note_id = p_id
	unknown = p_unknown
	tall = p_tall
	_width = width if width > 0.0 else (TALL_WIDTH if tall else LIST_WIDTH)
	custom_minimum_size = Vector2(_width, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not unknown and ResourceLoader.exists(ART_DIR % note_id):
		_art = load(ART_DIR % note_id) as Texture2D

func has_art() -> bool:
	return _art != null

func _ready() -> void:
	var font := load(UiKit.BUTTON_FONT) as Font
	var title_text := "???" if unknown else Notes.title(note_id)
	var body_text := "Noch nicht entdeckt." if unknown else Notes.text(note_id)
	var x := 14.0
	var y := 10.0
	var w := _width - 28.0
	if tall:
		# Ohne Zeichnung: das Symbol in einem flacheren Feld.
		var aw := w if _art != null else 76.0
		_art_rect = Rect2((_width - aw) * 0.5, y, aw, w * ART_RATIO if _art != null else 76.0)
		y = _art_rect.end.y + 4.0
	else:
		_art_rect = Rect2(16, 14, 160, 100)
		x = 192.0
		y = 14.0
		w = _width - x - 22.0
	y += _label(title_text, font, 26 if not tall else 24, Rect2(x, y, w, 0),
		0.35 if unknown else 1.0)
	y += _label(body_text, null, 20, Rect2(x, y, w, 0), 0.3 if unknown else 0.85)
	# unter dem Text bleibt Platz für die Risskante
	custom_minimum_size = Vector2(_width, maxf(y + 22.0, 0.0 if tall else 134.0))

## Eine Zeile oder mehrere, so hoch wie der Text sie braucht. Rückgabe: Höhe.
func _label(text: String, font: Font, fs: int, at: Rect2, alpha: float) -> float:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_constant_override("line_spacing", 0)
	l.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, alpha))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if tall:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var h := l.get_theme_font("font").get_multiline_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, at.size.x, fs).y
	l.position = at.position
	l.size = Vector2(at.size.x, h)
	return h

func _draw() -> void:
	UiKit.paper_slip(self, Rect2(Vector2(4, 2), size - Vector2(8, 8)), 0.45,
		0.6 if unknown else 1.0)
	if unknown:
		return
	if _art != null:
		draw_texture_rect(_art, _art_rect, false)
	else:
		Notes.draw_symbol(self, note_id, _art_rect.get_center(), 56.0,
			UiKit.COLOR_INK, UiKit.COLOR_ACCENT, DANGER)
