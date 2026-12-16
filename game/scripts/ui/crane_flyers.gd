class_name CraneFlyers
extends Node2D

## Lauf N5, Strang M (5.2): Welt 3 „Origami“, Levelkarte. Alle 4 bis 8 s fliegt ein Kranich
## quer über die Karte, in leicht welliger Bahn, Größe 0,6 bis 1,1 (Lauf N6: größer), voll deckend
## (Lauf N6: vorher 85 %), mit einem weichen, leicht versetzten Schatten in dunklem Blaugrau (25 %),
## gespiegelt je nach Richtung (das Bild blickt nach links), höchstens drei zugleich. Die
## Flügelschlag-Schleife (12 Bilder, 260 x 220, 12 fps) liegt in `textures/map/kranich/`.
## Der Kranich fliegt im Inhalt der Karte (er scrollt mit) auf Höhe des gerade sichtbaren
## Teils; er liegt über dem Weltbild und unter Weg, Klecksen und Bedienelementen.
## „Bewegung reduzieren“: Es fliegt keiner. Reine Darstellung, nichts im Spielstand.

const DIR := "res://textures/map/kranich/"
const FRAME_COUNT := 12
const FPS := 12.0
const FRAME_SIZE := Vector2(260, 220)
const GAP_MIN := 4.0
const GAP_MAX := 8.0
const FIRST_GAP := 1.5
const SCALE_MIN := 0.6
const SCALE_MAX := 1.1
const ALPHA := 1.0
## Schatten (Lauf N6, E): dunkles Blaugrau, 25 % insgesamt, versetzt nach rechts unten (je Größe des
## Kranichs), weich durch drei übereinander liegende, wachsende Schichten.
const SHADOW_COLOR := Color(0.16, 0.22, 0.30)
const SHADOW_ALPHA := 0.25
const SHADOW_OFFSET := Vector2(12.0, 18.0)
const SHADOW_LAYERS := [[1.0, 0.45], [1.07, 0.33], [1.15, 0.22]]   # [Größe, Anteil von SHADOW_ALPHA]
const MAX_AT_ONCE := 3
## Dauer einer Überquerung (je kleiner der Kranich, desto langsamer wirkt er; die Zeit bleibt).
const CROSS_MIN := 7.5
const CROSS_MAX := 10.5
const WAVE_AMP_MIN := 14.0
const WAVE_AMP_MAX := 34.0
const WAVE_LEN_MIN := 300.0
const WAVE_LEN_MAX := 480.0
## So weit unter dem oberen Rand des sichtbaren Teils (Kopfzeile) und über dem unteren (Leiste).
const BAND_TOP := 150.0
const BAND_BOTTOM := 330.0

static var _frames: Array[Texture2D] = []

## Sichtbarer Teil des Inhalts (Rect2 im Inhalt der Karte); ohne: die ganze Karte.
var scroll_view: Callable
var width := 720.0
var height := 1280.0
## Alle, die gerade fliegen: {"x", "y0", "dir", "scale", "amp", "len", "phase", "t", "dur", "frame0"}.
var flying: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _next := FIRST_GAP
## Zeit seit dem Start und die Zeitpunkte, an denen einer losgeflogen ist (Tests).
var clock := 0.0
var spawn_times: Array[float] = []
## Aus: Es werden keine neuen geschickt (Tests).
var enabled := true

func _init() -> void:
	rng.randomize()

static func frames() -> Array[Texture2D]:
	if _frames.is_empty():
		for i in FRAME_COUNT:
			_frames.append(load("%s%02d.webp" % [DIR, i]) as Texture2D)
	return _frames

func setup(p_width: float, p_height: float) -> void:
	name = "Flyers"
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	width = p_width
	height = p_height

func count() -> int:
	return flying.size()

## Schickt einen Kranich los (Tests und der Zeitgeber). Gibt ihn zurück, oder {} bei Höchstzahl.
func spawn() -> Dictionary:
	if flying.size() >= MAX_AT_ONCE:
		return {}
	var sc := rng.randf_range(SCALE_MIN, SCALE_MAX)
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var band := _band()
	var lo := band.position.y + BAND_TOP
	var hi := maxf(lo + 60.0, band.end.y - BAND_BOTTOM)
	var c := {
		"x": 0.0, "y0": rng.randf_range(lo, hi), "dir": dir, "scale": sc,
		"amp": rng.randf_range(WAVE_AMP_MIN, WAVE_AMP_MAX), "len": rng.randf_range(WAVE_LEN_MIN, WAVE_LEN_MAX),
		"phase": rng.randf() * TAU, "t": 0.0, "dur": rng.randf_range(CROSS_MIN, CROSS_MAX),
		"frame0": rng.randi() % FRAME_COUNT,
	}
	c["x"] = _x_of(c, 0.0)
	flying.append(c)
	spawn_times.append(clock)
	return c

func _band() -> Rect2:
	if scroll_view.is_valid():
		return scroll_view.call()
	return Rect2(0, 0, width, height)

## Waagerechte Lage: von außerhalb des einen Rands bis außerhalb des anderen.
func _x_of(c: Dictionary, t: float) -> float:
	var half := FRAME_SIZE.x * float(c["scale"]) * 0.5
	var from := -half if float(c["dir"]) > 0.0 else width + half
	var to := width + half if float(c["dir"]) > 0.0 else -half
	return lerpf(from, to, clampf(t / float(c["dur"]), 0.0, 1.0))

## Wird dieser Kranich gespiegelt gezeichnet? Das Bild blickt nach links: ja, wenn er nach rechts fliegt.
static func is_flipped(c: Dictionary) -> bool:
	return float(c["dir"]) > 0.0

func y_of(c: Dictionary) -> float:
	return float(c["y0"]) + float(c["amp"]) * sin(float(c["phase"]) + float(c["x"]) / float(c["len"]) * TAU)

## Ein Schritt der Zeit (auch von Tests mit festen Schritten aufgerufen).
func step(dt: float) -> void:
	if ObjectArt.reduced():
		flying.clear()
		queue_redraw()
		return
	clock += dt
	var keep: Array[Dictionary] = []
	for c in flying:
		c["t"] = float(c["t"]) + dt
		c["x"] = _x_of(c, float(c["t"]))
		if float(c["t"]) < float(c["dur"]):
			keep.append(c)
	flying = keep
	if enabled:
		_next -= dt
		if _next <= 0.0:
			if flying.size() < MAX_AT_ONCE:
				spawn()
				_next = rng.randf_range(GAP_MIN, GAP_MAX)
			else:
				_next = 0.5       # voll: gleich noch einmal versuchen
	queue_redraw()

func _process(delta: float) -> void:
	step(minf(delta, 0.1))

func _draw() -> void:
	var fr := frames()
	for c in flying:
		var sc := float(c["scale"])
		var size := FRAME_SIZE * sc
		var idx := (int(float(c["t"]) * FPS) + int(c["frame0"])) % FRAME_COUNT
		var tex := fr[idx]
		if tex == null:
			continue
		var at := Vector2(float(c["x"]), y_of(c))
		# Das Bild blickt nach links: nach rechts gespiegelt.
		var rect := Rect2(at - size * 0.5, size)
		if is_flipped(c):
			draw_set_transform(Vector2(at.x, 0.0), 0.0, Vector2(-1, 1))
			rect = Rect2(Vector2(-size.x * 0.5, at.y - size.y * 0.5), size)
		else:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# erst der weiche Schatten (versetzt, gleich gespiegelt), dann der Kranich
		var flip := -1.0 if is_flipped(c) else 1.0
		for layer: Array in SHADOW_LAYERS:
			var grow := float(layer[0])
			var shadow_size := size * grow
			var mid := rect.get_center() + Vector2(SHADOW_OFFSET.x * flip, SHADOW_OFFSET.y) * sc
			var sr := Rect2(mid - shadow_size * 0.5, shadow_size)
			var sc_col := Color(SHADOW_COLOR.r, SHADOW_COLOR.g, SHADOW_COLOR.b, SHADOW_ALPHA * float(layer[1]))
			draw_texture_rect(tex, sr, false, sc_col)
		draw_texture_rect(tex, rect, false, Color(1, 1, 1, ALPHA))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
