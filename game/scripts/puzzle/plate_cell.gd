class_name PlateCell
extends Node2D

## Druckplatte (Streifen `druckplatte`): oben Bild 1, gedrückt das letzte Bild
## mit Strahlen. In der Farbe ihrer Gruppe, mit dem Gruppenzeichen auf der
## Platte und — wo Wand darunter ist — in der Wand (Runde 6, Phase 5a). Sie
## liegt über den Objekten, damit man sie auch unter einem Block oder einem
## nassen Echo noch sieht. Höher gezeichnet als im Streifen (STRETCH), damit
## man sie auf einen Blick findet. Reine Darstellung — ob gedrückt ist, sagt
## allein PuzzleRules.

const STRETCH := 1.45

var cell: Vector2i
var cs: float
var group := 0
var ink := Color(0.10, 0.09, 0.08)
var badge := false     # Wand darunter: das Gruppenzeichen steht auch im Sockel
var _press := 0.0      # 0 = oben, 1 = gedrückt
var _spr: StripSprite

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
	_spr = StripSprite.make("druckplatte")
	_spr.show_behind_parent = true
	_spr.material = GroupStyle.material(group, 0.33, 0.3)
	# nur der untere Teil des Bildes (darüber ist es leer), bodenbündig
	_spr.parts = [[Rect2(0, cs - cs * 0.3 * STRETCH, cs, cs * 0.3 * STRETCH), Rect2(0, 0.7, 1, 0.3)]]
	add_child(_spr)
	queue_redraw()

func is_pressed() -> bool:
	return _press > 0.5

func set_pressed(pressed: bool, instant := false) -> void:
	var same := pressed == is_pressed()
	if same and not instant:
		return
	_press = 1.0 if pressed else 0.0
	var last := ObjectArt.frames("druckplatte") - 1
	if instant:
		_spr.still(last if pressed else 0)
	elif pressed:
		_spr.once(PackedInt32Array([1, 2, last]), Callable(), 2.0)
	else:
		_spr.once(PackedInt32Array([2, 1, 0]), Callable(), 2.0)
	if not same:
		queue_redraw()

func _draw() -> void:
	if not is_pressed():
		GroupStyle.draw_mark(self, Vector2(cs * 0.5, cs - 18.0), 6.5, group,
			GroupStyle.color(group), GroupStyle.PAPER)
	if badge:
		GroupStyle.draw_badge(self, Vector2(cs * 0.5, cs + 14.0), 10.5, group, ink)
