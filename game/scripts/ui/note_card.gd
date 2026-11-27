class_name NoteCard
extends Control

## Eine Erklärkarte: kleiner Zettel im Papier-und-Tusche-Stil mit Symbol,
## Name und einem Satz (Texte: res://data/notes.json). Nur Darstellung; frisst
## keine Eingaben.

const CARD_SIZE := Vector2(600, 112)
const PAPER := Color(0.99, 0.975, 0.93)

var note_id := ""
var unknown := false   # noch nicht gesehen (Notizen-Bildschirm)

func _init(p_id: String = "", p_unknown: bool = false) -> void:
	note_id = p_id
	unknown = p_unknown
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var title := Label.new()
	title.text = "???" if unknown else Notes.title(note_id)
	title.position = Vector2(112, 14)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.35 if unknown else 1.0))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var body := Label.new()
	body.text = "Noch nicht entdeckt." if unknown else Notes.text(note_id)
	body.position = Vector2(112, 50)
	body.size = Vector2(CARD_SIZE.x - 132, 56)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.3 if unknown else 0.8))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)

func _draw() -> void:
	var ink := UiKit.COLOR_INK
	var rect := Rect2(Vector2(6, 4), CARD_SIZE - Vector2(12, 10))
	# Schatten, Papier, leicht wackelnder Tuscherand
	draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.12))
	draw_rect(rect, Color(PAPER, 0.6 if unknown else 1.0))
	var c := [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end,
		rect.position + Vector2(0, rect.size.y)]
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var mid := a.lerp(b, 0.5) + (b - a).orthogonal().normalized() \
			* WallPainter._hs(i, note_id.length(), 3) * 2.0
		draw_polyline(PackedVector2Array([a, mid, b]), Color(ink, 0.3 if unknown else 0.85), 2.4, true)
	# Klebestreifen oben
	draw_rect(Rect2(Vector2(CARD_SIZE.x * 0.5 - 38, -2), Vector2(76, 16)), Color(0.75, 0.80, 0.90, 0.75))
	if not unknown:
		Notes.draw_symbol(self, note_id, Vector2(60, CARD_SIZE.y * 0.5), 56.0,
			ink, UiKit.COLOR_ACCENT, Color(0.72, 0.15, 0.12))
