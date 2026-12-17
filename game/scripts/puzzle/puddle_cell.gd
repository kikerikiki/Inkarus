class_name PuddleCell
extends Node2D

## Zeichnet eine Pfützenzelle im Tusche-Stil (Runde 3, Lauf C2).
##
## Offen: der Streifen `pfuetze_wasser` (Wellen und Blasen, kein Rot).
##
## Gefüllt: die Tinte hat sich im Wasser ausgebreitet. Dunkle, unregelmäßige
## Fläche mit Meniskus an der Oberkante und Schlieren nach unten. Ab jetzt
## fester Boden: die Oberkante bekommt Wandkanten-Stärke. Seit Lauf C steigt
## die Tinte bis an die Zelloberkante (FILLED_TOP): Wer darauf steht, Echo oder
## Inky, steht bündig und schwebt nicht mehr eine halbe Zelle über ihr.
##
## Der Übergang läuft als ~0.3-s-Ausbreitung von der Aufschlagstelle.
## Deterministisch: alle Unregelmäßigkeiten hängen am Zell-Hash, nichts
## flackert. Gezeichnet wird nur bei Zustandswechsel (und während der
## kurzen Übergangs-Tweens).

var cell: Vector2i
var cs: float  # Zellgröße
var ink := Color(0.10, 0.09, 0.08)
var edge_width := 3.5

var _progress := 0.0   # 0 = offen, 1 = voll Tinte
var _impact_x := 0.5   # Aufschlagstelle relativ (0..1)
var _tween: Tween
var _water: StripSprite
## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
var n7_welt := 0
var _n7 := false

func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
		run_start: Vector2i, p_data: PuzzleLevelData) -> void:
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	edge_width = p_theme.wall_line_width
	_water = StripSprite.make("pfuetze_wasser", Vector2(cs, cs) * 0.5)
	_water.show_behind_parent = true
	# Nebeneinander liegende Pfützen teilen das Startbild, sonst bricht die
	# Welle an der Zellgrenze.
	_water.loop(ObjectArt.start_of("pfuetze_wasser", run_start))
	_water.n7_welt = n7_welt
	_water.set_n7("wasser")
	_n7 = N7Stil.hat_element(n7_welt, "wasser")
	if _n7:
		# Wasser neben Wasser stößt an der Zellgrenze zusammen (kein weicher Rand dazwischen);
		# sonst reicht das Bild ein Stück über die Zelle hinaus (Zeilen 25 bis 166 von 192).
		var left := p_data.in_bounds(cell + Vector2i.LEFT) and p_data.at(cell + Vector2i.LEFT) == "~"
		var right := p_data.in_bounds(cell + Vector2i.RIGHT) and p_data.at(cell + Vector2i.RIGHT) == "~"
		var x0 := 30.0 if left else 25.0     # 2 Bildpunkte Überlappung gegen Haarlinien an der Naht
		var x1 := 162.0 if right else 166.0
		var k := cs / N7Stil.ELEMENT_ZELLE
		_water.n7_parts = [[Rect2((x0 - 96.0) * k, -96.0 * k, (x1 - x0) * k, N7Stil.ELEMENT_BILD * k),
			Rect2(x0 / 192.0, 0.0, (x1 - x0) / 192.0, 1.0)]]
	add_child(_water)
	# Rahmen, wo das Wasser sonst offen endete (Korrektur C8). Er hängt nur am
	# Raumplan: Füllen und Undo ändern nichts daran. Das gemalte Wasser hat seinen Rand selbst.
	for side in ([] if _n7 else frame_sides(p_data, cell)):
		add_child(StripSprite.make("pfuetze_rand_links" if side < 0 else "pfuetze_rand_rechts",
			Vector2(cs, cs) * 0.5))
	queue_redraw()

## Nachbarn, an denen das Wasser von selbst endet: Wand, Wasser (auch gefüllt) und
## Sand, der die ganze Zelle füllt. Alles andere gilt als nichts.
const CLOSED := "#~a"

## Seiten (-1 links, +1 rechts), an denen neben der Pfütze nichts ist.
static func frame_sides(d: PuzzleLevelData, at: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for side: int in [-1, 1]:
		var n := at + Vector2i(side, 0)
		if not d.in_bounds(n) or not CLOSED.contains(d.at(n)):
			out.append(side)
	return out

## Snap ohne Animation (Reset, Neuaufbau). Eine laufende Ausbreitung Richtung
## "voll" bleibt unangetastet; Richtung "leer" (Reset) wird hart geschnitten.
func set_filled(filled: bool) -> void:
	var target := 1.0 if filled else 0.0
	if _tween != null and _tween.is_running():
		if filled:
			return
		_tween.kill()
	if not is_equal_approx(_progress, target):
		_set_progress(target)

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
	_water.visible = v < 1.0
	queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

## Lauf N7 E: Oberfläche des gemalten Wassers, Anteil der Zellhöhe.
const WATER_TOP_N7 := 36.0 / 128.0

## Oberkante der gefüllten Tinte in der Zelle (0 = bündig mit dem Boden daneben).
const FILLED_TOP := 0.0

func _draw() -> void:
	var surface := cs * 0.5
	if _n7:
		surface = WATER_TOP_N7 * cs - 10.0   # gemalt liegt die Oberfläche bei Zeile 36 von 128
	if _progress > 0.0:
		_draw_ink(surface)

## `surface`: Wasserspiegel der offenen Pfütze; von dort steigt die Tinte.
func _draw_ink(surface: float) -> void:
	var p := _progress
	# Ausbreitung: von der Aufschlagstelle nach beiden Seiten
	var cx := _impact_x * cs
	var half_w := lerpf(6.0, maxf(cx, cs - cx) + 2.0, p)
	var left := maxf(1.0, cx - half_w)
	var right := minf(cs - 1.0, cx + half_w)
	var top := lerpf(surface + 10.0, FILLED_TOP + 2.0, p)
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
		var y := FILLED_TOP + edge_width * 0.5
		for i in 7:
			var x := cs * float(i) / 6.0
			pts.append(Vector2(x, y + absf(_h(50 + i)) * 1.5))
		draw_polyline(pts, ink, edge_width, true)
