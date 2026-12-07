class_name RainWipe
extends InkWipe

## Raumwechsel in Welt 4 „Regen“ (Lauf T2, Auftrag 4): ein Regenvorhang von
## oben. Er fällt in Strähnen über das Bild, bis alles verdeckt ist; dahinter
## steht der neue Raum, und der Vorhang fällt unten hinaus. Ersetzt in Welt 4
## den Tintenwisch (WorldTheme.rain_wipe), liegt wie er über dem HUD und frisst
## keine Eingaben. Das Zudecken ist die Wartezeit des Raumwechsels, das
## Abfallen läuft frei nebenher. Bei „Bewegung reduzieren“ blendet wie bei
## InkWipe Papier aus. Kein Ton.

const CLOSE_TIME := 0.32
const OPEN_TIME := 0.38
## Strähnen über die Breite und wie weit die längste der kürzesten vorauseilt
## (Anteil der Bildhöhe).
const STRANDS := 54
const FRINGE := 0.34
## Drei Töne des Vorhangs (Regengrau der Welt), dazu helle Tropfenstriche.
const TONES := [Color(0.33, 0.36, 0.46), Color(0.29, 0.32, 0.42), Color(0.37, 0.40, 0.50)]
const GLINT := Color(0.78, 0.82, 0.90, 0.55)

var _rain := Node2D.new()
## 0 = frei, 1 = ganz zu (Unterkante des Vorhangs).
var _closed := 0.0
## 0 = ganz zu, 1 = abgefallen (Oberkante des Vorhangs).
var _opened := 0.0

func _ready() -> void:
	super()
	_rain.name = "Curtain"
	_rain.visible = false
	_rain.draw.connect(_draw_curtain)
	add_child(_rain)

func is_running() -> bool:
	return _rain.visible or super()

## Anteil des Bildes, den der Vorhang gerade verdeckt (Tests).
func covered() -> float:
	return clampf(_closed - _opened, 0.0, 1.0) if _rain.visible else 0.0

func cover(tw: Tween) -> void:
	if ObjectArt.reduced():
		super(tw)
		return
	_stop()
	tw.tween_callback(func() -> void:
		_opened = 0.0
		_set_closed(0.0)
		_rain.visible = true)
	tw.tween_method(_set_closed, 0.0, 1.0, CLOSE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func reveal() -> void:
	if ObjectArt.reduced():
		super()
		return
	_stop()
	_closed = 1.0
	_set_opened(0.0)
	_rain.visible = true
	_reveal = create_tween()
	_reveal.tween_method(_set_opened, 0.0, 1.0, OPEN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_reveal.tween_callback(_stop)

func _stop() -> void:
	super()
	_rain.visible = false
	_closed = 0.0
	_opened = 0.0

func _set_closed(v: float) -> void:
	_closed = v
	_rain.queue_redraw()

func _set_opened(v: float) -> void:
	_opened = v
	_rain.queue_redraw()

## Kante einer Strähne: `v` 0..1 über die Bildhöhe samt Fransen; jede Strähne
## eilt um ihren eigenen Anteil voraus.
static func _edge(v: float, lead: float, height: float) -> float:
	var fringe := height * FRINGE
	return v * (height + fringe) - fringe * (1.0 - lead)

func _draw_curtain() -> void:
	var view := _rain.get_viewport_rect().size
	var w := view.x / float(STRANDS)
	for i in STRANDS:
		var lead := WallPainter._h01(i, 7, 3)
		var top := clampf(_edge(_opened, WallPainter._h01(i, 11, 5), view.y), 0.0, view.y)
		var bottom := clampf(_edge(_closed, lead, view.y), 0.0, view.y)
		if bottom <= top:
			continue
		var x := w * float(i)
		_rain.draw_rect(Rect2(x - 0.5, top, w + 1.0, bottom - top), TONES[i % TONES.size()])
		# Tropfenstriche, die mit dem Vorhang fallen
		var fall := (_closed + _opened) * view.y * 1.4
		for k in 3:
			var y := fposmod(WallPainter._h01(i, k, 9) * view.y + fall, view.y)
			var len := 26.0 + 40.0 * WallPainter._h01(i, k, 13)
			var a := maxf(y, top)
			var b := minf(y + len, bottom)
			if b > a:
				_rain.draw_line(Vector2(x + w * 0.5, a), Vector2(x + w * 0.5, b), GLINT, 1.6, true)
		# ein Tropfen an der Spitze jeder Strähne
		if bottom < view.y and bottom > 2.0:
			_rain.draw_circle(Vector2(x + w * 0.5, bottom), w * 0.5, TONES[i % TONES.size()])
