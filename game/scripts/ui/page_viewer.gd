class_name PageViewer
extends Control

## Lauf N1, Strang H, Teile 1B und 1C: Eine Heftseite groß in der Mitte des Bildschirms.
## Im Raum (Zettel antippen) und in den Notizen (Heftseiten) dasselbe Fenster:
##   - öffnet mit einer Gleitbewegung aus dem Zettel (oder Vorschaubild) in die Mitte, dazu leises
##     Papierrascheln (Ton-Slot "page"),
##   - ein Tipp schließt (die Seite gleitet zurück),
##   - bei mehreren Seiten blättert ein Wischen nach links oder rechts zur nächsten gefundenen,
##   - mit „Bewegung reduzieren“ ohne Gleiten: die Seite steht sofort da und ist sofort weg.
## Nimmt jede Eingabe an (kein Tippen darunter). Reine Darstellung, keine Regel, kein Zug.

signal closed
## Eine andere Seite ist jetzt zu sehen (Index in `pages`).
signal turned(index: int)

const DIM := Color(0.08, 0.07, 0.06, 0.62)
const OPEN_TIME := 0.36
const CLOSE_TIME := 0.26
const TURN_OUT := 0.13
const TURN_IN := 0.20
## Nach dem Schließen bleibt der Raum noch kurz für Eingaben gesperrt: Der Tipp, der schließt,
## kommt als Maus- und als Touch-Ereignis an und darf nichts darunter anstoßen.
const GRACE_MS := 300
## Seitengröße im Bild und ihre Mitte (Mitte der opaken Fläche; Seite 13: Mitte des Streifens).
const SHEET := Vector2(860, 1100)
const CENTERS := {12: Vector2(237.5, 540)}
const CENTER_DEFAULT := Vector2(430, 540)
## Die Seite füllt höchstens so viel von Breite und Höhe (bezogen auf die opake Fläche 656 x 876).
const FIT_W := 0.86
const FIT_H := 0.74
const BODY := Vector2(656, 876)
const SWIPE_MIN := 70.0
const TAP_MAX := 26.0

static var last_closed_ms := -100000

var pages: Array[int] = []
var index := 0
## Wo die Seite herkommt und wohin sie zurückgleitet: {center: Vector2, rot: Grad, scale: Pixel je
## Bildpixel}. Leer: weiches Einblenden ohne Ort.
var origin: Dictionary = {}

var _dim: ColorRect
var _sheet: TextureRect
var _tween: Tween
var _busy := false
var _pressing := false
var _press_at := Vector2.ZERO
var _closing := false

## Öffnet eine Seite (Index in `p_pages`) unter `parent`. `p_origin` siehe `origin`.
static func open(parent: Node, p_pages: Array[int], p_index: int, p_origin: Dictionary = {}) -> PageViewer:
	var v := PageViewer.new()
	v.name = "PageViewer"
	v.pages = p_pages
	v.index = clampi(p_index, 0, maxi(p_pages.size() - 1, 0))
	v.origin = p_origin
	parent.add_child(v)
	return v

## Läuft gerade ein Viewer oder ist einer eben erst zu (Sperre für die Raum-Eingabe)?
static func recently_closed() -> bool:
	return Time.get_ticks_msec() - last_closed_ms < GRACE_MS

static func center_of(page: int) -> Vector2:
	return CENTERS.get(page, CENTER_DEFAULT)

## Maßstab der großen Ansicht: Pixel je Bildpixel.
static func fit_scale(view: Vector2) -> float:
	return minf(FIT_W * view.x / BODY.x, FIT_H * view.y / BODY.y)

static func _reduced() -> bool:
	return bool(GameState.setting("reduce_motion"))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = DIM
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_sheet = TextureRect.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.stretch_mode = TextureRect.STRETCH_SCALE
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet.custom_minimum_size = SHEET
	_sheet.size = SHEET
	add_child(_sheet)
	_load(index)
	_open()

func page() -> int:
	return pages[index] if index >= 0 and index < pages.size() else 0

func _view() -> Vector2:
	return get_viewport_rect().size

func _load(i: int) -> void:
	var p := pages[i]
	_sheet.texture = load(MapPages.tex_path(p, "voll", Lang.current())) as Texture2D
	_sheet.pivot_offset = center_of(p)

func _target_pos() -> Vector2:
	return _view() * 0.5 - _sheet.pivot_offset

func _open() -> void:
	var k := fit_scale(_view())
	_stop()
	SoundBank.play("page")
	if _reduced():
		_dim.modulate.a = 1.0
		_sheet.scale = Vector2(k, k)
		_sheet.rotation = 0.0
		_sheet.position = _target_pos()
		return
	_dim.modulate.a = 0.0
	if origin.is_empty():
		_sheet.scale = Vector2(k, k) * 0.92
		_sheet.rotation = 0.0
		_sheet.position = _target_pos()
		_sheet.modulate.a = 0.0
	else:
		var s0: float = float(origin["scale"])
		_sheet.scale = Vector2(s0, s0)
		_sheet.rotation = deg_to_rad(float(origin["rot"]))
		_sheet.position = (origin["center"] as Vector2) - _sheet.pivot_offset
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_dim, "modulate:a", 1.0, OPEN_TIME)
	_tween.tween_property(_sheet, "scale", Vector2(k, k), OPEN_TIME)
	_tween.tween_property(_sheet, "rotation", 0.0, OPEN_TIME)
	_tween.tween_property(_sheet, "position", _target_pos(), OPEN_TIME)
	_tween.tween_property(_sheet, "modulate:a", 1.0, OPEN_TIME * 0.5)

func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

func close() -> void:
	if _closing:
		return
	_closing = true
	_stop()
	last_closed_ms = Time.get_ticks_msec()
	if _reduced():
		_finish()
		return
	SoundBank.play("page")
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_dim, "modulate:a", 0.0, CLOSE_TIME)
	if origin.is_empty():
		_tween.tween_property(_sheet, "modulate:a", 0.0, CLOSE_TIME)
	else:
		var s0: float = float(origin["scale"])
		_tween.tween_property(_sheet, "scale", Vector2(s0, s0), CLOSE_TIME)
		_tween.tween_property(_sheet, "rotation", deg_to_rad(float(origin["rot"])), CLOSE_TIME)
		_tween.tween_property(_sheet, "position", (origin["center"] as Vector2) - _sheet.pivot_offset, CLOSE_TIME)
	_tween.chain().tween_callback(_finish)

func _finish() -> void:
	last_closed_ms = Time.get_ticks_msec()
	closed.emit()
	queue_free()

## Blättert zur Seite `to` (links/rechts wegschieben, die neue von der anderen Seite herein).
func turn_to(to: int) -> void:
	if to == index or to < 0 or to >= pages.size() or _busy or _closing:
		return
	var forward := to > index
	index = to
	turned.emit(index)
	SoundBank.play("page")
	if _reduced():
		_load(index)
		_sheet.position = _target_pos()
		return
	_busy = true
	_stop()
	var out_x := _target_pos().x + (-1.0 if forward else 1.0) * _view().x * 0.7
	var t1 := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t1.tween_property(_sheet, "position:x", out_x, TURN_OUT)
	t1.tween_callback(func() -> void:
		_load(index)
		_sheet.position = Vector2(_target_pos().x + (1.0 if forward else -1.0) * _view().x * 0.7, _target_pos().y))
	t1.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t1.tween_property(_sheet, "position:x", _target_pos().x, TURN_IN)
	t1.tween_callback(func() -> void: _busy = false)
	_tween = t1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_press_at = event.position
		elif _pressing:
			_pressing = false
			var d: Vector2 = event.position - _press_at
			if absf(d.x) >= SWIPE_MIN and absf(d.x) > absf(d.y) * 1.2:
				if pages.size() > 1:
					turn_to(index + (1 if d.x < 0.0 else -1))
				else:
					close()
			elif d.length() <= TAP_MAX:
				close()
		accept_event()
	elif event is InputEventMouseMotion:
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		last_closed_ms = Time.get_ticks_msec()
