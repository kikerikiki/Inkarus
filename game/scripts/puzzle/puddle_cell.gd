class_name PuddleCell
extends Node2D

## Zeichnet eine Pfützenzelle im Tusche-Stil (Runde 3, Lauf C2).
##
## Offen: untere Zellhälfte, zwei bis drei versetzte Wellenlinien als
## Wasseroberfläche, transparente Füllung in kühlem Ton. Die Oberkante ist
## die wichtigste Linie — an ihr liest man die Gefahr.
##
## Gefüllt: die Tinte hat sich im Wasser ausgebreitet. Dunkle, unregelmäßige
## Fläche mit Meniskus an der Oberkante und Schlieren nach unten. Ab jetzt
## fester Boden: die Oberkante bekommt Wandkanten-Stärke.
##
## Der Übergang läuft als ~0.3-s-Ausbreitung von der Aufschlagstelle.
## Deterministisch: alle Unregelmäßigkeiten hängen am Zell-Hash, nichts
## flackert. Gezeichnet wird nur bei Zustandswechsel (und während der
## kurzen Übergangs-Tweens).

const WATER := Color(0.45, 0.62, 0.78)

var cell: Vector2i
var cs: float  # Zellgröße
var ink := Color(0.10, 0.09, 0.08)
var edge_width := 3.5

var _progress := 0.0   # 0 = offen, 1 = voll Tinte
var _impact_x := 0.5   # Aufschlagstelle relativ (0..1)
var _tween: Tween

func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme) -> void:
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	edge_width = p_theme.wall_line_width
	queue_redraw()

## Snap ohne Animation (Reset, Neuaufbau). Eine laufende Ausbreitung Richtung
## "voll" bleibt unangetastet; Richtung "leer" (Reset) wird hart geschnitten.
func set_filled(filled: bool) -> void:
	var target := 1.0 if filled else 0.0
	if _tween != null and _tween.is_running():
		if filled:
			return
		_tween.kill()
	if not is_equal_approx(_progress, target):
		_progress = target
		queue_redraw()

## Tinte trifft auf und breitet sich von der Aufschlagstelle aus.
func fill_animated(impact_rel_x: float) -> void:
	_impact_x = clampf(impact_rel_x, 0.15, 0.85)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_progress, 0.0, 1.0, 0.3) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_progress(v: float) -> void:
	_progress = v
	queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

func _draw() -> void:
	var surface := cs * 0.5
	if _progress < 1.0:
		_draw_water(surface)
	if _progress > 0.0:
		_draw_ink(surface)

func _draw_water(surface: float) -> void:
	# transparente Füllung
	draw_rect(Rect2(1.0, surface, cs - 2.0, cs - surface - 1.0), Color(WATER, 0.22))
	# zwei bis drei versetzte Wellenlinien, die oberste trägt die Lesbarkeit
	for line in 3:
		var y := surface + float(line) * 5.0
		var pts := PackedVector2Array()
		for i in 7:
			var x := cs * float(i) / 6.0
			pts.append(Vector2(x, y + sin(x * 0.22 + float(line) * 1.7 + _h(3) * 2.0) * 2.2))
		var alpha := 0.85 if line == 0 else 0.4
		draw_polyline(pts, Color(WATER, alpha), 2.6 if line == 0 else 1.5, true)

func _draw_ink(surface: float) -> void:
	var p := _progress
	# Ausbreitung: von der Aufschlagstelle nach beiden Seiten
	var cx := _impact_x * cs
	var half_w := lerpf(6.0, maxf(cx, cs - cx) + 2.0, p)
	var left := maxf(1.0, cx - half_w)
	var right := minf(cs - 1.0, cx + half_w)
	var top := lerpf(surface + 10.0, surface, p)
	# unregelmäßige dunkle Fläche
	var body := PackedVector2Array()
	body.append(Vector2(left, top + _h(21) * 2.0))
	body.append(Vector2(right, top + _h(22) * 2.0))
	body.append(Vector2(right + _h(23) * 2.0, cs - 1.0))
	body.append(Vector2(left + _h(24) * 2.0, cs - 1.0))
	draw_colored_polygon(body, Color(ink, lerpf(0.55, 0.92, p)))
	# Schlieren nach unten
	for s in 3:
		var sx := lerpf(left + 4.0, right - 4.0, (float(s) + 0.5) / 3.0) + _h(30 + s) * 3.0
		draw_line(Vector2(sx, top + 4.0), Vector2(sx + _h(40 + s) * 3.0, cs - 3.0),
			Color(ink, 0.35 * p), 1.6, true)
	if p >= 0.999:
		# Meniskus: die Oberkante wird zur tragenden Linie (Wandkanten-Stärke)
		var pts := PackedVector2Array()
		pts.append(Vector2(0.0, surface - 2.5))
		for i in 7:
			var x := cs * float(i) / 6.0
			pts.append(Vector2(x, surface + _h(50 + i) * 1.5))
		pts.append(Vector2(cs, surface - 2.5))
		draw_polyline(pts, ink, edge_width, true)
