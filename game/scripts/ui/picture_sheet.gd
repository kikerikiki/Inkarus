class_name PictureSheet
extends Node2D

## Das Bild von Welt 5 „Pinsel“ (Lauf T6, Teil C): ein hohes Blatt, 1290 x 7098
## Einheiten. Jeder Raum liegt an dem Platz, den `data/picture_layout.json`
## nennt (Vorgabe der Regie, `bild_v2_lage.json`): unten Level 1, dann aufwärts,
## der Bonus nach Level 10, Level 11, der Abschluss in zwei Bändern, ganz oben das
## offene Blatt. In jeden Raum malt der Spieler, was er hergegeben hat: seinen
## Weg, seine Echos, seine Striche, ein Tropfenlicht (`PictureTrace`, im
## Spielstand `picture`). Gemalt wird mit `PictureBrush` (nach `bild_v2.py`),
## einmal in Texturen gerechnet (`PictureBake`), nicht in jedem Bild.
##
## Das Blatt hinter den Strichen ist die Vorlage (Landschaft), auf die Höhe des
## Blatts gestreckt und sehr blass.
## Der Knoten dieser Klasse liegt an der oberen linken Ecke des Blatts und
## ist so skaliert, dass es die Breite `width` hat; alle Maße in Blatteinheiten.
## Dieselbe Klasse zeichnet die Levelkarte von Welt 5 und das Ende des Spiels.

const WORLD := 5
const SHEET := Vector2(1290, 7098)
const LAYOUT := "res://data/picture_layout.json"
const BASE := "res://textures/picture/vorlage.png"
const PAPER := Color(0.965, 0.945, 0.905)
## So deckend liegt die Vorlage auf dem Papier.
const BASE_ALPHA := 0.25
const CS := PuzzleGrid.CELL_SIZE
const ROOMS := "res://levels/rooms/%s.txt"
## So weit bleibt der Mittelpunkt eines Knotens vom Schirmrand (Schirmpixel).
const NODE_EDGE_PX := 62.0

static var _layout: Dictionary = {}
static var _sizes: Dictionary = {}     # Raum-ID -> Vector2i (Spalten, Zeilen)
static var _drops: Dictionary = {}     # Raum-ID -> Vector2i (Zelle des Tropfens)
static var _open: Dictionary = {}      # Raum-ID -> PackedByteArray (1 = keine Wand)
static var _base: Texture2D
## Das zuletzt gerechnete Bild des Spielstands (wird von allen Blättern geteilt).
static var _shared: PictureBake

## Alle Räume: Raum-ID -> {x, y, zelle, w, h, art}.
static func layout() -> Dictionary:
	if _layout.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
		if typeof(parsed) == TYPE_DICTIONARY:
			_layout = (parsed as Dictionary).get("raeume", {})
	return _layout

static func room_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in layout():
		ids.append(id)
	ids.sort()
	return ids

## Räume eines Levels ("w05_03"), in Raumreihenfolge.
static func room_ids_of(level_id: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in layout():
		if id.begins_with(level_id + "_"):
			ids.append(id)
	ids.sort()
	return ids

static func _load_room(id: String) -> void:
	if _sizes.has(id):
		return
	var d := PuzzleLevelData.load_from_file(ROOMS % id)
	var ok := d.error == ""
	_sizes[id] = Vector2i(d.cols, d.rows) if ok else Vector2i(10, 14)
	_drops[id] = d.drop_cell if ok else Vector2i(-1, -1)
	var open := PackedByteArray()
	if ok:
		open.resize(d.cols * d.rows)
		for y in d.rows:
			for x in d.cols:
				open[y * d.cols + x] = 0 if d.at(Vector2i(x, y)) == "#" else 1
	_open[id] = open

## Raumgröße in Zellen (Spalten, Zeilen).
static func room_size(id: String) -> Vector2i:
	_load_room(id)
	return _sizes[id]

## Zelle des Tropfens im Raum, (-1, -1) wenn es keinen gibt.
static func drop_cell(id: String) -> Vector2i:
	_load_room(id)
	return _drops[id]

## Rechteck des Raums im Blatt (Blatteinheiten), nach Lage und Zellgröße.
static func room_rect(id: String) -> Rect2:
	var L: Dictionary = layout().get(id, {})
	if L.is_empty():
		return Rect2()
	return Rect2(float(L["x"]), float(L["y"]), float(L["w"]) * float(L["zelle"]), float(L["h"]) * float(L["zelle"]))

## Wie viel von `box` (Blatteinheiten) von möglichen Strichen des Raums belegt wird:
## Zellen ohne Wand, mit einem Rand von 0,2 Zellen für Pinsel und Tupfen.
static func _covered(id: String, box: Rect2) -> float:
	var L: Dictionary = layout()[id]
	var z := float(L["zelle"])
	var rr := room_rect(id).grow(z * 0.4)
	if not rr.intersects(box):
		return 0.0
	_load_room(id)
	var sz: Vector2i = _sizes[id]
	var open: PackedByteArray = _open[id]
	var org := Vector2(float(L["x"]), float(L["y"]))
	var c0 := Vector2i(((box.position - org) / z).floor()) - Vector2i.ONE
	var c1 := Vector2i(((box.end - org) / z).ceil()) + Vector2i.ONE
	var sum := 0.0
	for cy in range(maxi(c0.y, 0), mini(c1.y, sz.y - 1) + 1):
		for cx in range(maxi(c0.x, 0), mini(c1.x, sz.x - 1) + 1):
			if open[cy * sz.x + cx] == 0:
				continue
			var cell := Rect2(org + Vector2(cx, cy) * z, Vector2(z, z)).grow(z * 0.2)
			if cell.intersects(box):
				sum += cell.intersection(box).get_area()
	return sum

## Die Bänder eines Levels (Rect2 je Band): Räume, deren Unterkanten nah
## beieinander liegen.
static func bands_of(level_id: String) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for id in room_ids_of(level_id):
		rects.append(room_rect(id))
	rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.y > b.end.y)
	var out: Array[Rect2] = []
	for r in rects:
		var placed := false
		for i in out.size():
			if absf(out[i].end.y - r.end.y) < 140.0:
				out[i] = out[i].merge(r)
				placed = true
				break
		if not placed:
			out.append(r)
	return out

## Wo die Knoten der Levelauswahl sitzen (Blatteinheiten): am linken oder
## rechten Rand eines Bandes ihres Levels, an der Stelle, die am wenigsten
## von dem verdeckt, was dort gemalt werden kann (Zellen ohne Wand), ohne einen
## anderen Knoten zu berühren und im Blatt. Aus den Raumdaten berechnet, nicht aus
## dem Spielstand: Die Knoten bleiben, wo sie sind, wenn das Bild wächst. `k`:
## Schirmpixel je Blatteinheit. `half_w`: Level-ID -> halbe Breite von Knoten samt Sternen
## in Schirmpixeln, `up` / `down`: Höhe über und unter dem Knotenmittelpunkt.
static var _node_cache: Dictionary = {}
## Bei der letzten Berechnung: wie viel Fläche je Level noch belegt ist (Tests).
static var node_overlap: Dictionary = {}

static func node_points(level_ids: PackedStringArray, k: float, half_w: Dictionary,
		up: Dictionary, down: Dictionary) -> Dictionary:
	var key := "%.4f" % k
	if _node_cache.has(key) and (_node_cache[key] as Dictionary).size() >= level_ids.size():
		return _node_cache[key]
	var all_ids := room_ids()
	var placed: Dictionary = {}
	var taken: Array[Rect2] = []
	node_overlap = {}
	for lv in level_ids:
		var bands := bands_of(lv)
		if bands.is_empty():
			continue
		var hw: float = float(half_w.get(lv, 36.0)) / k
		var hu: float = float(up.get(lv, 36.0)) / k
		var hd: float = float(down.get(lv, 60.0)) / k
		var best := Vector2.ZERO
		var best_cost := INF
		var best_cov := 0.0
		for band in bands:
			var near: Array = []
			for id in all_ids:
				if room_rect(id).intersects(band.grow(hw * 3.0 + hd)):
					near.append(id)
			# Der Mittelpunkt bleibt mindestens 62 Schirmpixel vom Rand (Tippfläche, Safe-Area-Test).
			var lo := maxf(hw, NODE_EDGE_PX / k)
			var hi := SHEET.x - lo
			var zones: Array = [
				[lo, maxf(lo, band.position.x + hw * 1.5)],
				[minf(hi, band.end.x - hw * 1.5), hi]]
			var y := band.position.y
			while y <= band.end.y:
				for zone: Array in zones:
					var x := float(zone[0])
					while x <= float(zone[1]):
						var box := Rect2(x - hw, y - hu, hw * 2.0, hu + hd)
						var out := Rect2(Vector2.ZERO, SHEET).intersection(box)
						var cost := (box.get_area() - out.get_area()) * 20.0
						var cov := 0.0
						for id: String in near:
							cov += _covered(id, box)
						cost += cov * 6.0
						for r in taken:
							if r.intersects(box.grow(8.0 / k)):
								cost += r.intersection(box.grow(8.0 / k)).get_area() * 6.0
						cost += absf(y - (band.position.y + band.end.y) * 0.5) * 0.02
						if cost < best_cost:
							best_cost = cost
							best = Vector2(x, y)
							best_cov = cov
						x += 12.0
				y += 12.0
		placed[lv] = best
		node_overlap[lv] = best_cov
		taken.append(Rect2(best.x - hw, best.y - hu, hw * 2.0, hu + hd))
	_node_cache[key] = placed
	return placed

static func base_texture() -> Texture2D:
	if _base == null:
		_base = load(BASE) as Texture2D
	return _base

## Der Zustand des Bildes: Raum-ID -> Gespeichertes (GameState.picture_of).
## Leer = nach dem Spielstand.
var override: Dictionary = {}
## Die Vorlage zeigen (die Karte ja, ein Test auch ohne).
var show_base := true
## Deckkraft der Vorlage (1 = ganz, für das Ende des Spiels).
var base_alpha := BASE_ALPHA
var width := 720.0
## Papier über und unter dem Blatt (Blatteinheiten), aus der obersten und untersten Zeile der Vorlage.
var margin_top := 0.0
var margin_bottom := 0.0
## Wie viele Räume etwas im Bild haben (Tests).
var inked := 0
var baker: PictureBake
var tiles_node: TileLayer
var _connected: PictureBake

func _ready() -> void:
	_ensure_tiles()

## Die gerechneten Streifen liegen in einem eigenen Knoten: Sie sind „vormultipliziert“
## (der Viewport malt auf Durchsichtiges), brauchen also diese Mischung, sonst wird
## das warme Tropfenlicht grau.
func _ensure_tiles() -> void:
	if tiles_node == null:
		tiles_node = TileLayer.new()
		tiles_node.name = "Streifen"
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		tiles_node.material = mat
		add_child(tiles_node)

func setup(p_width: float) -> void:
	_ensure_tiles()
	width = p_width
	scale = Vector2.ONE * width / SHEET.x
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refresh()

## Höhe des Blatts auf dem Schirm.
func height() -> float:
	return SHEET.y * width / SHEET.x

func entry(id: String) -> Dictionary:
	if not override.is_empty():
		return override.get(id, {})
	return GameState.picture_of(id)

## Alle Räume mit etwas im Bild: Raum-ID -> Eintrag.
func entries() -> Dictionary:
	var out: Dictionary = {}
	for id in room_ids():
		var e := entry(id)
		if e.is_empty():
			continue
		if (e["weg"] as Array).is_empty() and (e["echos"] as Array).is_empty() \
				and (e["striche"] as Array).is_empty() and e["tropfen"] == null:
			continue
		out[id] = e
	return out

## Rechnet das Bild neu, wenn sich etwas geändert hat (nach einem Sieg, beim
## Öffnen der Levelauswahl); sonst bleibt die fertige Textur.
func refresh() -> void:
	var es := entries()
	inked = es.size()
	var sig := PictureBake.signature_of(es)
	if override.is_empty():
		if _shared == null or _shared.signature != sig:
			_shared = PictureBake.new()
			_shared.signature = sig
			_shared.run(es, layout(), SHEET)
		baker = _shared
	else:
		baker = PictureBake.new()
		baker.signature = sig
		baker.run(es, layout(), SHEET)
	if _connected != baker:
		if _connected != null and _connected.finished.is_connected(_on_baked):
			_connected.finished.disconnect(_on_baked)
		_connected = baker
		if not baker.done:
			baker.finished.connect(_on_baked)
	queue_redraw()
	if tiles_node != null:
		tiles_node.queue_redraw()

func _on_baked() -> void:
	queue_redraw()
	if tiles_node != null:
		tiles_node.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2(0, -margin_top), Vector2(SHEET.x, SHEET.y + margin_top + margin_bottom)), PAPER)
	if show_base and base_texture() != null:
		var tex := base_texture()
		var tint := Color(1, 1, 1, base_alpha)
		draw_texture_rect(tex, Rect2(Vector2.ZERO, SHEET), false, tint)
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		if margin_top > 0.0:
			draw_texture_rect_region(tex, Rect2(0, -margin_top, SHEET.x, margin_top), Rect2(0, 0, tw, 1), tint)
		if margin_bottom > 0.0:
			draw_texture_rect_region(tex, Rect2(0, SHEET.y, SHEET.x, margin_bottom), Rect2(0, th - 1.0, tw, 1), tint)

## Zeichnet die gerechneten Streifen des Blatts.
class TileLayer:
	extends Node2D

	func _draw() -> void:
		var sheet := get_parent() as PictureSheet
		if sheet == null or sheet.baker == null:
			return
		for i in sheet.baker.tiles.size():
			var t: Texture2D = sheet.baker.tiles[i]
			draw_texture_rect(t, Rect2(0, float(i * PictureBake.TILE_H), PictureSheet.SHEET.x, float(t.get_height())), false)
