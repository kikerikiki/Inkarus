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
## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
var n7_welt := 0
var _n7 := false       # gemaltes Bild statt des Streifens
var _marks := true     # Gruppenzeichen auf der Platte (Welt 3 hat eigene Bilder für Gruppe 2)
## Gedrückt: so viele Pixel tiefer (4 px bei einer Zelle von 136 px) und um so viel dunkler.
const N7_SINK := 4.0 / 136.0
const N7_SHADE := 0.2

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
	var name := "platte2" if group == 1 and N7Stil.hat_element(n7_welt, "platte2") else "platte"
	_n7 = N7Stil.hat_element(n7_welt, name)
	if _n7:
		_spr = StripSprite.make("druckplatte", Vector2(cs, cs) * 0.5)
		_spr.show_behind_parent = true
		_spr.n7_welt = n7_welt
		_spr.set_n7(name)
		_spr.n7_versatz = Vector2(0.0, N7_SINK * cs)
		_spr.n7_dunkel = N7_SHADE
		_marks = name == "platte"   # mit eigenem Bild für Gruppe 2 (Welt 3) trägt die Farbe die Gruppe
		if group == 0 and N7Stil.hat_element(n7_welt, "platte2"):
			_marks = false
	else:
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
	if not is_pressed() and _marks:
		# gemalt liegt die Oberkante der Platte bei Zeile 103 von 128
		GroupStyle.draw_mark(self, Vector2(cs * 0.5, cs * (0.78 if _n7 else 1.0) - (9.0 if _n7 else 18.0)), 6.5, group,
			GroupStyle.color(group), GroupStyle.PAPER)
	if badge:
		GroupStyle.draw_badge(self, Vector2(cs * 0.5, cs + 14.0), 10.5, group, ink)
