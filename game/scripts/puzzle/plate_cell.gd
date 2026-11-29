class_name PlateCell
extends Node2D

## Druckplatte, gezeichnet (Runde 6, Phase 5a): ein erhabener Knopf in der
## Farbe seiner Gruppe auf einem dunklen Sockel, mit Schatten und dem
## Gruppenzeichen (GroupStyle). Gedrückt sitzt der Knopf deutlich tiefer und
## ist dunkler. Die Platte liegt über den Objekten, damit man sie auch unter
## einem Block oder einem nassen Echo noch sieht. Reine Darstellung — ob
## gedrückt ist, sagt allein PuzzleRules.

const H_UP := 19.0
const H_DOWN := 6.0
const BASE := 6.0

var cell: Vector2i
var cs: float
var group := 0
var ink := Color(0.10, 0.09, 0.08)
var badge := false     # Wand darunter: das Gruppenzeichen steht auch im Sockel
var _press := 0.0      # 0 = oben, 1 = gedrückt
var _tween: Tween

func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
		p_data: PuzzleLevelData) -> void:
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	group = GroupStyle.group_of(p_data.at(cell))
	var below := cell + Vector2i(0, 1)
	badge = p_data.in_bounds(below) and p_data.at(below) == "#"
	z_index = 1
	queue_redraw()

func is_pressed() -> bool:
	return _press > 0.5

func set_pressed(pressed: bool, instant := false) -> void:
	var target := 1.0 if pressed else 0.0
	if is_equal_approx(_press, target) and (_tween == null or not _tween.is_running()):
		return
	if _tween != null:
		_tween.kill()
	if instant:
		_press = target
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(_set_press, _press, target, 0.09)

func _set_press(v: float) -> void:
	_press = v
	queue_redraw()

func _draw() -> void:
	var col := GroupStyle.color(group)
	var floor_y := cs - 1.0
	var h := lerpf(H_UP, H_DOWN, _press)
	var x0 := 9.0
	var x1 := cs - 9.0
	var top := floor_y - BASE - h
	# Schatten rechts neben dem Knopf (nur solange er hochsteht)
	if h > H_DOWN + 2.0:
		draw_colored_polygon(PackedVector2Array([Vector2(x1, top + 5.0),
			Vector2(x1 + 7.0, floor_y - BASE), Vector2(x1, floor_y - BASE)]), Color(0, 0, 0, 0.28))
	# Sockel
	var base := Rect2(3.0, floor_y - BASE, cs - 6.0, BASE)
	draw_rect(base, ink)
	# Knopf: leicht trapezförmig, kräftige Farbe, Tuscherand
	var face := col.darkened(0.18 * _press)
	var cap := PackedVector2Array([Vector2(x0 + 3.0, top), Vector2(x1 - 3.0, top),
		Vector2(x1, floor_y - BASE), Vector2(x0, floor_y - BASE)])
	draw_colored_polygon(cap, face)
	if h > 9.0:
		draw_line(Vector2(x0 + 7.0, top + 4.0), Vector2(x1 - 7.0, top + 4.0), Color(1, 1, 1, 0.55), 2.5, true)
		GroupStyle.draw_mark(self, Vector2(cs * 0.5, top + h * 0.5 + 1.5), minf(6.0, h * 0.34), group,
			GroupStyle.PAPER, Color(ink, 0.9))
	cap.append(cap[0])
	draw_polyline(cap, ink, 2.8, true)
	if badge:
		var c := Vector2(cs * 0.5, cs + 13.0)
		draw_circle(c, 10.0, GroupStyle.PAPER)
		draw_arc(c, 10.0, 0.0, TAU, 22, Color(ink, 0.85), 1.8, true)
		GroupStyle.draw_mark(self, c, 6.0, group, col)
