class_name N12Fold
extends RefCounted

## Lauf N12, Strang W (C1, A2 in Welt 3): Falten. Ein Bild klappt an einem senkrechten Mittelknick zusammen:
## zwei Hälften, die sich zur Mitte hin schmal stellen. Die linke Hälfte ist die hellere, die rechte die
## dunklere Seite; die äußeren Kanten rücken leicht auf den Betrachter zu (etwas höher). Reine Darstellung,
## gezeichnet wird mit `draw_polygon` aus der Textur, ohne eigenes Bild.

const MAX_ANGLE := deg_to_rad(78.0)
const FOLD_TIME := 0.3
const LIGHT := 0.14
const DARK := 0.34
const LIFT := 0.10

## Breitenfaktor und Neigung bei Faltung `phi` 0 (flach) bis 1 (zugeklappt).
static func width_k(phi: float) -> float:
	return cos(clampf(phi, 0.0, 1.0) * MAX_ANGLE)

static func tilt(phi: float) -> float:
	return sin(clampf(phi, 0.0, 1.0) * MAX_ANGLE)

## Zeichnet `tex` (Ausschnitt `src` in Bildpunkten, ganze Textur bei Rect2()) in `rect` gefaltet um die
## senkrechte Mitte. `c`: Breitenfaktor (1 = flach), `s`: Neigung 0..1 für Helligkeit und Höhe der Außenkanten.
## `tint`: Grundfarbe. `tex` = null: einfarbige Fläche in `tint`.
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, c: float, s: float, tint := Color.WHITE,
		src := Rect2()) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + rect.size.y * 0.5
	var hw := rect.size.x * 0.5 * c
	var h := rect.size.y * 0.5
	var ho := h * (1.0 + LIFT * s)
	var u0 := 0.0
	var u1 := 1.0
	var v0 := 0.0
	var v1 := 1.0
	if tex != null:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var sr := src if src.size != Vector2.ZERO else Rect2(0, 0, tw, th)
		u0 = sr.position.x / tw
		u1 = sr.end.x / tw
		v0 = sr.position.y / th
		v1 = sr.end.y / th
	var um := (u0 + u1) * 0.5
	var light := Color(tint.r * (1.0 + LIGHT * s), tint.g * (1.0 + LIGHT * s), tint.b * (1.0 + LIGHT * s), tint.a)
	var dark := Color(tint.r * (1.0 - DARK * s), tint.g * (1.0 - DARK * s), tint.b * (1.0 - DARK * s), tint.a)
	var left := PackedVector2Array([Vector2(cx - hw, cy - ho), Vector2(cx, cy - h), Vector2(cx, cy + h),
		Vector2(cx - hw, cy + ho)])
	var right := PackedVector2Array([Vector2(cx, cy - h), Vector2(cx + hw, cy - ho), Vector2(cx + hw, cy + ho),
		Vector2(cx, cy + h)])
	if tex != null:
		ci.draw_polygon(left, PackedColorArray([light]),
			PackedVector2Array([Vector2(u0, v0), Vector2(um, v0), Vector2(um, v1), Vector2(u0, v1)]), tex)
		ci.draw_polygon(right, PackedColorArray([dark]),
			PackedVector2Array([Vector2(um, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(um, v1)]), tex)
	else:
		ci.draw_colored_polygon(left, light)
		ci.draw_colored_polygon(right, dark)
