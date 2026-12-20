extends SkinFx

## Effekte des Skins Gefaltete Hoffnung (Lauf N14, B2): Der Skin ist aus fertigen Bildern gebaut (kein Shader, keine
## Farbtausch-Effekte mehr), dazu faltet er:
##   a) beim Gehen bei jedem zweiten Schritt ein kleines Papierdreieck an den Füßen (falt_knick.png, 6 Bilder in
##      0,3 s, halbe Deckkraft, hinter Inky);
##   b) beim Werfen eines Echos dasselbe an Inkys Hand (volle Deckkraft, vor Inky), und Inky klappt einmal kurz
##      zusammen: Breite 100 % -> 78 % -> 100 % in 0,18 s.
## (Das Echo entfaltet sich beim Landen: EchoSprite, Breite 60 -> 100 % in 0,2 s.)
## „Bewegung reduzieren“: nichts davon, Inky geht und wirft ohne Falten.
## Die Dreiecke sind Kinder von Inkys Sprite (so folgen sie Lage, Spiegelung und Ausblenden), hinter dem Körper
## per `show_behind_parent`. Lage der Schritte: Bild 0 und 5 des Laufstreifens (zehn Bilder, zwei Schritte).

const KNICK := "res://textures/player/skins/origami/falt_knick.png"
const KNICK_FRAMES := 6
const KNICK_TIME := 0.3
const FOOT_OPACITY := 0.5
const STEP_FRAMES := [0, 5]
const SQUASH_TO := 0.78
const SQUASH_TIME := 0.18
## Der Dreieck-Streifen: 96 x 96 je Bild der Regie-Grafik (144 px je Zelle); das Dreieck sitzt mit der Grundlinie
## auf Zeile 76, mittig.
const KNICK_ANCHOR := Vector2(48.0, 76.0)

static var _knick_frames: SpriteFrames

var _steps := 0
var _squash: Tween

func _setup() -> void:
	behind = false
	animates = false

func _on_frame(anim_name: StringName, src_frame: int) -> void:
	if is_reduced():
		return
	if anim_name == &"run":
		if STEP_FRAMES.has(src_frame):
			_steps += 1
			if _steps % 2 == 0:
				puff(foot_point(), FOOT_OPACITY, true)
	else:
		_steps = 0
		if anim_name == &"throw" and src_frame == 0:
			puff(at96(LevelAnimator.THROW_POINT), 1.0, false)
			fold_shut()

## Ein Papierdreieck, das umklappt, an `at` (Raum des Sprites). `under`: hinter Inky.
func puff(at: Vector2, alpha: float, under: bool) -> AnimatedSprite2D:
	if _knick_frames == null:
		_knick_frames = strip(KNICK, KNICK_FRAMES, float(KNICK_FRAMES) / KNICK_TIME, false)
	var k := AnimatedSprite2D.new()
	k.name = "Knick"
	k.sprite_frames = _knick_frames
	k.centered = false
	k.offset = -KNICK_ANCHOR
	k.scale = Vector2.ONE * art_k()
	k.position = at
	k.modulate.a = alpha
	k.show_behind_parent = under
	spr.add_child(k)
	k.animation_finished.connect(k.queue_free)
	k.play("a")
	return k

## Inky klappt zusammen: Breite 100 -> 78 -> 100 % in 0,18 s (um seine Mitte, die Füße bleiben).
func fold_shut() -> void:
	var sign_x := -1.0 if spr.scale.x < 0.0 else 1.0
	var full := absf(spr.scale.x)
	if _squash != null and _squash.is_valid():
		_squash.kill()
	spr.scale.x = sign_x * full
	_squash = create_tween()
	_squash.tween_property(spr, "scale:x", sign_x * full * SQUASH_TO, SQUASH_TIME * 0.5)
	_squash.tween_property(spr, "scale:x", sign_x * full, SQUASH_TIME * 0.5)
