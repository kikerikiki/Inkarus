extends SkinFx

## Effekt des Skins Regen (Lauf S1, Strang 2): Wolke, Pfütze, Tropfen.
## - `regen_wolke` (8 Bilder, 240 x 400): schwebt immer über Inky und regnet bis zu den
##   Füßen. Sie folgt dem Kopf (Spitze und Fuß je Bild, leicht verzögert).
## - `regen_pfuetze` (8 Bilder, 240 x 40): nur im Stand (idle), unter den Füßen; sie blendet
##   beim Losgehen aus und beim Stehen wieder ein.
## - `regen_tropfen` (4 Bilder, 24 x 48): alle 1 bis 2 s ein Tropfen vom Saum des Umhangs
##   (wie `w4_tropfen`; in Welt 4 gibt es ihn schon vom nassen Umhang, dort nicht doppelt).
## „Bewegung reduzieren“: kein Regen, keine Tropfen, keine Wellen. Es bleibt die STEHENDE
## Wolke (nur der obere Teil der Wolkengrafik, ohne Regenstriche) über Inkys Ruheposition
## und, im Stand, die Pfütze auf ihrem ersten Bild: Beides bewegt sich nicht.
## Alles liegt hinter Inky und unter dem Vordergrund des Feldes; `reach` deckt Wolke und
## Regen ab: Liegt dort Wand oder Objekt, ist der Effekt halb durchsichtig (Basis).
## Texturen: textures/player/skins/regen/.

const TEX_DIR := "res://textures/player/skins/regen/"
const K := 0.32
const CLOUD_CELL := Vector2(240.0, 400.0)
## Mitte unten der Wolke (der Regen hängt darunter)
const CLOUD_ANCHOR := Vector2(116.0, 108.0)
const CLOUD_FPS := 10.0
const PUDDLE_CELL := Vector2(240.0, 40.0)
const PUDDLE_ANCHOR := Vector2(120.0, 20.0)
const PUDDLE_FPS := 10.0
## Abstand zwischen Wolke und Kapuzenspitze in Sprite-Einheiten
const GAP := 3.5
const FOLLOW := 10.0
const DROP_EVERY := Vector2(1.0, 2.0)
const HEM_Y := 0.86
const HEM_X := Vector2(0.40, 0.62)

var cloud: AnimatedSprite2D
var cloud_still: Sprite2D
var puddle: AnimatedSprite2D
var _target := Vector2.ZERO
var _rest := Vector2.ZERO
var _puddle_a := 0.0
var _next_drop := 1.0
var _rng := RandomNumberGenerator.new()
var _drops_here := true

func _setup() -> void:
	behind = true
	animates = true
	_rng.randomize()
	_next_drop = _rng.randf_range(DROP_EVERY.x, DROP_EVERY.y)
	var s := K * _unit()
	var cloud_tex := load(TEX_DIR + "regen_wolke.png") as Texture2D
	cloud = AnimatedSprite2D.new()
	cloud.name = "Wolke"
	cloud.sprite_frames = SkinFx.strip(TEX_DIR + "regen_wolke.png", 8, CLOUD_FPS, true)
	cloud.animation = "a"
	cloud.centered = false
	cloud.offset = -CLOUD_ANCHOR
	cloud.scale = Vector2(s, s)
	cloud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(cloud)
	# die stehende Wolke ohne Regen (reduzierte Bewegung): nur der Kopf der Grafik
	cloud_still = Sprite2D.new()
	cloud_still.name = "WolkeStehend"
	var at := AtlasTexture.new()
	at.atlas = cloud_tex
	at.region = Rect2(0.0, 0.0, CLOUD_CELL.x, CLOUD_ANCHOR.y)
	cloud_still.texture = at
	cloud_still.centered = false
	cloud_still.offset = -CLOUD_ANCHOR
	cloud_still.scale = Vector2(s, s)
	cloud_still.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cloud_still.visible = false
	add_child(cloud_still)
	puddle = AnimatedSprite2D.new()
	puddle.name = "Pfuetze"
	puddle.sprite_frames = SkinFx.strip(TEX_DIR + "regen_pfuetze.png", 8, PUDDLE_FPS, true)
	puddle.animation = "a"
	puddle.centered = false
	puddle.offset = -PUDDLE_ANCHOR
	puddle.scale = Vector2(s, s)
	puddle.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(puddle)
	# Ruheposition der Wolke: über der stehenden Figur
	_rest = _cloud_point()
	_target = _rest
	cloud.position = _rest
	cloud_still.position = _rest
	_drops_here = not (is_level() and scene != null and scene.has_method("_world_number")
			and int(scene.call("_world_number")) == 4)
	cloud.play("a")
	puddle.play("a")
	puddle.modulate.a = 0.0
	_update_reach()

## Sprite-Einheiten je Pixel eines 96er-Bilds (größere Streifen skalieren mit).
func _unit() -> float:
	return _frame_size.y / FRAME

## Wo die Wolkenunterkante sitzt: über der Spitze, in der Mitte zwischen Spitze und Fuß.
func _cloud_point() -> Vector2:
	var tip := hood_tip()
	var foot := foot_point()
	return Vector2((tip.x + foot.x) * 0.5, tip.y - GAP * _unit())

func _update_reach() -> void:
	var s := K * _unit()
	var p := cloud.position if not is_reduced() else cloud_still.position
	var top := p.y - CLOUD_ANCHOR.y * s
	# nur bis zu den Füßen (die Pfütze ragt ein paar Einheiten darunter, das zählt nicht)
	var bottom := maxf(foot_point().y - 0.5, top + 1.0)
	if is_reduced():
		bottom = p.y   # stehende Wolke ohne Regen: nur der Wolkenkopf
	reach = Rect2(p.x - CLOUD_ANCHOR.x * s, top, CLOUD_CELL.x * s, bottom - top)

func _on_standing(standing_now: bool) -> void:
	if is_reduced():
		puddle.modulate.a = 1.0 if standing_now else 0.0
		_puddle_a = puddle.modulate.a

func _on_frame(_anim_name: StringName, _src_frame: int) -> void:
	puddle.position = foot_point() + Vector2(0.0, 0.0)
	if is_reduced():
		# die stehende Wolke bleibt, wo sie ist (keine Bewegung über die Bilder)
		return
	_target = _cloud_point()

func _on_reduced(is_reduced_now: bool) -> void:
	cloud.visible = not is_reduced_now
	cloud_still.visible = is_reduced_now
	if is_reduced_now:
		cloud.stop()
		puddle.stop()
		puddle.frame = 0
		cloud_still.position = _rest
		puddle.modulate.a = 1.0 if is_standing() else 0.0
		_puddle_a = puddle.modulate.a
	else:
		cloud.play("a")
		puddle.play("a")
	_update_reach()

func _tick(delta: float) -> void:
	cloud.position = cloud.position.lerp(_target, 1.0 - exp(-delta * FOLLOW))
	# Pfütze: nur im Stand
	var want := 1.0 if is_standing() else 0.0
	_puddle_a = move_toward(_puddle_a, want, delta * 5.0)
	puddle.modulate.a = _puddle_a
	puddle.position = foot_point()
	_update_reach()
	if _drops_here and spr.visible and spr.modulate.a > 0.05:
		_next_drop -= delta
		if _next_drop <= 0.0:
			_next_drop = _rng.randf_range(DROP_EVERY.x, DROP_EVERY.y)
			_drop()

## Ein Tropfen löst sich vom Saum des Umhangs (`regen_tropfen`, einmal, 4 Bilder).
func _drop() -> void:
	var d := AnimatedSprite2D.new()
	d.name = "Tropfen"
	d.sprite_frames = SkinFx.strip(TEX_DIR + "regen_tropfen.png", 4, 10.0, false)
	d.animation = "a"
	d.centered = false
	d.offset = -Vector2(12.0, 0.0)
	var k := art_k()
	d.scale = Vector2(k, k)
	d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var hx := _rng.randf_range(HEM_X.x, HEM_X.y)
	d.position = spr.offset + (Vector2(hx, HEM_Y) - Vector2(0.5, 0.5)) * _frame_size
	d.animation_finished.connect(d.queue_free)
	add_child(d)
	d.play("a")
