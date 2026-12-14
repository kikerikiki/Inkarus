class_name ScrollWipe
extends InkWipe

## Raumwechsel in Welt 2: Die Schriftrolle rollt sich zur Mitte zu und wieder
## auf (docs/auftraege/rollen_uebergang). Liegt über Raum und Hintergrund, unter
## dem HUD, ohne Shader. Das Zurollen ist die Wartezeit des Raumwechsels; ab dem
## Zusammenstoß nimmt der neue Raum Eingaben an, Stoß und Aufrollen laufen
## nebenher. Bei "Bewegung reduzieren" blendet wie bei InkWipe Papier aus.

const CLOSE_TIME := 0.3
const MEET_TIME := 0.1
const OPEN_TIME := 0.3
## Dicke der Rollen in w2_3_vorne.png (1288 breit) und wie dick sie werden.
const REST := 168.0 / 1288.0
const KNOB := 58.0 / 1288.0
const THICK := 2.3
const OVERHANG := 0.05
const BOUNCE := 7.0
const SHADOW := 16.0
const BACKING := Color8(120, 88, 48)
## Lauf T7, B5: Holz hinter der Rolle, nicht mehr fast schwarz (vorher 40, 26, 14).
const GROUND := Color8(104, 72, 42)

static var _body: Texture2D
static var _knob: StyleBoxTexture

var scene: PuzzleLevelScene
var _rolls := Node2D.new()
var _amount := 0.0      # 0 = am Rand, 1 = in der Mitte
var _from := 0.0
var _back := 0.0        # Zurückfedern in px
var _opening := false

func _ready() -> void:
	super()
	layer = 1            # über Raum und Hintergrund; das HUD liegt auf 2
	if _body == null:
		_body = load(UiKit.EFFECT_TEX + "rolle_koerper.png")
		_knob = StyleBoxTexture.new()
		_knob.texture = load(UiKit.EFFECT_TEX + "rolle_knauf.png")
		_knob.set_texture_margin_all(20)
	_rolls.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rolls.visible = false
	_rolls.draw.connect(_draw_rolls)
	add_child(_rolls)

func is_running() -> bool:
	return _rolls.visible or super()

func lead() -> float:
	return super() if ObjectArt.reduced() else 0.0

func cover(tw: Tween) -> void:
	if ObjectArt.reduced():
		super(tw)
		return
	# Läuft noch ein Aufrollen, geht es von dort wieder zu.
	_from = _amount if _rolls.visible else 0.0
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	_opening = false
	_rolls.visible = true
	_set_roll(_from)
	tw.tween_method(func(v: float) -> void: _set_roll(lerpf(_from, 1.0, v)), 0.0, 1.0, CLOSE_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func reveal() -> void:
	if ObjectArt.reduced():
		super()
		return
	if _reveal != null:
		_reveal.kill()
	_opening = true
	_rolls.visible = true
	_set_roll(1.0)
	SoundBank.play("scroll_meet")
	_reveal = create_tween()
	_reveal.tween_method(func(v: float) -> void:
		_back = sin(v * PI) * BOUNCE
		_set_roll(1.0), 0.0, 1.0, MEET_TIME)
	_reveal.tween_method(_set_roll, 1.0, 0.0, OPEN_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reveal.tween_callback(_stop)

func _stop() -> void:
	super()
	_opening = false
	_amount = 0.0
	_back = 0.0
	_rolls.visible = false
	_hide_frame(0.0)

func _set_roll(v: float) -> void:
	_amount = v
	_hide_frame(v)
	_rolls.queue_redraw()

## Die Rollen der vorderen Hintergrund-Ebene weichen, solange diese sich
## bewegen. Ihr Schatten geht weich weg und kommt weich wieder.
func _hide_frame(v: float) -> void:
	if scene != null and scene.backdrop != null and scene.backdrop.front != null:
		scene.backdrop.front.modulate.a = 1.0 - smoothstep(0.0, 0.08, v)

func _draw_rolls() -> void:
	var view := _rolls.get_viewport_rect().size
	_draw_roll(Transform2D.IDENTITY, view)
	_draw_roll(Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, view.y)), view)

## Die obere Rolle; `base` spiegelt sie für die untere.
func _draw_roll(base: Transform2D, view: Vector2) -> void:
	var rest := view.x * REST
	var thick := rest * lerpf(1.0, THICK, _amount)
	var inner := lerpf(rest, view.y * 0.5, _amount) - _back
	var top := inner - thick
	_rolls.draw_set_transform_matrix(base)
	if top > 0.0:
		_rolls.draw_rect(Rect2(0, 0, view.x, top + 1.0), GROUND)
	# weicher Schatten auf dem Pergament, weg, sobald sie sich berühren
	var reach := minf(SHADOW, view.y * 0.5 - inner)
	if reach > 0.0 and _amount > 0.0:
		var dark := Color(0, 0, 0, 0.6)
		var clear := Color(0, 0, 0, 0)
		_rolls.draw_polygon(PackedVector2Array([Vector2(0, inner), Vector2(view.x, inner),
			Vector2(view.x, inner + reach), Vector2(0, inner + reach)]),
			PackedColorArray([dark, dark, clear, clear]))
	# Das Bild ist an seinen Linien durchscheinend: deckende Farbe dahinter.
	_rolls.draw_rect(Rect2(0, top, view.x, thick), BACKING)
	_rolls.draw_texture_rect(_body, Rect2(0, top, view.x, thick), false)
	# Knäufe: am Rand ohne Überstand (so sitzen sie im Hintergrund), und an der
	# Innenseite wieder ohne, wenn sie sich treffen.
	var over := thick * OVERHANG * smoothstep(0.0, 0.1, _amount)
	var y0 := top - over
	var y1 := inner + minf(over, maxf(0.0, view.y * 0.5 - inner))
	var s := view.x * KNOB / 64.0
	for x: float in [0.0, view.x - 64.0 * s]:
		_rolls.draw_set_transform_matrix(base * Transform2D(Vector2(s, 0), Vector2(0, s), Vector2(x, y0)))
		_rolls.draw_style_box(_knob, Rect2(0, 0, 64, (y1 - y0) / s))
	_rolls.draw_set_transform_matrix(Transform2D.IDENTITY)
