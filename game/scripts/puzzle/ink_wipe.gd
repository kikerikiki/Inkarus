class_name InkWipe
extends CanvasLayer

## Der Tintenwisch beim Raumwechsel, über dem HUD. Frisst keine Eingaben. Das
## Zudecken läuft in einem Tween des Animators (eine vorgemerkte Eingabe
## beschleunigt ihn), das Aufziehen läuft frei nebenher: Da nimmt der neue Raum
## schon Eingaben an. Bei "Bewegung reduzieren" harter Schnitt: Papier, das
## kurz ausblendet.

const COVER_TIME := 0.3
const REVEAL_TIME := 0.3
const FADE_TIME := 0.18
## Lauf T7, B5: nicht mehr Schwarz, sondern die Tinte der Welt (WorldInk).
const INK := Color(0.27, 0.30, 0.38)

var _rect := ColorRect.new()
## Bleibt zwischen den Leveln geladen: Das Laden kostete sonst bei jedem
## Level-Start Zeit, und der erste Zug kam ein Bild später.
static var _shader: Shader
static var _map: Texture2D
var _mat := ShaderMaterial.new()
var _reveal: Tween
## Lauf N14 (C): Welt, deren Tinte der Wischer trägt, wenn er für den Raum einer fremden Optik (`skin`)
## gebaut wurde (`WipeSwitch`); 0 = die Welt des Levels.
var ink_world := 0

## Tinte dieses Wischers: die der Welt des Levels, in dem er liegt.
func ink_color() -> Color:
	if ink_world > 0:
		return WorldInk.ink(ink_world)
	var level := get_parent()
	if level != null and level.get("manifest") != null:
		return WorldInk.ink(LevelCatalog.world_of(str(level.manifest.id)))
	return INK

func _ready() -> void:
	layer = 60   # über dem HUD, unter SceneFade (100)
	if _map == null:
		_shader = load("res://shaders/ink_wipe.gdshader")
		_map = load(UiKit.EFFECT_TEX + "wisch_karte.png")
	_mat.shader = _shader
	_mat.set_shader_parameter("map", _map)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)

func is_running() -> bool:
	return _rect.visible

## So lange sieht man den alten Raum noch, bevor das Zudecken beginnt.
func lead() -> float:
	return LevelAnimator.EXIT_TIME_CUT if ObjectArt.reduced() else LevelAnimator.EXIT_TIME

## Hängt das Zudecken an `tw` (nicht bei "Bewegung reduzieren").
func cover(tw: Tween) -> void:
	_stop()
	if ObjectArt.reduced():
		return
	tw.tween_callback(func() -> void:
		_rect.material = _mat
		_rect.color = ink_color()
		_rect.modulate.a = 1.0
		_mat.set_shader_parameter("mirror", false)
		_set_amount(0.0)
		_rect.visible = true)
	tw.tween_method(_set_amount, 0.0, 1.0, COVER_TIME)

## Der neue Raum steht: die Tinte läuft nach unten ab.
func reveal() -> void:
	_stop()
	_rect.visible = true
	_reveal = create_tween()
	if ObjectArt.reduced():
		_rect.material = null
		_rect.color = UiKit.COLOR_PAPER
		_rect.modulate.a = 1.0
		_reveal.tween_property(_rect, "modulate:a", 0.0, FADE_TIME)
	else:
		_rect.material = _mat
		_rect.color = ink_color()
		_mat.set_shader_parameter("mirror", true)
		_set_amount(1.0)
		_reveal.tween_method(_set_amount, 1.0, 0.0, REVEAL_TIME)
	_reveal.tween_callback(_stop)

## Abbruch mitten im Zudecken: sofort freie Sicht. Ein laufendes Aufziehen
## darf zu Ende laufen, es hält nichts auf.
func abort_cover() -> void:
	if _reveal == null:
		_stop()

func _stop() -> void:
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	_rect.visible = false

func _set_amount(v: float) -> void:
	_mat.set_shader_parameter("amount", v)
