class_name FoldWipe
extends InkWipe

## Raumwechsel in Welt 3 „Origami“ (Lauf T4 B3, Entfalten): Der geschaffte Raum
## klappt auf und liegt flach und zerknittert da, alle zwölf Knitterebenen
## sichtbar; dann faltet sich das Blatt zusammen, und dahinter steht der nächste
## Raum. Dauer wie der Rollen-Übergang in Welt 2: Aufklappen 0,3 s (das ist die
## Wartezeit des Raumwechsels), 0,1 s liegt es flach, Zusammenfalten 0,3 s (läuft
## nebenher; der neue Raum nimmt schon Eingaben an). Liegt über Raum und
## Hintergrund, unter dem HUD, ohne Shader. Bei „Bewegung reduzieren“ kein
## Entfalten: wie InkWipe blendet Papier aus.
##
## Das Blatt ist ein Leporello aus `PANELS` senkrechten Streifen: Zwischen den
## Kanten wechseln Berg und Tal (die Täler sind niedriger und dunkler), bis
## alles flach ist. Papier = Hintergrund der Welt, darüber die zwölf Ebenen.

const CLOSE_TIME := 0.3
const MEET_TIME := 0.1
const OPEN_TIME := 0.3
const PANELS := 6
## Falls kein Hintergrundbild da ist.
const PAPER := Color(0.957, 0.933, 0.855)
const CREASE := Color(0.34, 0.3, 0.24, 0.35)

var scene: PuzzleLevelScene
var _sheet := Node2D.new()
var _amount := 0.0      # 0 = zusammengefaltet, 1 = flach
var _from := 0.0
## Wie oft das Blatt aufgeklappt ist (Tests; bei „Bewegung reduzieren“ nie).
var unfolds := 0

func _ready() -> void:
	super()
	layer = 1            # über Raum und Hintergrund; das HUD liegt auf 2
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet.visible = false
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)

func is_running() -> bool:
	return _sheet.visible or super()

## Wie weit das Blatt aufgeklappt ist (0 bis 1; Tests).
func unfolded() -> float:
	return _amount if _sheet.visible else 0.0

func lead() -> float:
	return super() if ObjectArt.reduced() else 0.0

func cover(tw: Tween) -> void:
	if ObjectArt.reduced():
		super(tw)
		return
	# Läuft noch das Zusammenfalten, geht es von dort wieder auf.
	_from = _amount if _sheet.visible else 0.0
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	unfolds += 1
	Crumple.warm()
	_sheet.visible = true
	_set_amount(_from)
	SoundBank.play("crumple")
	tw.tween_method(func(v: float) -> void: _set_amount(lerpf(_from, 1.0, v)), 0.0, 1.0, CLOSE_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func reveal() -> void:
	if ObjectArt.reduced():
		super()
		return
	if _reveal != null:
		_reveal.kill()
	_sheet.visible = true
	_set_amount(1.0)
	_reveal = create_tween()
	_reveal.tween_interval(MEET_TIME)
	_reveal.tween_method(_set_amount, 1.0, 0.0, OPEN_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_reveal.tween_callback(_stop)

func _stop() -> void:
	super()
	_amount = 0.0
	_sheet.visible = false

func _set_amount(v: float) -> void:
	_amount = v
	_sheet.queue_redraw()

func _draw_sheet() -> void:
	var view := _sheet.get_viewport_rect().size
	var e := clampf(_amount, 0.0, 1.0)
	if e <= 0.001:
		return
	var bg: Texture2D = null
	if scene != null and scene.theme_res != null:
		bg = scene.theme_res.background
		# Lauf N14 (C): in einem Raum mit fremder Optik (`skin`) ist das Blatt das Papier dieser Optik.
		if not scene.rooms.is_empty() and scene.current_room().theme_res != null:
			bg = scene.current_room().theme_res.background
	var bg_rect := Crumple.cover_rect(bg, view) if bg != null else Rect2(Vector2.ZERO, view)
	var layers: Array[Texture2D] = []
	for i in range(1, Crumple.COUNT + 1):
		layers.append(Crumple.tex(i))
	var cy := view.y * 0.5
	# Kanten k = 0..PANELS: Lage und Höhe; die Höhe schwankt Berg/Tal
	var xs: Array[float] = []
	var hs: Array[float] = []
	var grown := lerpf(0.4, 1.0, e)
	for k in PANELS + 1:
		xs.append(view.x * 0.5 + (float(k) / float(PANELS) - 0.5) * view.x * e)
		hs.append(view.y * grown * (1.0 - (1.0 - e) * 0.28 * float(k % 2)))
	for i in PANELS:
		var shade := 1.0 - (1.0 - e) * 0.22
		var lit := minf(1.0, shade + 0.1 * (1.0 - e))
		var dim := shade - 0.16 * (1.0 - e)
		var left_c := lit if i % 2 == 0 else dim
		var right_c := dim if i % 2 == 0 else lit
		var pts := PackedVector2Array([
			Vector2(xs[i], cy - hs[i] * 0.5), Vector2(xs[i + 1], cy - hs[i + 1] * 0.5),
			Vector2(xs[i + 1], cy + hs[i + 1] * 0.5), Vector2(xs[i], cy + hs[i] * 0.5)])
		# Wo die Ecken im flachen Blatt liegen (für die Bildausschnitte)
		var fx0 := view.x * float(i) / float(PANELS)
		var fx1 := view.x * float(i + 1) / float(PANELS)
		var flat := PackedVector2Array([Vector2(fx0, 0), Vector2(fx1, 0),
			Vector2(fx1, view.y), Vector2(fx0, view.y)])
		var cols := PackedColorArray([Color(left_c, left_c, left_c), Color(right_c, right_c, right_c),
			Color(right_c, right_c, right_c), Color(left_c, left_c, left_c)])
		if bg != null:
			_sheet.draw_polygon(pts, cols, _uv(flat, bg_rect), bg)
		else:
			var tinted := PackedColorArray()
			for c in cols:
				tinted.append(PAPER * c)
			_sheet.draw_polygon(pts, tinted)
		for t in layers:
			if t != null:
				_sheet.draw_polygon(pts, cols, _uv(flat, Crumple.cover_rect(t, view)), t)
		# Knicklinie an der Kante
		if i > 0:
			_sheet.draw_line(pts[0], pts[3], CREASE, 2.0, true)

static func _uv(flat: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in flat:
		out.append((p - r.position) / r.size)
	return out
