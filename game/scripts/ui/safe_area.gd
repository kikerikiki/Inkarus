class_name SafeArea
extends RefCounted

## Der sichere Bereich des Displays (Kamera-Aussparung, Home-Balken) in
## Einheiten der Bühne (720 breit, siehe project.godot). Die eine Stelle, die
## das ausrechnet; Hintergründe laufen weiter bis zum Rand.
##
## Jeder Bildschirm ruft `watch` auf und rückt in seinem Rückruf die Controls
## mit `fit` (oder von Hand mit `push`) hinein. Die Abstände, die ein Bildschirm
## ohnehin hat, sind die Untergrenze: Auf einem Gerät ohne Aussparung bewegt
## sich nichts.

## Simulierter Rand für Tests: oben, unten, links, rechts in Punkten und die
## Breite des Displays in Punkten. Leer = echtes Gerät.
static var _sim: Array = []

## Stellt einen Rand nach (59/34 bei 393 pt = iPhone 15). Nur für Tests.
static func simulate(top: float, bottom: float, width_pt: float, left := 0.0, right := 0.0) -> void:
	_sim = [top, bottom, left, right, width_pt]

static func stop_simulation() -> void:
	_sim = []

## Ränder als Vector4(oben, unten, links, rechts) in Bühnen-Einheiten.
static func insets(view: Vector2) -> Vector4:
	if not _sim.is_empty():
		var u: float = view.x / maxf(float(_sim[4]), 1.0)
		return Vector4(_sim[0], _sim[1], _sim[2], _sim[3]) * u
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.size.x <= 0.0 or win.size.y <= 0.0 or safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return Vector4.ZERO
	var k := view.x / win.size.x
	return Vector4(
		maxf(0.0, safe.position.y - win.position.y),
		maxf(0.0, win.end.y - safe.end.y),
		maxf(0.0, safe.position.x - win.position.x),
		maxf(0.0, win.end.x - safe.end.x)) * k

static func view_of(node: Node) -> Vector2:
	return node.get_viewport().get_visible_rect().size

## Der sichere Bereich auf der Bühne.
static func rect(view: Vector2) -> Rect2:
	var i := insets(view)
	return Rect2(i.z, i.x, view.x - i.z - i.w, view.y - i.x - i.y)

## Wie weit die Ränder über die vorhandenen Abstände eines Bildschirms
## hinausgehen. `floors`: oben, unten, links, rechts (kleinster Abstand, den der
## Bildschirm ohne Aussparung hat).
static func push(view: Vector2, floors: Vector4) -> Vector4:
	var i := insets(view)
	return Vector4(maxf(0.0, i.x - floors.x), maxf(0.0, i.y - floors.y),
		maxf(0.0, i.z - floors.z), maxf(0.0, i.w - floors.w))

## Rückt die Controls nach innen, je nach Anker: oben Verankertes nach unten,
## unten Verankertes nach oben, Mittiges um die halbe Differenz. Beliebig oft
## aufrufbar.
static func fit(controls: Array, by: Vector4) -> void:
	for c: Control in controls:
		var old: Vector4 = c.get_meta("safe_push", Vector4.ZERO)
		var d := by - old
		if d == Vector4.ZERO:
			continue
		c.set_meta("safe_push", by)
		c.offset_top += d.x * (1.0 - c.anchor_top) - d.y * c.anchor_top
		c.offset_bottom += d.x * (1.0 - c.anchor_bottom) - d.y * c.anchor_bottom
		c.offset_left += d.z * (1.0 - c.anchor_left) - d.w * c.anchor_left
		c.offset_right += d.z * (1.0 - c.anchor_right) - d.w * c.anchor_right

## Ruft `apply` sofort und immer dann auf, wenn sich Fenster oder Ränder ändern
## (iOS meldet die Ränder mitunter erst kurz nach dem Start).
static func watch(node: Node, apply: Callable) -> void:
	var w := Watcher.new()
	w.name = "SafeAreaWatcher"
	w.apply = apply
	node.add_child(w)

class Watcher:
	extends Node
	const EVERY := 0.4
	var apply: Callable
	var _seen := []
	var _left := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_viewport().size_changed.connect(check)
		check()

	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_left = EVERY
			check()

	func check() -> void:
		if not is_inside_tree():
			return
		var view := SafeArea.view_of(self)
		var now := [view, SafeArea.insets(view)]
		if now == _seen:
			return
		_seen = now
		apply.call()

# ------------------------------------------------------------------ Level

## Höhe der Kopfzeile und der Knöpfe im Level ohne Aussparung.
const LEVEL_FLOORS := Vector4(48, 48, 16, 16)

static func level_push(view: Vector2) -> Vector4:
	return push(view, LEVEL_FLOORS)

## So weit rückt die Raummitte aus der Schirmmitte, damit der Raum zwischen
## Kopfzeile und Knöpfen sitzt.
static func room_shift(view: Vector2) -> float:
	var p := level_push(view)
	return roundf((p.x - p.y) * 0.5)
