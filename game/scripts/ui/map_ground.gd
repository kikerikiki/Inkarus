class_name MapGround
extends Node2D

## Das Weltbild unter der Levelkarte. Es ist so hoch wie der Pfad (plus Überhang
## für den weichen Anschlag) und scrollt mit den Knoten. Nahtlos:
##   Ebene 1 läuft im Bild von unten nach oben und pendelt in der Mitte hin und
##     her (gespiegelt), trifft also immer auf dieselbe Bildzeile;
##   Ebene 2 steht überall aufrecht, ihr Mittelstück wiederholt sich: in Welt 2
##     mit Schnitt in den Lücken der Zeichenspalten, sonst weich überblendet.
## In Welt 3 liegt darauf das Blatt, so lang wie der Pfad.

const OVERHANG := 240.0
const SHEET_MARGIN := Vector2(22, 26)
const FADE := 0.07               # Überblendung, Anteil der Bildhöhe
## Bildzeilen (von 2792) ohne Zeichen: Anfang und mögliche Enden des Mittelstücks.
const CUTS := {2: [455.0, [1465.0, 1547.0, 1636.0, 2052.0, 2300.0]]}
const CUT_HEIGHT := 2792.0

var theme_res: WorldTheme
var world := 1
var extent := Vector2(720, 1280)    # Breite und Höhe des Karteninhalts
var middle_alpha := 1.0
var _sheet: Panel

func setup(p_world: int, p_theme: WorldTheme, p_extent: Vector2, p_middle_alpha: float) -> void:
	world = p_world
	theme_res = p_theme
	extent = p_extent
	middle_alpha = p_middle_alpha
	if theme_res.map_sheet:
		if _sheet != null:
			_sheet.queue_free()
		# Auf dunklem Holz sähe man Tinte nicht: Die Karte ist ein Blatt darauf.
		_sheet = UiKit.paper_sheet(Rect2(SHEET_MARGIN, extent - SHEET_MARGIN * 2.0), theme_res.field_sheet)
		add_child(_sheet)
	queue_redraw()

func _draw() -> void:
	var top := -OVERHANG
	var height := extent.y + OVERHANG * 2.0
	if theme_res.map_ground != null:
		_draw_tiled(theme_res.map_ground, top, height)
		return
	if theme_res.background != null:
		_draw_back(theme_res.background, top, height, theme_res.background_modulate)
	else:
		draw_rect(Rect2(0, top, extent.x, height), theme_res.background_modulate)
	if theme_res.layer_middle != null:
		_draw_middle(theme_res.layer_middle, top, height, Color(1, 1, 1, middle_alpha))

## Lauf W1 (Welt 1): ein senkrecht nahtlos kachelbares Bild in Schirmbreite, so oft
## wiederholt, wie die Karte lang ist. Ein einziger Zeichenbefehl: Die Textur
## wiederholt sich im Sampler (Quellfläche über das Bild hinaus), also kein Spalt
## an der Naht und keine Neuberechnung beim Scrollen.
func _draw_tiled(tex: Texture2D, top: float, height: float) -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var ts := tex.get_size()
	var unit := _unit(tex)
	draw_texture_rect_region(tex, Rect2(0, top, extent.x, height),
		Rect2(0, 0, ts.x, ts.y * height / unit), theme_res.background_modulate)

## Höhe des ganzen Bildes auf der Karte.
func _unit(tex: Texture2D) -> float:
	return extent.x * tex.get_size().y / tex.get_size().x

## Der Weg durch das Bild von unten (1) nach oben (0), so lang wie die Karte:
## eine Liste von Bildzeilen (0..1), an denen er umkehrt.
static func zigzag(total: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([1.0])
	var extra := maxf(0.0, total - 1.0)
	if extra > 0.001:
		var n := int(ceilf(extra / 0.8))
		var span := extra / (2.0 * float(n))
		var a := 0.5 - span * 0.5
		for i in n:
			out.append(a)
			out.append(a + span)
	out.append(maxf(0.0, 1.0 - total) if extra <= 0.001 else 0.0)
	return out

## Lauf N5 (Brand, Welt 2): Welche Bildzeile (0..1) des Weltbilds liegt in der Höhe `y`
## (ab dem oberen Rand der Fläche) bei Gesamthöhe `total` Bildhöhen? Rechnet genau wie
## `_draw_back` (gespiegelt gestapelt).
static func back_v(total: float, y: float) -> float:
	var path := zigzag(total)
	var bottom := total
	for i in range(1, path.size()):
		var lo := minf(path[i - 1], path[i])
		var hi := maxf(path[i - 1], path[i])
		var h := hi - lo
		var top := bottom - h
		if h > 0.0 and (y >= top or i == path.size() - 1):
			var local := clampf((y - top) / h, 0.0, 1.0)
			if path[i] > path[i - 1]:
				return lo + (1.0 - local) * h
			return lo + local * h
		bottom = top
	return 0.0

func _draw_back(tex: Texture2D, top: float, height: float, tint: Color) -> void:
	var unit := _unit(tex)
	var ts := tex.get_size()
	var path := zigzag(height / unit)
	var y := top + height
	for i in range(1, path.size()):
		var lo := minf(path[i - 1], path[i])
		var hi := maxf(path[i - 1], path[i])
		var h := (hi - lo) * unit
		y -= h
		var src := Rect2(0, lo * ts.y, ts.x, (hi - lo) * ts.y)
		if path[i] > path[i - 1]:      # gegenläufig: gespiegelt
			draw_set_transform(Vector2(0, y + h), 0.0, Vector2(1, -1))
			draw_texture_rect_region(tex, Rect2(0, 0, extent.x, h), src, tint)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect_region(tex, Rect2(0, y, extent.x, h), src, tint)

## Teilung von Ebene 2: [Anfang, Ende des Mittelstücks, Anzahl, Maßstab, Blende].
static func middle_plan(p_world: int, total: float) -> Array:
	if total <= 1.0:
		return [0.5, 0.5, 0, 1.0, 0.0]
	if not CUTS.has(p_world):
		var n := int(ceilf((total - 1.0) / 0.6))
		var span := (total - 1.0) / float(n)
		return [0.5 - span * 0.5, 0.5 + span * 0.5, n, 1.0, FADE]
	var best := []
	var a: float = CUTS[p_world][0] / CUT_HEIGHT
	for end: float in CUTS[p_world][1]:
		var b := end / CUT_HEIGHT
		for n in range(1, 6):
			var s := total / (1.0 + float(n) * (b - a))
			if best.is_empty() or absf(log(s)) < absf(log(float(best[3]))):
				best = [a, b, n, s, 0.0]
	return best

func _draw_middle(tex: Texture2D, top: float, height: float, tint: Color) -> void:
	var unit := _unit(tex)
	var plan := middle_plan(world, height / unit)
	var n: int = plan[2]
	var fade: float = plan[4]
	unit *= float(plan[3])
	if n == 0:   # die Karte ist kürzer als das Bild
		_piece(tex, top + height - unit, unit, 0.0, 1.0, 0.0, 0.0, tint)
		return
	var y := top
	for i in n + 1:
		var v0: float = 0.0 if i == 0 else float(plan[0]) - fade * 0.5
		var v1: float = 1.0 if i == n else float(plan[1]) + fade * 0.5
		_piece(tex, y - (fade * 0.5 * unit if i > 0 else 0.0), unit, v0, v1,
			fade if i > 0 else 0.0, fade if i < n else 0.0, tint)
		y += ((1.0 if i == n else float(plan[1])) - (0.0 if i == 0 else float(plan[0]))) * unit

## Ein Streifen des Bildes von Zeile v0 bis v1, oben und unten weich auslaufend.
func _piece(tex: Texture2D, y: float, unit: float, v0: float, v1: float, fade_top: float,
		fade_bottom: float, tint: Color) -> void:
	var rows: Array = [[v0, 0.0 if fade_top > 0.0 else 1.0]]
	if fade_top > 0.0:
		rows.append([v0 + fade_top, 1.0])
	if fade_bottom > 0.0:
		rows.append([v1 - fade_bottom, 1.0])
	rows.append([v1, 0.0 if fade_bottom > 0.0 else 1.0])
	for i in range(1, rows.size()):
		var va: float = rows[i - 1][0]
		var vb: float = rows[i][0]
		var ya := y + (va - v0) * unit
		var yb := y + (vb - v0) * unit
		var ca := Color(tint, tint.a * float(rows[i - 1][1]))
		var cb := Color(tint, tint.a * float(rows[i][1]))
		draw_primitive(PackedVector2Array([Vector2(0, ya), Vector2(extent.x, ya), Vector2(extent.x, yb), Vector2(0, yb)]),
			PackedColorArray([ca, ca, cb, cb]),
			PackedVector2Array([Vector2(0, va), Vector2(1, va), Vector2(1, vb), Vector2(0, vb)]), tex)
