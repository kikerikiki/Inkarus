class_name DoorCell
extends Node2D

## Zeichnet eine Türzelle im Tusche-Stil. Die Bauform leitet sich aus den
## Nachbarzellen ab (Runde 6, Phase 5a):
##   Wand darunter, Wand darüber  -> Tür im Rahmen: das Blatt fährt wie ein
##                                   Fallgatter nach OBEN in den Rahmen; offen
##                                   hängt sein unterer Rand mit Zähnen sichtbar
##                                   im Sturz.
##   Wand darunter, oben frei     -> Tür als Stufe: das Blatt zieht sich nach
##                                   oben zusammen, bis nur ein schmaler Riegel
##                                   an seiner Oberkante bleibt.
##   nichts Festes darunter       -> Falltür/Brücke: eine Klappe an der
##                                   Oberkante der Zelle (dort steht man), mit
##                                   Scharnier; sie schwingt nach UNTEN auf und
##                                   hängt offen am Scharnier.
## Blatt und Klappe tragen Farbe und Zeichen ihrer Gruppe (GroupStyle) — wie
## die Platte, die sie schaltet. Reine Darstellung: über fest/passierbar
## entscheidet allein PuzzleRules.is_solid. Öffnen/Schließen dauert 0.16 s und
## verzögert niemals eine Aktion.

enum Kind { FRAMED, STEP, TRAP }

const OPEN_TIME := 0.16

var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var line_w := 3.5
var kind := Kind.FRAMED
var group := 0
var hinge_right := false   # Falltür: Scharnier rechts statt links

var _open := 0.0  # 0 = zu, 1 = offen
var _tween: Tween

func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
		p_data: PuzzleLevelData) -> void:
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	line_w = p_theme.wall_line_width
	group = GroupStyle.group_of(p_data.at(cell))
	var wall_u := _is_wall(p_data, cell + Vector2i.UP)
	var wall_d := _is_wall(p_data, cell + Vector2i.DOWN)
	if wall_d:
		kind = Kind.FRAMED if wall_u else Kind.STEP
	elif wall_u and not (_is_wall(p_data, cell + Vector2i.LEFT) and _is_wall(p_data, cell + Vector2i.RIGHT)):
		kind = Kind.FRAMED
	else:
		kind = Kind.TRAP
		hinge_right = _hinge_right(p_data)
	queue_redraw()

static func _is_wall(d: PuzzleLevelData, c: Vector2i) -> bool:
	return d.in_bounds(c) and d.at(c) == "#"

static func _is_door(d: PuzzleLevelData, c: Vector2i) -> bool:
	return d.in_bounds(c) and (d.at(c) == "D" or d.at(c) == "F")

## Eine Brücke aus mehreren Klappen hängt an der Wand, an die sie grenzt:
## links, wenn dort eine ist, sonst rechts, sonst links.
func _hinge_right(d: PuzzleLevelData) -> bool:
	var l := cell + Vector2i.LEFT
	while _is_door(d, l):
		l += Vector2i.LEFT
	if _is_wall(d, l):
		return false
	var r := cell + Vector2i.RIGHT
	while _is_door(d, r):
		r += Vector2i.RIGHT
	return _is_wall(d, r)

## Wie weit die Tür gerade offen gezeichnet ist (0 = zu, 1 = offen).
func open_amount() -> float:
	return _open

## Zustandswechsel mit kurzer Animation; identischer Zielzustand ist ein No-op.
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
	_tween.tween_method(_set_open, _open, target, OPEN_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_open(v: float) -> void:
	_open = v
	queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

func _draw() -> void:
	if kind == Kind.TRAP:
		_draw_trap()
	else:
		_draw_gate(kind == Kind.FRAMED)

## Tür im Rahmen / als Stufe. Das Blatt hängt an der Oberkante der Zelle;
## beim Öffnen wandert seine Unterkante nach oben, Sprossen und Zeichen
## wandern mit — es fährt hoch, es schrumpft nicht bloß.
func _draw_gate(framed: bool) -> void:
	var col := GroupStyle.color(group)
	var inset := 7.0
	var x0 := inset
	var x1 := cs - inset
	var teeth := 6.0
	var rest := 18.0 if framed else 15.0
	var bottom := lerpf(cs - 1.0, rest, _open)   # Zahnspitzen
	var body_b := bottom - teeth                 # Unterkante des Blatts
	# Führung links und rechts: liest auch offen als Durchgang mit Tür
	var rail := Color(ink, 0.45 if framed else 0.3)
	draw_line(Vector2(x0 - 3.0, 0), Vector2(x0 - 3.0, cs), rail, 1.8, true)
	draw_line(Vector2(x1 + 3.0, 0), Vector2(x1 + 3.0, cs), rail, 1.8, true)
	# Blatt
	var body := Rect2(x0, 0.0, x1 - x0, maxf(body_b, 3.0))
	draw_rect(body, col.lerp(GroupStyle.PAPER, 0.12))
	# Zähne an der Unterkante (Fallgatter)
	var n := 4
	var tw := (x1 - x0) / float(n)
	for i in n:
		var tri := PackedVector2Array([Vector2(x0 + tw * float(i) + 2.0, body.end.y),
			Vector2(x0 + tw * (float(i) + 0.5), body.end.y + teeth),
			Vector2(x0 + tw * float(i + 1) - 2.0, body.end.y)])
		draw_colored_polygon(tri, ink)
	# Längsstäbe und Sprossen (Sprossen hängen an der Unterkante)
	for i in 3:
		var px := x0 + (x1 - x0) * (float(i + 1) / 4.0)
		draw_line(Vector2(px, 1.0), Vector2(px + _h(i) * 1.5, body.end.y), Color(ink, 0.8), 2.6, true)
	var ry := body.end.y - 9.0
	while ry > 5.0:
		draw_line(Vector2(x0, ry), Vector2(x1, ry), Color(ink, 0.38), 1.8, true)
		ry -= 34.0
	draw_rect(body, ink, false, line_w)
	# Gruppenzeichen, wandert mit dem Blatt
	var my := body.end.y - 26.0
	if my > 14.0:
		GroupStyle.draw_mark(self, Vector2(cs * 0.5, my), 9.0, group, GroupStyle.PAPER, Color(ink, 0.95))
	if framed:
		# Sturz: der Schlitz, in den das Blatt fährt
		draw_rect(Rect2(x0 - 5.0, -3.0, x1 - x0 + 10.0, 7.0), ink)
	else:
		# Riegel an der Oberkante mit zwei Köpfen
		draw_line(Vector2(x0 - 4.0, 2.0), Vector2(x1 + 4.0, 2.0), ink, 5.0, true)
		draw_circle(Vector2(x0 - 4.0, 2.0), 4.5, ink)
		draw_circle(Vector2(x1 + 4.0, 2.0), 4.5, ink)

## Falltür: eine Klappe an der Oberkante der Zelle. Zu: Bohle in Gruppenfarbe
## mit Fuge, Scharnier und Riegel — kein fester Boden. Offen: Sie hängt am
## Scharnier nach unten.
func _draw_trap() -> void:
	var col := GroupStyle.color(group)
	var th := 13.0
	var length := cs - 8.0
	var pivot := Vector2(cs - 4.0 if hinge_right else 4.0, th * 0.5 + 1.0)
	var angle := _open * (PI * 0.5 - 0.1)
	# der Schacht darunter: blass angedeutet, damit die Klappe nicht wie Boden liest
	if _open < 0.5:
		for i in 3:
			var sx := cs * (0.25 + 0.25 * float(i))
			draw_line(Vector2(sx, th + 8.0), Vector2(sx, th + 20.0), Color(ink, 0.28), 1.6, true)
			draw_line(Vector2(sx - 4.0, th + 15.0), Vector2(sx, th + 20.0), Color(ink, 0.28), 1.6, true)
			draw_line(Vector2(sx + 4.0, th + 15.0), Vector2(sx, th + 20.0), Color(ink, 0.28), 1.6, true)
	if hinge_right:
		draw_set_transform(pivot, -angle, Vector2(-1, 1))
	else:
		draw_set_transform(pivot, angle, Vector2.ONE)
	var leaf := Rect2(0.0, -th * 0.5, length, th)
	draw_rect(leaf, col.lerp(GroupStyle.PAPER, 0.12))
	draw_rect(leaf, ink, false, line_w - 0.5)
	# Fuge zwischen zwei Bohlen und der Riegel am freien Ende
	draw_line(Vector2(length * 0.5, -th * 0.5 + 1.0), Vector2(length * 0.5, th * 0.5 - 1.0), Color(ink, 0.7), 2.0, true)
	draw_rect(Rect2(length - 7.0, -th * 0.5, 7.0, th), ink)
	GroupStyle.draw_mark(self, Vector2(length * 0.27, 0.0), 4.2, group, GroupStyle.PAPER, Color(ink, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Scharnier
	draw_circle(pivot, 6.0, ink)
	draw_circle(pivot, 2.4, GroupStyle.PAPER)
