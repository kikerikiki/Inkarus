class_name N12Wasser
extends RefCounted

## Lauf N12, Strang W (A3): Wasser im neuen Stil, zellübergreifend.
## - Nebeneinander liegende Wasserfelder bilden eine Fläche: Der Körper ist aus dem Innern von `wasser.png`
##   der Welt geschnitten (ohne den Rand des Bildes) und wird mit Spiegel-Wiederholung nach Raumkoordinaten
##   gezeichnet; die Wellenlinie oben ist eine Funktion der Raum-x. Jede Zelle zeichnet ihr Stück und
##   überlappt 1 px in Wasser-Nachbarn: keine Naht, kein Rand dazwischen.
## - Wo links oder rechts keine Wand und kein Wasser liegt, steht ein Steg (0,12 Zellen breit, `dunkel`,
##   Rand-Strich der Welt, gezeichnet), etwas höher als der Wasserspiegel.
## - Gefülltes Wasser: dieselbe Fläche und Wellenlinie, in `ui_tinte` eingefärbt (Shader n12_wasser_tinte).
## Reine Darstellung, gezeichnet wird nur bei Zustandswechsel.

const CUT := Rect2i(44, 76, 104, 82)          # Inneres von wasser.png (192 x 192): ohne hellen Rand
const BILD_ZELLE := 128.0                      # Bildpunkte je Zelle
const SURFACE := 36.0 / 128.0                  # Wasserspiegel (Anteil der Zellhöhe), wie PuddleCell.WATER_TOP_N7
const STEG_W := 0.12                           # Breite des Stegs in Zellen
const STEG_UEBER := 0.07                       # so viel höher als der Wasserspiegel (Zellen)
const OVERLAP := 1.0                           # px Überlappung in Wasser-Nachbarn
const STEP := 6.0

static var _cut: Dictionary = {}
static var _tinte: Dictionary = {}

## Das Innere des Wasserbildes der Welt als eigene Textur (null: keines).
static func body_tex(welt: int) -> Texture2D:
	if not _cut.has(welt):
		var t := N7Stil.element_tex(welt, "wasser")
		var out: Texture2D = null
		if t != null:
			var img := t.get_image()
			if img.is_compressed():
				img.decompress()
			out = ImageTexture.create_from_image(img.get_region(CUT))
		_cut[welt] = out
	return _cut[welt]

static func tinte_material(welt: int) -> ShaderMaterial:
	if not _tinte.has(welt):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/n12_wasser_tinte.gdshader")
		m.set_shader_parameter("tinte", N7Stil.ui_tinte(welt))
		_tinte[welt] = m
	return _tinte[welt]

## Wellenlinie: Abweichung in px an der Raum-x `xg` (stetig, gleich in jeder Zelle).
static func wave(xg: float, cs: float) -> float:
	return (sin(xg * 0.115) * 0.022 + sin(xg * 0.047 + 1.3) * 0.016) * cs

static func surface_y(cs: float) -> float:
	return SURFACE * cs + 1.0

## Polygon der Fläche von x0 bis x1 (Zellkoordinaten) mit oberer Kante `top` (px) plus Welle. `ox` = Raum-x der
## Zellkante. Liefert [Punkte, uvs] für draw_polygon.
static func body(welt: int, ox: float, x0: float, x1: float, top: float, cs: float) -> Array:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var k := cs / BILD_ZELLE
	var uw := float(CUT.size.x) * k
	var n := maxi(1, ceili((x1 - x0) / STEP))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(n))
		var y := top + wave(ox + x, cs)
		pts.append(Vector2(x, y))
		uvs.append(Vector2((ox + x) / uw, 0.0))
	for i in range(n, -1, -1):
		var x := lerpf(x0, x1, float(i) / float(n))
		pts.append(Vector2(x, cs))
		uvs.append(Vector2((ox + x) / uw, 1.0))
	return [pts, uvs]

static func wave_line(ox: float, x0: float, x1: float, top: float, cs: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(1, ceili((x1 - x0) / STEP))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(n))
		pts.append(Vector2(x, top + wave(ox + x, cs)))
	return pts

## Zeichnet den Steg an einer Seite (-1 links, +1 rechts). `top_y`: Oberkante in px.
static func draw_steg(ci: CanvasItem, welt: int, side: int, top_y: float, cs: float) -> void:
	var w := STEG_W * cs
	var col := N7Stil.dunkel(welt)
	var x := 0.0 if side < 0 else cs - w
	ci.draw_rect(Rect2(x, top_y, w, cs - top_y), col)
	# der Rand-Strich der Welt: leicht wackelnde Kontur in `dunkel` um die Fläche (das alte Randbild ist
	# ausgeschlossen und darf nicht geladen werden), dazu ein heller Streifen auf der Wasserseite wie Pinselreste
	var xin := x + w if side < 0 else x
	var edge := cs * 0.035
	var pts := PackedVector2Array()
	for i in 9:
		var yy := lerpf(top_y, cs, float(i) / 8.0)
		var wob := sin(float(i) * 2.3 + float(side) * 1.7 + top_y) * edge * 0.5
		pts.append(Vector2(xin + wob, yy))
	ci.draw_polyline(pts, col, edge * 2.0, true)
	var hi := Color(1, 1, 1, 0.18)
	ci.draw_line(Vector2(x + w * 0.5, top_y + 2.0), Vector2(x + w * 0.5, cs - 2.0), hi, maxf(1.0, w * 0.18), true)

## Hat die Zelle `at` links oder rechts (`side`) einen offenen Nachbarn (keine Wand, kein Wasser, kein Sand)?
static func open_side(d: PuzzleLevelData, at: Vector2i, side: int) -> bool:
	return PuddleCell.frame_sides(d, at).has(side)

## Ein Zeichenstück einer Pfützenzelle (Tinte oder Steg), liegt als Kind über der Zelle.
class Layer:
	extends Node2D
	var cell_node: PuddleCell
	var mode := 0   # 0 Tinte, 1 Steg

	func _init(p_cell: PuddleCell, p_mode: int) -> void:
		cell_node = p_cell
		mode = p_mode
		texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		name = "N12Tinte" if p_mode == 0 else "N12Steg"
		if p_mode == 0:
			material = N12Wasser.tinte_material(p_cell.n7_welt)

	func _draw() -> void:
		if mode == 0:
			cell_node.n12_draw_ink(self)
		else:
			cell_node.n12_draw_steg(self)
