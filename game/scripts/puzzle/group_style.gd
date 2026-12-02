class_name GroupStyle
extends RefCounted

## Farbe und Zeichen einer Schaltgruppe (Runde 6, Phase 5a; Farben neu mit dem
## Grafikpaket). Platte und ihre Tür/Falltür/Brücke tragen dieselbe Farbe UND
## dasselbe Zeichen, damit man sieht, was zusammengehört — auch ohne
## Farbsehen:
##   Gruppe 1 (P/D): Tintenblau (wie die Platte des Pakets), gefüllte Raute
##   Gruppe 2 (Q/F): Goldgelb, Ring
## Kein Rot und kein Orange: Rot heißt nur "tödlich". Blau gegen Gelb bleibt
## bei jeder Farbschwäche unterscheidbar. Reine Darstellung.

const COLORS := [Color(0.17, 0.36, 0.74), Color(0.93, 0.70, 0.10)]
const PAPER := Color(0.985, 0.97, 0.92)
const IRON := Color(0.24, 0.23, 0.27)
const SHADER := "res://shaders/group_tint.gdshader"

static var _mats: Dictionary = {}

static func group_of(ch: String) -> int:
	return 1 if ch == "Q" or ch == "F" else 0

static func color(group: int) -> Color:
	return COLORS[clampi(group, 0, COLORS.size() - 1)]

## Material, das einen Streifen in der Gruppenfarbe zeigt. `ref` = Helligkeit
## der zu färbenden Fläche im Streifen (Holz, blaue Leiste).
static func material(group: int, ref: float, wash: float = 0.0) -> ShaderMaterial:
	var key := "%d|%.3f|%.3f" % [group, ref, wash]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("tint", color(group))
		m.set_shader_parameter("ref_lum", ref)
		m.set_shader_parameter("wash", wash)
		_mats[key] = m
	return _mats[key]

## Das Gruppenzeichen: Raute (Gruppe 1) oder Ring (Gruppe 2), in `col` auf
## einem Rand in `rim` (Alpha 0 = kein Rand).
static func draw_mark(ci: CanvasItem, c: Vector2, r: float, group: int,
		col: Color, rim: Color = Color(0, 0, 0, 0)) -> void:
	if group == 0:
		if rim.a > 0.0:
			ci.draw_colored_polygon(_diamond(c, r + 2.5), rim)
		ci.draw_colored_polygon(_diamond(c, r), col)
	else:
		var w := maxf(2.0, r * 0.5)
		if rim.a > 0.0:
			ci.draw_arc(c, r * 0.8, 0.0, TAU, 20, rim, w + 4.0, true)
		ci.draw_arc(c, r * 0.8, 0.0, TAU, 20, col, w, true)

## Plakette: das Zeichen auf hellem Grund mit Tuscherand (Wand unter der
## Platte, Türblatt, Falltür).
static func draw_badge(ci: CanvasItem, c: Vector2, r: float, group: int, ink: Color) -> void:
	ci.draw_circle(c, r, PAPER)
	ci.draw_arc(c, r, 0.0, TAU, 22, Color(ink, 0.9), maxf(1.8, r * 0.18), true)
	draw_mark(ci, c, r * 0.6, group, color(group).darkened(0.25 if group == 1 else 0.0))

static func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, 0),
		c + Vector2(0, r), c + Vector2(-r * 0.85, 0)])
