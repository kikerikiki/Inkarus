class_name DarkField
extends RefCounted

## Lauf N12 C (C6): Die Dunkelheit eines Raums als eine zusammenhängende Fläche. Backt aus allen dunklen Zellen
## eine kleine Maske (4 Bildpunkte je Zelle, plus ein Zellrand ringsum) und zeichnet sie über den Shader
## `n12_dunkel`. Gebacken wird nur bei einer Änderung (DarkLayer setzt `dirty`), nie pro Bild, solange nichts
## wächst; die Bewegung (Wabern, Schlieren) rechnet der Shader. Beim Wachsen (0,4 s) wird je Bild neu gebacken.
## Reine Darstellung.

const K := 4            # Bildpunkte der Maske je Zelle
const PAD := 1          # Zellen Rand ringsum
## Weichheit der Wachstumsfront in Zellbreiten.
const FRONT := 0.35
const SHADER := "res://shaders/n12_dunkel.gdshader"
const NOISE := "res://textures/n7/rand/rand_rauschen.png"

var layer: RainArt.DarkLayer
var material: ShaderMaterial
var origin := Vector2.ZERO      # linke obere Ecke der Maske in Raumkoordinaten
var size := Vector2.ONE
var cols := 0
var rows := 0
var _img: Image
var _tex: ImageTexture
## Umfang (Zellen) der gebackenen dunklen Fläche samt Rand, Raumkoordinaten (leer: nichts zu zeichnen).
var bounds := Rect2()
## Wie oft gebacken wurde (Tests, Messung).
var bakes := 0

static var _colors: Dictionary = {}

## Farben der Dunkelheit einer Welt: Mittel des Elementbilds `dunkel`, Rand und Schlieren daraus aufgehellt.
static func colors(welt: int) -> Dictionary:
	if not _colors.has(welt):
		var base := Color("#100e18")
		var tile := N7Stil.element_tex(welt, "dunkel")
		if tile != null:
			var im := tile.get_image()
			if im != null:
				if im.is_compressed():
					im.decompress()
				im.resize(24, 24, Image.INTERPOLATE_BILINEAR)
				var sum := Vector3.ZERO
				var n := 0.0
				for y in 24:
					for x in range(4, 20):
						if y < 4 or y >= 20:
							continue
						var c := im.get_pixel(x, y)
						if c.a > 0.8:
							sum += Vector3(c.r, c.g, c.b)
							n += 1.0
				if n > 0.0:
					base = Color(sum.x / n, sum.y / n, sum.z / n)
		var ak := N7Stil.akzent(welt)
		_colors[welt] = {
			"base": base,
			"rim": base.lerp(ak, 0.42),
			"streak": base.lerp(ak, 0.34).lightened(0.14),
		}
	return _colors[welt]

func setup(p_layer: RainArt.DarkLayer) -> void:
	layer = p_layer
	var g := layer.room.grid
	cols = g.cols
	rows = g.rows
	origin = g.cell_top_left(Vector2i(-PAD, -PAD))
	size = Vector2(cols + 2 * PAD, rows + 2 * PAD) * PuzzleGrid.CELL_SIZE
	_img = Image.create((cols + 2 * PAD) * K, (rows + 2 * PAD) * K, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	material = ShaderMaterial.new()
	material.shader = load(SHADER)
	material.set_shader_parameter("mask", _tex)
	material.set_shader_parameter("noise", load(NOISE))
	material.set_shader_parameter("mask_origin", origin)
	material.set_shader_parameter("mask_size", size)
	material.set_shader_parameter("cell", PuzzleGrid.CELL_SIZE)
	var col := colors(layer.room.n7_welt)
	material.set_shader_parameter("base_col", col["base"])
	material.set_shader_parameter("rim_col", col["rim"])
	material.set_shader_parameter("streak_col", col["streak"])

## Die Bewegung (Wabern, Schlieren) läuft mit dieser Zeit; `speed` 0 = ruhig, mit „Bewegung reduzieren“ steht sie.
var anim_t := 0.0
var speed := 1.0

func tick(delta: float) -> void:
	if ObjectArt.reduced():
		return
	anim_t += delta * speed
	material.set_shader_parameter("anim_t", anim_t)

## Deckkraft der ganzen Fläche (1 = normal).
func set_fade(f: float) -> void:
	material.set_shader_parameter("fade", f)

## Radius < 0: nichts aufgelöst.
func set_dissolve(center: Vector2, radius: float) -> void:
	material.set_shader_parameter("dissolve_c", center)
	material.set_shader_parameter("dissolve_r", radius)

func _wall(c: Vector2i) -> bool:
	var d := layer.room.data
	if not d.in_bounds(c):
		return true
	var ch := d.at(c)
	return ch == "#" or ch == "h"

## Wie dunkel (0 bis 1) die Zelle ist. Wandzellen und Zellen außerhalb nehmen den Wert ihrer dunkelsten
## Nachbarzelle an: Die Dunkelheit läuft an der Wand weiter, statt dort weich auszulaufen.
func _amount(c: Vector2i) -> float:
	if not _wall(c):
		return layer.growth_of(c)
	var best := 0.0
	for n: Vector2i in [c + Vector2i.RIGHT, c + Vector2i.LEFT, c + Vector2i.DOWN, c + Vector2i.UP]:
		if layer.room.data.in_bounds(n) and not _wall(n):
			best = maxf(best, layer.growth_of(n))
	return best

## Backt die Maske neu aus dem Stand der DarkLayer.
func bake() -> void:
	bakes += 1
	_img.fill(Color(0, 0, 0, 1))
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-9999, -9999)
	for y in range(-PAD, rows + PAD):
		for x in range(-PAD, cols + PAD):
			var c := Vector2i(x, y)
			var wall := _wall(c)
			var a := _amount(c)
			var open := 0.0 if wall else 1.0
			var px := (x + PAD) * K
			var py := (y + PAD) * K
			if a > 0.0:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			if a >= 1.0 or a <= 0.0 or wall:
				_img.fill_rect(Rect2i(px, py, K, K), Color(a, open, 0.0, 1.0))
			else:
				_fill_growing(c, a, px, py)
	_tex.update(_img)
	if lo.x > hi.x:
		bounds = Rect2()
	else:
		var tl := layer.room.grid.cell_top_left(lo) - Vector2(1.0, 1.0) * PuzzleGrid.CELL_SIZE
		var br := layer.room.grid.cell_top_left(hi + Vector2i.ONE) + Vector2(1.0, 1.0) * PuzzleGrid.CELL_SIZE
		bounds = Rect2(tl, br - tl)

## Eine Zelle, die gerade zuwächst (Anteil `a`): vom Rand der dunklen Nachbarn her über die Zelle; ohne dunklen
## Nachbarn von der Mitte aus.
func _fill_growing(c: Vector2i, a: float, px: int, py: int) -> void:
	var sides: Array[Vector2i] = []
	for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n := c + s
		if layer.growth_of(n) >= 1.0 and not _wall(n):
			sides.append(s)
	for j in K:
		for i in K:
			var u := (float(i) + 0.5) / float(K)
			var w := (float(j) + 0.5) / float(K)
			var v := 0.0
			if sides.is_empty():
				var dd := maxf(absf(u - 0.5), absf(w - 0.5)) * 2.0
				v = clampf((a * (1.0 + FRONT) - dd) / FRONT, 0.0, 1.0)
			else:
				for s: Vector2i in sides:
					# Abstand zur Seite, auf der der dunkle Nachbar liegt (0 an der Kante, 1 gegenüber)
					var d := u if s == Vector2i.LEFT else (1.0 - u if s == Vector2i.RIGHT else (w if s == Vector2i.UP else 1.0 - w))
					v = maxf(v, clampf((a * (1.0 + FRONT) - d) / FRONT, 0.0, 1.0))
			_img.set_pixel(px + i, py + j, Color(v, 1.0, 0.0, 1.0))
