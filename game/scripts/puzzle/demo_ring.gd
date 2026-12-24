class_name DemoRing
extends Node2D

## Lauf N15, C („Lösung zeigen“): Vor einem Wurf oder Einsaugen leuchtet das Ziel kurz auf: ein weicher,
## matter Ring (wie beim Tropfen, `#fffaec`) mit dünnem Saum `#3a3a4a` (halbe Deckkraft), damit man ihn auch
## auf hellem Papier sieht. Er weitet sich und verblasst am Ende. „Bewegung reduzieren“: Er steht still.
## Reine Darstellung.

const TIME := 0.4
const FROM := 26.0      ## Durchmesser am Anfang (Pixel der Bühne)
const TO := 58.0
const STILL := 50.0     ## Durchmesser bei „Bewegung reduzieren“
const LIGHT := Color(1.0, 0.98, 0.925)
const RIM := Color(0.227, 0.227, 0.29, 0.5)   ## #3a3a4a, halbe Deckkraft

var time := TIME
var _t := 0.0

static var _tex: Texture2D

## Heller Ring mit weichen Kanten, außen der dünne dunkle Saum; aus einem Verlauf, kein Vektorstrich.
static func ring_tex() -> Texture2D:
	if _tex == null:
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(float(x) + 0.5 - n * 0.5, float(y) + 0.5 - n * 0.5).length() / (n * 0.5)
				var a := _soft(1.0 - clampf(absf(d - 0.80) / 0.13, 0.0, 1.0))
				var rim := _soft(1.0 - clampf(absf(d - 0.91) / 0.08, 0.0, 1.0)) * RIM.a
				# Der Saum liegt unter dem hellen Ring.
				var out := a + rim * (1.0 - a)
				var col := LIGHT
				if out > 0.0:
					col = Color(RIM, 1.0).lerp(LIGHT, a / out)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, out))
		_tex = ImageTexture.create_from_image(img)
	return _tex

static func _soft(v: float) -> float:
	return v * v * (3.0 - 2.0 * v)

func _process(delta: float) -> void:
	_t += delta
	if _t >= time:
		queue_free()
		return
	queue_redraw()

func diameter() -> float:
	if ObjectArt.reduced():
		return STILL
	var u := clampf(_t / time, 0.0, 1.0)
	return lerpf(FROM, TO, 1.0 - (1.0 - u) * (1.0 - u))

func _draw() -> void:
	var u := clampf(_t / time, 0.0, 1.0)
	var alpha := minf(1.0, u / 0.15) * (1.0 - _soft(clampf((u - 0.7) / 0.3, 0.0, 1.0)))
	if ObjectArt.reduced():
		alpha = 1.0
	var d := diameter()
	draw_texture_rect(ring_tex(), Rect2(-Vector2(d, d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, alpha))
