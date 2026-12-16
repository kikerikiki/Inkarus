class_name OverviewCanvas
extends Control

## Lauf N1, Strang K: Die Weltkarte (Übersicht der fünf Welten). Ein Bild von unten
## (Welt 1) nach oben (Welt 5), je nach höchster freier Welt (weltkarte_1..5).
## Icons, Weg, Namen und Inky hängen an Bildkoordinaten (1080×1920).
##
## Lage: Das Bild füllt die Breite. Ist der Schirm breiter als 9:16 (3:4), ist das
## Bild höher als der Schirm und der Inhalt scrollt (MapScroll, Start: aktuelle Welt
## in der Mitte). Ist er schmaler (9:22), füllt das Bild die Höhe und wird an den
## Seiten gleichmäßig beschnitten. Die Koordinaten dieses Knotens sind die des
## Inhalts (x wie auf dem Schirm, y vom Bildanfang).

signal world_tapped(world: int)
## Das Freischalten ist durchgeblendet.
signal unlock_finished

const IMG := Vector2(1080.0, 1920.0)
## Icon-Mitten, Anteile von Breite und Höhe des Bilds.
const FRAC := {1: Vector2(0.30, 0.800), 2: Vector2(0.70, 0.645), 3: Vector2(0.30, 0.490),
	4: Vector2(0.70, 0.335), 5: Vector2(0.32, 0.195)}   # Lauf N2: Welt 5 von 0,175 auf 0,195 (Kopfzeile)
const TAP_R := 150.0          # Tippfläche: Kreis um die Icon-Mitte (Bildpunkte)
const NAME_DY := 150.0        # Grundlinie des Namens unter der Mitte
const SUB_DY := 200.0         # Grundlinie der Zeile darunter
const STAND := Vector2(150.0, 150.0)   # Inky: zur Bildmitte hin, tiefer
const FADE := 1.4             # Überblendung beim Freischalten
const FADE_CALM := 0.5        # bei „Bewegung reduzieren“
const BG := "res://textures/map/weltkarte/weltkarte_%d.webp"
const DOT_STEP := 36.0        # Abstand der Tupfer auf dem Weg (Bildpunkte)
const DOT_PX := 26.0
const NAME_FS := 30
const SUB_FS := 20
const INKY_PX := 84.0         # Höhe Inkys bei s = 2/3 (9:16 auf 720 breit)
const DOT_KEEP := 172.0       # so nah an einer Icon-Mitte steht kein Tupfer

var map: WorldMap
var view := Vector2.ZERO
var s := 1.0                  # Bildpunkt -> Bühneneinheit
var ox := 0.0                 # Versatz des Bilds nach links (beschnitten: negativ)
var progress := 1             # höchste freie Welt (bestimmt das Bild)
var fresh: Array = []         # Welten, die jetzt zum ersten Mal frei gezeigt werden
var blend := 1.0:
	set(v):
		blend = v
		_apply_blend()
var unlock_done := false
var icons: Dictionary = {}
var _bg_old: TextureRect
var _bg_new: TextureRect
var _labels: Control
var _shown_old := 1
var _routes: Dictionary = {}  # w -> PackedVector2Array: Weg von Welt w-1 nach w (Standplatz zu Standplatz)
var _dots: Dictionary = {}    # w -> PackedVector2Array: Tupfer (gefiltert)
var _unlock_tween: Tween

# ---------------------------------------------------------------- Lage

static func built(w: int) -> bool:
	return not LevelCatalog.ids_for_world(w).is_empty()

static func is_open(w: int) -> bool:
	return built(w) and LevelCatalog.world_unlocked(w)

static func highest_open() -> int:
	var hi := 1
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		if is_open(w):
			hi = w
	return hi

## Baut alles für einen Schirm von `v` auf. Beim ersten Mal auch die Bilder.
func setup(v: Vector2) -> void:
	name = "Overview"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress = highest_open()
	fresh = []
	if not GameState.test_active():
		for w in range(2, progress + 1):
			if is_open(w) and not GameState.unlock_seen(w):
				fresh.append(w)
	blend = 0.0 if not fresh.is_empty() else 1.0
	_shown_old = clampi(int(fresh.min()) - 1 if not fresh.is_empty() else progress, 1, progress)
	var calm := bool(GameState.setting("reduce_motion"))
	_bg_old = _bg_rect("BackgroundOld", _shown_old) if not fresh.is_empty() else null
	_bg_new = _bg_rect("Background", progress)
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		var open := is_open(w)
		var ic := WorldIcon.new()
		ic.z_index = 1
		ic.setup(w, open, fresh.has(w), open and not calm)
		icons[w] = ic
		add_child(ic)
	_labels = _LabelLayer.new()
	_labels.name = "Labels"
	_labels.set("owner_canvas", self)
	_labels.z_index = 2
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_labels)
	layout(v)
	_apply_blend()

func _bg_rect(nm: String, n: int) -> TextureRect:
	var r := TextureRect.new()
	r.name = nm
	r.texture = load(BG % n) as Texture2D
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.show_behind_parent = true
	add_child(r)
	return r

## Rechnet die Lage für Schirmgröße `v` neu. Gibt zurück, ob sie sich geändert hat.
func layout(v: Vector2) -> bool:
	if v == view and _routes.size() > 0:
		return false
	view = v
	s = maxf(v.x / IMG.x, v.y / IMG.y)
	ox = (v.x - IMG.x * s) * 0.5
	var h := maxf(v.y, snappedf(IMG.y * s, 0.01))
	custom_minimum_size = Vector2(v.x, h)
	size = Vector2(v.x, h)
	for r: TextureRect in [_bg_old, _bg_new]:
		if r != null:
			r.position = Vector2(ox, 0.0)
			r.size = IMG * s
	for w: int in icons.keys():
		var ic: WorldIcon = icons[w]
		ic.position = center_of(w)
		ic.scale = Vector2(s, s)
	_labels.position = Vector2.ZERO
	_labels.size = size
	_build_routes()
	queue_redraw()
	_labels.queue_redraw()
	return true

func to_canvas(p: Vector2) -> Vector2:
	return Vector2(p.x * s + ox, p.y * s)

func center_of(w: int) -> Vector2:
	return to_canvas((FRAC[w] as Vector2) * IMG)

## Inkys Füße: neben dem Icon, zur Bildmitte hin, etwas tiefer.
func stand_point(w: int) -> Vector2:
	var c: Vector2 = (FRAC[w] as Vector2) * IMG
	var dir := 1.0 if c.x < IMG.x * 0.5 else -1.0
	return to_canvas(c + Vector2(STAND.x * dir, STAND.y))

## Quadrat um die Tippfläche (Kreis r = 150 Bildpunkte).
func picture_rect(w: int) -> Rect2:
	var r := TAP_R * s
	return Rect2(center_of(w) - Vector2(r, r), Vector2(r, r) * 2.0)

## Sichtbarer Teil des Icons (freie Welt: die ganze Folge, gesperrte: die Skizze), in Inhaltskoordinaten.
func body_rect(w: int) -> Rect2:
	var b: Rect2 = WorldIconRuns.BODY[w] if is_open(w) else WorldIconRuns.SKETCH_BODY[w]
	var k := s * WorldIcon.scale_of(w, is_open(w))   # Lauf N6: Dateien in halber Auflösung, im Spiel größer
	return Rect2(center_of(w) + (b.position - WorldIcon.origin_of(w, is_open(w))) * k, b.size * k)

func tap_radius() -> float:
	return TAP_R * s

func name_of(w: int) -> String:
	return WorldInfo.name_of(w)

## Welt in diesem Augenblick frei? (Eine neu frei werdende Welt ab der Mitte der Blende.)
func shown_open(w: int) -> bool:
	return is_open(w) and (not fresh.has(w) or blend >= 0.5)

## Zeile unter dem Namen: Sterne, Bedingung oder „noch nicht gebaut“.
func sub_of(w: int) -> String:
	if not built(w):
		return Lang.t("OV_NOT_BUILT")
	if not shown_open(w):
		var block := LevelCatalog.blocking_world(w)
		return Lang.t("OV_AFTER_WORLD") % (block if block > 0 else w - 1)
	var stars := WorldInfo.stars_of(w)
	return Lang.t("STARS_OF") % [stars.x, stars.y]

func _fonts() -> Array:
	return [load(UiKit.BUTTON_FONT) as Font, get_theme_default_font()]

## Fläche von Name und Zeile darunter (samt Stern davor).
func label_rect(w: int) -> Rect2:
	var c := center_of(w)
	var f := _fonts()
	var ts: Vector2 = (f[0] as Font).get_string_size(name_of(w), HORIZONTAL_ALIGNMENT_CENTER, -1, NAME_FS)
	var ss: Vector2 = (f[1] as Font).get_string_size(sub_of(w), HORIZONTAL_ALIGNMENT_CENTER, -1, SUB_FS)
	var half := maxf(ts.x * 0.5, ss.x * 0.5 + (36.0 if shown_open(w) else 0.0))
	var top := c.y + NAME_DY * s - 26.0
	return Rect2(c.x - half, top, half * 2.0, c.y + SUB_DY * s + 8.0 - top)

func place(inky: AnimatedSprite2D, w: int) -> void:
	inky.position = stand_point(w)
	if not inky.has_meta("base_scale"):
		inky.set_meta("base_scale", inky.scale)
	inky.scale = (inky.get_meta("base_scale") as Vector2) * (s / (2.0 / 3.0))
	queue_redraw()

## Wie weit der Inhalt scrollen darf.
func scroll_limit() -> float:
	return maxf(0.0, size.y - view.y)

## Scrollstand, bei dem die Mitte der Welt `w` in der Schirmmitte liegt.
func scroll_for(w: int) -> float:
	return clampf(center_of(w).y - view.y * 0.5, 0.0, scroll_limit())

# ---------------------------------------------------------------- Weg

## Weg von Welt w-1 nach w, von Standplatz zu Standplatz: eine geschwungene
## Linie (S-Kurve), in Bildpunkten.
static func curve(a: Vector2, b: Vector2) -> PackedVector2Array:
	var dx := signf(b.x - a.x)
	if dx == 0.0:
		dx = 1.0
	var h := b.y - a.y
	var c1 := a + Vector2(dx * 120.0, h * 0.28)
	var c2 := b + Vector2(-dx * 120.0, -h * 0.28)
	var pts := PackedVector2Array()
	var n := 96
	for i in n + 1:
		var t := float(i) / float(n)
		var u := 1.0 - t
		pts.append(u * u * u * a + 3.0 * u * u * t * c1 + 3.0 * u * t * t * c2 + t * t * t * b)
	return pts

func _stand_img(w: int) -> Vector2:
	var c: Vector2 = (FRAC[w] as Vector2) * IMG
	return c + Vector2(STAND.x * (1.0 if c.x < IMG.x * 0.5 else -1.0), STAND.y)

func _build_routes() -> void:
	_routes.clear()
	_dots.clear()
	var rects: Array = []
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		rects.append(label_rect(w).grow(10.0))
	for w in range(2, LevelCatalog.WORLD_COUNT + 1):
		var img_pts := curve(_stand_img(w - 1), _stand_img(w))
		var pts := PackedVector2Array()
		for p in img_pts:
			pts.append(to_canvas(p))
		_routes[w] = pts
		# Tupfer in gleichen Abständen, nicht auf Icons und Namen
		var dots := PackedVector2Array()
		var step := DOT_STEP * s
		var acc := 0.0
		var prev := pts[0]
		dots.append(prev)
		for i in range(1, pts.size()):
			acc += pts[i].distance_to(prev)
			prev = pts[i]
			if acc >= step:
				acc = 0.0
				dots.append(pts[i])
		var kept := PackedVector2Array()
		var k := 0
		for p in dots:
			k += 1
			var bad := false
			for v in range(1, LevelCatalog.WORLD_COUNT + 1):
				if p.distance_to(center_of(v)) < DOT_KEEP * s or (rects[v - 1] as Rect2).has_point(p):
					bad = true
					break
			if not bad:
				kept.append(p + Vector2(WallPainter._hs(w, k, 21), WallPainter._hs(k, w, 23)) * 4.0 * s)
		_dots[w] = kept

## Weg von Welt `a` nach `b` (auch über mehrere Welten), in Inhaltskoordinaten.
func route(a: int, b: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if a == b:
		out.append(stand_point(a))
		return out
	var step := 1 if b > a else -1
	var w := a
	while w != b:
		var seg: PackedVector2Array = _routes[w + 1] if step > 0 else _routes[w]
		var pts := PackedVector2Array()
		if step > 0:
			pts = seg
		else:
			for i in range(seg.size() - 1, -1, -1):
				pts.append(seg[i])
		for i in pts.size():
			if out.is_empty() or i > 0:
				out.append(pts[i])
		w += step
	return out

## Länge eines Linienzugs.
static func length_of(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l

## Punkt bei Anteil t (0..1) der Länge und die Richtung dort.
static func along(pts: PackedVector2Array, t: float) -> Dictionary:
	var total := length_of(pts)
	var want := clampf(t, 0.0, 1.0) * total
	var acc := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i].distance_to(pts[i - 1])
		if acc + seg >= want and seg > 0.0:
			var f := (want - acc) / seg
			return {"pos": pts[i - 1].lerp(pts[i], f), "dir": (pts[i] - pts[i - 1]) / seg}
		acc += seg
	return {"pos": pts[pts.size() - 1], "dir": Vector2.RIGHT}

# ---------------------------------------------------------------- Tippen

func tap(at: Vector2) -> void:
	var best := 0
	var best_d := tap_radius()
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		var d := at.distance_to(center_of(w))
		if d < best_d:
			best_d = d
			best = w
	if best > 0:
		world_tapped.emit(best)

# ---------------------------------------------------------------- Freischalten

## Alte Karte, dann in 1,4 s zur neuen; Icon Skizze → gemalt, Weg blass → Tinte.
## Nur einmal je Welt: Der Spielstand merkt sich, was gezeigt wurde.
func play_unlock() -> void:
	if fresh.is_empty():
		return
	var calm := bool(GameState.setting("reduce_motion"))
	_unlock_tween = create_tween()
	_unlock_tween.tween_interval(0.3 if calm else 0.6)
	_unlock_tween.tween_callback(func() -> void:
		for w: int in fresh:
			GameState.mark_unlock_seen(w))
	_unlock_tween.tween_property(self, "blend", 1.0, FADE_CALM if calm else FADE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_unlock_tween.tween_callback(func() -> void:
		unlock_done = true
		unlock_finished.emit())

func _apply_blend() -> void:
	if _bg_new != null:
		_bg_new.modulate.a = blend if _bg_old != null else 1.0
	for w: int in icons.keys():
		var ic: WorldIcon = icons[w]
		if fresh.has(w):
			ic.set_painted(blend)
	queue_redraw()
	if _labels != null:
		_labels.queue_redraw()

# ---------------------------------------------------------------- Zeichnen

## Deckkraft der Tinte auf dem Weg nach Welt w (0 = nur Bleistift).
func ink_alpha(w: int) -> float:
	if not (is_open(w) and is_open(w - 1)):
		return 0.0
	return blend if fresh.has(w) else 1.0

func _draw() -> void:
	var px := DOT_PX * s * 1.0
	for w: int in _dots.keys():
		var a := ink_alpha(w)
		var k := 0
		for p: Vector2 in _dots[w]:
			k += 1
			if a > 0.01:
				draw_texture_rect(WorldMap.dot_tex(w + k), Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false,
					Color(1, 1, 1, 0.96 * a))
			if a < 0.99:
				draw_arc(p, px * 0.42, 0.0, TAU, 18, Color(0.33, 0.33, 0.4, 0.5 * (1.0 - a)), 1.6)

## Namen und Sterne, über Icons und Weg.
class _LabelLayer:
	extends Control
	var owner_canvas: OverviewCanvas

	func _draw() -> void:
		var oc := owner_canvas
		if oc == null:
			return
		var f := oc._fonts()
		var bold: Font = f[0]
		var font: Font = f[1]
		var ink := UiKit.COLOR_INK
		for w in range(1, LevelCatalog.WORLD_COUNT + 1):
			var c := oc.center_of(w)
			var open := oc.shown_open(w)
			var nm := oc.name_of(w)
			var ts := bold.get_string_size(nm, HORIZONTAL_ALIGNMENT_CENTER, -1, OverviewCanvas.NAME_FS)
			var at := c + Vector2(-ts.x * 0.5, OverviewCanvas.NAME_DY * oc.s)
			_text(bold, at, nm, OverviewCanvas.NAME_FS, Color(ink, 1.0 if open else 0.75), 6)
			var sub := oc.sub_of(w)
			var ss := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, OverviewCanvas.SUB_FS)
			var at2 := c + Vector2(-ss.x * 0.5, OverviewCanvas.SUB_DY * oc.s)
			_text(font, at2, sub, OverviewCanvas.SUB_FS, Color(ink, 0.9), 5)
			if open:
				draw_texture_rect(WorldMap.star_tex(1, true),
					Rect2(at2 + Vector2(-36.0, -17.0), Vector2(34, 34)), false)

	## Schrift mit dünnem hellem Papierrand, auf jedem Grund lesbar.
	func _text(font: Font, at: Vector2, text: String, fs: int, color: Color, rim: int) -> void:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, rim, Color(UiKit.COLOR_PAPER, 0.95))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

## Kleiner weicher Schatten unter Inky (hängt an seinen Füßen).
class InkyShadow:
	extends Node2D

	func _draw() -> void:
		for i in 5:
			var f := 1.0 - float(i) / 5.0
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, 30.0 * f + 6.0, Color(0.05, 0.04, 0.08, 0.075))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
