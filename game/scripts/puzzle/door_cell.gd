class_name DoorCell
extends Node2D

## Zeichnet eine Türzelle im Tusche-Stil (Runde 3, Lauf C3). Die Bauform
## leitet sich aus den Nachbarzellen ab:
##   Wand links UND rechts  -> Falltür: waagrechte Klappe am Zellboden,
##                             zwei Flügel mit Scharnier-Punkten.
##   Wand oben UND unten    -> stehende Tür: Paneel mit Griff, schwingt auf.
##   alles andere           -> Schranke: Riegel, der zur Seite fährt.
## Reine Darstellung — über fest/passierbar entscheidet allein
## PuzzleRules.is_solid. Öffnen/Schließen dauert 0.15 s und verzögert
## niemals eine Aktion.

enum Kind { STANDING, TRAP, BARRIER }

var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var line_w := 3.5
var kind := Kind.BARRIER
var group_marker := false  # zweite Türgruppe (F) bekommt einen Punkt

var _open := 0.0  # 0 = zu, 1 = offen
var _tween: Tween

func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
		p_data: PuzzleLevelData) -> void:
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	line_w = p_theme.wall_line_width
	group_marker = p_data.at(cell) == "F"
	var wall_l := _is_wall(p_data, cell + Vector2i.LEFT)
	var wall_r := _is_wall(p_data, cell + Vector2i.RIGHT)
	var wall_u := _is_wall(p_data, cell + Vector2i.UP)
	var wall_d := _is_wall(p_data, cell + Vector2i.DOWN)
	if wall_l and wall_r and not (wall_u and wall_d):
		kind = Kind.TRAP
	elif wall_u and wall_d and not (wall_l and wall_r):
		kind = Kind.STANDING
	else:
		kind = Kind.BARRIER
	queue_redraw()

static func _is_wall(d: PuzzleLevelData, c: Vector2i) -> bool:
	return d.in_bounds(c) and d.at(c) == "#"

## Zustandswechsel mit 0.15-s-Animation; identischer Zielzustand ist ein No-op.
## instant = true beim Reset/Neuaufbau.
func set_solid(solid: bool, instant := false) -> void:
	var target := 0.0 if solid else 1.0
	if is_equal_approx(_open, target) and (_tween == null or not _tween.is_running()):
		return
	if _tween != null:
		_tween.kill()
	if instant:
		_open = target
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(_set_open, _open, target, 0.15)

func _set_open(v: float) -> void:
	_open = v
	queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

func _draw() -> void:
	match kind:
		Kind.TRAP:
			_draw_trap()
		Kind.STANDING:
			_draw_standing()
		Kind.BARRIER:
			_draw_barrier()
	if group_marker:
		draw_circle(Vector2(cs - 9.0, 9.0), 3.5, Color(ink, 0.8))

## Falltür: geschlossen eine durchgehende Linie mit Fuge in der Mitte,
## offen zwei heruntergeklappte Flügel und ein sichtbarer Durchlass.
func _draw_trap() -> void:
	var y := cs - 7.0
	var hinge_l := Vector2(4.0, y)
	var hinge_r := Vector2(cs - 4.0, y)
	var flap := cs * 0.5 - 8.0
	var angle := _open * (PI * 0.42)
	var dir_l := Vector2(cos(angle), sin(angle))            # klappt nach unten
	var dir_r := Vector2(-cos(angle), sin(angle))
	draw_line(hinge_l, hinge_l + dir_l * flap, ink, line_w, true)
	draw_line(hinge_r, hinge_r + dir_r * flap, ink, line_w, true)
	# Scharnier-Punkte
	draw_circle(hinge_l, line_w * 0.9, ink)
	draw_circle(hinge_r, line_w * 0.9, ink)
	if _open < 0.5:
		# Fuge in der Mitte betonen
		draw_line(Vector2(cs * 0.5 - 2.0, y - 2.0), Vector2(cs * 0.5 + 2.0, y + 2.0),
			Color(ink, 0.6), 1.5, true)

## Stehende Tür: Paneel mit Planken und Griff; schwingt zur Angelseite auf.
func _draw_standing() -> void:
	var inset := 7.0
	var full_w := cs - inset * 2.0
	var w := lerpf(full_w, line_w * 1.4, _open)
	var rect := Rect2(inset, inset, w, cs - inset * 2.0)
	# Rahmen der Öffnung (bleibt immer, liest als Durchgang)
	draw_rect(Rect2(inset - 2.0, inset - 2.0, full_w + 4.0, cs - inset * 2.0 + 4.0),
		Color(ink, 0.35), false, 1.5)
	# Türblatt
	draw_rect(rect, Color(ink, 0.14))
	draw_rect(rect, ink, false, line_w)
	if _open < 0.6:
		for i in 2:
			var px := rect.position.x + rect.size.x * (float(i + 1) / 3.0)
			draw_line(Vector2(px, rect.position.y + 3.0), Vector2(px + _h(i) * 2.0, rect.end.y - 3.0),
				Color(ink, 0.4), 1.5, true)
		draw_circle(Vector2(rect.end.x - 6.0, cs * 0.5), 2.6, ink)

## Schranke: Riegel quer über die Zelle, fährt beim Öffnen zur Seite.
func _draw_barrier() -> void:
	var y := cs * 0.5
	var x0 := 3.0 + _open * (cs - 10.0)
	var x1 := cs - 3.0
	if x1 - x0 > 2.0:
		draw_line(Vector2(x0, y), Vector2(x1, y), ink, line_w + 1.5, true)
		draw_line(Vector2(x0, y - 5.0), Vector2(x0, y + 5.0), ink, line_w, true)
	# Führungsschiene, liest auch offen noch als Mechanik
	draw_line(Vector2(2.0, y + 8.0), Vector2(cs - 2.0, y + 8.0), Color(ink, 0.3), 1.5, true)
