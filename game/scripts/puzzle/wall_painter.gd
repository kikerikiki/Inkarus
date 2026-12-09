class_name WallPainter
extends Node2D

## Zeichnet alle Wandzellen eines Levels prozedural im Tusche-Stil — gesteuert
## vom Stil-Parametersatz des WorldTheme. Ersetzt die früher aus Fremd-PNGs
## komponierten Atlanten (Runde 3, Lauf C).
##
## Prinzipien:
## - Deterministisch: jede Wackellinie hängt nur an Zellkoordinaten-Hashes.
##   Ein Redraw liefert pixelidentische Linien, nichts flackert.
## - Eine zusammenhängende Wandfläche hat genau EINEN Umriss: gezeichnet werden
##   nur Kanten zwischen Wand und Nicht-Wand, nie Innenkanten.
## - Füllmuster sind an Weltkoordinaten ausgerichtet, damit sie nahtlos über
##   Zellgrenzen laufen (max. ~25 % Deckung — die Kante trägt die Lesbarkeit).
## - Gezeichnet wird ein einziges Mal beim Levelaufbau; der CanvasItem-Cache
##   übernimmt danach. Keine Arbeit pro Frame. Ausnahme Welt 2 (Lauf T3):
##   Brennt eine Wand weg oder bricht eine rissige Wand, zeichnet er neu
##   (`set_override`).

var data: PuzzleLevelData
var grid: PuzzleGrid
var theme_res: WorldTheme

## Muster-Indizes, passend zu WorldTheme.wall_fill_pattern.
const FILL_HATCH := 0
const FILL_WAVES := 1
const FILL_DOTS := 2
const FILL_STRIPES := 3
const FILL_GRAIN := 4
const FILL_NONE := 5

func setup(p_data: PuzzleLevelData, p_grid: PuzzleGrid, p_theme: WorldTheme) -> void:
	data = p_data
	grid = p_grid
	theme_res = p_theme
	if theme_res.wall_fill_texture != null:
		texture_repeat = (CanvasItem.TEXTURE_REPEAT_MIRROR if theme_res.wall_fill_mirror
			else CanvasItem.TEXTURE_REPEAT_ENABLED)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

## Lauf T3, B1: Zellen, die anders gezeichnet werden, als das Raster sagt
## (Zelle -> true Wand, false keine Wand). Glut frisst Wand zu Luft, eine
## rissige Wand bricht, eine gelöschte Glut ist verkohlter Boden. Gesetzt von
## EmberArt.EmberLayer über `set_override`; ohne Glut und Riss bleibt es leer.
var override: Dictionary = {}

## Welt 5 (Lauf T5, 4.2): Modulation der Wandfüllung statt der des Themas
## (PinselArt.fill_tint); Alpha 0 = die des Themas. Nur die Füllung, nie der Umriss.
var fill_tint := Color(0, 0, 0, 0)

func _is_wall(cell: Vector2i) -> bool:
	if not data.in_bounds(cell):
		return false
	if override.has(cell):
		return bool(override[cell])
	return data.at(cell) == "#"

## Neue Abweichungen vom Raster; gezeichnet wird nur, wenn sich etwas ändert.
func set_override(o: Dictionary) -> void:
	if o == override:
		return
	override = o.duplicate()
	queue_redraw()

## Wird die Zelle gerade als Wand gezeichnet? (Darstellung und Tests)
func is_wall_drawn(cell: Vector2i) -> bool:
	return _is_wall(cell)

# ---------------------------------------------------------------- Hashes

## Deterministischer Hash -> [0,1). Nur ganzzahlige Eingaben, kein Zufall.
static func _h01(a: int, b: int, c: int) -> float:
	var x := a * 374761393 + b * 668265263 + c * 1442695041
	x = (x ^ (x >> 13)) * 1274126177
	x = x ^ (x >> 16)
	return float(posmod(x, 10000)) / 10000.0

## Hash -> [-1,1].
static func _hs(a: int, b: int, c: int) -> float:
	return _h01(a, b, c) * 2.0 - 1.0

func _corner_pos(corner: Vector2i) -> Vector2:
	return grid.cell_top_left(Vector2i.ZERO) + Vector2(corner) * PuzzleGrid.CELL_SIZE

## Ecken bekommen einen kleinen 2D-Versatz, der für ALLE dort endenden Kanten
## gleich ist — so treffen sich Linienzüge exakt, egal aus welcher Richtung.
func _corner_jitter(corner: Vector2i) -> Vector2:
	return Vector2(_hs(corner.x, corner.y, 7), _hs(corner.x, corner.y, 11)) \
		* theme_res.wall_wobble * 0.7

# ---------------------------------------------------------------- Zeichnung

func _draw() -> void:
	if data == null or theme_res == null:
		return
	_draw_fills()
	var corner_edges := {}  # Vector2i -> [horizontale, vertikale] Kantenzahl
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			if not _is_wall(cell):
				continue
			# Kante nur dort, wo der Nachbar KEINE Wand ist (Außenkante).
			if not _is_wall(cell + Vector2i.UP):
				_draw_edge(cell, Vector2i(c, r), Vector2i(c + 1, r), Vector2i.UP, corner_edges)
			if not _is_wall(cell + Vector2i.DOWN):
				_draw_edge(cell, Vector2i(c, r + 1), Vector2i(c + 1, r + 1), Vector2i.DOWN, corner_edges)
			if not _is_wall(cell + Vector2i.LEFT):
				_draw_edge(cell, Vector2i(c, r), Vector2i(c, r + 1), Vector2i.LEFT, corner_edges)
			if not _is_wall(cell + Vector2i.RIGHT):
				_draw_edge(cell, Vector2i(c + 1, r), Vector2i(c + 1, r + 1), Vector2i.RIGHT, corner_edges)
	if theme_res.wall_corner_rivets:
		_draw_rivets(corner_edges)

## Eine Außenkante als wackelnder Tuschezug von Ecke zu Ecke. Überstand an
## beiden Enden: der Stift setzt vor der Ecke auf und zieht kurz drüber hinaus
## — an geraden Fortsetzungen verschwindet er in der Nachbarkante, an
## Richtungswechseln bleibt er als Ecken-Akzent sichtbar.
func _draw_edge(cell: Vector2i, ca: Vector2i, cb: Vector2i, outward_dir: Vector2i,
		corner_edges: Dictionary) -> void:
	var ink := theme_res.wall_ink
	var width := theme_res.wall_line_width
	var wobble := theme_res.wall_wobble
	var pa := _corner_pos(ca) + _corner_jitter(ca)
	var pb := _corner_pos(cb) + _corner_jitter(cb)
	var dir := (pb - pa).normalized()
	var outward := Vector2(outward_dir)
	var horizontal := ca.y == cb.y
	for corner in [ca, cb]:
		var counts: Array = corner_edges.get_or_add(corner, [0, 0])
		counts[0 if horizontal else 1] += 1

	var n := 6
	var over := width * 0.9
	var pts := PackedVector2Array()
	pts.append(pa - dir * over)
	for i in range(n + 1):
		var t := float(i) / float(n)
		var p := pa.lerp(pb, t)
		if i > 0 and i < n:
			p += outward * (_hs(ca.x * 31 + cb.x, ca.y * 17 + cb.y, i) * wobble)
		pts.append(p)
	pts.append(pb + dir * over)
	draw_polyline(pts, ink, width, true)

	# Doppellinie mit Lücken (z. B. Wüste): dünnere Zweitlinie leicht nach
	# innen versetzt, einzelne Segmente ausgelassen.
	if theme_res.wall_line_double:
		var inset := -outward * (width * 1.6)
		for i in range(1, pts.size() - 1):
			if _h01(ca.x + i, ca.y - i, 23) < 0.3:
				continue
			draw_line(pts[i - 1] + inset, pts[i] + inset, Color(ink, 0.8), width * 0.45, true)

## Nieten-Punkte an Richtungswechseln des Umrisses (Maschinen-Welt).
func _draw_rivets(corner_edges: Dictionary) -> void:
	for corner: Vector2i in corner_edges:
		var counts: Array = corner_edges[corner]
		if counts[0] > 0 and counts[1] > 0:
			draw_circle(_corner_pos(corner) + _corner_jitter(corner),
				theme_res.wall_line_width * 1.1, theme_res.wall_ink)

# ---------------------------------------------------------------- Füllungen

func _draw_fills() -> void:
	if theme_res.wall_fill_texture != null:
		_draw_texture_fill()
		return
	if theme_res.wall_fill_pattern == FILL_NONE:
		return
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			if _is_wall(cell):
				_fill_cell(cell)

## Kachel an Raumkoordinaten ausgerichtet (nicht an der Zelle): Die Füllung
## läuft ohne Naht über alle Zellgrenzen. `theme_res` hält die Textur fest.
func _draw_texture_fill() -> void:
	var tex := theme_res.wall_fill_texture
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			if _is_wall(cell):
				var rect := grid.cell_rect(cell)
				draw_texture_rect_region(tex, rect, rect,
					fill_tint if fill_tint.a > 0.0 else theme_res.wall_fill_modulate)

func _fill_cell(cell: Vector2i) -> void:
	var rect := grid.cell_rect(cell)
	var col := theme_res.wall_fill_color
	var sp := theme_res.wall_fill_spacing
	match theme_res.wall_fill_pattern:
		FILL_HATCH:
			_fill_diagonals(rect, col, sp, 1.6, true)
		FILL_STRIPES:
			_fill_diagonals(rect, col, sp * 1.4, theme_res.wall_line_width * 0.8, false)
		FILL_WAVES:
			_fill_waves(rect, col, sp)
		FILL_DOTS:
			_fill_dots(rect, col, sp)
		FILL_GRAIN:
			_fill_grain(cell, rect, col)

## 45-Grad-Linien, global ausgerichtet (x+y bzw. x-y konstant) — laufen ohne
## Naht über Zellgrenzen.
func _fill_diagonals(rect: Rect2, col: Color, sp: float, width: float, sum_axis: bool) -> void:
	var lo: float
	var hi: float
	if sum_axis:
		lo = rect.position.x + rect.position.y
		hi = rect.end.x + rect.end.y
	else:
		lo = rect.position.x - rect.end.y
		hi = rect.end.x - rect.position.y
	var k := ceilf(lo / sp)
	while k * sp < hi:
		var v := k * sp
		var pts_in: Array[Vector2] = []
		# Schnittpunkte der Diagonale mit dem Zellrechteck
		for x: float in [rect.position.x, rect.end.x]:
			var y: float = (v - x) if sum_axis else (x - v)
			if y >= rect.position.y - 0.01 and y <= rect.end.y + 0.01:
				pts_in.append(Vector2(x, y))
		for y: float in [rect.position.y, rect.end.y]:
			var x: float = (v - y) if sum_axis else (v + y)
			if x > rect.position.x + 0.01 and x < rect.end.x - 0.01:
				pts_in.append(Vector2(x, y))
		if pts_in.size() >= 2:
			draw_line(pts_in[0], pts_in[1], col, width, true)
		k += 1.0

## Horizontale Wellenlinien wie Sandschichten, Funktion der Weltkoordinate.
func _fill_waves(rect: Rect2, col: Color, sp: float) -> void:
	var y := ceilf(rect.position.y / sp) * sp
	while y < rect.end.y:
		var pts := PackedVector2Array()
		var steps := 6
		for i in range(steps + 1):
			var x := rect.position.x + rect.size.x * float(i) / float(steps)
			pts.append(Vector2(x, y + sin(x * 0.11 + y * 0.7) * sp * 0.18))
		draw_polyline(pts, col, 1.6, true)
		y += sp
	pass

## Punktraster wie Zeitungsdruck, global ausgerichtet.
func _fill_dots(rect: Rect2, col: Color, sp: float) -> void:
	var x := ceilf(rect.position.x / sp) * sp
	while x < rect.end.x:
		var y := ceilf(rect.position.y / sp) * sp
		while y < rect.end.y:
			draw_circle(Vector2(x, y), 1.6, col)
			y += sp
		x += sp

## Grobes, unregelmäßiges Korn — deterministisch aus dem Zell-Hash.
func _fill_grain(cell: Vector2i, rect: Rect2, col: Color) -> void:
	var count := 14
	for i in count:
		var px := rect.position.x + _h01(cell.x, cell.y, i * 3 + 1) * rect.size.x
		var py := rect.position.y + _h01(cell.x, cell.y, i * 3 + 2) * rect.size.y
		var radius := 1.0 + _h01(cell.x, cell.y, i * 3 + 3) * 1.8
		draw_circle(Vector2(px, py), radius, col)
