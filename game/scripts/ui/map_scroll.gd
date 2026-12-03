class_name MapScroll
extends Control

## Senkrechtes Scrollen mit dem Finger: folgt dem Finger, läuft nach dem
## Loslassen aus und federt an beiden Enden weich zurück. Ein Tipp ohne Ziehen
## kommt als `tapped` (in Koordinaten des Inhalts); ein Tipp in den Nachlauf
## hält nur an.

signal tapped(at: Vector2)
## Der Finger hat gezogen (eine laufende Fahrt ist damit beendet).
signal dragged

const SLOP := 20.0               # ab so viel Weg ist es Ziehen, nicht Tippen
const DECAY := 2.4               # Nachlauf: Abklingen je Sekunde
const STOP_SPEED := 14.0
const MAX_SPEED := 5200.0
const CATCH_SPEED := 220.0       # schneller: ein Tipp hält nur an
const RUBBER := 0.5              # Widerstand jenseits der Enden
const REACH := 200.0             # weiter als das zieht man nie hinaus
const SPRING := 13.0
const SAMPLE_WINDOW := 0.1       # die letzten so vielen Sekunden bestimmen das Tempo

var content: Control
## Verschiebung des Inhalts; jenseits von 0 und `limit()` nur beim Ziehen und Federn.
var scroll_vertical := 0.0:
	set(v):
		scroll_vertical = v if _free else clampf(v, 0.0, limit())
		if content != null:
			content.position.y = -scroll_vertical
var velocity := 0.0

var _free := false               # der Finger oder die Feder darf über die Enden
var _finger := -1
var _start := Vector2.ZERO
var _grab := 0.0                 # Verschiebung ohne Widerstand beim Anfassen
var _moved := false
var _caught := false             # der Tipp hat einen Nachlauf angehalten
var _samples: Array = []         # [Sekunde, y]
var _tween: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

func set_content(c: Control) -> void:
	content = c
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)

func limit() -> float:
	return maxf(0.0, content.custom_minimum_size.y - size.y) if content != null else 0.0

func is_dragging() -> bool:
	return _finger >= 0 and _moved

func is_moving() -> bool:
	return is_dragging() or is_processing() or (_tween != null and _tween.is_running())

## Fährt zu `target`. Solange der Finger liegt, passiert nichts.
func glide_to(target: float, seconds: float) -> void:
	if _finger >= 0:
		return
	halt()
	if seconds <= 0.0:
		scroll_vertical = target
		return
	_tween = create_tween()
	_tween.tween_property(self, "scroll_vertical", clampf(target, 0.0, limit()), seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Hält Fahrt, Nachlauf und Feder an.
func halt() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	velocity = 0.0
	set_process(false)
	_free = false
	scroll_vertical = scroll_vertical

# ---------------------------------------------------------------- Finger

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and _finger < 0:
		_grasp(event.index, event.position)
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		# Mausrad am Rechner
		var step := {MOUSE_BUTTON_WHEEL_UP: -90.0, MOUSE_BUTTON_WHEEL_DOWN: 90.0}
		if step.has(event.button_index):
			halt()
			scroll_vertical += float(step[event.button_index])

## Ab dem Anfassen wird der Finger überall verfolgt, auch über Knöpfen.
func _input(event: InputEvent) -> void:
	if _finger < 0:
		return
	if event is InputEventScreenDrag and event.index == _finger:
		_drag(event.position)
	elif event is InputEventScreenTouch and event.index == _finger and not event.pressed:
		_release(event.position, event.canceled)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _finger >= 0:
		_release(_start, true)
	elif what == NOTIFICATION_RESIZED and not _free:
		scroll_vertical = scroll_vertical

func _grasp(index: int, at: Vector2) -> void:
	_caught = absf(velocity) > CATCH_SPEED
	var before := scroll_vertical
	if _tween != null:
		_tween.kill()
		_tween = null
	velocity = 0.0
	set_process(false)
	_finger = index
	_start = at
	_moved = false
	_free = true
	_grab = _unrubber(before)
	_samples = [[_now(), at.y]]

func _drag(at: Vector2) -> void:
	if not _moved:
		if at.distance_to(_start) <= SLOP:
			return
		_moved = true
		_start.y = at.y       # kein Sprung um die Schwelle
		_samples = [[_now(), at.y]]
		dragged.emit()
	_samples.append([_now(), at.y])
	if _samples.size() > 40:
		_samples.pop_front()
	scroll_vertical = _rubber(_grab - (at.y - _start.y))

func _release(at: Vector2, canceled: bool) -> void:
	_finger = -1
	if not _moved:
		_settle()
		if not canceled and not _caught and at.distance_to(_start) <= SLOP and content != null:
			tapped.emit(at - content.position)
		return
	velocity = 0.0 if canceled else _fling()
	_settle()

func _settle() -> void:
	if absf(velocity) > STOP_SPEED or scroll_vertical < 0.0 or scroll_vertical > limit():
		_free = true
		set_process(true)
	else:
		halt()

## Tempo der letzten Zehntelsekunde (Inhalt nach unten = negativ).
func _fling() -> float:
	var now := _now()
	var first: Array = []
	for s: Array in _samples:
		if now - float(s[0]) <= SAMPLE_WINDOW:
			first = s
			break
	if first.is_empty():
		return 0.0          # der Finger lag zuletzt still
	var last: Array = _samples[_samples.size() - 1]
	var span := maxf(float(last[0]) - float(first[0]), 0.012)
	return clampf(-(float(last[1]) - float(first[1])) / span, -MAX_SPEED, MAX_SPEED)

static func _now() -> float:
	return float(Time.get_ticks_usec()) / 1000000.0

# ---------------------------------------------------------------- Nachlauf

## Widerstand jenseits der Enden, nie weiter als REACH.
func _rubber(raw: float) -> float:
	var end := limit()
	if raw < 0.0:
		return -_give(-raw)
	if raw > end:
		return end + _give(raw - end)
	return raw

static func _give(over: float) -> float:
	return REACH * (1.0 - 1.0 / (over * RUBBER / REACH + 1.0))

func _unrubber(shown: float) -> float:
	var end := limit()
	var over := -shown if shown < 0.0 else shown - end
	if over <= 0.0:
		return shown
	var g := minf(over, REACH * 0.98)
	var raw := (1.0 / (1.0 - g / REACH) - 1.0) * REACH / RUBBER
	return -raw if shown < 0.0 else end + raw

func _process(delta: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0:            # kleine Schritte: gleich bei jeder Bildrate
		var dt := minf(left, 1.0 / 120.0)
		left -= dt
		_step(dt)
		if not is_processing():
			return

func _step(dt: float) -> void:
	var end := limit()
	var over := 0.0
	if scroll_vertical < 0.0:
		over = scroll_vertical
	elif scroll_vertical > end:
		over = scroll_vertical - end
	if over != 0.0:
		# kritisch gedämpfte Feder
		velocity += (-SPRING * SPRING * over - 2.0 * SPRING * velocity) * dt
	else:
		velocity *= exp(-DECAY * dt)
	var next := scroll_vertical + velocity * dt
	if over != 0.0 and (absf(over) < 0.5 and absf(velocity) < 30.0
			or signf(next - (0.0 if over < 0.0 else end)) != signf(over)):
		halt()
		return
	scroll_vertical = clampf(next, -REACH, end + REACH)
	if over == 0.0 and absf(velocity) < STOP_SPEED:
		halt()
