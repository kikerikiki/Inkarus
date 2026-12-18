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

## Lauf N12 W (A2): Auf/Zu dauert 0,3 s. Das gemalte Blatt schiebt sich nach oben in die Wand (SLIDE Zellen,
## am Zellrand abgeschnitten) bzw. kommt herunter, mit kurzem Nachfedern; in Welt 3 faltet es sich (N12Fold).
const OPEN_TIME := 0.3
const SLIDE := 0.8
const CLIP_TOP := -0.03   # Anteil der Zellhöhe über der Zelloberkante, ab dem das Blatt abgeschnitten wird
const LEAF_BOTTOM := [72.0, 61.0, 50.0, 38.5, 27.0, 15.5]   # Unterkante des Blatts je Bild

var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var line_w := 3.5
var kind := Kind.FRAMED
var group := 0
var hinge_right := false   # Falltür: Scharnier rechts statt links

var _open := 0.0  # 0 = zu, 1 = offen (kurz darüber/darunter beim Nachfedern)
var _target := 0.0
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
		_art.visible = false   # Lauf N12 W: das Blatt zeichnet die Zelle selbst (schiebt sich in die Wand)
		add_child(_art)
	elif _n7:
		# Offen schiebt sich das Bild auf 15 % der Zellbreite zusammen, zur Seite der Angel.
		hinge_right = _hinge_right(p_data)
		_art = StripSprite.make("tuer_auf", Vector2(cs, cs) * 0.5)
		_art.show_behind_parent = true
		_art.n7_welt = n7_welt
		_art.set_n7("tuer")
		_art.visible = false   # Lauf N12 W: die Zelle zeichnet die gefaltete Tür selbst (N12Fold)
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
	var running := _tween != null and _tween.is_running()
	if not instant and running and is_equal_approx(_target, target):
		return   # läuft schon dorthin
	if is_equal_approx(_open, target) and not running:
		_target = target
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	_target = target
	if instant:
		_set_open(target)
		return
	_tween = create_tween()
	_tween.tween_method(_set_open, _open, target, OPEN_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Springt ans Ende der Animation (der Spieler macht weiter).
func finish() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
		_tween = null
		_set_open(_target)

## Läuft die Animation noch?
func moving() -> bool:
	return _tween != null and _tween.is_running()

func _set_open(v: float) -> void:
	_open = v
	var k := clampf(v, 0.0, 1.0)
	if _art != null:
		_art.still(_frame())
	if _n7:
		_place_accordion()
	if _n8:
		_art.modulate.a = lerpf(1.0, N8_OFFEN_ALPHA, k)
	queue_redraw()

## Breite der Ziehharmonika in Anteilen der Zellbreite (1 = zu, 0,15 = offen).
func accordion_width() -> float:
	return lerpf(1.0, PaperArt.DOOR_OPEN_WIDTH, clampf(_open, 0.0, 1.0))

func _place_accordion() -> void:
	var w := accordion_width()
	_art.scale.x = w
	_art.position.x = cs * 0.5 + (1.0 if hinge_right else -1.0) * (1.0 - w) * cs * 0.5

func _frame() -> int:
	return clampi(roundi(_open * 5.0), 0, 5)

func _draw() -> void:
	if _n8:
		_draw_slide()   # das Zeichen der Gruppe ist im Bild
		return
	if _n7:
		_draw_folded()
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

## Lauf N12 W (A2): das gemalte Blatt (Welten 1, 2, 4, 5), nach oben in die Wand geschoben. Offen bleibt wie
## bisher ein blasses Bild (25 %), nur ein Stück ragt noch aus der Wand. Am Zellrand oben abgeschnitten.
func _draw_slide() -> void:
	var tex := _art.n7_tex()
	if tex == null:
		return
	var rect := StripSprite.n7_rect()
	rect.position += Vector2(cs, cs) * 0.5 - Vector2(0.0, _open * SLIDE * cs)
	var src := Rect2(0.0, 0.0, 1.0, 1.0)
	var clip := CLIP_TOP * cs
	if rect.position.y < clip:
		var cut := (clip - rect.position.y) / rect.size.y
		src.position.y = cut
		src.size.y = 1.0 - cut
		rect.size.y -= clip - rect.position.y
		rect.position.y = clip
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	draw_texture_rect_region(tex, rect, Rect2(tw * src.position.x, th * src.position.y, tw * src.size.x,
		th * src.size.y), Color(1, 1, 1, _art.modulate.a))

## Lauf N12 W (A2, C1): Welt 3: die Ziehharmonika faltet sich an der Mittelnaht (hellere und dunklere Hälfte) und
## sitzt offen schmal an der Seite der Angel (`_place_accordion`).
func _draw_folded() -> void:
	var tex := _art.n7_tex()
	if tex == null:
		return
	var w := clampf((_art.scale.x), 0.05, 1.0)
	var phi := (1.0 - w) / (1.0 - PaperArt.DOOR_OPEN_WIDTH)
	var rect := StripSprite.n7_rect()
	rect.position += _art.position
	if phi <= 0.001:
		draw_texture_rect(tex, rect, false)   # zu: das ganze Bild, ohne Naht
		return
	N12Fold.draw(self, tex, rect, w, N12Fold.tilt(phi))
