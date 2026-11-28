class_name ElementRun
extends Node2D

## Ein zusammenhängender Lauf eines Elements, gezeichnet als EIN Objekt
## (Runde 5, F1): Leiter, Sand, Dornen, Papier. Kein Stück pro Zelle, keine
## Naht an der Zellgrenze. Reine Darstellung; Regeln stecken in PuzzleRules.
## Deterministisch: alle Unregelmäßigkeiten hängen am Zell-Hash.

const SAND := Color(0.80, 0.66, 0.38)
const DANGER := Color(0.78, 0.22, 0.16)
const PAPER := Color(0.985, 0.97, 0.92)

var kind := "H"
var cells: Array[Vector2i] = []   # geordnet: oben->unten bzw. links->rechts
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var line_w := 3.0
var grid: PuzzleGrid
var data: PuzzleLevelData
var _flags: Dictionary = {}      # Zelle -> bool (Sand gefüllt, Papier gerissen)

## Zerlegt die Zellen eines Zeichens in Läufe: Leitern senkrecht, alles
## andere waagrecht (Sand zusätzlich zeilenweise, Flächen grenzen aneinander).
static func runs_of(kind_ch: String, all: Array[Vector2i]) -> Array:
	var todo: Dictionary = {}
	for c in all:
		todo[c] = true
	var step := Vector2i(0, 1) if kind_ch == "H" else Vector2i(1, 0)
	var out: Array = []
	var sorted := all.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.x < b.x or (a.x == b.x and a.y < b.y)) if kind_ch == "H" \
			else (a.y < b.y or (a.y == b.y and a.x < b.x)))
	for c: Vector2i in sorted:
		if not todo.has(c):
			continue
		var run: Array[Vector2i] = []
		var cur := c
		while todo.has(cur):
			run.append(cur)
			todo.erase(cur)
			cur += step
		out.append(run)
	return out

func setup(p_kind: String, p_cells: Array[Vector2i], p_grid: PuzzleGrid,
		p_theme: WorldTheme, p_data: PuzzleLevelData) -> void:
	kind = p_kind
	cells = p_cells
	grid = p_grid
	data = p_data
	cs = PuzzleGrid.CELL_SIZE
	ink = p_theme.wall_ink
	line_w = maxf(2.5, p_theme.wall_line_width - 0.5)
	position = grid.cell_top_left(cells[0])
	queue_redraw()

func refresh(s: PuzzleState) -> void:
	var changed := false
	for c in cells:
		var flag := false
		if kind == "a":
			flag = s.filled.has(c)
		elif kind == "p":
			flag = s.used.has(PuzzleState.used_key(c, "p"))
		if bool(_flags.get(c, false)) != flag:
			_flags[c] = flag
			changed = true
	if changed:
		queue_redraw()

func _hs(i: int) -> float:
	return WallPainter._hs(cells[0].x, cells[0].y, i)

## Tuschelinie mit leichtem Wackeln (wie die Wandkanten).
func _line(a: Vector2, b: Vector2, col: Color, w: float, seed_i: int) -> void:
	var n := maxi(1, int(a.distance_to(b) / 22.0))
	var normal := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / float(n)) + normal * _hs(seed_i * 7 + i) * 1.1)
	pts.append(b)
	draw_polyline(pts, col, w, true)

func _draw() -> void:
	match kind:
		"H": _draw_ladder()
		"a": _draw_sand()
		"^": _draw_spikes()
		"p": _draw_paper()

## Leiter: zwei durchgehende Holme, Sprossen in gleichmäßigem Abstand über
## die ganze Länge, oben und unten ein sauberes Ende.
func _draw_ladder() -> void:
	var length := float(cells.size()) * cs
	var x0 := cs * 0.27
	var x1 := cs * 0.73
	var top := 3.0
	var bottom := length - 2.0
	_line(Vector2(x0, top), Vector2(x0, bottom), ink, line_w + 0.5, 1)
	_line(Vector2(x1, top), Vector2(x1, bottom), ink, line_w + 0.5, 2)
	for x: float in [x0, x1]:
		draw_circle(Vector2(x, top), (line_w + 0.5) * 0.5, ink)
		draw_circle(Vector2(x, bottom), (line_w + 0.5) * 0.5, ink)
	var rungs := maxi(2, int(round(length / 19.0)))
	var gap := (bottom - top) / float(rungs)
	for i in rungs:
		var y := top + gap * (float(i) + 0.5)
		draw_line(Vector2(x0 - 1.0, y + _hs(20 + i) * 0.8), Vector2(x1 + 1.0, y + _hs(40 + i) * 0.8),
			ink, line_w - 0.5, true)

## Sand: eine körnige Fläche über den ganzen Lauf; oben eine weiche,
## gepunktete Kante (trägt nichts). Zellen mit versunkener Tinte sind fest
## und dunkel.
func _draw_sand() -> void:
	var w := float(cells.size()) * cs
	draw_rect(Rect2(0, 0, w, cs), Color(SAND, 0.42))
	var grains := cells.size() * 16
	for i in grains:
		var px := WallPainter._h01(cells[0].x, cells[0].y, i * 2) * (w - 6.0) + 3.0
		var py := WallPainter._h01(cells[0].y, cells[0].x, i * 2 + 1) * (cs - 6.0) + 3.0
		draw_circle(Vector2(px, py), 1.7, Color(0.55, 0.42, 0.2, 0.8))
	draw_dashed_line(Vector2(2, 2), Vector2(w - 2, 2), Color(0.5, 0.38, 0.18), 2.5, 5.0, true)
	for i in cells.size():
		if bool(_flags.get(cells[i], false)):
			var r := Rect2(float(i) * cs + 2, 2, cs - 4, cs - 4)
			draw_rect(r, Color(0.36, 0.27, 0.14, 0.95))
			draw_rect(r, ink, false, line_w)

## Dornen: eine durchgehende Reihe Zähne auf einer Grundlinie.
func _draw_spikes() -> void:
	var w := float(cells.size()) * cs
	var teeth := cells.size() * 3
	var tw := w / float(teeth)
	var base := cs - 3.0
	# Dornen an der Decke (Wand darüber, Luft darunter) hängen mit der Spitze
	# nach unten: reine Darstellung, die Regel kennt keine Richtung.
	var hanging := true
	for c in cells:
		if data.at(c + Vector2i(0, -1)) != "#" or data.at(c + Vector2i(0, 1)) == "#":
			hanging = false
	if hanging:
		draw_set_transform(Vector2(0, cs), 0.0, Vector2(1, -1))
	var pts := PackedVector2Array([Vector2(1, base)])
	for i in teeth:
		var xm := tw * (float(i) + 0.5)
		pts.append(Vector2(xm + _hs(i) * 1.2, base - cs * (0.42 + 0.1 * WallPainter._h01(cells[0].x, i, 9))))
		pts.append(Vector2(tw * float(i + 1), base))
	var fill := pts.duplicate()
	draw_colored_polygon(fill, Color(DANGER, 0.85))
	draw_polyline(pts, ink, line_w - 0.5, true)
	_line(Vector2(0, base), Vector2(w, base), ink, line_w, 3)

## Papier: ein dünnes Blatt über den ganzen Lauf, an der Bodenoberkante.
## Gerissene Zellen sind eine Lücke mit hängenden Fetzen.
func _draw_paper() -> void:
	var i := 0
	while i < cells.size():
		if bool(_flags.get(cells[i], false)):
			var x := float(i) * cs
			for side: float in [x + 2.0, x + cs - 2.0]:
				var dirx := 1.0 if side < x + cs * 0.5 else -1.0
				draw_colored_polygon(PackedVector2Array([Vector2(side, 2), Vector2(side + dirx * 12, 2),
					Vector2(side + dirx * 5, 16)]), PAPER)
				draw_polyline(PackedVector2Array([Vector2(side + dirx * 12, 2), Vector2(side + dirx * 5, 16),
					Vector2(side, 9)]), Color(ink, 0.7), 1.6, true)
			i += 1
			continue
		var j := i
		while j < cells.size() and not bool(_flags.get(cells[j], false)):
			j += 1
		var xa := float(i) * cs + 1.0
		var xb := float(j) * cs - 1.0
		draw_rect(Rect2(xa + 2, 5, xb - xa, 13), Color(0, 0, 0, 0.12))
		draw_rect(Rect2(xa, 2, xb - xa, 13), PAPER)
		_line(Vector2(xa, 2), Vector2(xb, 2), ink, 2.8, 5 + i)
		_line(Vector2(xa, 15), Vector2(xb, 15), Color(ink, 0.8), 2.0, 9 + i)
		draw_line(Vector2(xa, 2), Vector2(xa, 15), ink, 2.0, true)
		draw_line(Vector2(xb, 2), Vector2(xb, 15), ink, 2.0, true)
		var k := xa + 10.0
		while k < xb - 6.0:
			draw_line(Vector2(k, 8.5), Vector2(k + 8.0, 8.5), Color(0.35, 0.48, 0.75, 0.7), 1.6)
			k += 16.0
		i = j
