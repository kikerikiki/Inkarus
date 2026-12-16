class_name ObjectArt
extends RefCounted

## Die Streifen der Fallen und Objekte (Grafikpaket, 3_objekte): 144 px pro
## Bild, ein Bild ist eine Zelle. Bildzahl, fps und Schleife stehen in
## data/object_strips.json (die meta.json des Pakets; in data/, damit der
## Export sie mitnimmt). Alle Texturen liegen einmal im Speicher und werden
## hier festgehalten: Was in _draw gezeichnet wird, verliert sie nie.

const DIR := "res://textures/objects/%s.png"
const META := "res://data/object_strips.json"
const FULL := Rect2(0, 0, 1, 1)

static var _tex: Dictionary = {}
static var _meta: Dictionary = {}

static func tex(strip: String) -> Texture2D:
	if strip.contains("@"):
		return EchoSkin.object_texture(strip)   # Lauf N3: Echo im Stil des Skins (`name@skin`), gebackene Textur
	if not _tex.has(strip):
		_tex[strip] = load(DIR % strip) as Texture2D
	return _tex[strip]

static func info(strip: String) -> Dictionary:
	strip = strip.get_slice("@", 0)
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META))
		if parsed is Dictionary:
			_meta = (parsed as Dictionary).get("anims", {})
	return _meta.get(strip, {})

static func frames(strip: String) -> int:
	return maxi(1, int(info(strip).get("frames", 1)))

static func fps(strip: String) -> float:
	return float(info(strip).get("fps", 1.0))

## Startbild einer Schleife aus der Zellposition, damit nicht alle zugleich
## zucken.
static func start_of(strip: String, cell: Vector2i) -> int:
	return posmod(cell.x * 7 + cell.y * 5, frames(strip))

static func reduced() -> bool:
	return bool(GameState.setting("reduce_motion"))

## Ein Bild (oder den Teil `part` davon, in Anteilen 0..1) in `rect` zeichnen.
static func draw(ci: CanvasItem, strip: String, frame: int, rect: Rect2,
		part: Rect2 = FULL, mod: Color = Color.WHITE) -> void:
	var t := tex(strip)
	if t == null:
		return
	var fw := float(t.get_width()) / float(frames(strip))
	var fh := float(t.get_height())
	ci.draw_texture_rect_region(t, rect, Rect2(fw * (float(frame) + part.position.x),
		fh * part.position.y, fw * part.size.x, fh * part.size.y), mod)
