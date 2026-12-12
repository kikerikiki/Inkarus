class_name PictureBrush
extends Node2D

## Lauf T6, C3: Der Pinsel des Bildes von Welt 5, nachgebaut nach
## `bild_v2.py` (Vorgabe der Regie, Python mit cairo). Zeichnet Weg, Echos,
## Striche und Tropfen aus den gespeicherten Spuren. Keine Wände, keine Rahmen.
##
## Ein Painter zeichnet eine Ebene (`mode`) eines Ausschnitts des Blatts:
##   WEG, WEGGEWISCHT, BLEIBT  jede in einem eigenen SubViewport, weil cairo sie
##       als Gruppe malt (die Pinselborsten decken sich, ohne an den Stößen
##       Perlen zu bilden) und die Gruppe erst mit ihrer Deckkraft auflegt
##   FERTIG  legt die drei Ebenen mit ihrer Deckkraft übereinander und malt
##       Echo-Tupfen und Tropfenlicht darauf
## Der Zufall ist je Raum und Ebene fest (aus der Raumkennung): dasselbe Spiel
## gibt dasselbe Bild.

enum Mode { WEG, WEGGEWISCHT, BLEIBT, FERTIG }

const INK := Color(0.08, 0.07, 0.10)
const ALPHA_WEG := 0.5
const ALPHA_WEGGEWISCHT := 0.18
const ALPHA_BLEIBT := 0.95
const ECHO_BLEIBT := Vector2(0.34, 0.9)     # Radius in Zellen, Deckkraft
const ECHO_GEHOLT := Vector2(0.26, 0.28)
const WEG_BREITE := 0.16
const STRICH_BREITE := 0.42
const STRICH_BREITE_WEG := 0.38
const TEAR_RADIUS := 1.4

var mode: Mode = Mode.FERTIG
## Linke obere Ecke des Ausschnitts im Blatt (Blatteinheiten).
var origin := Vector2.ZERO
var view_size := Vector2(1290, 1024)
## Raum-ID -> Eintrag aus `GameState.picture_of`.
var entries: Dictionary = {}
## Raum-ID -> {x, y, zelle} (Blatt-Lage)
var layout: Dictionary = {}
## Die drei Ebenen (nur bei FERTIG), in dieser Reihenfolge.
var layers: Array[Texture2D] = []
## Wie viele Zeichenaufrufe (Tests, auch ohne Fenster).
var calls := 0

static var _blot_halo: GradientTexture2D
static var _tear_tex: GradientTexture2D

static func blot_halo() -> GradientTexture2D:
	if _blot_halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3 / 2.2, 1.0])
		g.colors = PackedColorArray([Color(INK, 1.0), Color(INK, 1.0), Color(INK, 0.0)])
		_blot_halo = GradientTexture2D.new()
		_blot_halo.gradient = g
		_blot_halo.fill = GradientTexture2D.FILL_RADIAL
		_blot_halo.fill_from = Vector2(0.5, 0.5)
		_blot_halo.fill_to = Vector2(1.0, 0.5)
		_blot_halo.width = 128
		_blot_halo.height = 128
	return _blot_halo

static func tear_tex() -> GradientTexture2D:
	if _tear_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color(1.0, 0.9, 0.7, 0.85), Color(1.0, 0.9, 0.7, 0.0)])
		_tear_tex = GradientTexture2D.new()
		_tear_tex.gradient = g
		_tear_tex.fill = GradientTexture2D.FILL_RADIAL
		_tear_tex.fill_from = Vector2(0.5, 0.5)
		_tear_tex.fill_to = Vector2(1.0, 0.5)
		_tear_tex.width = 128
		_tear_tex.height = 128
	return _tear_tex

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _draw() -> void:
	calls = 0
	if mode == Mode.FERTIG:
		var a := [ALPHA_WEG, ALPHA_WEGGEWISCHT, ALPHA_BLEIBT]
		for i in layers.size():
			draw_texture_rect(layers[i], Rect2(Vector2.ZERO, view_size), false, Color(1, 1, 1, a[i]))
	var bounds := Rect2(origin, view_size).grow(120.0)
	for id: String in entries:
		if not layout.has(id):
			continue
		var L: Dictionary = layout[id]
		var z := float(L["zelle"])
		var e: Dictionary = entries[id]
		var room := Rect2(Vector2(float(L["x"]), float(L["y"])) - Vector2(2, 2) * z,
			Vector2(float(L["w"]) + 4.0, float(L["h"]) + 4.0) * z)
		if not room.intersects(bounds):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%d" % [id, int(mode)])
		match mode:
			Mode.WEG:
				_draw_weg(L, e, rng)
			Mode.WEGGEWISCHT:
				_draw_strokes(L, e, false)
			Mode.BLEIBT:
				_draw_strokes(L, e, true)
			Mode.FERTIG:
				_draw_echos(L, e, rng)

## Punkt einer Zelle im Ausschnitt (`fy`: Höhe in der Zelle, 0,5 = Mitte).
func pt(L: Dictionary, c: Vector2i, fy := 0.5) -> Vector2:
	var z := float(L["zelle"])
	return Vector2(float(L["x"]) + (float(c.x) + 0.5) * z, float(L["y"]) + (float(c.y) + fy) * z) - origin

# ---------------------------------------------------------------- Grundformen

## Eine gefüllte Strichform mit runden Enden, in einem Stück (keine Doppelung
## zwischen Körper und Kappe).
func _stroke(line: PackedVector2Array, width: float, color: Color) -> void:
	if line.size() < 2:
		return
	var polys := Geometry2D.offset_polyline(line, width * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	if polys.is_empty():
		return
	# Löcher (gegenläufig zur größten Fläche) weglassen
	var outer_cw := true
	var best := -1.0
	for p: PackedVector2Array in polys:
		var ar := absf(_area(p))
		if ar > best:
			best = ar
			outer_cw = Geometry2D.is_polygon_clockwise(p)
	for p: PackedVector2Array in polys:
		if p.size() >= 3 and Geometry2D.is_polygon_clockwise(p) == outer_cw:
			draw_colored_polygon(p, color)
			calls += 1

static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5

## Chaikin: die Ecken abschneiden, `k` Durchgänge.
static func chaikin(p: Array, k := 3) -> Array:
	for _i in k:
		var q: Array = [p[0]]
		for i in range(p.size() - 1):
			var a: Vector2 = p[i]
			var b: Vector2 = p[i + 1]
			q.append(a * 0.75 + b * 0.25)
			q.append(a * 0.25 + b * 0.75)
		q.append(p[p.size() - 1])
		p = q
	return p

# ---------------------------------------------------------------- Weg

func _draw_weg(L: Dictionary, e: Dictionary, rng: RandomNumberGenerator) -> void:
	var cells: Array = e.get("weg", [])
	if cells.is_empty():
		return
	var ded: Array = []
	for c: Vector2i in cells:
		var p := pt(L, c, 0.86)
		if ded.is_empty() or p != ded[ded.size() - 1]:
			ded.append(p)
	if ded.size() < 2:
		return
	var w := maxf(3.0, float(L["zelle"]) * WEG_BREITE)
	var p := chaikin(ded, 3)
	var n := p.size()
	for k in 3:
		var off := float(k - 1) * w * 0.18
		var alpha := 1.0 if k == 1 else 0.55
		for j in 6:
			var i0 := j * (n - 1) / 6
			var i1 := (j + 1) * (n - 1) / 6
			if i1 <= i0:
				continue
			var t := (float(j) + 0.5) / 6.0
			var lw := maxf(0.8, w * (0.35 + 0.65 * pow(sin(t * PI), 0.6)) * (0.55 if k != 1 else 0.75))
			var line := PackedVector2Array()
			line.append(Vector2(p[i0].x, p[i0].y + off))
			for i in range(i0 + 1, i1 + 1):
				line.append(Vector2(p[i].x + rng.randf_range(-0.3, 0.3), p[i].y + off))
			_stroke(line, lw, Color(INK, alpha))

# ---------------------------------------------------------------- Striche

func _draw_strokes(L: Dictionary, e: Dictionary, stays: bool) -> void:
	var z := float(L["zelle"])
	for s: Dictionary in e.get("striche", []):
		if bool(s.get("bleibt", false)) != stays:
			continue
		var pts: Array = [pt(L, s["punkt"])]
		for c: Vector2i in s["zellen"]:
			pts.append(pt(L, c))
		_brush(pts, z * (STRICH_BREITE if stays else STRICH_BREITE_WEG))

## Kräftiger Strich: dünner Ansatz, voller Bauch, ausfransendes Ende (fünf Borsten).
func _brush(pts: Array, w: float) -> void:
	var n := pts.size()
	if n < 2:
		return
	var sub: Array = chaikin(pts, 2) if n > 2 else [pts[0], pts[n - 1]]
	var m := sub.size()
	for k in 5:
		var alpha := 1.0 if k == 2 else 0.5
		for j in 8:
			var i0 := j * (m - 1) / 8
			var i1 := (j + 1) * (m - 1) / 8
			if i1 <= i0 and m > 2:
				continue
			var t := (float(j) + 0.5) / 8.0
			var lw := w * (0.45 + 0.55 * sin(minf(1.0, t * 1.3 + 0.1) * PI * 0.92)) * (1.0 - absf(float(k - 2)) * 0.25)
			var a: Vector2
			var b: Vector2
			if m > 2:
				a = sub[i0]
				b = sub[i1]
			else:
				var d: Vector2 = pts[n - 1] - pts[0]
				a = pts[0] + d * (float(j) / 8.0)
				b = pts[0] + d * (float(j + 1) / 8.0)
			var oy := float(k - 2) * w * 0.06
			_stroke(PackedVector2Array([a + Vector2(0, oy), b + Vector2(0, oy)]), lw, Color(INK, alpha))

# ---------------------------------------------------------------- Echos und Tropfen

func _draw_echos(L: Dictionary, e: Dictionary, rng: RandomNumberGenerator) -> void:
	var z := float(L["zelle"])
	for ec: Dictionary in e.get("echos", []):
		var spec := ECHO_BLEIBT if bool(ec.get("bleibt", false)) else ECHO_GEHOLT
		_blot(pt(L, ec["zelle"], 0.62), z * spec.x, spec.y, rng)
	var tear: Variant = e.get("tropfen")
	if tear != null:
		var c := pt(L, tear)
		var r := z * TEAR_RADIUS
		draw_texture_rect(tear_tex(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
		calls += 1

## Tupfen mit Hof: weicher Hof (bis 2,2 Radien), unregelmäßiger Fleck, ein paar Spritzer.
func _blot(c: Vector2, r: float, a: float, rng: RandomNumberGenerator) -> void:
	draw_texture_rect(blot_halo(), Rect2(c - Vector2(r, r) * 2.2, Vector2(r, r) * 4.4), false, Color(1, 1, 1, a * 0.22))
	var ph := rng.randf_range(0.0, 6.28)
	var poly := PackedVector2Array()
	var n := 18
	for i in n:
		var t := float(i) / float(n) * TAU
		var rr := r * (0.9 + 0.08 * sin(2.0 * t + ph) + 0.06 * sin(5.0 * t + ph * 2.0) + 0.04 * sin(9.0 * t + ph * 3.0))
		poly.append(c + Vector2(cos(t) * rr, sin(t) * rr * 0.86))
	draw_colored_polygon(poly, Color(INK, a))
	for _i in rng.randi_range(1, 4):
		var t := rng.randf_range(0.0, 6.28)
		var d := r * rng.randf_range(1.25, 1.9)
		draw_circle(c + Vector2(cos(t) * d, sin(t) * d), r * rng.randf_range(0.07, 0.16), Color(INK, a))
	calls += 2
