class_name MapPieces
extends Node2D

## Lauf N6, Strang E (Teil 2): Das Einmalen von „Neuer Morgen“ auf der Levelkarte von Welt 5.
## Das Kartenbild (`MapTusche`) bleibt der Grund; darüber erscheinen die Stücke des Bilds
## (`PictureSheet`, Raum für Raum, mit Vögeln, Wolke und Sonne) wie in Lauf R1. Das Blatt
## (1290 x 4400) wird auf das Kartenbild (1080 x 3840) gestreckt, Breite und Höhe je für sich
## (Höhe um 4 % mehr als die Breite), damit die Stücke jedes Levels ungefähr bei dessen Knoten
## liegen. Das Papier und die Vorzeichnung entfallen, die Lichter der Tränen auch.
##
## Frei bleiben: die Kleckse (samt Sternen und Inky), der Weg zwischen ihnen und der Frosch samt
## Seerosenblatt. Dort liegt über den Stücken das Kartenbild noch einmal, durch eine weiche
## Maske (`mask_image`) sichtbar; die Knoten, der Frosch und Inky zeichnen sich darüber.
##
## Die Sonne: Sie steckt im Himmelsstück von Level 12 (`w05_12_05`). Dieses Stück wird um
## `SUN_SHIFT` verschoben, sodass die Sonne des Bilds genau auf der Sonne des Kartenbilds
## (700, 560) liegt (Mitte der Scheibe in den Bildern gemessen: Stück (880, 1219), Karte
## (700, 560)). Sie liegt also nicht doppelt da, ihr Hof ist nur etwas größer.

const SUN_PIECE := "w05_12_05"
## Sonne im Blatt und im Kartenbild (Bildpunkte).
const SUN_SHEET := Vector2(880.0, 1219.0)
const SUN_MAP := Vector2(700.0, 560.0)
## Maske: Bildpunkte je Maskenpunkt.
const MASK_STEP := 6.0
## Klecks samt Sternen und Inky: Mittelpunkt (unter dem Knoten) und Halbmesser, dann der weiche Rand
## (Bildpunkte der Karte).
const NODE_SHIFT := Vector2(0.0, 40.0)
const NODE_CORE := Vector2(120.0, 150.0)
const NODE_FEATHER := 70.0
## Weg zwischen den Knoten: halbe Breite und weicher Rand.
const PATH_CORE := 55.0
const PATH_FEATHER := 55.0
## Frosch samt Seerosenblatt: Halbachsen und weicher Rand.
const FROG_CENTER := Vector2(260.0, 3490.0)
const FROG_CORE := Vector2(240.0, 170.0)
const FROG_FEATHER := 60.0

const FREE_SHADER := "
shader_type canvas_item;
uniform sampler2D mask : filter_linear, repeat_disable;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= texture(mask, UV).r;
	COLOR = c;
}
"

## Level mit dem geheimen Ausgang (vom Kartenbau gesetzt, vor der ersten Maske).
static var bonus_from := ""
static var _mask_img: Image
static var _mask_tex: ImageTexture
static var _shader: Shader

var sheet: PictureSheet
var free_layer: _FreeLayer

static func sun_shift() -> Vector2:
	var sz := PictureSheet.sheet_size()
	var k := Vector2(sz.x / MapTusche.IMG_SIZE.x, sz.y / MapTusche.IMG_SIZE.y)
	return SUN_MAP * k - SUN_SHEET

## Die Reihenfolge der Knoten von unten nach oben (Weg), das Bonuslevel hängt am geheimen Ausgang.
static func path_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for id in LevelCatalog.path_ids(MapTusche.WORLD):
		if MapTusche.NODES.has(id):
			out.append(MapTusche.NODES[id])
	return out

## Weiche Maske des Freien in Bildpunkten (1 = frei, 0 = Stücke zeigen), 1 Punkt je MASK_STEP.
static func mask_image() -> Image:
	if _mask_img != null:
		return _mask_img
	var w := int(ceil(MapTusche.IMG_SIZE.x / MASK_STEP))
	var h := int(ceil(MapTusche.IMG_SIZE.y / MASK_STEP))
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	var data := PackedFloat32Array()
	data.resize(w * h)
	for id: String in MapTusche.NODES:
		_stamp_ellipse(data, w, h, MapTusche.NODES[id] + NODE_SHIFT, NODE_CORE, NODE_FEATHER)
	var pts := path_points()
	for i in range(1, pts.size()):
		_stamp_capsule(data, w, h, pts[i - 1], pts[i], PATH_CORE, PATH_FEATHER)
	# Das Bonuslevel hängt am geheimen Ausgang (Level 12 -> 13).
	var bonus := LevelCatalog.bonus_of(MapTusche.WORLD)
	if bonus != "" and MapTusche.NODES.has(bonus):
		var from := bonus_from
		if MapTusche.NODES.has(from):
			_stamp_capsule(data, w, h, MapTusche.NODES[from], MapTusche.NODES[bonus], PATH_CORE, PATH_FEATHER)
	_stamp_ellipse(data, w, h, FROG_CENTER, FROG_CORE, FROG_FEATHER)
	for y in h:
		for x in w:
			var v := data[y * w + x]
			img.set_pixel(x, y, Color(v, v, v))
	_mask_img = img
	return img

static func mask_texture() -> ImageTexture:
	if _mask_tex == null:
		_mask_tex = ImageTexture.create_from_image(mask_image())
	return _mask_tex

## Wert der Maske an einem Bildpunkt (0..1), ohne Glättung; für Tests.
static func free_at(p: Vector2) -> float:
	var img := mask_image()
	var x := clampi(int(p.x / MASK_STEP), 0, img.get_width() - 1)
	var y := clampi(int(p.y / MASK_STEP), 0, img.get_height() - 1)
	return img.get_pixel(x, y).r

static func _falloff(d: float, core: float, feather: float) -> float:
	if d <= core:
		return 1.0
	var t := clampf((d - core) / maxf(feather, 0.001), 0.0, 1.0)
	return 1.0 - t * t * (3.0 - 2.0 * t)

static func _stamp_ellipse(data: PackedFloat32Array, w: int, h: int, c: Vector2, r: Vector2, feather: float) -> void:
	var ext := r + Vector2(feather, feather)
	var x0 := maxi(int((c.x - ext.x) / MASK_STEP), 0)
	var x1 := mini(int((c.x + ext.x) / MASK_STEP) + 1, w - 1)
	var y0 := maxi(int((c.y - ext.y) / MASK_STEP), 0)
	var y1 := mini(int((c.y + ext.y) / MASK_STEP) + 1, h - 1)
	var rmin := minf(r.x, r.y)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_STEP
			var q := (p - c) / r
			var d := maxf(q.length() - 1.0, 0.0) * rmin
			var v := _falloff(d + 0.0, 0.0, feather) if d > 0.0 else 1.0
			if v > data[y * w + x]:
				data[y * w + x] = v

static func _stamp_capsule(data: PackedFloat32Array, w: int, h: int, a: Vector2, b: Vector2, core: float, feather: float) -> void:
	var ext := core + feather
	var lo := a.min(b) - Vector2(ext, ext)
	var hi := a.max(b) + Vector2(ext, ext)
	var x0 := maxi(int(lo.x / MASK_STEP), 0)
	var x1 := mini(int(hi.x / MASK_STEP) + 1, w - 1)
	var y0 := maxi(int(lo.y / MASK_STEP), 0)
	var y1 := mini(int(hi.y / MASK_STEP) + 1, h - 1)
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.001)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_STEP
			var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			var v := _falloff(d, core, feather)
			if v > data[y * w + x]:
				data[y * w + x] = v

static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FREE_SHADER
	return _shader

## `p_width`: Breite der Karte. Das Blatt streckt sich auf die Höhe des Kartenbilds.
func setup(p_width: float, p_bonus_from := "") -> void:
	if p_bonus_from != "" and p_bonus_from != bonus_from:
		bonus_from = p_bonus_from
		_mask_img = null
		_mask_tex = null
		if free_layer != null and free_layer.material != null:
			(free_layer.material as ShaderMaterial).set_shader_parameter("mask", mask_texture())
	name = "Stuecke"
	if sheet == null:
		sheet = PictureSheet.new()
		sheet.name = "Sheet"
		sheet.show_paper = false
		sheet.show_base = false
		sheet.show_lights = false
		# Beim Zurückkehren malt `WorldMap` neue Stücke ein: bis dahin bleiben sie weg.
		sheet.hold_unpainted = true
		sheet.offsets = {SUN_PIECE: sun_shift()}
		add_child(sheet)
		free_layer = _FreeLayer.new()
		free_layer.name = "Frei"
		var mat := ShaderMaterial.new()
		mat.shader = shader()
		mat.set_shader_parameter("mask", mask_texture())
		free_layer.material = mat
		add_child(free_layer)
	sheet.setup(p_width, MapTusche.image_height(p_width))
	free_layer.size = Vector2(p_width, MapTusche.image_height(p_width))
	free_layer.queue_redraw()

class _FreeLayer:
	extends Node2D
	var size := Vector2(720, 2560)

	func _draw() -> void:
		var tex := MapTusche.texture()
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
