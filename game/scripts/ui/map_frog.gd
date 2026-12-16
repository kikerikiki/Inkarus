class_name MapFrog
extends Node2D

## Lauf N5, Strang M (5.3): Der glückliche Frosch auf dem Seerosenblatt der Levelkarte von Welt 5.
## 12 Bilder, 300 x 300, 10 fps (`textures/map/frosch/`), Fuß-Mitte unten bei (150, 264). Der
## Knoten steht auf dem Fußpunkt und ist so groß skaliert wie die Karte (Bildkoordinaten der
## Karte). Unter ihm liegt sein weicher Schatten auf dem Blatt. Antippen: ein zusätzlicher
## Hüpfer und leises Quaken (Slot `frog_quak`). „Bewegung reduzieren“: er steht still im
## ersten Bild, ein Tipp quakt nur, ohne Hüpfer.

const DIR := "res://textures/map/frosch/"
const FRAME_COUNT := 12
const FPS := 10.0
const FRAME_SIZE := Vector2(300, 300)
const FOOT := Vector2(150, 264)
## Hüpfer: Höhe in Kartenbildpunkten (vor der Skalierung) und Dauer.
const HOP_HEIGHT := 95.0
const HOP_SECONDS := 0.6
## Tippfläche: der Körper im Bild, relativ zum Fußpunkt.
const HIT := Rect2(-92, -176, 196, 190)
const SHADOW := Color(0.05, 0.16, 0.10)

static var _frames: Array[Texture2D] = []

var clock := 0.0
## 0..1 während eines Hüpfers, sonst -1.
var hop_t := -1.0
var hops := 0
var _gain := 1.0

static func frames() -> Array[Texture2D]:
	if _frames.is_empty():
		for i in FRAME_COUNT:
			_frames.append(load("%s%02d.webp" % [DIR, i]) as Texture2D)
	return _frames

func _init() -> void:
	name = "Frog"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func frame_index() -> int:
	if ObjectArt.reduced():
		return 0
	return int(clock * FPS) % FRAME_COUNT

## Höhe des Hüpfers jetzt (Bildpunkte der Karte, nach oben positiv).
func lift() -> float:
	if hop_t < 0.0:
		return 0.0
	return HOP_HEIGHT * 4.0 * hop_t * (1.0 - hop_t)

## Tippt jemand hierher (Ort im Inhalt der Karte)?
func hits(at: Vector2) -> bool:
	var local := (at - position) / maxf(scale.x, 0.0001)
	return HIT.grow(14.0 / maxf(scale.x, 0.0001)).has_point(local)

## Der extra Hüpfer samt Quaken. Läuft schon einer, passiert nichts (false).
func hop() -> bool:
	if hop_t >= 0.0:
		return false
	hops += 1
	SoundBank.play("frog_quak")
	if not ObjectArt.reduced():
		hop_t = 0.0
		set_process(true)
	return true

func step(dt: float) -> void:
	if not ObjectArt.reduced():
		clock += dt
	if hop_t >= 0.0:
		hop_t += dt / HOP_SECONDS
		if hop_t >= 1.0:
			hop_t = -1.0
	queue_redraw()
	if ObjectArt.reduced() and hop_t < 0.0:
		set_process(false)

func _process(delta: float) -> void:
	step(minf(delta, 0.1))

func _ready() -> void:
	set_process(not ObjectArt.reduced())

func _draw() -> void:
	var up := lift()
	# Schatten auf dem Blatt: bleibt am Boden, wird beim Hüpfen kleiner und blasser.
	var shrink := 1.0 - 0.35 * (up / HOP_HEIGHT)
	var fade := 1.0 - 0.5 * (up / HOP_HEIGHT)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.26))
	for q in 4:
		var r := (88.0 - float(q) * 17.0) * shrink
		draw_circle(Vector2.ZERO, r, Color(SHADOW, 0.10 * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tex := frames()[frame_index()]
	if tex == null:
		return
	# Beim Hüpfen leicht gestreckt (oben) und beim Landen gedrückt.
	var squash := 1.0
	if hop_t >= 0.0:
		squash = 1.0 + 0.07 * sin(hop_t * PI) - 0.10 * maxf(0.0, 1.0 - hop_t * 7.0) \
			- 0.10 * maxf(0.0, (hop_t - 0.88) * 8.0)
	draw_set_transform(Vector2(0.0, -up), 0.0, Vector2(1.0 / squash, squash))
	draw_texture(tex, -FOOT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
