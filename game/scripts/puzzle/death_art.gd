class_name DeathArt
extends RefCounted

## Lauf T6, B3: Tod und Neustart. Jede Welt hat ihren Tod, jeder dauert unter
## 0,4 s, danach beginnt der Raum sofort neu (LevelAnimator._death):
##
##   Welt 1  verblassen   in 0,35 s durchsichtig, dabei leicht größer (im Code)
##   Welt 2  zerplatzen   (LevelAnimator, "burst")
##   Welt 3  zerknittern  `tod_knitter` (8 Bilder), in der Skin-Farbe wie die
##                        anderen Tode
##   Welt 4  zerfließen   `tod_regen`; im Dunkel schließen: `tod_dunkel`
##   Welt 5  in einen Strich übergehen: `tod_tusche`
##
## Kein Todeszähler, kein Vorwurf, nirgends: Es gibt keine Anzeige, keine
## Statistik und keinen Text zu Toden (tools/dev/bilder_view_test.gd sucht
## nach). Der Zug zurück bleibt.

## Länger darf kein Tod dauern (Sekunden, bei normalem Tempo).
const MAX := 0.38
## Streifen-Tode laufen in dieser Zeit (schneller als ihre fps, wenn nötig).
const STRIP_TIME := 0.34
const FADE_TIME := 0.35
## Beim Verblassen wird Inky um diesen Faktor größer.
const FADE_GROW := 1.12
const KNITTER := "tod_knitter"

## Abspielfaktor, damit `frames` Bilder des Streifens höchstens STRIP_TIME dauern.
static func strip_speed(strip: String, frames: int) -> float:
	var natural := float(frames) / ObjectArt.fps(strip)
	return maxf(1.0, natural / STRIP_TIME)

## Welt 1: Inky verblasst. Kein Spritzer, kein Funken: Er wird durchsichtig und
## ein wenig größer. Bei „Bewegung reduzieren“ nur durchsichtig, kürzer.
static func fade(tw: Tween, spr: AnimatedSprite2D, base: Vector2, sx: float) -> void:
	if ObjectArt.reduced():
		tw.tween_property(spr, "modulate:a", 0.0, 0.2)
		return
	tw.tween_property(spr, "modulate:a", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(spr, "scale",
		Vector2(absf(base.x) * FADE_GROW * sx, absf(base.y) * FADE_GROW), FADE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Welt 3: Inky zerknittert (`tod_knitter`) an seiner Stelle, sein eigenes Bild
## ist weg. Rückgabe: Dauer in Sekunden.
static func knitter(room: RoomView, field_pos: Vector2, facing: int) -> float:
	var fx := StripSprite.make(KNITTER, field_pos)
	fx.name = "TodKnitter"
	fx.scale.x = float(facing)
	fx.material = Skins.material()   # in der Farbe des Skins, wie Inky
	fx.set_meta("dissolving", true)
	room._objects.add_child(fx)
	var n := ObjectArt.frames(KNITTER)
	if ObjectArt.reduced():
		fx.still(n - 1)
		return 0.25
	var sp := strip_speed(KNITTER, n)
	fx.once(PackedInt32Array(range(n)), func() -> void:
		var tw := fx.create_tween()
		tw.tween_property(fx, "modulate:a", 0.0, 0.05)
		tw.tween_callback(fx.queue_free), sp)
	return float(n) / ObjectArt.fps(KNITTER) / sp
