extends SkinFx

## Effekt des Skins Asche (Lauf S1, Strang 2): Rauch an der Kapuzenspitze.
## `asche_rauch` (8 Bilder, 160 x 320, Funken sind im Bild) steigt von der Spitze auf, in
## jedem Bild jeder Animation (Spitze: hood_tip() je Bild aus data/inky_anker.json); der
## Rauch folgt ihr leicht verzögert, damit er beim Laufen nicht zuckt. Hinter Inky.
## „Bewegung reduzieren“: kein Rauch (die Glut im Shader steht).
## `reach`: Der Rauch ragt rund eine Figur hoch über Inky hinaus; im Level wird er halb
## durchsichtig, wo er über Wand oder Objekt geht (Basis, scripts/ui/skin_fx.gd).
## Texturen: textures/player/skins/asche/.

const TEX := "res://textures/player/skins/asche/asche_rauch.png"
## Grafik der Regie: ein Pixel des Streifens in Einheiten des Sprites (Inky 81 hoch ≙ 250 px)
const K := 0.32
const CELL := Vector2(160.0, 320.0)
## unten Mitte des Rauchs sitzt auf der Spitze
const ANCHOR := Vector2(80.0, 314.0)
const FPS := 9.0
const FOLLOW := 14.0

var smoke: AnimatedSprite2D
var _target := Vector2.ZERO

func _setup() -> void:
	behind = true
	animates = true
	smoke = AnimatedSprite2D.new()
	smoke.name = "Rauch"
	smoke.sprite_frames = SkinFx.strip(TEX, 8, FPS, true)
	smoke.animation = "a"
	smoke.centered = false
	smoke.offset = -ANCHOR
	var s := K * art_k_scale()
	smoke.scale = Vector2(s, s)
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(smoke)
	_target = hood_tip()
	smoke.position = _target
	_update_reach()
	smoke.play("a")

## Sprite-Einheiten je Pixel der Grafik, bezogen auf ein 96er-Bild (größere Streifen skalieren mit).
func art_k_scale() -> float:
	return _frame_size.y / FRAME

func _update_reach() -> void:
	var s := K * art_k_scale()
	reach = Rect2(smoke.position - ANCHOR * s, CELL * s)

func _on_frame(_anim_name: StringName, _src_frame: int) -> void:
	_target = hood_tip()
	if is_reduced():
		smoke.position = _target

func _on_reduced(is_reduced_now: bool) -> void:
	smoke.visible = not is_reduced_now
	if is_reduced_now:
		smoke.stop()
	else:
		smoke.play("a")
	if is_reduced_now:
		# kein Rauch: nichts, was über Inky hinausragt
		reach = Rect2()
	else:
		_update_reach()

func _tick(delta: float) -> void:
	smoke.position = smoke.position.lerp(_target, 1.0 - exp(-delta * FOLLOW))
	_update_reach()
