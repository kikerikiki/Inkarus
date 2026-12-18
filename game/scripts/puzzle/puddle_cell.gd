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
var _data: PuzzleLevelData
var _left_water := false
var _right_water := false
var _ink_layer: Node2D
var _steg_layer: Node2D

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
		# Lauf N12 W (A3): Das gemalte Wasser zeichnet die Zelle selbst (N12Wasser): eine Fläche über alle
		# Wasserfelder, eine Wellenlinie, Steg an offenen Seiten, Tinte im neuen Stil. Der Streifen bleibt als
		# unsichtbarer Träger des Bildnamens (Tests, Werkzeuge).
		_data = p_data
		_water.visible = false
		texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_left_water = _is_water(cell + Vector2i.LEFT)
		_right_water = _is_water(cell + Vector2i.RIGHT)
		_ink_layer = N12Wasser.Layer.new(self, 0)
		_steg_layer = N12Wasser.Layer.new(self, 1)
	add_child(_water)
	if _n7:
		add_child(_ink_layer)
		add_child(_steg_layer)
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
	_water.visible = v < 1.0 and not _n7
	queue_redraw()
	if _n7:
		_ink_layer.queue_redraw()
		_steg_layer.queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

## Lauf N7 E: Oberfläche des gemalten Wassers, Anteil der Zellhöhe.
const WATER_TOP_N7 := 36.0 / 128.0

## Oberkante der gefüllten Tinte in der Zelle (0 = bündig mit dem Boden daneben).
const FILLED_TOP := 0.0

func _draw() -> void:
	if _n7:
		_draw_water_n7()
		return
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

# ---------------------------------------------------------------- Lauf N12 W (A3): gemaltes Wasser

func _is_water(c: Vector2i) -> bool:
	return _data != null and _data.in_bounds(c) and _data.at(c) == "~"

## Linke und rechte Kante des Zeichenstücks: Wasser-Nachbarn werden um OVERLAP überlappt.
func _x_range() -> Vector2:
	return Vector2(-N12Wasser.OVERLAP if _left_water else 0.0, cs + N12Wasser.OVERLAP if _right_water else cs)

## Das offene Wasser: Fläche und Wellenlinie, solange nicht ganz mit Tinte gefüllt.
func _draw_water_n7() -> void:
	if _progress >= 1.0:
		return
	var tex := N12Wasser.body_tex(n7_welt)
	if tex == null:
		return
	var xr := _x_range()
	var top := N12Wasser.surface_y(cs)
	var b: Array = N12Wasser.body(n7_welt, position.x, xr.x, xr.y, top, cs)
	draw_polygon(b[0], PackedColorArray([Color.WHITE]), b[1], tex)
	var line := N12Wasser.wave_line(position.x, xr.x, xr.y, top, cs)
	draw_polyline(line, Color(0.86, 0.93, 0.96, 0.92), cs * 0.05, true)

## Tinte (Kind-Ebene mit dem Tönungs-Shader): breitet sich von der Aufschlagstelle aus, steigt bis zur Zelloberkante.
func n12_draw_ink(ci: CanvasItem) -> void:
	if _progress <= 0.0:
		return
	var tex := N12Wasser.body_tex(n7_welt)
	if tex == null:
		return
	var p := _progress
	var xr := _x_range()
	var cx := _impact_x * cs
	var half_w := lerpf(6.0, maxf(cx, cs - cx) + 2.0, p)
	var left := xr.x if p >= 1.0 else maxf(xr.x, cx - half_w)
	var right := xr.y if p >= 1.0 else minf(xr.y, cx + half_w)
	var top := lerpf(N12Wasser.surface_y(cs) + cs * 0.14, FILLED_TOP + cs * 0.06, p)
	var b: Array = N12Wasser.body(n7_welt, position.x, left, right, top, cs)
	ci.draw_polygon(b[0], PackedColorArray([Color.WHITE]), b[1], tex)
	# dieselbe Wellenlinie oben, im Tönungs-Shader heller als die Fläche
	ci.draw_polyline(N12Wasser.wave_line(position.x, left, right, top, cs), Color(1, 1, 1, 0.9), cs * 0.05, true)

## Der Steg an jeder Seite, an der eine offene Zelle liegt (keine Wand, kein Wasser, kein Sand). Er bleibt
## etwas höher als der Wasserspiegel (bei gefüllter Tinte als Zelloberkante).
func n12_draw_steg(ci: CanvasItem) -> void:
	var top := lerpf(N12Wasser.surface_y(cs) - N12Wasser.STEG_UEBER * cs, FILLED_TOP, _progress)
	for side: int in frame_sides(_data, cell):
		N12Wasser.draw_steg(ci, n7_welt, side, top, cs)

## Seiten mit Steg (Tests).
func steg_sides() -> Array[int]:
	return frame_sides(_data, cell) if _n7 and _data != null else ([] as Array[int])
