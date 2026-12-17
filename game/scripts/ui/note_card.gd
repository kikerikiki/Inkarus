class_name NoteCard
extends Control

## Eine Erklärkarte: Papierzettel mit Zeichnung, Name und einem Satz (Texte:
## res://data/notes.json, Zeichnungen: textures/notes/<id>.png). Zwei Formen:
## hoch (Zeichnung über dem Text, im Raum) und breit (kleine Zeichnung neben
## dem Titel, Notizen-Bildschirm). Nur Darstellung; frisst keine Eingaben.
## Eine Karte ohne Zeichnung zeigt ihr gezeichnetes Symbol.
## Lauf N9, K: Fläche `#fcf6e6`, Rand und Schrift in `ui_tinte` einer Welt (wie Levelkarte und
## Knöpfe, N7Stil). Im Raum gilt die Welt der Raumoptik (`world`, vom HUD gesetzt), im Notizen-
## Bildschirm (`world` = 0) die Heimatwelt der Karte (N7Stil.karten_welt).

const LIST_WIDTH := 600.0
const TALL_WIDTH := 300.0
const TALL_SMALL := 228.0      # drei Karten nebeneinander
const ART_DIR := "res://textures/notes/%s.png"
const ART_RATIO := 300.0 / 480.0
const DANGER := Color(0.72, 0.15, 0.12)

var note_id := ""
## Lauf N9, K: Welt, deren `ui_tinte` Rand und Schrift tragen; 0 = Heimatwelt der Karte.
var world := 0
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

## Welt (1 bis 5), deren Stil der Zettel trägt.
func tinte_welt() -> int:
	return world if world > 0 else N7Stil.karten_welt(note_id)

func tinte() -> Color:
	return N7Stil.ui_tinte(tinte_welt())

func _ready() -> void:
	var font := load(UiKit.BUTTON_FONT) as Font
	var title_text := "???" if unknown else Notes.title(note_id)
	var body_text := Lang.t("NOTE_UNKNOWN") if unknown else Notes.text(note_id)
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
	l.add_theme_color_override("font_color", Color(tinte(), alpha))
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
	# Dieselbe Fläche wie vorher (4, 2 bis Größe - 8): Größe und Lage der Karte bleiben.
	draw_style_box(N7Stil.zettel_style(tinte_welt(), 0.6 if unknown else 1.0),
		Rect2(Vector2(4, 2), size - Vector2(8, 8)))
	if unknown:
		return
	if _art != null:
		draw_texture_rect(_art, _art_rect, false)
		draw_rect(_art_rect, Color(tinte(), 0.85), false, N7Stil.zettel_bildrahmen())
	else:
		Notes.draw_symbol(self, note_id, _art_rect.get_center(), 56.0,
			tinte(), UiKit.COLOR_ACCENT, DANGER)

## Lauf N9, K: der Klebestreifen oben auf dem Zettel. Ein Streifen in `ui_tinte` der Welt (Füllung
## und etwas dunklere Kante, die Enden leicht eingerissen), statt des gelblichen Bildes. Ein
## Control wie das TextureRect davor: gleiche Größe und Lage, frisst keine Eingaben.
class Tape:
	extends Control

	var world := 1
	var seed_n := 0

	func _init(p_world: int = 1, p_seed: int = 0) -> void:
		world = p_world
		seed_n = p_seed
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Umriss: oben und unten gerade, links und rechts eine gezackte Reißkante.
	func outline() -> PackedVector2Array:
		var pts := PackedVector2Array()
		var teeth := 4
		var amp := size.y * 0.12
		for i in teeth + 1:
			var y := size.y * float(i) / float(teeth)
			var jag := amp * (1.0 if (i + seed_n) % 2 == 0 else -1.0)
			pts.append(Vector2(amp + jag, y))
		for i in range(teeth, -1, -1):
			var y := size.y * float(i) / float(teeth)
			var jag := amp * (1.0 if (i + seed_n + 1) % 2 == 0 else -1.0)
			pts.append(Vector2(size.x - amp - jag, y))
		return pts

	func _draw() -> void:
		var pts := outline()
		draw_colored_polygon(pts, N7Stil.zettel_streifen_fuellung(world))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, N7Stil.zettel_streifen_kante(world), 1.5, true)

