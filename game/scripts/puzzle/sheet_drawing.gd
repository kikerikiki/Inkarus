class_name SheetDrawing
extends RefCounted

## Lauf N3 (Strang B, Teil 3): In allen Räumen von Level N (Welt 1) liegt die Zeichnung der
## Heftseite N auf dem großen Blatt des Raum-Hintergrunds, so als wäre der Raum auf diese Heftseite
## gemalt. Die Datei ist nur die Zeichnung (Farbe + Alpha, 860 x 1100, ohne Papier und Linien).
##
## Lage: Die Seite (im Bild Mitte (430, 540), halbe Breite 330, halbe Höhe 440) wird gleichmäßig so
## skaliert, dass ihre Breite die Breite des großen Blatts im Hintergrundbild füllt (`SHEET`), und
## auf die Mitte des Blatts gelegt. Das Blatt ist 929 x 1662 (Seitenverhältnis 0,56), die Seite 0,75:
## nach Höhe passend würde die Zeichnung an den Seiten über das Blatt hinaus beschnitten (Seite 8
## reicht fast bis zum Seitenrand), darum gilt die Breite; oben und unten bleibt Blatt frei.
## Die Ebene liegt fest am Bildschirm wie der Hintergrund (keine Parallaxe, wie `back`).
##
## Deckkraft: auf dem Blatt außerhalb des Raums `ALPHA_OUT` (80 %), auf den Feldern des Raums
## `ALPHA_FIELD` (35 %), damit man das Rätsel gut liest.
##
## Ebenenreihenfolge: `LevelBackdrop` baut die Zeichnung als Ebene `drawing` gleich über dem Grund
## (`back`) und unter der halben Zeichnung. Der Hintergrund liegt als Ebene -1 unter der ganzen
## Welt, also unter Wänden, Schraffur, Objekten, Echos und Inky; die leeren Felder von Welt 1 haben
## keinen eigenen Boden, die Zeichnung liegt also über dem Boden (Maske: 35 % im Feld).
## Einzige Ausnahme ist das Bonuslevel (13): Sein Feld ist ein deckendes, gerissenes Blatt
## (`RoomView.TornSheet`). Dort liegt zusätzlich eine `Inline` im Raum, gleich über dem Blatt und
## unter der Wand, mit 35 % und nur im Feld.
##
## Sprache: `lang` ("de"/"en") wählt die Zeichnung von Seite 6 und 12 (Handschrift). Leer (Standard) heißt: die
## aktuelle Sprache des Spiels (`Lang.current()`); Tests können sie festsetzen.

## Größe des Hintergrundbilds, in dem `SHEET` gemessen ist (w1_raum_hintergrund.png, w1_raum_abschluss.webp).
const BG_SIZE := Vector2(1080, 1920)
## Das große Blatt im Hintergrundbild (links 75 bis 95, rechts 1003 bis 1025, oben 108, unten 1770).
const SHEET := Rect2(85, 108, 929, 1662)
const PAGE_CENTER := Vector2(430, 540)
const PAGE_HALF := Vector2(330, 440)
const ALPHA_OUT := 0.8
const ALPHA_FIELD := 0.35
const FEATHER := 6.0

static var lang := ""

const CLIP_SHADER := "
shader_type canvas_item;
uniform vec4 field = vec4(0.0);   // Mitte, halbe Größe (Bildschirm)
uniform float feather = 6.0;
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec2 d = abs(at - field.xy) - field.zw;
	float outside = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
	COLOR.a *= 1.0 - smoothstep(0.0, feather, outside);
}
"

## Hat dieses Level die Zeichnung im Raum? Welt 1, Level 1 bis 13.
static func applies_to(level_id: String) -> bool:
	return MapPages.applies_to(level_id)

static func texture(level_id: String) -> Texture2D:
	var path := MapPages.page_drawing_path(level_id, lang if lang != "" else Lang.current())
	if path == "":
		return null
	if not ResourceLoader.exists(path):
		# Lauf N11: auf dem Geraet stand hier bisher nichts im Log, wenn die Zeichnung fehlte.
		push_warning("Heftseiten-Zeichnung fehlt: " + path)
		return null
	return load(path) as Texture2D

## Pixel auf dem Schirm je Pixel der Zeichnung, für ein Hintergrundbild, das `cover` (oder
## `cover_top`) auf `view` liegt. Maßstab des Hintergrunds mal Blattbreite durch Seitenbreite.
static func bg_scale(view: Vector2) -> float:
	return maxf(view.x / BG_SIZE.x, view.y / BG_SIZE.y)

## Rechteck der ganzen Zeichnungsdatei (860 x 1100) auf dem Schirm. `fit`: Einpassung des Hintergrunds
## ("cover" mittig, "cover_top" oben bündig).
static func screen_rect(view: Vector2, fit: String, tex_size: Vector2 = Vector2(860, 1100)) -> Rect2:
	var k := bg_scale(view)
	var origin := Vector2((view.x - BG_SIZE.x * k) * 0.5, (view.y - BG_SIZE.y * k) * 0.5)
	if fit == "cover_top":
		origin.y = 0.0
	var s := SHEET.size.x / (PAGE_HALF.x * 2.0)       # Seitenpunkt -> Hintergrundbildpunkt
	var top_left := origin + (SHEET.get_center() - PAGE_CENTER * s) * k
	return Rect2(top_left, tex_size * s * k)

## Lauf N7 R: Lage der Zeichnung auf dem neuen Hintergrund (liniertes Blatt, 1080 x 2400, cover). Die Seite
## (Mitte `PAGE_CENTER`, halbe Breite `PAGE_HALF.x`) füllt `N7_PAGE_WIDTH` der Schirmbreite und liegt
## mittig auf dem Schirm; die Zeichnung bleibt scharf (kein Weichzeichnen), 80 % (`ALPHA_OUT`).
const N7_PAGE_WIDTH := 0.92

static func n7_rect(view: Vector2, tex_size: Vector2 = Vector2(860, 1100)) -> Rect2:
	var s := view.x * N7_PAGE_WIDTH / (PAGE_HALF.x * 2.0)
	var top_left := view * 0.5 - PAGE_CENTER * s
	return Rect2(top_left, tex_size * s)

## Das große Blatt des Hintergrunds auf dem Schirm.
static func sheet_on_screen(view: Vector2, fit: String) -> Rect2:
	var k := bg_scale(view)
	var origin := Vector2((view.x - BG_SIZE.x * k) * 0.5, (view.y - BG_SIZE.y * k) * 0.5)
	if fit == "cover_top":
		origin.y = 0.0
	return Rect2(origin + SHEET.position * k, SHEET.size * k)

## Im Bonuslevel: die Zeichnung auf dem deckenden Blatt des Raums, 35 %, nur im Feld des Blatts.
## `parent` ist der Raum (Node2D); `rect` das Blatt in dessen Koordinaten.
static func add_inline(parent: Node2D, level_id: String, rect: Rect2) -> Inline:
	var tex := texture(level_id)
	if tex == null:
		return null
	var n := Inline.new()
	n.name = "SheetDrawing"
	n.tex = tex
	n.level_id = level_id
	n.field_local = rect
	parent.add_child(n)
	return n

class Inline:
	extends Node2D
	var tex: Texture2D
	var level_id := ""
	var field_local := Rect2()
	var _mat: ShaderMaterial
	var _view := Vector2.ZERO

	func _ready() -> void:
		var sh := Shader.new()
		sh.code = SheetDrawing.CLIP_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("feather", SheetDrawing.FEATHER)
		material = _mat
		modulate.a = SheetDrawing.ALPHA_FIELD

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED and level_id != "":
			var t := SheetDrawing.texture(level_id)   # Sprache gewechselt: Seite 6 und 12 anders
			if t != null and t != tex:
				tex = t
				queue_redraw()

	func _process(_delta: float) -> void:
		var room := get_parent() as Node2D
		if room == null:
			return
		# Fest am Bildschirm (wie der Hintergrund), nicht mit der Kamera des Raums.
		global_transform = Transform2D.IDENTITY
		var gt := room.get_global_transform()
		var c := gt * field_local.get_center()
		var half := field_local.size * 0.5 * gt.get_scale()
		_mat.set_shader_parameter("field", Vector4(c.x, c.y, half.x, half.y))
		var view := get_viewport_rect().size
		if view != _view:
			_view = view
			queue_redraw()

	func _draw() -> void:
		var view := get_viewport_rect().size
		_view = view
		draw_texture_rect(tex, SheetDrawing.screen_rect(view, _fit()), false)

	## Einpassung des Hintergrunds dieses Levels (Abschluss: oben bündig; das Bonuslevel hat den normalen).
	func _fit() -> String:
		return "cover"
