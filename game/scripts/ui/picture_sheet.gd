class_name PictureSheet
extends Node2D

## Das Bild aus den Strichen (Lauf T5, 4.1): Welt 5 „Pinsel“. Ein hohes Blatt,
## 1290 x 3700 Einheiten; die Felder (`data/picture_fields.json`, 41 Stück)
## liegen als Spirale nach innen. In jedes Feld malt der Spieler, was er in
## dem Raum gezogen hat: seine Striche, maßstäblich, mittig, mit dem
## Seitenverhältnis des Raums, aus denselben Bildern wie im Spiel
## (`strich_waagerecht`, `strich_leiter`, `strich_ansatz`), ohne Rahmen und
## Wände. Ein Raum ohne Striche bleibt leer. Ein eingesammelter Tropfen ist
## eine helle Stelle (`bild_licht`) an seinem Platz im Feld.
##
## Das Blatt hinter den Strichen ist die Vorlage (Landschaft), sehr blass.
## Der Knoten dieser Klasse liegt an der oberen linken Ecke des Blatts und
## ist so skaliert, dass es die Breite `width` hat; alle Maße in Blatteinheiten.
## Dieselbe Klasse zeichnet die Levelkarte von Welt 5 und das Ende des Spiels.

const WORLD := 5
const SHEET := Vector2(1290, 3700)
const FIELDS := "res://data/picture_fields.json"
const BASE := "res://textures/picture/vorlage.png"
const PAPER := Color(0.965, 0.945, 0.905)
## So deckend liegt die Vorlage auf dem Papier.
const BASE_ALPHA := 0.25
## Größe der hellen Stelle für einen Tropfen, in Zellen.
const LIGHT_CELLS := 1.7
const CS := PuzzleGrid.CELL_SIZE
const ROOMS := "res://levels/rooms/%s.txt"

static var _fields: Dictionary = {}
static var _sizes: Dictionary = {}     # Raum-ID -> Vector2i (Spalten, Zeilen)
static var _drops: Dictionary = {}     # Raum-ID -> Vector2i (Zelle des Tropfens)
static var _base: Texture2D

## Alle Felder: Raum-ID -> Rect2 in Blatteinheiten.
static func fields() -> Dictionary:
	if _fields.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIELDS))
		if typeof(parsed) == TYPE_DICTIONARY:
			for id: String in (parsed as Dictionary).get("felder", {}):
				var r: Array = (parsed as Dictionary)["felder"][id]
				_fields[id] = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	return _fields

## Felder der Räume eines Levels ("w05_03"), in Raumreihenfolge.
static func fields_of(level_id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var ids: Array = []
	for id: String in fields():
		if id.begins_with(level_id + "_"):
			ids.append(id)
	ids.sort()
	for id: String in ids:
		out.append(fields()[id])
	return out

static func room_ids_of(level_id: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in fields():
		if id.begins_with(level_id + "_"):
			ids.append(id)
	ids.sort()
	return ids

static func _load_room(id: String) -> void:
	if _sizes.has(id):
		return
	var d := PuzzleLevelData.load_from_file(ROOMS % id)
	_sizes[id] = Vector2i(d.cols, d.rows) if d.error == "" else Vector2i(10, 14)
	_drops[id] = d.drop_cell if d.error == "" else Vector2i(-1, -1)

## Raumgröße in Zellen (Spalten, Zeilen).
static func room_size(id: String) -> Vector2i:
	_load_room(id)
	return _sizes[id]

## Rechteck des Raumbildes im Feld: Seitenverhältnis des Raums, mittig,
## so groß wie es ins Feld passt (Blatteinheiten).
static func room_rect(id: String) -> Rect2:
	var f: Rect2 = fields().get(id, Rect2())
	var sz := room_size(id)
	var k := minf(f.size.x / (float(sz.x) * CS), f.size.y / (float(sz.y) * CS))
	var size := Vector2(sz) * CS * k
	return Rect2(f.position + (f.size - size) * 0.5, size)

## Wo die Knoten der Levelauswahl sitzen (Blatteinheiten). Klein, am Rand der
## Felder ihres Levels, ohne ein Raumbild zu verdecken, ohne einen anderen
## Knoten zu berühren und im Blatt. Aus den Raumgrößen berechnet, nicht aus den
## Strichen: Die Knoten bleiben, wo sie sind, wenn das Bild wächst. `k`: Schirmpixel
## je Blatteinheit. `boxes`: Level-ID -> Größe von Knoten samt Sternen in Schirmpixeln,
## um den Knotenmittelpunkt bei (0, `up`) von oben, `down` nach unten.
static var _node_cache: Dictionary = {}

static func node_points(level_ids: PackedStringArray, k: float, half_w: Dictionary,
		up: Dictionary, down: Dictionary) -> Dictionary:
	var key := "%.4f" % k
	if _node_cache.has(key) and (_node_cache[key] as Dictionary).size() >= level_ids.size():
		return _node_cache[key]
	var rooms: Array[Rect2] = []
	for id: String in fields():
		rooms.append(room_rect(id))
	var placed: Dictionary = {}
	var taken: Array[Rect2] = []
	for lv in level_ids:
		var own := fields_of(lv)
		if own.is_empty():
			continue
		var hull := own[0]
		for f in own:
			hull = hull.merge(f)
		var mid := own[own.size() / 2].get_center()
		var hw: float = float(half_w.get(lv, 36.0)) / k
		var hu: float = float(up.get(lv, 36.0)) / k
		var hd: float = float(down.get(lv, 60.0)) / k
		var best := Vector2.ZERO
		var best_cost := INF
		var area := hull.grow(hw * 2.0 + 60.0)
		var y := area.position.y
		while y <= area.end.y:
			var x := area.position.x
			while x <= area.end.x:
				var box := Rect2(x - hw, y - hu, hw * 2.0, hu + hd)
				var cost := 0.0
				var out := Rect2(Vector2.ZERO, SHEET).intersection(box)
				cost += (box.get_area() - out.get_area()) * 20.0
				for r in rooms:
					if r.intersects(box):
						cost += r.intersection(box).get_area() * 4.0
				for r in taken:
					if r.intersects(box.grow(8.0 / k)):
						cost += r.intersection(box.grow(8.0 / k)).get_area() * 6.0
				cost += Vector2(x, y).distance_to(mid) * 0.5
				if cost < best_cost:
					best_cost = cost
					best = Vector2(x, y)
				x += 24.0
			y += 24.0
		placed[lv] = best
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
## Wie viele Felder gezeichnet sind (Tests).
var inked := 0
var _inks: Dictionary = {}

func setup(p_width: float) -> void:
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

## Zeichnet die Felder neu (nach einem Sieg, nach geänderten Maßen).
func refresh() -> void:
	for n: Node in _inks.values():
		n.queue_free()
	_inks.clear()
	inked = 0
	for id: String in fields():
		var e := entry(id)
		if e.is_empty():
			continue
		var strokes: Array = e.get("strokes", [])
		var lit := bool(e.get("drop", false))
		if strokes.is_empty() and not lit:
			continue
		var ink := FieldInk.new()
		ink.name = "Ink_" + id
		ink.room_id = id
		ink.strokes = strokes
		ink.lit = lit
		add_child(ink)
		ink.place()
		_inks[id] = ink
		if not strokes.is_empty():
			inked += 1
	queue_redraw()

func ink_of(id: String) -> FieldInk:
	return _inks.get(id)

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

## Die Striche (und der Tropfen) eines Raums im Feld. Der Knoten liegt an der
## Ecke des Raumbildes und ist so skaliert, dass eine Zelle `CS * k` groß ist.
class FieldInk:
	extends Node2D
	var room_id := ""
	var strokes: Array = []
	var lit := false
	var cols := 10
	var rows := 14

	func place() -> void:
		var r := PictureSheet.room_rect(room_id)
		var sz := PictureSheet.room_size(room_id)
		cols = sz.x
		rows = sz.y
		position = r.position
		scale = Vector2.ONE * (r.size.x / (float(cols) * PictureSheet.CS))
		queue_redraw()

	func _draw() -> void:
		var grid := PuzzleGrid.new(cols, rows)
		grid.origin = Vector2.ZERO
		for s: Dictionary in strokes:
			var start: Vector2i = s["start"]
			var dir: Vector2i = s["dir"]
			var n := int(s["len"])
			if n <= 0:
				continue
			var owner := start - dir
			var cells: Array = []
			for i in n:
				cells.append(start + dir * i)
			PaperArt.draw_ansatz(self, grid, owner, cells, 1.0)
			PaperArt.draw_stroke(self, grid, owner, cells, float(n))
		if lit:
			PictureSheet._load_room(room_id)
			var cell: Vector2i = PictureSheet._drops[room_id]
			if cell.x >= 0:
				var c := grid.cell_center(cell)
				var size := PictureSheet.CS * PictureSheet.LIGHT_CELLS
				ObjectArt.draw(self, "bild_licht", 0, Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size)))
