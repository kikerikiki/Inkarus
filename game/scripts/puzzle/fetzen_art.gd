class_name FetzenArt
extends RefCounted

## Lauf N12 (A1): Das Sammelstück im Raum ist ein Papierfetzen (`elemente/alle/papierfetzen.png`, 192 x 192,
## gelieferte Kunst, in allen Welten dasselbe Bild). Der dunkle Rand und die Zeilen sind im Bild blaugrau; sie
## werden beim Laden einmal auf `ui_tinte` der Welt getönt: Je dunkler und kühler ein Punkt, desto mehr
## Weltfarbe. Das Papier (hell, warm) bleibt, wie es ist. Das Bild auf der Platte wird nie verändert.

const PFAD := "res://textures/n7/elemente/alle/papierfetzen.png"
## Helligkeit, ab der ein Punkt voll Weltfarbe bekommt (darunter) und gar keine (darüber).
const DUNKEL_VOLL := 0.36
const DUNKEL_NICHT := 0.58

static var _tex: Dictionary = {}

## Der Fetzen für Welt `n` (1 bis 5), Rand in `ui_tinte` der Welt. Null, wenn das Bild fehlt.
static func tex(n: int) -> Texture2D:
	var k := clampi(n, 1, 5)
	if not _tex.has(k):
		_tex[k] = _bauen(k)
	return _tex[k]

static func _bauen(n: int) -> Texture2D:
	if not ResourceLoader.exists(PFAD):
		push_warning("Papierfetzen-Bild fehlt: " + PFAD)
		return null
	var src := load(PFAD) as Texture2D
	if src == null:
		push_warning("Papierfetzen-Bild laedt nicht: " + PFAD)
		return null
	var img := src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var tinte := N7Stil.ui_tinte(n)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var w := tint_gewicht(c)
			if w > 0.0:
				img.set_pixel(x, y, c.lerp(Color(tinte.r, tinte.g, tinte.b, c.a), w))
	return ImageTexture.create_from_image(img)

## Wie stark ein Punkt Weltfarbe bekommt (0 bis 1): dunkel = ja, hell = nein.
static func tint_gewicht(c: Color) -> float:
	var l := c.get_luminance()
	return clampf((DUNKEL_NICHT - l) / (DUNKEL_NICHT - DUNKEL_VOLL), 0.0, 1.0)
