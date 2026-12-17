class_name DoorCell
extends Node2D

## Zeichnet eine Türzelle. Die Bauform leitet sich aus den Nachbarzellen ab
## (Runde 6, Phase 5a); stehende Türen nehmen den Streifen `tuer_auf`, die
## Falltür (im Paket nicht enthalten) ist in denselben Stoffen gezeichnet:
##   Wand darunter, Wand darüber  -> Tür im Rahmen: das Blatt fährt nach OBEN
##                                   in den Sturz; Rahmen, Rest des Blatts und
##                                   Plakette bleiben offen sichtbar.
##   Wand darunter, oben frei     -> Tür als Stufe, ohne Pfosten: das Blatt
##                                   zieht sich nach oben zusammen, bis nur ein
##                                   Riegel an seiner Oberkante bleibt.
##   nichts Festes darunter       -> Falltür/Brücke: eine Klappe an der
##                                   Oberkante der Zelle (dort steht man), mit
##                                   Scharnier; sie schwingt nach UNTEN auf und
##                                   hängt offen am Scharnier.
## Blatt und Klappe tragen Farbe und Zeichen ihrer Gruppe (GroupStyle) — wie
## die Platte, die sie schaltet. Reine Darstellung: über fest/passierbar
## entscheidet allein PuzzleRules.is_solid. Öffnen/Schließen dauert 0.16 s und
## verzögert niemals eine Aktion.

enum Kind { FRAMED, STEP, TRAP }

const OPEN_TIME := 0.2
const LEAF_BOTTOM := [72.0, 61.0, 50.0, 38.5, 27.0, 15.5]   # Unterkante des Blatts je Bild

var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var line_w := 3.5
var kind := Kind.FRAMED
var group := 0
var hinge_right := false   # Falltür: Scharnier rechts statt links

var _open := 0.0  # 0 = zu, 1 = offen
var _tween: Tween
var _art: StripSprite
## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
var n7_welt := 0
## Welt 3: die Tür ist eine gemalte Ziehharmonika (`tuer`), in allen Bauformen dasselbe Bild.
var _n7 := false
## Lauf N8 E: Welten 1, 2, 4, 5: Die Tür ist das gemalte Bild `tuer` (Gruppe 1: Raute) oder
## `tuer2` (Gruppe 2: Ring), in allen Bauformen dasselbe. Offen = dasselbe Bild mit 25 % Deckkraft.
var _n8 := false
const N8_OFFEN_ALPHA := 0.25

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
	var n8name := "tuer2" if group == 1 else "tuer"
	_n8 = n7_welt != 3 and N7Stil.hat_element(n7_welt, n8name)
	_n7 = not _n8 and n7_welt == 3 and N7Stil.hat_element(n7_welt, "tuer")
	if _n8:
		_art = StripSprite.make("tuer_auf", Vector2(cs, cs) * 0.5)
		_art.show_behind_parent = true
		_art.n7_welt = n7_welt
		_art.set_n7(n8name)
		add_child(_art)
	elif _n7:
		# Offen schiebt sich das Bild auf 15 % der Zellbreite zusammen, zur Seite der Angel.
		hinge_right = _hinge_right(p_data)
		_art = StripSprite.make("tuer_auf", Vector2(cs, cs) * 0.5)
		_art.show_behind_parent = true
		_art.n7_welt = n7_welt
		_art.set_n7("tuer")
		add_child(_art)
		_place_accordion()
	elif kind != Kind.TRAP:
		_art = StripSprite.make("tuer_auf")
		_art.show_behind_parent = true
		_art.material = GroupStyle.material(group, 0.5)
		if kind == Kind.FRAMED:
			_art.parts = [[Rect2(0, 0, cs, cs), ObjectArt.FULL]]
		else:
			# Stufe: Blatt ohne Pfosten, darüber die Eisenschiene
			_art.parts = [[Rect2(5, 8, cs - 10, cs - 8), Rect2(0.19, 8.0 / 72.0, 0.62, 64.0 / 72.0)],
				[Rect2(0, 0, cs, 9), Rect2(0, 0, 1, 0.125)]]
		add_child(_art)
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
		_set_open(target)
		return
	_tween = create_tween()
	_tween.tween_method(_set_open, _open, target, OPEN_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_open(v: float) -> void:
	_open = v
	if _art != null:
		_art.still(_frame())
	if _n7:
		_place_accordion()
	if _n8:
		_art.modulate.a = lerpf(1.0, N8_OFFEN_ALPHA, _open)
	queue_redraw()

## Breite der Ziehharmonika in Anteilen der Zellbreite (1 = zu, 0,15 = offen).
func accordion_width() -> float:
	return lerpf(1.0, PaperArt.DOOR_OPEN_WIDTH, _open)

func _place_accordion() -> void:
	var w := accordion_width()
	_art.scale.x = w
	_art.position.x = cs * 0.5 + (1.0 if hinge_right else -1.0) * (1.0 - w) * cs * 0.5

func _frame() -> int:
	return clampi(roundi(_open * 5.0), 0, 5)

func _draw() -> void:
	if _n8:
		return   # das Zeichen der Gruppe ist im Bild
	if _n7:
		# Das Gruppenzeichen sitzt auf der Mitte des Bildes, solange es zu sehen ist.
		if _open < 0.5:
			GroupStyle.draw_badge(self, Vector2(_art.position.x, cs * 0.5), 9.5, group, ink)
		return
	if kind == Kind.TRAP:
		_draw_trap()
	else:
		_draw_gate()

## Über dem Streifen: bei der Stufe die Kanten des Blatts, und die Plakette mit
## dem Gruppenzeichen. Sie wandert mit dem Blatt und hängt offen am Sturz.
func _draw_gate() -> void:
	var bottom: float = LEAF_BOTTOM[_frame()]
	if kind == Kind.STEP:
		var leaf := Rect2(5.0, 8.0, cs - 10.0, maxf(bottom - 8.0, 2.0))
		draw_rect(leaf, ink, false, 3.0)
		# Führung: liest auch offen als Durchgang mit Tür
		for x: float in [3.0, cs - 3.0]:
			draw_line(Vector2(x, 9.0), Vector2(x, cs), Color(ink, 0.35), 1.8, true)
	GroupStyle.draw_badge(self, Vector2(cs * 0.5, maxf(bottom - 36.0, 11.0)), 10.5, group, ink)

## Falltür: eine Klappe an der Oberkante der Zelle. Zu: gefärbte Bohle mit
## Eisenbändern, Scharnier und Riegel — kein fester Boden. Offen: Sie hängt am
## Scharnier nach unten.
func _draw_trap() -> void:
	var wood := GroupStyle.color(group).darkened(0.08)
	var th := 14.0
	var length := cs - 8.0
	var pivot := Vector2(cs - 4.0 if hinge_right else 4.0, th * 0.5 + 1.0)
	var angle := _open * (PI * 0.5 - 0.1)
	# der Schacht darunter: blass angedeutet, damit die Klappe nicht wie Boden liest
	if _open < 0.5:
		for i in 3:
			var sx := cs * (0.25 + 0.25 * float(i))
			draw_line(Vector2(sx, th + 8.0), Vector2(sx, th + 20.0), Color(ink, 0.4), 2.0, true)
			draw_line(Vector2(sx - 4.0, th + 15.0), Vector2(sx, th + 20.0), Color(ink, 0.4), 2.0, true)
			draw_line(Vector2(sx + 4.0, th + 15.0), Vector2(sx, th + 20.0), Color(ink, 0.4), 2.0, true)
	if hinge_right:
		draw_set_transform(pivot, -angle, Vector2(-1, 1))
	else:
		draw_set_transform(pivot, angle, Vector2.ONE)
	var leaf := Rect2(0.0, -th * 0.5, length, th)
	draw_rect(leaf, wood)
	# Maserung
	draw_line(Vector2(6.0, 2.5), Vector2(length - 10.0, 2.5), wood.darkened(0.3), 1.6, true)
	# Eisenbänder mit Nieten, wie an der stehenden Tür
	for x: float in [5.0, length * 0.78]:
		draw_rect(Rect2(x, -th * 0.5, 9.0, th), GroupStyle.IRON)
		draw_circle(Vector2(x + 4.5, 0.0), 1.9, Color(0.75, 0.75, 0.78))
	draw_rect(leaf, ink, false, 3.0)
	# der Riegel am freien Ende
	draw_rect(Rect2(length - 5.0, -th * 0.5, 5.0, th), ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Plakette auf der Klappe, wandert mit ihr
	var side := -1.0 if hinge_right else 1.0
	var mid := Vector2(length * 0.47 * side, 0.0).rotated(angle * side)
	GroupStyle.draw_badge(self, pivot + mid, 9.0, group, ink)
	# Scharnier
	draw_circle(pivot, 6.0, ink)
	draw_circle(pivot, 2.4, Color(0.75, 0.75, 0.78))
