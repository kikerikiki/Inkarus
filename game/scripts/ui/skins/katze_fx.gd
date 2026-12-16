extends SkinFx

## Effekt des Skins Neun Leben (Lauf N6): die Pfotenspur. Beim Laufen im Raum lässt Inky kurz blasse
## Pfotenabdrücke zurück: klein, grau, 40 % Deckkraft, in 1,2 s verblasst. Sie liegen auf dem Boden des
## Raums (RoomView.floor_stains) und damit UNTER allen Zellen und Objekten (Kisten, Türen, Echos ...), nie
## darüber, und bleiben an ihrem Ort, wenn Inky weiterläuft. Abwechselnd links und rechts der Laufbahn,
## mit der Zehenseite in Laufrichtung.
## Nur im Raum (nicht auf Karten und in Menüs), nur beim Laufen (`run`). „Bewegung reduzieren“: keine
## Spur (der Haken `_tick` läuft dann nie). Die Abdrücke sind gezeichnet (Ellipsen), nicht aus Bildern.

## Weg in Raumpixeln (Zelle 72), nach dem der nächste Abdruck kommt; Abstand zur Laufbahn
const STEP := 21.0
const SIDE := 4.0
const FADE := 1.2
const OPACITY := 0.4
const TONE := Color(0.46, 0.46, 0.5)
## Höchstens so viele Abdrücke zugleich (Schutz)
const MAX_PAWS := 24

var _last := Vector2.INF
var _walked := 0.0
var _left := false
var _count := 0

func _setup() -> void:
	behind = true
	animates = true

func _on_frame(anim_name: StringName, _src_frame: int) -> void:
	if anim_name != &"run":
		_last = Vector2.INF
		_walked = 0.0

func _tick(_delta: float) -> void:
	if not is_level() or scene == null or animation() != &"run" or not spr.is_playing():
		_last = Vector2.INF
		return
	var room: Node2D = scene.current_room()
	if room == null or room.get("floor_stains") == null:
		return
	var holder: Node2D = room.floor_stains
	var here := holder.to_local(to_global(foot_point()))
	if _last == Vector2.INF:
		_last = here
		return
	var move := here - _last
	_walked += move.length()
	_last = here
	if _walked < STEP or move.length() < 0.01 or _count >= MAX_PAWS:
		return
	_walked = 0.0
	_left = not _left
	var dir := move.normalized()
	var side := Vector2(-dir.y, dir.x) * (SIDE if _left else -SIDE)
	var paw := Paw.new()
	paw.position = here + side
	paw.rotation = dir.angle()
	paw.modulate.a = OPACITY
	holder.add_child(paw)
	_count += 1
	var tw := paw.create_tween()
	tw.tween_property(paw, "modulate:a", 0.0, FADE)
	tw.tween_callback(func() -> void:
		_count = maxi(0, _count - 1)
		paw.queue_free())

## Ein Abdruck: Ballen und vier Zehen, die Zehen zeigen nach +x (Laufrichtung).
class Paw:
	extends Node2D
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_ellipse(Vector2(-1.2, 0.0), Vector2(2.6, 2.1))
		for i in 4:
			var a := (float(i) - 1.5) * 0.55
			_ellipse(Vector2(2.6, 0.0) + Vector2(cos(a), sin(a)) * 1.5 + Vector2(0.9, 0.0), Vector2(1.05, 0.9))
	func _ellipse(c: Vector2, r: Vector2) -> void:
		var pts := PackedVector2Array()
		for k in 14:
			var w := TAU * float(k) / 14.0
			pts.append(c + Vector2(cos(w) * r.x, sin(w) * r.y))
		draw_colored_polygon(pts, TONE)
