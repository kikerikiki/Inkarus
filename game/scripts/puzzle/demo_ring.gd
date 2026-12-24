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
var time := TIME
var _t := 0.0

## Lauf N16 D4: dasselbe Bild wie der Ring am Tropfen (PaperArt.ring_tex): heller Ring mit weichen Kanten,
## außen der dunkle Saum `#3a3a4a` in halber Deckkraft, gleich breit.
static func ring_tex() -> Texture2D:
	return PaperArt.ring_tex()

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
