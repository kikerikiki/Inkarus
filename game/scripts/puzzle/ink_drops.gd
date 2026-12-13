class_name InkDrops
extends RefCounted

## Die Tintenanzeige: eine Reihe Tropfen, so viele wie das Budget. Zeichnet für
## die Kopfzeile des Raums, kennt keine Regeln. Bilder (Lauf R1, A4):
## textures/hud/tinte_*.png, je 96 x 112.
##
##   voll          Tinte, die Inky noch hat                  tinte_voll
##   leer          steckt in einem Echo, lässt sich zurückholen   tinte_leer
##                 (in einem NASSEN Echo dazu blau gefüllt, zwei Spritzer
##                 darüber wie auf der Karte „Nasse Tinte“)
##   Löschblatt    liegt als Echo auf einem Löschblatt (Welt 4): Es steht
##                 noch da, kommt aber nie zurück          tinte_loeschblatt
##   verloren      endgültig weg (gefüllt, vergangen, aufgesaugt)  tinte_verloren
##
## Lauf R1, A3: Inky selbst steht nicht mehr als letztes Zeichen in der Reihe,
## und nichts pulsiert beim letzten Wurf. Dass Inky sich dann selbst wirft,
## erklärt die Karte „Das letzte Stück“ (einmal, beim ersten Auflösen).

const STEP := 17.0
## Bild 96 x 112, der Tropfen darin ist rund 56 x 84 und sitzt um (48 | 60).
const DROP_H := 26.7           # gezeichnete Höhe des Bildes (bei k = 1)
const IMG := Vector2(96.0, 112.0)
const IMG_CENTER := Vector2(48.0, 60.0)
const DIR := "res://textures/hud/%s.png"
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
var _flash_tween: Tween
static var _tex_cache: Dictionary = {}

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

static func tex_of(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load(DIR % name) as Texture2D
	return _tex_cache[name]

## Das Bild `name` mit dem Tropfenmittelpunkt auf `c`.
func _tex(name: String, c: Vector2, scale_f: float, a: float) -> void:
	var f := DROP_H * k * scale_f / IMG.y
	var size := IMG * f
	_ci.draw_texture_rect(tex_of(name), Rect2(c - IMG_CENTER * f, size), false, Color(1, 1, 1, a))

func draw(center: Vector2) -> void:
	if _budget < 0:
		return
	var have := maxi(0, _budget - _spent)
	var x := center.x - (float(_budget) * STEP) * k * 0.5 + STEP * k * 0.5
	if backing:
		var w := (float(_budget) * STEP + 10.0) * k
		var h := 22.0 * k
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(UiKit.COLOR_PAPER, 0.85)
		strip.set_corner_radius_all(int(h * 0.5))
		_ci.draw_style_box(strip, Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h)))
	for i in _budget:
		var c := Vector2(x, center.y)
		if i < have:
			_tex("tinte_voll", c, 1.0, 1.0)
		elif i < have + _bound:
			if i < have + _wet:
				_wet_slot(c)
			_tex("tinte_leer", c, 1.0, 1.0)
			if i < have + _wet:
				_wet_marks(c)
		elif i < have + _bound + _blotted:
			_tex("tinte_loeschblatt", c, 1.0, 1.0)
		else:
			_tex("tinte_verloren", c, 1.0, 1.0)
		if i == _flash:
			_tex("tinte_leer", c, 0.9 + 0.8 * _flash_t, 1.0 - _flash_t)
		x += STEP * k

## Ein nasses Echo: der Tropfen wasserblau gefüllt (unter dem Umriss), darüber
## zwei Spritzer.
func _wet_slot(c: Vector2) -> void:
	PuzzleLevelScene.draw_drop(_ci, c + Vector2(0, 1.6 * k), 7.0 * k, Color(PuzzleLevelScene.COLOR_WATER, 0.9), true)

func _wet_marks(c: Vector2) -> void:
	for side in [-1.0, 1.0]:
		PuzzleLevelScene.draw_drop(_ci, c + Vector2(side * 6.0 * k, -13.0 * k + (1.5 * k if side > 0.0 else 0.0)),
			1.7 * k, PuzzleLevelScene.COLOR_ACCENT, true)

func wet() -> int:
	return _wet

func blotted() -> int:
	return _blotted
