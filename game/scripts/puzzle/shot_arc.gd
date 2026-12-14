class_name ShotArc
extends RefCounted

## Lauf T8, B2 und B3: Die GEZEICHNETE Bahn eines Echos (Wurf, Rückflug) und
## eines Froschflugs weicht Tödlichem aus. Reine Darstellung: Start, Landestelle,
## Ereignisse, Reihenfolge und Dauer bleiben, wie die Regeln sie festlegen.
##
## Die Bahn ist die alte Bahn plus eine glatte Beule nach oben (oder, nur beim
## Froschflug, nach unten): `versatz(u) = h * u^p * (1-u)^q / Spitze`, u = 0..1
## über die ganze Bahn. Sie ist an beiden Enden null, also bleiben Start und
## Landestelle, und bei h = 0 ist es genau die alte Bahn. Der Bogen eines
## Wurfs (Bezier mit Hub) mit p = q = 1 ist derselbe Bogen mit höherem Hub.
##
## Gefahr: Dornen, Radiergummi, offenes Wasser, Sperrzone, Dunkel, Fresser
## (beim Froschflug auch Schere und Presse), Stand vor der Aktion. Das SICHTBARE
## Geschoss (oder die sichtbare Figur) darf die Zelle nicht berühren, nicht nur
## seine Mitte. Eine Bahn, die dafür neu durch eine Wand, eine geschlossene
## Tür oder den Raumrand zeichnen müsste, wird nie genommen: Dann bleibt die
## alte Bahn, und der Fall wird gezählt (`failed`).

## Abtastung der Bahn beim Planen; Abstand zur Gefahr, den die neue Bahn mindestens hält.
const SAMPLES := 96
const MARGIN := 3.0
## Höchster Ausschlag der Beule in Pixeln (etwa 3,5 Zellen).
const H_MAX := 250.0
const H_STEP := 4.0
## So tief darf das sichtbare Bild eine Wand streifen (Pixel): Der Kreis ums Geschoss ist
## größer als seine Pixel, und die Kante der Wand ist Tusche, kein scharfer Rand.
const WALL_TOL := 5.0

## Wie oft eine Bahn nicht ausweichen konnte (Tests und Bericht).
## Aus: jede Bahn bleibt, wie sie vor T8 war (nur für Vergleichsbilder und Tests).
static var enabled := true
static var failed := 0
static var dodged := 0

## Beschreibung der Szene: Zellen, die tödlich sind, und Zellen, durch die nicht
## gezeichnet werden darf. `origin` ist die linke obere Ecke der Zelle (0, 0).
class Ctx:
	extends RefCounted
	var origin := Vector2.ZERO
	var cols := 0
	var rows := 0
	var danger: Dictionary = {}
	var solid: Dictionary = {}

	func blocked(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows:
			return true
		return solid.has(c)

## Gestalt des Fliegers: Kasten (links/rechts `hx`, oben `up`, unten `down` von
## der Position aus) und ein runder Rand `rho` darum (das Geschoss: nur Rand).
static func shape(hx: float, up: float, down: float, rho: float) -> Dictionary:
	return {"hx": hx, "up": up, "down": down, "rho": rho}

# ---------------------------------------------------------------- Gestalt

## Das sichtbare Geschoss: so weit reichen die sichtbaren Pixel aller Bilder von
## `ink_shot` um die Bildmitte (FigureBounds), im Maßstab des Geschosses. Es dreht
## sich in der Flugrichtung, darum zählt der Kreis um die fernste Ecke.
static func shot_shape() -> Dictionary:
	var sf := EchoSprite.frames()
	var n := sf.get_frame_count(EchoSprite.A_SHOT)
	var far := 0.0
	for i in n:
		var tex := sf.get_frame_texture(EchoSprite.A_SHOT, i)
		var u := FigureBounds.used_rect(tex)
		if u.size.x <= 0.0:
			continue
		var c := tex.get_size() * 0.5
		for corner: Vector2 in [u.position, Vector2(u.end.x, u.position.y), u.end, Vector2(u.position.x, u.end.y)]:
			far = maxf(far, (corner - c).length())
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	return shape(0.0, 0.0, 0.0, far * sc)

## Die sichtbare Figur (Inky oder ein Echo) in der Animation `anim`, als Kasten um
## die Position des Nodes: die sichtbaren Pixel aller Bilder, mit Maßstab und
## Versatz des Sprites; `from_frame` überspringt die Hocke zu Beginn. Gespiegelt wird nicht gerechnet: links wie rechts gleich.
static func figure_shape(spr: AnimatedSprite2D, anim: StringName, from_frame: int = 0) -> Dictionary:
	var sf := spr.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return shape(0.0, 0.0, 0.0, 0.0)
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	var y1 := -INF
	var sx := absf(spr.scale.x)
	var sy := absf(spr.scale.y)
	for i in range(from_frame, sf.get_frame_count(anim)):
		var tex := sf.get_frame_texture(anim, i)
		var u := FigureBounds.used_rect(tex)
		if u.size.x <= 0.0:
			continue
		var c := tex.get_size() * 0.5
		x0 = minf(x0, (u.position.x - c.x + spr.offset.x) * sx)
		x1 = maxf(x1, (u.end.x - c.x + spr.offset.x) * sx)
		y0 = minf(y0, spr.position.y + (u.position.y - c.y + spr.offset.y) * sy)
		y1 = maxf(y1, spr.position.y + (u.end.y - c.y + spr.offset.y) * sy)
	if x0 > x1:
		return shape(0.0, 0.0, 0.0, 0.0)
	var hx := maxf(absf(x0), absf(x1)) + absf(spr.position.x)
	return shape(hx, -y0, y1, 2.0)

# ---------------------------------------------------------------- Beule

## u^p (1-u)^q, auf die Spitze 1 gebracht.
static func bump(u: float, p: float, q: float) -> float:
	var uu := clampf(u, 0.0, 1.0)
	var peak := p / (p + q)
	var norm := pow(peak, p) * pow(1.0 - peak, q)
	return pow(uu, p) * pow(1.0 - uu, q) / norm

static func bump_slope(u: float, p: float, q: float) -> float:
	var e := 0.002
	return (bump(minf(u + e, 1.0), p, q) - bump(maxf(u - e, 0.0), p, q)) / (minf(u + e, 1.0) - maxf(u - e, 0.0))

## Ausschlag nach oben (h > 0) am Punkt u der Bahn.
static func lift_at(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty():
		return 0.0
	return float(dodge["h"]) * bump(u, float(dodge["p"]), float(dodge["q"]))

static func lift_slope(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty():
		return 0.0
	return float(dodge["h"]) * bump_slope(u, float(dodge["p"]), float(dodge["q"]))

## Der Bogen des Wurfs (quadratische Bezier mit Hub `lift`, wie früher) samt
## Ausweichen. Ohne `dodge` genau die alte Rechnung.
static func throw_point(a: Vector2, b: Vector2, lift: float, dodge: Dictionary, t: float) -> Vector2:
	var mid := (a + b) * 0.5 + Vector2(0, -lift)
	var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	if dodge.is_empty():
		return p
	return p + Vector2(0, -lift_at(dodge, t))

static func throw_tangent(a: Vector2, b: Vector2, lift: float, dodge: Dictionary, t: float) -> Vector2:
	var mid := (a + b) * 0.5 + Vector2(0, -lift)
	var d := 2.0 * (1.0 - t) * (mid - a) + 2.0 * t * (b - mid)
	if dodge.is_empty():
		return d
	return d + Vector2(0, -lift_slope(dodge, t))

## Froschflug: `PaperArt.flight_point` plus Ausweichen. `cut` verkürzt den Flug
## (er endet bei t = cut in einer Bahnzelle); die Beule läuft bis dorthin.
static func frog_point(pts: Array, t: float, dodge: Dictionary) -> Vector2:
	var p := PaperArt.flight_point(pts, t)
	if dodge.is_empty() or not dodge.has("h"):
		return p
	var cut := float(dodge.get("cut", 1.0))
	return p + Vector2(0, -lift_at(dodge, t / cut))

# ---------------------------------------------------------------- Szene

## Zellen, die bei der Zeichnung des Flugs als tödlich gelten (Stand `s`).
static func is_danger(data: PuzzleLevelData, s: PuzzleState, c: Vector2i, traps: bool) -> bool:
	if s.ships.has(c) or (not s.koi.is_empty() and PuzzleRules.koi_at(s, c)):
		return false
	var ch := PuzzleRules.cell_at(data, s, c)
	if ch == "^" or PuzzleRules.is_lethal_for_player(data, s, c):
		return true
	if traps and (ch == "L" or ch == "z"):
		return true
	if not s.dark.is_empty() and s.dark.has(c):
		return true
	for e: Array in s.eaters:
		if e[0] == c:
			return true
	return false

## Zellen, durch die nicht gezeichnet wird: feste Zellen ohne die beweglichen
## Dinge (Echo, Block, Brocken, Schiff, Koi, Frosch bleibt) und ohne Dunkel.
static func is_wall(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> bool:
	if not s.dark.is_empty() and s.dark.has(c):
		return false
	if PuzzleRules.obj_at(s, c) != "" or s.ships.has(c):
		return false
	if not s.koi.is_empty() and PuzzleRules.koi_at(s, c):
		return false
	return PuzzleRules.is_solid(data, s, c)

## Wo die Gefahr in ihrer Zelle WIRKLICH zu sehen ist (Pixel ab der linken oberen Ecke
## der Zelle). Gemessen an den Streifen (sichtbare Pixel aller Bilder, wie
## FigureBounds): Stacheln `stacheln` y 0,40 bis 1,00 (an der Decke gedreht: 0,00 bis 0,60,
## an einer Seitenwand: 0,60 breit), Radiergummi y 0,30 bis 0,97 (frei in der Luft zeigt
## der rote Rand die ganze Zelle), Wasser y 0,55 bis 1,00, Schere x 0,13 bis 0,87. Alles
## andere (Sperrzone, Presse, Dunkel, Fresser) füllt die Zelle.
static func art_rect(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> Rect2:
	var cs := PuzzleGrid.CELL_SIZE
	var full := Rect2(0, 0, cs, cs)
	if not s.dark.is_empty() and s.dark.has(c):
		return full
	for e: Array in s.eaters:
		if e[0] == c:
			return full
	match PuzzleRules.cell_at(data, s, c):
		"^":
			match _spike_side(data, c):
				1: return Rect2(0, 0, cs, cs * 0.60)            # hängt an der Decke
				2: return Rect2(0, 0, cs * 0.60, cs)            # sitzt an der linken Wand
				3: return Rect2(cs * 0.40, 0, cs * 0.60, cs)    # sitzt an der rechten Wand
			return Rect2(0, cs * 0.40, cs, cs * 0.60)
		"x":
			if data.at(c + Vector2i.DOWN) != "#":
				return full
			return Rect2(0, cs * 0.30, cs, cs * 0.67)
		"~":
			return Rect2(0, cs * 0.55, cs, cs * 0.45)
		"L":
			return Rect2(cs * 0.13, 0, cs * 0.74, cs)
	return full

## Wie ElementRun._spike_angle, für den waagrechten Lauf der Stacheln um `c`:
## 0 Boden, 1 Decke, 2 linke Wand, 3 rechte Wand.
static func _spike_side(data: PuzzleLevelData, c: Vector2i) -> int:
	var first := c
	while data.at(first + Vector2i.LEFT) == "^":
		first += Vector2i.LEFT
	var cur := first
	var hanging := true
	var floor_any := false
	var count := 0
	while data.at(cur) == "^":
		count += 1
		if data.at(cur + Vector2i.UP) != "#" or data.at(cur + Vector2i.DOWN) == "#":
			hanging = false
		if data.at(cur + Vector2i.DOWN) == "#":
			floor_any = true
		cur += Vector2i.RIGHT
	if hanging:
		return 1
	if not floor_any and count == 1:
		if data.at(first + Vector2i.LEFT) == "#":
			return 2
		if data.at(first + Vector2i.RIGHT) == "#":
			return 3
	return 0

static func context(data: PuzzleLevelData, s: PuzzleState, origin: Vector2, traps: bool) -> Ctx:
	var cx := Ctx.new()
	cx.origin = origin
	cx.cols = data.cols
	cx.rows = data.rows
	for y in data.rows:
		for x in data.cols:
			var c := Vector2i(x, y)
			if is_danger(data, s, c, traps):
				cx.danger[c] = art_rect(data, s, c)
			elif is_wall(data, s, c):
				cx.solid[c] = true
	return cx

# ---------------------------------------------------------------- Prüfen

## Abstand zweier Rechtecke (0 bei Überlappung).
static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var dy := maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return sqrt(dx * dx + dy * dy)

## Berührt der Flieger an Position `p` die Zelle `c`? `margin` > 0 macht ihn dicker,
## `margin` < 0 dünner (Toleranz bei Wänden: der Rand darf so tief hineinragen).
static func touches(cx: Ctx, sh: Dictionary, p: Vector2, c: Vector2i, margin: float) -> bool:
	var cs := PuzzleGrid.CELL_SIZE
	var cell := Rect2(cx.origin + Vector2(c) * cs, Vector2(cs, cs))
	if cx.danger.has(c):
		var art: Rect2 = cx.danger[c]
		cell = Rect2(cell.position + art.position, art.size)
	var body := Rect2(p - Vector2(float(sh["hx"]), float(sh["up"])),
		Vector2(2.0 * float(sh["hx"]), float(sh["up"]) + float(sh["down"])))
	var rho := float(sh["rho"]) + margin
	if rho < 0.0:
		# dünner als sein Rand: erst den Kasten schrumpfen
		var g := minf(-rho, minf(body.size.x, body.size.y) * 0.5)
		body = body.grow(-g)
		rho = 0.0
	var gap := rect_gap(body, cell)
	return gap < rho if rho > 0.0 else gap <= 0.0

## Zellen um Position `p`, die der Flieger berühren könnte.
static func near_cells(cx: Ctx, sh: Dictionary, p: Vector2, margin: float) -> Array[Vector2i]:
	var cs := PuzzleGrid.CELL_SIZE
	var ext := float(sh["rho"]) + margin
	var lo := (p - Vector2(float(sh["hx"]), float(sh["up"])) - Vector2(ext, ext) - cx.origin) / cs
	var hi := (p + Vector2(float(sh["hx"]), float(sh["down"])) + Vector2(ext, ext) - cx.origin) / cs
	var out: Array[Vector2i] = []
	for y in range(floori(lo.y), floori(hi.y) + 1):
		for x in range(floori(lo.x), floori(hi.x) + 1):
			out.append(Vector2i(x, y))
	return out

## Was die Bahn berührt: {"danger": {Zelle: erstes u}, "solid": {Zelle: true}}.
## `pos` bekommt u in 0..1.
static func scan(cx: Ctx, sh: Dictionary, pos: Callable, n: int, margin: float, exempt: Array = []) -> Dictionary:
	var danger: Dictionary = {}
	var solid: Dictionary = {}
	for i in n + 1:
		var u := float(i) / float(n)
		var p: Vector2 = pos.call(u)
		for c in near_cells(cx, sh, p, margin):
			if cx.danger.has(c):
				if not danger.has(c) and not exempt.has(c) and touches(cx, sh, p, c, margin):
					danger[c] = u
			elif cx.blocked(c):
				if not solid.has(c) and touches(cx, sh, p, c, -WALL_TOL):
					solid[c] = true
	return {"danger": danger, "solid": solid}

# ---------------------------------------------------------------- Planen

## Sucht die Beule. `curve` ist Callable(u, dodge) -> Vector2 mit dem
## gezeichneten Mittelpunkt (dodge leer = alte Bahn). Rückgabe:
##   {"status": "frei"}                    die alte Bahn berührt nichts Tödliches
##   {"status": "ausgewichen", "dodge": …} neue Bahn gefunden
##   {"status": "bleibt", "cells": [...]}  keine saubere Bahn möglich, alte bleibt
## `down`: wenn es nach oben nicht geht, auch nach unten ausweichen (Stacheln an der
## Decke: Das Geschoss fliegt unter den Spitzen durch).
static func plan(cx: Ctx, sh: Dictionary, curve: Callable, down: bool = false, exempt: Array = []) -> Dictionary:
	if not enabled or cx.danger.is_empty():
		return {"status": "frei"}
	var old := scan(cx, sh, func(u: float) -> Vector2: return curve.call(u, {}), SAMPLES, 0.0, exempt)
	var old_danger: Dictionary = old["danger"]
	if old_danger.is_empty():
		return {"status": "frei"}
	var old_solid: Dictionary = old["solid"]
	# Mitte der Berührung als Ort der Beule
	var tc := 0.0
	for c: Vector2i in old_danger:
		tc += float(old_danger[c])
	tc /= float(old_danger.size())
	tc = clampf(tc, 0.15, 0.85)
	var shapes: Array = [[1.0, 1.0]]
	for s: float in [2.5, 4.0, 7.0, 12.0]:
		shapes.append([maxf(1.0, s * tc), maxf(1.0, s * (1.0 - tc))])
	var wall_hit := false
	var signs: Array = [1.0, -1.0] if down else [1.0]
	for sg: float in signs:
		for sp: Array in shapes:
			var h := H_STEP
			while h <= H_MAX:
				var dodge := {"h": h * sg, "p": sp[0], "q": sp[1]}
				var res := scan(cx, sh, func(u: float) -> Vector2: return curve.call(u, dodge),
					SAMPLES, MARGIN, exempt)
				var ok := (res["danger"] as Dictionary).is_empty()
				if ok:
					for c: Vector2i in res["solid"]:
						if not old_solid.has(c):
							ok = false
							break
				if ok:
					return {"status": "ausgewichen", "dodge": dodge}
				# Stößt die Bahn schon an Neues, wird sie mit mehr Hub nicht besser.
				var worse := false
				for c: Vector2i in res["solid"]:
					if not old_solid.has(c):
						worse = true
						break
				if worse:
					wall_hit = true
					break
				h += H_STEP
	return {"status": "bleibt", "cells": old_danger.keys(), "wand": wall_hit}

# ---------------------------------------------------------------- Aufrufer

## Linke obere Ecke der Zelle (0, 0) im Koordinatensystem der Effekte.
static func origin_of(room: RoomView) -> Vector2:
	return room.cell_center(Vector2i.ZERO) - Vector2(PuzzleGrid.CELL_SIZE, PuzzleGrid.CELL_SIZE) * 0.5

## Wohin der Bogen eines Wurfs führt: auf die Mitte der Zelle, wenn das Echo dort
## im Wasser aufgeht oder weiterfällt, sonst auf ihren Boden.
static func throw_end(origin: Vector2, entry: Vector2i, stop: Vector2i, direct: bool) -> Vector2:
	if stop != entry or direct:
		return center_of(origin, entry)
	return floor_of(origin, entry)

static func center_of(origin: Vector2, c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * PuzzleGrid.CELL_SIZE

static func floor_of(origin: Vector2, c: Vector2i) -> Vector2:
	return center_of(origin, c) + Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)

static func throw_lift(a: Vector2, entry: Vector2i, player: Vector2i) -> float:
	var dist := float(absi(entry.x - player.x) + absi(entry.y - player.y))
	return PuzzleGrid.CELL_SIZE * (0.3 + 0.12 * dist)

## Plan für den Bogen eines Wurfs oder Rückflugs (Geschoss). `exempt`: Landezelle.
static func plan_shot(cx: Ctx, a: Vector2, b: Vector2, lift: float, exempt: Array) -> Dictionary:
	return plan(cx, shot_shape(), func(u: float, d: Dictionary) -> Vector2:
		return throw_point(a, b, lift, d, u), true, exempt)

## Plan für einen Froschflug entlang `pts` (verkürzt auf `cut`) mit der Gestalt `sh`.
static func plan_frog(cx: Ctx, sh: Dictionary, pts: Array, cut: float, exempt: Array) -> Dictionary:
	var res := plan(cx, sh, func(u: float, d: Dictionary) -> Vector2:
		var dd := d.duplicate()
		dd["cut"] = cut
		return frog_point(pts, u * cut, dd), true, exempt)
	if res["status"] == "ausgewichen":
		(res["dodge"] as Dictionary)["cut"] = cut
	return res

## Die Bahnzelle, in der ein (verkürzter) Flug endet.
static func frog_end_index(cut: float, n: int) -> int:
	return clampi(int(ceil(cut * float(n) - 0.0001)) - 1, 0, maxi(n - 1, 0))
