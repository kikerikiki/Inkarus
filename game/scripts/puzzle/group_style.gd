class_name GroupStyle
extends RefCounted

## Farbe und Zeichen einer Schaltgruppe (Runde 6, Phase 5a). Platte und ihre
## Tür/Falltür/Brücke tragen dieselbe Farbe UND dasselbe Zeichen, damit man
## sieht, was zusammengehört — auch ohne Farbsehen:
##   Gruppe 1 (P/D): Orange, gefüllte Raute
##   Gruppe 2 (Q/F): Blauviolett, Ring
## Orange gegen Blauviolett liegt auf der Gelb-Blau-Achse und bleibt bei
## Rot-Grün-Schwäche unterscheidbar. Reine Darstellung.

const COLORS := [Color(0.95, 0.47, 0.04), Color(0.40, 0.26, 0.86)]
const PAPER := Color(0.985, 0.97, 0.92)

static func group_of(ch: String) -> int:
	return 1 if ch == "Q" or ch == "F" else 0

static func color(group: int) -> Color:
	return COLORS[clampi(group, 0, COLORS.size() - 1)]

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

static func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, 0),
		c + Vector2(0, r), c + Vector2(-r * 0.85, 0)])
