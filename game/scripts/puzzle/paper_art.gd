class_name PaperArt
extends RefCounted

## Platzhalter für die Mechaniken von Welt 3 (Origami) und Welt 4 (Tuschebild),
## Lauf A, A3. Alles hier ist im Code gezeichnet, im Papier-und-Tusche-Stil,
## bis Kiki die Grafiken als Paket liefert.
##
## EINE Stelle je Mechanik: Jede hat genau eine Zeichenfunktion (fold, ship,
## frog, scissors, seal, lantern, brush_point, bamboo, koi, stroke_h, stroke_v,
## fan). Kommt der Streifen, ersetzt er den Rumpf dieser einen Funktion
## (ObjectArt.draw mit dem Bild des Zustands); die Zell-Klassen darunter
## rechnen nur Zustand und Animation und bleiben, wie sie sind. Namen, Zustände
## und Bildzahlen der Streifen: docs/ART_INVENTORY.md, Abschnitt A3.
##
## Reine Darstellung: Was fest ist, wer stirbt und wohin etwas fliegt, sagt
## allein PuzzleRules.

const CS := PuzzleGrid.CELL_SIZE
## Gezeichnet wird in einem 72er-Raster je Zelle.
const U := CS / 72.0

const MINT := Color(0.60, 0.83, 0.74)
const LILAC := Color(0.77, 0.70, 0.90)
const CREAM := Color(0.985, 0.965, 0.90)
const PETROL := Color(0.06, 0.36, 0.41)
const STEEL := Color(0.76, 0.80, 0.84)
const DANGER := Color(0.78, 0.22, 0.16)
const GOLD := Color(0.98, 0.80, 0.22)
const WATER := Color(0.45, 0.62, 0.78)
const STALK := Color(0.55, 0.60, 0.50)

## Wie weit unter der Zelloberkante die Fläche liegt, auf der man steht
## (gemessen an den Zeichnungen unten; PuzzleLevelScene.support_drop).
const SHIP_DROP := 4.0 * U
const KOI_DROP := 5.0 * U
const FROG_DROP := 6.0 * U

## Dauer der kurzen Bewegungen. Nichts davon hält eine Aktion auf.
const FOLD_TIME := 0.16
const KOI_TIME := 0.12
const STROKE_CELL_TIME := 0.045
const STROKE_FADE := 0.15
## Froschsprung: ein flacher Bogen über drei Zellen. Mit dieser Höhe geht er
## bei einem und zwei Dritteln genau durch die Mitten der zwei Bogenzellen.
const FLING_TIME := 0.2
const FLING_LIFT := CS * 1.125

## Punkt auf dem Bogen von `a` nach `b` (Zellmitten) bei t in 0..1.
static func arc_point(a: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(b, t) + Vector2(0, -FLING_LIFT * 4.0 * t * (1.0 - t))

# ---------------------------------------------------------------- Helfer

static func _pts(o: Vector2, xy: Array, mirror: bool = false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		var x := float(xy[i])
		if mirror:
			x = 72.0 - x
		out.append(o + Vector2(x, float(xy[i + 1])) * U)
	return out

static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, line: Color,
		w: float = 3.0) -> void:
	ci.draw_colored_polygon(pts, fill)
	if line.a > 0.0:
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		ci.draw_polyline(closed, line, w, true)

static func _line(ci: CanvasItem, o: Vector2, xy: Array, col: Color, w: float,
		mirror: bool = false) -> void:
	ci.draw_polyline(_pts(o, xy, mirror), col, w, true)

## Rote Schraffur mit zwei Pfeilspitzen: "bei der nächsten Aktion schlägt es
## hier zu" (dieselbe Sprache wie unter der Presse). `inward`: Die Spitzen
## zeigen von den Seiten zur Mitte (Schere) statt nach unten (Siegel).
static func strike_zone(ci: CanvasItem, o: Vector2, zone: Rect2, inward: bool) -> void:
	var z := Rect2(o + zone.position * U, zone.size * U)
	ci.draw_rect(z, Color(DANGER, 0.16))
	var step := CS * 0.16
	var k := -z.size.y
	while k < z.size.x:
		var a := Vector2(z.position.x + maxf(k, 0.0), z.position.y + maxf(-k, 0.0))
		var e := minf(z.size.x - maxf(k, 0.0), z.size.y - maxf(-k, 0.0))
		ci.draw_line(a, a + Vector2(e, e), Color(DANGER, 0.45), 2.0, true)
		k += step
	var c := z.get_center()
	if inward:
		for side: float in [-1.0, 1.0]:
			var x := c.x + side * z.size.x * 0.3
			ci.draw_polyline(PackedVector2Array([Vector2(x, c.y - CS * 0.1),
				Vector2(x - side * CS * 0.12, c.y), Vector2(x, c.y + CS * 0.1)]), DANGER, 4.5, true)
	else:
		for i in 2:
			var y0 := z.position.y + z.size.y * (0.2 + 0.34 * float(i))
			ci.draw_polyline(PackedVector2Array([Vector2(c.x - CS * 0.16, y0),
				Vector2(c.x, y0 + CS * 0.13), Vector2(c.x + CS * 0.16, y0)]), DANGER, 4.5, true)

# ---------------------------------------------------------------- Welt 3

## Faltboden. `amount` 0 = weggefaltet (Luft): gestrichelter Umriss mit dem
## Gruppenzeichen. 1 = fest: volle Fläche in der Gruppenfarbe mit Knicklinie
## und Plakette. Dazwischen klappt die Fläche aus dem Knick auf.
## Streifen später: `faltboden` (6 Bilder, 0 = weg, 5 = fest), eingefärbt wie
## die Tür über GroupStyle.material.
static func fold(ci: CanvasItem, o: Vector2, group: int, amount: float, ink: Color) -> void:
	var col := GroupStyle.color(group)
	var c := o + Vector2(36, 36) * U
	if amount < 0.98:
		var away := 1.0 - amount
		var r := Rect2(o + Vector2(5, 5) * U, Vector2(62, 62) * U)
		var q := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			ci.draw_dashed_line(q[i], q[(i + 1) % 4], Color(col.darkened(0.2), 0.95 * away), 3.0, 8.0, true)
		GroupStyle.draw_mark(ci, c, 8.0, group, Color(col.darkened(0.1), 0.6 * away))
	if amount <= 0.02:
		return
	var top := lerpf(32.0, 1.5, amount)
	var bottom := lerpf(40.0, 70.5, amount)
	var light := col.lerp(CREAM, 0.42)
	var upper := Rect2(o + Vector2(2, top) * U, Vector2(68, 36.0 - top) * U)
	var lower := Rect2(o + Vector2(2, 36) * U, Vector2(68, bottom - 36.0) * U)
	ci.draw_rect(upper, light)
	ci.draw_rect(lower, light.darkened(0.10))
	# Knicke: die waagerechte Faltkante hell, zwei schräge Nebenknicke blass
	for x: float in [2.0, 70.0]:
		ci.draw_line(o + Vector2(x, top) * U, c, Color(CREAM, 0.55), 1.6, true)
	ci.draw_line(o + Vector2(2, 36) * U, o + Vector2(70, 36) * U, CREAM, 2.6, true)
	ci.draw_line(o + Vector2(2, 38.2) * U, o + Vector2(70, 38.2) * U, Color(ink, 0.35), 1.2, true)
	ci.draw_rect(Rect2(upper.position, Vector2(upper.size.x, (bottom - top) * U)), ink, false, 3.0)
	if amount > 0.7:
		GroupStyle.draw_badge(ci, c, 10.5, group, ink)

## Papierschiff: Rumpf mit spitzen Enden, dahinter die Mittelspitze mit
## flachem First, auf dem man steht (SHIP_DROP). Der Rumpf taucht ins Wasser.
## Streifen später: `schiff` (4 Bilder Schaukeln, Schleife).
static func ship(ci: CanvasItem, o: Vector2, ink: Color) -> void:
	_shape(ci, _pts(o, [27, 4, 45, 4, 59, 38, 13, 38]), CREAM.darkened(0.07), ink, 2.6)
	_line(ci, o, [36, 4, 36, 30], Color(ink, 0.35), 1.4)
	_shape(ci, _pts(o, [0, 27, 72, 27, 55, 63, 17, 63]), CREAM, ink, 3.0)
	_line(ci, o, [36, 28, 36, 62], Color(ink, 0.30), 1.4)
	_line(ci, o, [8, 32, 64, 32], Color(1, 1, 1, 0.9), 2.0)
	# Wasserlinie über dem Rumpf
	var wave := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		wave.append(o + Vector2(lerpf(11.0, 61.0, t), 52.0 + (1.6 if i % 2 == 0 else -1.6)) * U)
	var under := PackedVector2Array(wave)
	under.append(o + Vector2(56, 62) * U)
	under.append(o + Vector2(16, 62) * U)
	ci.draw_colored_polygon(under, Color(WATER, 0.6))
	ci.draw_polyline(wave, Color(WATER.darkened(0.25), 0.9), 2.0, true)

## Faltfrosch im Profil, schaut in `dir` (dorthin schleudert er). Flacher
## Rücken (FROG_DROP), Kopf mit Auge vorn, Hinterbein als dunkle Facette, zwei
## Winkel auf der Flanke zeigen die Richtung noch einmal.
## Streifen später: `frosch` (5 Bilder: Ruhe, geduckt, gestreckt, nachfedern,
## Ruhe), gespiegelt für '('.
static func frog(ci: CanvasItem, o: Vector2, dir: int, ink: Color) -> void:
	var m := dir < 0
	# Rumpf mit Augenwulst und Maul vorn, flacher Rücken
	_shape(ci, _pts(o, [10, 71, 4, 44, 12, 6, 44, 6, 47, 0.5, 59, 0.5, 63, 9, 71, 25, 63, 40, 60, 71], m),
		MINT, ink, 3.0)
	# Hinterbein: große dunkle Facette, der Fuß zeigt nach vorn
	_shape(ci, _pts(o, [2, 71, 19, 33, 33, 60, 46, 71], m), MINT.darkened(0.18), ink, 2.6)
	_line(ci, o, [12, 6, 34, 38, 44, 6], Color(CREAM, 0.85), 1.8, m)
	_line(ci, o, [34, 38, 63, 40], Color(CREAM, 0.85), 1.8, m)
	_line(ci, o, [71, 26, 56, 30], ink, 2.4, m)
	_line(ci, o, [54, 42, 60, 70], Color(ink, 0.55), 2.0, m)
	for x: float in [40.0, 48.0]:
		_line(ci, o, [x, 46, x + 6.0, 52, x, 58], ink, 3.0, m)
	var eye := _pts(o, [53, 9], m)[0]
	ci.draw_circle(eye, 5.6 * U, CREAM)
	ci.draw_arc(eye, 5.6 * U, 0.0, TAU, 16, ink, 1.8, true)
	ci.draw_circle(eye, 3.0 * U, ink)

## Schere. `closed` 0 = offen (die Klingen stehen als Giebel über der Zelle),
## 1 = zu (sie kreuzen sich in der Zellmitte, die Zelle ist fest). `jit`:
## Zittern in px, solange der nächste Schnitt bevorsteht.
## Streifen später: `schere` (5 Bilder: offen, offen zitternd, halb, zu, zu).
static func scissors(ci: CanvasItem, o: Vector2, closed: float, jit: float, ink: Color) -> void:
	var pivot := o + Vector2(36.0 + jit, 22.0) * U
	var angle := deg_to_rad(lerpf(47.0, 4.0, closed))
	for side: float in [-1.0, 1.0]:
		var d := Vector2(side * sin(angle), cos(angle))
		var n := Vector2(d.y, -d.x)
		# Griff: roter Ring jenseits des Gelenks, auf der Gegenseite der Klinge
		var ring := pivot - d * 13.0 * U - Vector2(side * 7.5 * U, 0)
		ci.draw_line(pivot, ring + (pivot - ring).normalized() * 7.0 * U, ink, 5.0, true)
		ci.draw_arc(ring, 7.0 * U, 0.0, TAU, 18, DANGER, 4.4, true)
		# breite Klinge: zu steckt sie als Keil bis zum Boden in der Zelle
		_shape(ci, PackedVector2Array([pivot + n * 9.0 * U - d * 6.0 * U, pivot + d * 49.0 * U,
			pivot - n * 9.0 * U - d * 6.0 * U]), STEEL, ink, 2.6)
		ci.draw_line(pivot + d * 4.0 * U, pivot + d * 42.0 * U, Color(1, 1, 1, 0.75), 1.6, true)
	ci.draw_circle(pivot, 4.6 * U, ink)
	ci.draw_circle(pivot, 1.8 * U, STEEL)

## Der zerknüllte Fächer am Raumrand (Wind): Er steht auf der Seite, von der
## der Wind kommt, und öffnet sich in den Raum. `sway`: leichtes Wedeln.
## Streifen später: `faecher` (4 Bilder Wedeln, Schleife), gespiegelt.
static func fan(ci: CanvasItem, pivot: Vector2, dir: int, sway: float, ink: Color) -> void:
	var r := CS * 0.82
	var base := 0.0 if dir > 0 else PI
	var spread := deg_to_rad(58.0) * (1.0 + 0.06 * sway)
	var pleats := 7
	for i in pleats:
		var a0 := base - spread + 2.0 * spread * float(i) / float(pleats)
		var a1 := base - spread + 2.0 * spread * float(i + 1) / float(pleats)
		var rr := r * (0.96 if i % 2 == 0 else 1.0)
		_shape(ci, PackedVector2Array([pivot, pivot + Vector2.from_angle(a0) * rr,
			pivot + Vector2.from_angle(a1) * rr]), MINT if i % 2 == 0 else LILAC, ink, 2.0)
	ci.draw_circle(pivot, 5.5 * U, ink)
	ci.draw_circle(pivot, 2.2 * U, CREAM)

# ---------------------------------------------------------------- Welt 4

## Siegel (die Presse in Welt 4): rotes rundes Stempelsiegel an einem Stiel.
## `down` 0 = hängt oben, 1 = aufgesetzt (die Zelle ist fest).
## Streifen später: `siegel_ruhe` (4 Bilder, Zittern) und `siegel_schlag`
## (7 Bilder wie presse_schlag: Bild 4 ist der Aufschlag).
static func seal(ci: CanvasItem, o: Vector2, down: float, jit: float, ink: Color) -> void:
	var d := lerpf(0.0, 31.0, down)
	var c := o + Vector2(36.0 + jit, 24.0 + d) * U
	ci.draw_rect(Rect2(o + Vector2(31.0 + jit, 0) * U, Vector2(10, 12.0 + d) * U), ink)
	ci.draw_circle(c, 16.5 * U, ink)
	ci.draw_circle(c, 14.0 * U, DANGER)
	ci.draw_arc(c, 9.5 * U, 0.0, TAU, 20, CREAM, 2.0, true)
	ci.draw_line(c + Vector2(-4, -4) * U, c + Vector2(4, -4) * U, CREAM, 2.2, true)
	ci.draw_line(c + Vector2(0, -4) * U, c + Vector2(0, 5) * U, CREAM, 2.2, true)
	ci.draw_line(c + Vector2(-4, 5) * U, c + Vector2(4, 5) * U, CREAM, 2.2, true)

## Papierlaterne (die Lampe in Welt 4). Ihr Boden sitzt dort, wo der
## Lichtkegel beginnt (MechCell.BULB).
## Streifen später: `laterne` (4 Bilder, Schleife wie `lampe`).
static func lantern(ci: CanvasItem, o: Vector2, ink: Color) -> void:
	_line(ci, o, [36, 0, 36, 9], ink, 2.0)
	_shape(ci, _pts(o, [22, 13, 50, 13, 57, 24, 57, 38, 50, 49, 22, 49, 15, 38, 15, 24]),
		GOLD.lerp(CREAM, 0.45), ink, 2.6)
	for y: float in [22.0, 31.0, 40.0]:
		_line(ci, o, [16, y, 56, y], Color(ink, 0.4), 1.3)
	ci.draw_rect(Rect2(o + Vector2(26, 8) * U, Vector2(20, 5) * U), ink)
	ci.draw_rect(Rect2(o + Vector2(28, 49) * U, Vector2(16, 4) * U), ink)
	ci.draw_circle(o + Vector2(36, 31) * U, 6.0 * U, Color(GOLD, 0.75))

## Pinselpunkt: ein offener Tuschering mit Punkt, daneben der Pfeil des
## Strichs. `v` ist die Seite, auf der der Strich liegt (PuzzleRules.stroke_dir,
## also schon umgedreht bei `stroke: inverse`); `toward`: Der Strich läuft auf
## das Echo zu, die Pfeilspitze zeigt zum Punkt. `alpha` blass, sobald ein
## Echo daraufsteht.
## Streifen später: `pinselpunkt` (1 Bild, gedreht für w/n), dazu
## `pinselpunkt_umgekehrt`.
static func brush_point(ci: CanvasItem, o: Vector2, v: Vector2i, toward: bool, ink: Color,
		alpha: float) -> void:
	var c := o + Vector2(36, 36) * U
	var col := Color(ink, alpha)
	ci.draw_arc(c, 11.5 * U, 0.5, TAU - 0.15, 22, col, 4.4, true)
	ci.draw_circle(c, 4.0 * U, col)
	var dv := Vector2(v)
	if dv == Vector2.ZERO:
		return
	var a := c + dv * 18.0 * U
	var b := c + dv * 34.0 * U
	ci.draw_line(a, b, col, 4.6, true)
	var tip := a if toward else b
	var back := dv * (8.5 * U) * (-1.0 if toward else 1.0)
	var side := Vector2(-dv.y, dv.x) * 7.5 * U
	ci.draw_colored_polygon(PackedVector2Array([tip - back + side, tip + back * 0.35, tip - back - side]), col)

## Ein Bambusglied in der Zelle mit der linken oberen Ecke `o`. `frac`: wie
## weit es gewachsen ist (von unten). `tip`: das oberste Glied (Schnittkante),
## `sprout`: der Spross selbst (mit Blatt).
## Streifen später: `bambus` (4 Bilder: Spross, Glied, Spitze, Glied im Wachsen).
static func bamboo(ci: CanvasItem, o: Vector2, frac: float, tip: bool, sprout: bool,
		ink: Color, leaf: int = 0) -> void:
	var top := 72.0 * (1.0 - clampf(frac, 0.0, 1.0))
	if top > 70.0:
		return
	ci.draw_rect(Rect2(o + Vector2(22, top) * U, Vector2(28, 72.0 - top) * U), STALK)
	ci.draw_line(o + Vector2(29, top + 5.0) * U, o + Vector2(29, 66) * U, Color(1, 1, 1, 0.35), 3.0, true)
	for x: float in [22.0, 50.0]:
		ci.draw_line(o + Vector2(x, top) * U, o + Vector2(x, 72) * U, ink, 3.0, true)
	# Knoten unten, Schnittkante oben
	ci.draw_line(o + Vector2(19, 70) * U, o + Vector2(53, 70) * U, ink, 3.4, true)
	if tip:
		ci.draw_line(o + Vector2(20, top + 1.5) * U, o + Vector2(52, top + 1.5) * U, ink, 3.4, true)
	# Blätter am Knoten: der Spross beidseitig, jedes Glied auf einer Seite
	if (sprout or leaf > 0) and frac >= 1.0:
		ci.draw_colored_polygon(_pts(o, [50, 66, 70, 50, 64, 68]), Color(ink, 0.9))
		ci.draw_colored_polygon(_pts(o, [50, 62, 62, 40, 56, 62]), Color(ink, 0.9))
	if (sprout or leaf < 0) and frac >= 1.0:
		ci.draw_colored_polygon(_pts(o, [22, 66, 2, 50, 8, 68]), Color(ink, 0.9))
		ci.draw_colored_polygon(_pts(o, [22, 62, 10, 40, 16, 62]), Color(ink, 0.9))

## Ankündigung über der Bambusspitze: Bei der nächsten Aktion wächst hier ein
## Glied (gestrichelter Umriss, zwei Winkel nach oben). `pulse` 0..1.
static func bamboo_next(ci: CanvasItem, o: Vector2, pulse: float, ink: Color) -> void:
	var col := Color(ink, 0.45 + 0.4 * pulse)
	var r := Rect2(o + Vector2(22, 6) * U, Vector2(28, 66) * U)
	ci.draw_dashed_line(r.position, Vector2(r.position.x, r.end.y), col, 2.4, 7.0, true)
	ci.draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, col, 2.4, 7.0, true)
	ci.draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), col, 2.4, 7.0, true)
	for y: float in [34.0, 50.0]:
		_line(ci, o, [28, y + 7.0 - 3.0 * pulse, 36, y - 3.0 * pulse, 44, y + 7.0 - 3.0 * pulse], col, 3.4)

## Koi, um die Zellmitte `c` gezeichnet: ein Bogen, Kopf und Schwanz im Wasser,
## der Rücken trägt (KOI_DROP). `face` +1 schaut nach rechts, -1 nach links
## (dazwischen dreht er sich). Tuscheflecken, ein blauer Fleck.
## Streifen später: `koi` (6 Bilder Schwimmen, Schleife) und `koi_wende`
## (4 Bilder), gespiegelt.
static func koi(ci: CanvasItem, c: Vector2, face: float, ink: Color, accent: Color) -> void:
	var sx := face if absf(face) > 0.12 else (0.12 if face >= 0.0 else -0.12)
	ci.draw_set_transform(c, 0.0, Vector2(sx, 1.0))
	var o := Vector2(-36, -42) * U
	_shape(ci, _pts(o, [13, 45, 0, 47, 6, 57, 1, 68, 18, 57]), CREAM.darkened(0.06), ink, 2.4)
	_shape(ci, _pts(o, [8, 41, 20, 21, 36, 11, 52, 16, 66, 34, 67, 47, 59, 54, 48, 37, 36, 32, 24, 37, 16, 51]),
		CREAM, ink, 3.0)
	ci.draw_colored_polygon(_pts(o, [48, 18, 58, 24, 60, 33, 50, 29]), accent)
	ci.draw_colored_polygon(_pts(o, [12, 35, 20, 25, 24, 35, 16, 44]), Color(ink, 0.92))
	# zwei Winkel auf dem Rücken: dorthin schwimmt er
	for x: float in [27.0, 36.0]:
		_line(ci, o, [x, 15, x + 6.0, 22, x, 29], ink, 3.0)
	ci.draw_circle(o + Vector2(61, 41) * U, 3.0 * U, ink)
	_line(ci, o, [66, 45, 72, 50], ink, 1.8)
	_line(ci, o, [64, 48, 68, 55], ink, 1.8)
	# Wasserringe, wo er eintaucht
	for x: float in [9.0, 62.0]:
		ci.draw_arc(o + Vector2(x, 61) * U, 9.0 * U, PI * 1.15, PI * 1.85, 8, Color(WATER.darkened(0.25), 0.9), 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Waagerechter Pinselstrich zwischen xa und xb (xa < xb) in der Zeile mit
## der Oberkante `y`: breit, die Oberkante trägt (bündig mit der Zelle), das
## Ende auf der Seite `fray` (-1 links, +1 rechts) läuft trocken aus.
## Streifen später: `strich` (3 Bilder: Ansatz, Mitte, trockenes Ende; Mitte
## kachelbar) und `strich_ziehen` (6 Bilder für das Aufziehen einer Zelle).
static func stroke_h(ci: CanvasItem, xa: float, xb: float, y: float, fray: int, seed: int,
		col: Color) -> void:
	if xb - xa < 2.0:
		return
	var tail := minf(22.0 * U, (xb - xa) * 0.4)
	var a := xa + (tail if fray < 0 else 0.0)
	var b := xb - (tail if fray > 0 else 0.0)
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var n := maxi(2, int(ceil((b - a) / (12.0 * U))))
	for i in n + 1:
		var x := lerpf(a, b, float(i) / float(n))
		var k := int(round(x / (12.0 * U)))
		upper.append(Vector2(x, y + (1.5 + 1.0 * WallPainter._hs(k, seed, 3)) * U))
		lower.append(Vector2(x, y + (64.0 + 2.6 * WallPainter._hs(k, seed, 5)) * U))
	var body := PackedVector2Array(upper)
	for i in range(lower.size() - 1, -1, -1):
		body.append(lower[i])
	ci.draw_colored_polygon(body, col)
	# trockenes Ende: einzelne Borstenspuren
	var from_x := b if fray > 0 else a
	for i in 7:
		var yy := y + (5.0 + 8.6 * float(i) + 1.5 * WallPainter._hs(i, seed, 9)) * U
		var reach := tail * (0.15 + 0.85 * WallPainter._h01(i, seed, 13))
		ci.draw_line(Vector2(from_x - float(fray) * 2.0, yy), Vector2(from_x + float(fray) * reach, yy),
			col, (5.0 + 4.0 * WallPainter._h01(i, seed, 17)) * U, true)
	# helle Streifen im Strich: der Pinsel wird trocken
	var span := b - a
	for i in 3:
		var yy2 := y + (16.0 + 17.0 * float(i) + 2.0 * WallPainter._hs(i, seed, 21)) * U
		var s0 := (b - span * (0.28 + 0.12 * float(i))) if fray > 0 else a
		var s1 := b if fray > 0 else (a + span * (0.28 + 0.12 * float(i)))
		ci.draw_line(Vector2(s0, yy2), Vector2(s1, yy2), Color(1, 1, 1, 0.16 * col.a), 1.6, true)

## Senkrechter Pinselstrich = Leiter aus Tusche: zwei Holme und Sprossen
## zwischen ya und yb (ya < yb) in der Spalte mit der linken Kante `x`.
## Streifen später: `strich_leiter` (2 Bilder: Mitte kachelbar, Ende).
static func stroke_v(ci: CanvasItem, x: float, ya: float, yb: float, seed: int, col: Color) -> void:
	if yb - ya < 2.0:
		return
	for rail: float in [19.0, 53.0]:
		var pts := PackedVector2Array()
		var n := maxi(2, int(ceil((yb - ya) / (14.0 * U))))
		for i in n + 1:
			var yy := lerpf(ya, yb, float(i) / float(n))
			var k := int(round(yy / (14.0 * U)))
			pts.append(Vector2(x + (rail + 1.3 * WallPainter._hs(k, seed, int(rail))) * U, yy))
		ci.draw_polyline(pts, col, 7.5 * U, true)
	# Sprossen im festen Raster der Zellen (18 px), nur wo der Strich schon ist
	var step := 18.0 * U
	var yr := floorf(ya / step) * step + 9.0 * U
	while yr < yb:
		if yr > ya + 2.0:
			ci.draw_line(Vector2(x + 15.0 * U, yr + 1.0), Vector2(x + 57.0 * U, yr - 1.0), col, 5.0 * U, true)
		yr += step

## Die Vorschau eines Strichs in der Wurfvorschau: dieselbe Fläche, die der
## Strich einnehmen würde, in der Vorschaufarbe; `wet` blasser und nur
## umrandet (der Strich kommt erst beim Trocknen).
static func stroke_preview(ci: CanvasItem, grid: PuzzleGrid, cells: Array, ladder: bool,
		wet: bool, col: Color) -> void:
	for cell: Vector2i in cells:
		var r := grid.cell_rect(cell)
		var box := Rect2(r.position + Vector2(17, 2) * U, Vector2(38, 68) * U) if ladder \
			else Rect2(r.position + Vector2(1, 2) * U, Vector2(70, 62) * U)
		ci.draw_rect(box, Color(col, 0.10 if wet else 0.30))
		var q := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for i in 4:
			if wet:
				ci.draw_dashed_line(q[i], q[(i + 1) % 4], Color(col, 0.55), 2.4, 7.0, true)
			else:
				ci.draw_line(q[i], q[(i + 1) % 4], Color(col, 0.75), 2.4, true)
		if ladder:
			for k in 3:
				var yy := r.position.y + (14.0 + 22.0 * float(k)) * U
				ci.draw_line(Vector2(box.position.x, yy), Vector2(box.end.x, yy), Color(col, 0.55), 2.4, true)

# ---------------------------------------------------------------- Zellen

## Gemeinsame Basis der festen Zellen (Frosch, Schere, Siegel, Pinselpunkt,
## Bambus, Faltboden): Node an der linken oberen Ecke der Zelle.
class Cell:
	extends Node2D
	var ch := "."
	var cell: Vector2i
	var data: PuzzleLevelData
	var ink := Color(0.10, 0.09, 0.08)
	var _known := false

	func setup(p_ch: String, p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
			p_data: PuzzleLevelData) -> void:
		ch = p_ch
		cell = p_cell
		position = top_left
		ink = p_theme.wall_ink
		data = p_data
		_built()
		queue_redraw()

	func _built() -> void:
		pass

	## Zustandsabhängige Optik nachziehen. `snap`: ohne Animation.
	func refresh(_s: PuzzleState, _snap: bool = false) -> void:
		pass

## Faltboden 'U'/'W'. Fest oder weg sagt PuzzleRules.fold_solid; hier nur die
## kurze Klapp-Animation.
class FoldCell:
	extends Cell
	var group := 0
	var _amount := 0.0
	var _solid := false
	var _tween: Tween

	func _built() -> void:
		group = 1 if ch == "W" else 0

	## Was gezeichnet wird (Ziel der Animation).
	func shown_solid() -> bool:
		return _solid

	func amount() -> float:
		return _amount

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		set_solid(PuzzleRules.fold_solid(data, s, cell), snap or not _known)
		_known = true

	func set_solid(solid: bool, instant: bool = false) -> void:
		var target := 1.0 if solid else 0.0
		if solid == _solid and not instant and _known:
			return
		_solid = solid
		if _tween != null:
			_tween.kill()
			_tween = null
		if instant:
			_set_amount(target)
			return
		_tween = create_tween()
		_tween.tween_method(_set_amount, _amount, target, PaperArt.FOLD_TIME) \
			.set_trans(Tween.TRANS_BACK if solid else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	func _set_amount(v: float) -> void:
		_amount = v
		queue_redraw()

	func _draw() -> void:
		PaperArt.fold(self, Vector2.ZERO, group, clampf(_amount, 0.0, 1.0), ink)

## Faltfrosch '(' ')'. Duckt sich und federt, wenn er etwas schleudert.
class FrogCell:
	extends Cell
	var dir := 1
	var _q := 0.0
	var _tween: Tween
	## Wie oft er geschleudert hat (Tests).
	var springs := 0

	func _built() -> void:
		dir = PuzzleRules.frog_dir(ch)

	func spring() -> void:
		springs += 1
		if _tween != null:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_set_q, 0.0, 1.0, 0.04)
		_tween.tween_method(_set_q, 1.0, -0.55, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_q, -0.55, 0.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _set_q(v: float) -> void:
		_q = v
		queue_redraw()

	func _draw() -> void:
		var sc := Vector2(1.0 + 0.10 * _q, 1.0 - 0.30 * _q)
		var anchor := Vector2(36, 72) * PaperArt.U
		draw_set_transform(anchor * (Vector2.ONE - sc), 0.0, sc)
		PaperArt.frog(self, Vector2.ZERO, dir, ink)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Gemeinsames von Schere und Siegel: der Takt. Offen (gerader Takt) heißt
## immer: Die nächste Aktion schlägt zu (PuzzleRules.takt_strikes_next), also
## rote Schraffur und Zittern.
class TaktCell:
	extends Cell
	var _open := true
	var _amount := 0.0     # 0 offen, 1 zu
	var _tween: Tween
	var _beat := 0.0
	var _jit := 0.0

	func is_open_shown() -> bool:
		return _open

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		var open_now := s.tick % 2 == 0
		snap = snap or not _known
		_known = true
		if open_now == _open and not snap:
			return
		_open = open_now
		if _tween != null:
			_tween.kill()
			_tween = null
		var target := 0.0 if open_now else 1.0
		if snap:
			_set_amount(target)
		else:
			_tween = create_tween()
			if open_now:
				_tween.tween_method(_set_amount, _amount, target, 0.14)
			else:
				_tween.tween_method(_set_amount, _amount, target, 0.07) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		set_process(open_now)

	func _set_amount(v: float) -> void:
		_amount = v
		queue_redraw()

	func _process(delta: float) -> void:
		if not _open or ObjectArt.reduced():
			if _jit != 0.0:
				_jit = 0.0
				queue_redraw()
			return
		_beat += delta
		if _beat >= 0.09:
			_beat = 0.0
			_jit = 1.1 if _jit <= 0.0 else -1.1
			queue_redraw()

## Schere: die Lichtfalle 'L' in Welt 3.
class ScissorCell:
	extends TaktCell
	func _draw() -> void:
		if _open:
			PaperArt.strike_zone(self, Vector2.ZERO, Rect2(10, 34, 52, 37), true)
		PaperArt.scissors(self, Vector2.ZERO, _amount, _jit if _open else 0.0, ink)

## Siegel: die Presse 'z' in Welt 4.
class SealCell:
	extends TaktCell
	func _draw() -> void:
		if _open:
			PaperArt.strike_zone(self, Vector2.ZERO, Rect2(9, 33, 54, 38), false)
		PaperArt.seal(self, Vector2.ZERO, _amount, _jit if _open else 0.0, ink)

## Pinselpunkt 'e' 'w' 'n'.
class BrushCell:
	extends Cell
	var _dim := false

	func refresh(s: PuzzleState, _snap: bool = false) -> void:
		var dim := s.statues.has(cell) or s.wet.has(cell)
		if dim != _dim:
			_dim = dim
			queue_redraw()

	func _draw() -> void:
		PaperArt.brush_point(self, Vector2.ZERO, PuzzleRules.stroke_dir(data, cell),
			data.stroke_inverse, ink, 0.3 if _dim else 0.92)

## Bambus 'Y': der Spross und alles, was über ihm gewachsen ist.
class BambooCell:
	extends Cell
	var _height := 0       # laut Regeln
	var _shown := 0.0      # gezeichnet (wächst kurz nach)
	var _next := false
	var _tween: Tween
	var _t := 0.0
	var _acc := 0.0

	func shown_height() -> int:
		return _height

	func grows_next_shown() -> bool:
		return _next

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		snap = snap or not _known
		_known = true
		var h := int(s.bamboo.get(cell, 0))
		var nxt := PuzzleRules.bamboo_grows_next(data, s, cell)
		if nxt != _next:
			_next = nxt
			set_process(nxt)
			queue_redraw()
		if h == _height and not snap:
			return
		_height = h
		if _tween != null:
			_tween.kill()
			_tween = null
		if snap or h < _shown:
			_set_shown(float(h))
		else:
			_tween = create_tween()
			_tween.tween_method(_set_shown, _shown, float(h), 0.16) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _set_shown(v: float) -> void:
		_shown = v
		queue_redraw()

	func _process(delta: float) -> void:
		if ObjectArt.reduced():
			if _t != 0.0:
				_t = 0.0
				queue_redraw()
			return
		_t += delta
		_acc += delta
		if _acc >= 1.0 / 15.0:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		var cs := PaperArt.CS
		var full := int(floor(_shown + 0.001))
		var part := clampf(_shown - float(full), 0.0, 1.0)
		PaperArt.bamboo(self, Vector2.ZERO, 1.0, full == 0 and part <= 0.0, false, ink, 0)
		for i in range(1, full + 1):
			PaperArt.bamboo(self, Vector2(0, -cs * float(i)), 1.0, i == full and part <= 0.0, false, ink,
				1 if i % 2 == 1 else -1)
		if part > 0.0:
			PaperArt.bamboo(self, Vector2(0, -cs * float(full + 1)), part, true, false, ink)
		if _next:
			PaperArt.bamboo_next(self, Vector2(0, -cs * float(_height + 1)),
				0.5 + 0.5 * sin(_t * 5.0), ink)

# ---------------------------------------------------------------- Bewegliches

## Papierschiff: Node in der Mitte seiner Wasserzelle. Bei einer Fahrt führt
## es der Animator Zelle für Zelle (`driven`), sonst der Abgleich im Raum.
class ShipNode:
	extends Node2D
	var cell: Vector2i
	var ink := Color(0.10, 0.09, 0.08)
	var driven := false
	var move: Tween

	func stop() -> void:
		if move != null and move.is_valid():
			move.kill()
		move = null
		rotation = 0.0

	func _draw() -> void:
		PaperArt.ship(self, Vector2(-36, -36) * PaperArt.U, ink)

## Koi: Node in der Mitte seiner Wasserzelle. `cell` und `dir` sind, was
## gezeigt wird (das Ziel einer laufenden Bewegung).
class KoiNode:
	extends Node2D
	var cell: Vector2i
	var dir := 1
	var ink := Color(0.10, 0.09, 0.08)
	var _face := 1.0
	var move: Tween
	var _turn: Tween

	func stop() -> void:
		if move != null and move.is_valid():
			move.kill()
		move = null

	func face(p_dir: int, instant: bool) -> void:
		if p_dir == dir and not instant:
			return
		dir = p_dir
		if _turn != null and _turn.is_valid():
			_turn.kill()
		_turn = null
		if instant:
			_set_face(float(dir))
			return
		_turn = create_tween()
		_turn.tween_method(_set_face, _face, float(dir), PaperArt.KOI_TIME)

	func swim_to(pos: Vector2, p_cell: Vector2i, instant: bool) -> void:
		if not instant and p_cell == cell and move != null and move.is_valid():
			return   # schwimmt schon dorthin
		cell = p_cell
		stop()
		if instant or position.distance_to(pos) < 1.0:
			position = pos
			return
		move = create_tween()
		move.tween_property(self, "position", pos, PaperArt.KOI_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func _set_face(v: float) -> void:
		_face = v
		queue_redraw()

	func _draw() -> void:
		PaperArt.koi(self, Vector2.ZERO, _face, ink, PuzzleLevelScene.COLOR_ACCENT)

## Alle Pinselstriche eines Raums. Ein Strich zieht sich von der Quelle her
## auf (bei `stroke: inverse` vom fernen Ende zum Echo hin) und verblasst,
## wenn er verschwindet. Was steht, sagt der Zustand (`sync`).
class StrokeLayer:
	extends Node2D
	var grid: PuzzleGrid
	var data: PuzzleLevelData
	var ink := Color(0.07, 0.065, 0.06)
	## Pinsel-Echo-Zelle -> {"cells", "t" (0..1 aufgezogen), "a" (Deckung), "gone"}
	var _strokes: Dictionary = {}
	## Verblassende Striche, die keinem Echo mehr gehören.
	var _fading: Array = []

	## Die gezeigten Striche: Pinsel-Echo-Zelle -> Zellen (Tests).
	func shown() -> Dictionary:
		var out: Dictionary = {}
		for owner: Vector2i in _strokes:
			out[owner] = _strokes[owner]["cells"]
		return out

	## Wie weit der Strich von `owner` aufgezogen ist (0..1, -1 = keiner).
	func progress(owner: Vector2i) -> float:
		return float(_strokes[owner]["t"]) if _strokes.has(owner) else -1.0

	## `state`: Regelzustand. `shown_state`: derselbe, aber ohne Echos, deren
	## Geschoss noch fliegt (der Strich beginnt, wenn das Echo steht).
	func sync(state: PuzzleState, shown_state: PuzzleState, snap: bool) -> void:
		for owner: Vector2i in _strokes.keys():
			var cells: Array = _strokes[owner]["cells"]
			if not state.strokes.has(owner) or state.strokes[owner] != cells:
				if not snap and not cells.is_empty():
					_fading.append({"owner": owner, "cells": cells, "t": 1.0, "a": 1.0})
				_strokes.erase(owner)
		for owner: Vector2i in state.strokes:
			if _strokes.has(owner) or not shown_state.statues.has(owner):
				continue
			_strokes[owner] = {"cells": (state.strokes[owner] as Array).duplicate(),
				"t": 1.0 if snap else 0.0, "a": 1.0}
		if snap:
			_fading.clear()
			for owner: Vector2i in _strokes:
				_strokes[owner]["t"] = 1.0
		_wake()
		queue_redraw()

	func _wake() -> void:
		var busy := not _fading.is_empty()
		for owner: Vector2i in _strokes:
			busy = busy or float(_strokes[owner]["t"]) < 1.0
		set_process(busy)

	func _process(delta: float) -> void:
		for owner: Vector2i in _strokes:
			var st: Dictionary = _strokes[owner]
			if float(st["t"]) < 1.0:
				var n := maxi(1, (st["cells"] as Array).size())
				st["t"] = minf(1.0, float(st["t"]) + delta / (PaperArt.STROKE_CELL_TIME * float(n)))
		for i in range(_fading.size() - 1, -1, -1):
			_fading[i]["a"] = float(_fading[i]["a"]) - delta / PaperArt.STROKE_FADE
			if float(_fading[i]["a"]) <= 0.0:
				_fading.remove_at(i)
		_wake()
		queue_redraw()

	func _draw() -> void:
		for st: Dictionary in _fading:
			_draw_stroke(st["owner"], st["cells"], 1.0, float(st["a"]))
		for owner: Vector2i in _strokes:
			_draw_stroke(owner, _strokes[owner]["cells"], float(_strokes[owner]["t"]), 1.0)

	func _draw_stroke(owner: Vector2i, cells: Array, t: float, alpha: float) -> void:
		if cells.is_empty():
			return
		var cs := PaperArt.CS
		var first: Vector2i = cells[0]
		var last: Vector2i = cells[cells.size() - 1]
		var col := Color(ink, 0.94 * alpha)
		var seed := owner.x * 31 + owner.y * 17
		var toward := data.stroke_inverse
		if first.y == last.y and first.x != owner.x:
			var sx := 1 if first.x > owner.x else -1
			var near := grid.cell_top_left(first).x + (0.0 if sx > 0 else cs)
			var far := grid.cell_top_left(last).x + (cs if sx > 0 else 0.0)
			var from := far if toward else near
			var to := near if toward else far
			var head := lerpf(from, to, t)
			# das trockene Ende liegt immer am fernen Ende
			var xa := minf(from, head)
			var xb := maxf(from, head)
			PaperArt.stroke_h(self, xa, xb, grid.cell_top_left(first).y, sx, seed, col)
		else:
			var sy := 1 if first.y > owner.y else -1
			var near_y := grid.cell_top_left(first).y + (0.0 if sy > 0 else cs)
			var far_y := grid.cell_top_left(last).y + (cs if sy > 0 else 0.0)
			var from_y := far_y if toward else near_y
			var to_y := near_y if toward else far_y
			var head_y := lerpf(from_y, to_y, t)
			PaperArt.stroke_v(self, grid.cell_top_left(first).x, minf(from_y, head_y),
				maxf(from_y, head_y), seed, col)

## Der Fächer am Raumrand (Welt 3, Räume mit Wind).
class Fan:
	extends Node2D
	var dir := 1
	var ink := Color(0.06, 0.36, 0.41)
	var _t := 0.0
	var _acc := 0.0

	func _process(delta: float) -> void:
		if ObjectArt.reduced():
			if _t != 0.0:
				_t = 0.0
				queue_redraw()
			return
		_t += delta
		_acc += delta
		if _acc >= 1.0 / 20.0:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		PaperArt.fan(self, Vector2.ZERO, dir, sin(_t * 6.0), ink)
