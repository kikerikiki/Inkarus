extends SkinFx

## Skin Morgenlicht (Lauf S1, Strang 3): der weiche Schein #ffd6a0 (0,4) um den Körper.
## Der Schein ist eine Kopie von Inkys Bild hinter ihm (gleiche Bilder, gleiche Lage,
## Bild für Bild nachgeführt), die nur den Hof zeichnet (morgenlicht_schein.gdshader). Als
## Effekt hängt er an der Regel „über Wänden und Objekten halb durchsichtig“ (`reach`):
## Der Schein reicht etwa 10 px (96er-Bild) über die Figur hinaus.
## Bewegung reduzieren ändert nichts: Der Schein bewegt sich nur mit Inky.

const SCHEIN_SHADER := "res://shaders/skins/morgenlicht_schein.gdshader"
## Wie weit der Schein über die Figur hinausreicht (Pixel im 96er-Bild).
const HALO := 10.0

var _copy: AnimatedSprite2D

func _setup() -> void:
	behind = true
	animates = false
	_copy = AnimatedSprite2D.new()
	_copy.name = "Schein"
	_copy.sprite_frames = spr.sprite_frames
	_copy.texture_filter = spr.texture_filter
	_copy.speed_scale = 0.0
	var m := ShaderMaterial.new()
	m.shader = load(SCHEIN_SHADER)
	_copy.material = m
	add_child(_copy)
	# Die Figur im 96er-Bild: x 13..65, y 14..95 (Stand), Hof dazu.
	reach = Rect2(at96(Vector2(13.0 - HALO, 14.0 - HALO)),
		Vector2(52.0 + 2.0 * HALO, 81.0 + 2.0 * HALO) / FRAME * _frame_size)
	_sync()

func _process(delta: float) -> void:
	super(delta)
	_sync()

## Die Kopie zeigt dasselbe Bild wie Inky.
func _sync() -> void:
	if spr == null or _copy == null or spr.sprite_frames == null:
		return
	if _copy.sprite_frames != spr.sprite_frames:
		_copy.sprite_frames = spr.sprite_frames
	if _copy.animation != spr.animation:
		_copy.animation = spr.animation
	if _copy.frame != spr.frame:
		_copy.frame = spr.frame
	_copy.offset = spr.offset
	_copy.flip_h = spr.flip_h
