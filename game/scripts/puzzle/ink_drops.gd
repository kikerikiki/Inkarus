class_name InkDrops
extends RefCounted

## Die Tintenanzeige: eine Reihe Tropfen, so viele wie das Budget, dahinter
## Inky selbst als kleiner Helm. Zeichnet für die Kopfzeile des Raums (die
## kleine Reihe an Inkys Füßen ist seit Lauf C weg), kennt keine Regeln.
##
##   voll             Tinte, die Inky noch hat
##   leerer Umriss    steckt in einem Echo, lässt sich zurückholen
##   Umriss + blau    steckt in einem NASSEN Echo (Wasserfüllung, zwei
##                    Spritzer darüber wie auf der Karte „Nasse Tinte“)
##   Umriss + Blatt   liegt als Echo auf einem Löschblatt (Welt 4, Lauf T2):
##                    Es steht noch da, kommt aber nie zurück
##   Umriss + Klecks  endgültig verbraucht (gefüllt, verloren, aufgesaugt)
##   Helm             das letzte Stück: Inky selbst
##
## Tödlich ist nach den Regeln (PuzzleRules.throw_outcome, "dissolve") erst der
## Wurf OHNE Tinte: spent >= budget. Dann pulsiert der Helm rot umrandet. Der
## letzte volle Tropfen lässt sich gefahrlos werfen und pulsiert nicht.

const STEP := 15.0
const DROP_PX := 22.0          # Bild; der Tropfen darin ist rund 16 x 19
const FLASH := 0.35

var k := 1.0
var backing := false           # heller Streifen dahinter (über der Wandfüllung)
var _ci: CanvasItem
var _spent := 0
var _budget := -1
var _bound := 0
var _wet := 0                  # davon nass (die ersten _wet der gebundenen)
var _blotted := 0              # auf dem Löschblatt (nach den gebundenen)
var _flash := -1               # Platz, an dem der Klecks aufblitzt
var _flash_t := 0.0
var _pulse := 0.0
var _flash_tween: Tween
var _pulse_tween: Tween

func _init(p_k: float) -> void:
	k = p_k

func attach(ci: CanvasItem) -> void:
	_ci = ci

func deadly() -> bool:
	return _spent >= _budget and _budget >= 0

func set_ink(spent: int, budget: int, bound: int, wet: int = 0, blotted: int = 0) -> void:
	wet = clampi(wet, 0, bound)
	blotted = clampi(blotted, 0, maxi(0, spent - bound))
	if spent == _spent and budget == _budget and bound == _bound and wet == _wet \
			and blotted == _blotted:
		return
	var threw := budget == _budget and spent == _spent + 1 and spent <= budget
	_spent = spent
	_budget = budget
	_bound = bound
	_wet = wet
	_blotted = blotted
	if threw:
		_start_flash(budget - spent)
	_update_pulse()
	_ci.queue_redraw()

func _calm() -> bool:
	return bool(GameState.setting("reduce_motion"))

func _start_flash(slot: int) -> void:
	if _calm() or not _ci.is_inside_tree():
		return
	if _flash_tween != null:
		_flash_tween.kill()
	_flash = slot
	_flash_tween = _ci.create_tween()
	_flash_tween.tween_method(func(v: float) -> void:
		_flash_t = v
		_ci.queue_redraw(), 0.0, 1.0, FLASH)
	_flash_tween.tween_callback(func() -> void: _flash = -1)

func _update_pulse() -> void:
	var want := deadly() and not _calm()
	if want and _pulse_tween == null and _ci.is_inside_tree():
		_pulse_tween = _ci.create_tween().set_loops()
		_pulse_tween.tween_method(func(v: float) -> void:
			_pulse = v
			_ci.queue_redraw(), 0.0, TAU, 0.9)
	elif not want and _pulse_tween != null:
		_pulse_tween.kill()
		_pulse_tween = null
		_pulse = 0.0

func _tex(tex: Texture2D, c: Vector2, scale_f: float, a: float) -> void:
	var s := DROP_PX * k * scale_f
	_ci.draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a))

func draw(center: Vector2) -> void:
	if _budget < 0:
		return
	var full := UiKit.menu_tex("tinte_voll")
	var empty := UiKit.menu_tex("tinte_leer")
	var blot := UiKit.menu_tex("tinte_verbraucht_klecks")
	var have := maxi(0, _budget - _spent)
	var x := center.x - (float(_budget) * STEP + 16.0) * k * 0.5 + STEP * k * 0.5
	if backing:
		var w := (float(_budget) * STEP + 26.0) * k
		var h := 22.0 * k
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(UiKit.COLOR_PAPER, 0.85)
		strip.set_corner_radius_all(int(h * 0.5))
		_ci.draw_style_box(strip, Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h)))
	for i in _budget:
		var c := Vector2(x, center.y)
		if i < have:
			_tex(full, c, 1.0, 1.0)
		else:
			if i < have + _wet:
				_wet_slot(c)
			_tex(empty, c, 1.0, 1.0)
			_tex(empty, c, 1.0, 1.0)   # zweimal: das Bild ist sehr blass
			if i >= have + _bound + _blotted:
				_tex(blot, c, 0.75, 0.55)
			elif i >= have + _bound:
				_blot_slot(c)
		if i == _flash:
			_tex(blot, c, 0.9 + 0.8 * _flash_t, 1.0 - _flash_t)
		x += STEP * k
	_helmet(Vector2(x + 3.0 * k, center.y + 1.0 * k))

## Ein nasses Echo: der Tropfen wasserblau gefüllt, darüber zwei Spritzer.
func _wet_slot(c: Vector2) -> void:
	PuzzleLevelScene.draw_drop(_ci, c + Vector2(0, 1.2 * k), 7.4 * k, Color(PuzzleLevelScene.COLOR_WATER, 0.9), true)
	for side in [-1.0, 1.0]:
		PuzzleLevelScene.draw_drop(_ci, c + Vector2(side * 5.0 * k, -11.5 * k + (1.5 * k if side > 0.0 else 0.0)),
			1.7 * k, PuzzleLevelScene.COLOR_ACCENT, true)

func wet() -> int:
	return _wet

## Tinte auf dem Löschblatt (Lauf T2): im Tropfen ein kleines Blatt mit
## umgeknickter Ecke und zwei Zeilen, in der Akzentfarbe.
func _blot_slot(c: Vector2) -> void:
	var w := 7.6 * k
	var h := 8.6 * k
	var fold := 2.8 * k
	var o := c + Vector2(-w * 0.5, -h * 0.5 + 2.2 * k)
	var sheet := PackedVector2Array([o, o + Vector2(w - fold, 0), o + Vector2(w, fold),
		o + Vector2(w, h), o + Vector2(0, h)])
	_ci.draw_colored_polygon(sheet, Color(UiKit.COLOR_PAPER, 1.0))
	var ink := PuzzleLevelScene.COLOR_ACCENT
	sheet.append(o)
	_ci.draw_polyline(sheet, ink, 1.1 * k, true)
	_ci.draw_polyline(PackedVector2Array([o + Vector2(w - fold, 0), o + Vector2(w - fold, fold),
		o + Vector2(w, fold)]), ink, 0.9 * k, true)
	for row in 2:
		var y := o.y + h * (0.55 + 0.25 * float(row))
		_ci.draw_line(Vector2(o.x + 1.6 * k, y), Vector2(o.x + w - 1.6 * k, y), Color(ink, 0.8), 0.8 * k, true)

func blotted() -> int:
	return _blotted

## Inky selbst als letztes Stück.
func _helmet(c: Vector2) -> void:
	var last := deadly()
	var r := 7.0 * k * (1.0 + (0.14 * sin(_pulse) if last else 0.0))
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(c + Vector2.from_angle(PI + PI * float(i) / 8.0) * r + Vector2(0, r * 0.2))
	pts.append(c + Vector2(r, r * 0.9))
	pts.append(c + Vector2(-r, r * 0.9))
	_ci.draw_colored_polygon(pts, Color(UiKit.COLOR_INK, 0.45 if last else 0.95))
	_ci.draw_line(c + Vector2(-r * 0.55, r * 0.35), c + Vector2(r * 0.55, r * 0.35),
		UiKit.COLOR_PAPER, 1.6 * k, true)
	if last:
		var box := Rect2(c - Vector2(r + 3.0 * k, r + 2.0 * k), Vector2(2.0 * r + 6.0 * k, 2.0 * r + 5.0 * k))
		var q := [box.position, Vector2(box.end.x, box.position.y), box.end,
			Vector2(box.position.x, box.end.y)]
		for i in 4:
			_ci.draw_dashed_line(q[i], q[(i + 1) % 4], PuzzleLevelScene.COLOR_DANGER, 1.6 * k, 4.0 * k, true)
