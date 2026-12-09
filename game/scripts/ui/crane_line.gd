class_name CraneLine
extends Node2D

## Welt 3 „Origami“ (Lauf T4 B3, Masterplan 7.5): die Leine mit Kranichen. Jeder
## geschaffte Raum der Welt hängt einen Kranich in die Levelkarte; jeder Raum
## hat seinen Platz (41 bei vollem Bau), ein leerer Platz ist ein kleiner Haken.
## Die Kraniche eines Levels hängen an einer Leine zwischen seinem Knoten und
## dem nächsten, dort, wo die Knoten Platz lassen, und liegen hinter Pfad und
## Knoten. Sie pendeln leicht (`kranich_haengend`, 4 Bilder, Schleife); bei
## „Bewegung reduzieren“ hängen sie still. Reine Darstellung.

const WORLD := 3
const STRIP := "kranich_haengend"
## Gezeichnete Größe eines Kranichs (das Bild ist eine Zelle von 144 px).
const SIZE := 88.0
## Plätze einer Leine, quer über die Karte; ein Level nimmt davon, so viele es Räume hat.
const COLS := 8
## Frei bleibende Fläche um einen Knoten (Knoten, Sterne, Tippfläche, Inky).
const NODE_RX := 90.0
const NODE_UP := 100.0
const NODE_DOWN := 80.0
const MARGIN := 52.0
## Wie weit über dem Knoten des Levels die Leine hängt.
const RISE := 108.0
const TINT := Color(0.60, 0.80, 0.88, 0.96)
const STRING := Color(0.09, 0.2, 0.23, 0.55)
const HOOK := Color(0.09, 0.2, 0.23, 0.32)

## Für Bilder und Tests: so viele Räume hat die Welt (0 = nach den Leveln) und
## so viele sind geschafft (-1 = nach dem Spielstand).
static var places_override := 0
static var done_override := -1

static var _rooms: Dictionary = {}   # Level-ID -> Zahl der Räume

var _slots: Array = []      # [{"p": Vector2, "level": int, "k": int}] in Spielreihenfolge
var _width := 720.0
var _done := 0
var _clock := 0.0
var _beat := 0
## Wie viele Kraniche gezeichnet werden (Tests).
var hanging := 0

## Räume eines Levels.
static func rooms_of(id: String) -> int:
	if not _rooms.has(id):
		_rooms[id] = LevelManifest.load_from_file(LevelCatalog.path_for(id)).room_count()
	return int(_rooms[id])

## Alle Plätze der Welt: jeder Raum jedes Levels, auch des Bonuslevels (41).
static func places() -> int:
	if places_override > 0:
		return places_override
	var n := 0
	for id in LevelCatalog.ids_for_world(WORLD):
		n += rooms_of(id)
	return n

## Geschaffte Räume: ein geschafftes Level zählt alle, sonst die schon
## verlassenen Räume des laufenden Durchgangs (der Checkpoint).
static func done() -> int:
	if done_override >= 0:
		return mini(done_override, places())
	var n := 0
	for id in LevelCatalog.ids_for_world(WORLD):
		if GameState.is_solved(id):
			n += rooms_of(id)
		else:
			n += mini(int(GameState.get_run(id)["room"]), rooms_of(id))
	return mini(n, places())

## `ids`/`points`: alle Level der Welt (auch Bonus) und ihre Knoten (MapCanvas).
## Die Kraniche hängen so, dass sie keinen Knoten (und seine Tippfläche) berühren.
func setup(ids: PackedStringArray, points: Dictionary, width: float) -> void:
	name = "Cranes"
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_width = width
	_slots.clear()
	var counts: Array[int] = []
	var sum := 0
	for id in ids:
		counts.append(rooms_of(id))
		sum += counts[counts.size() - 1]
	var extra: int = places() - sum
	if extra != 0 and not counts.is_empty():
		counts[counts.size() - 1] = maxi(0, counts[counts.size() - 1] + extra)
	var nodes: Array[Vector2] = []
	for id in ids:
		if points.has(id):
			nodes.append(points[id])
	var taken: Array[Rect2] = []
	for i in ids.size():
		if not points.has(ids[i]):
			continue
		var node: Vector2 = points[ids[i]]
		var picks := _free_slots(node, counts[i], nodes, taken)
		for k in picks.size():
			_slots.append({"p": picks[k], "level": i, "k": k})
	refresh()

## Freie Plätze für ein Level: Reihen über dem Knoten, nur wo kein Knoten
## und kein anderer Kranich im Weg ist; zuerst die am weitesten vom Knoten.
func _free_slots(node: Vector2, n: int, nodes: Array[Vector2], taken: Array[Rect2]) -> Array[Vector2]:
	var cands: Array = []
	for r in range(-4, 24):
		var y := node.y - RISE - float(r) * 50.0
		for c in COLS:
			var x := MARGIN + (_width - 2.0 * MARGIN) * float(c) / float(COLS - 1)
			var rect := Rect2(Vector2(x - SIZE * 0.5, y - 4.0), Vector2(SIZE, SIZE))
			var ok := true
			for q in nodes:
				if Rect2(q + Vector2(-NODE_RX, -NODE_UP), Vector2(NODE_RX * 2.0, NODE_UP + NODE_DOWN)).intersects(rect):
					ok = false
					break
			if ok:
				for t in taken:
					if t.grow(4.0).intersects(rect):
						ok = false
						break
			if ok:
				cands.append({"p": Vector2(x, y), "r": absi(r), "d": absf(x - node.x), "rect": rect})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["r"] != b["r"]:
			return a["r"] < b["r"]
		return a["d"] > b["d"])
	var out: Array[Vector2] = []
	for cd: Dictionary in cands:
		if out.size() >= n:
			break
		var rect: Rect2 = cd["rect"]
		var clash := false
		for t in taken:
			if t.grow(4.0).intersects(rect):
				clash = true
				break
		if clash:
			continue
		taken.append(rect)
		out.append(cd["p"])
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y or (a.y == b.y and a.x < b.x))
	return out

## Spielstand neu lesen.
func refresh() -> void:
	_done = done()
	hanging = mini(_done, _slots.size())
	queue_redraw()

## Platz des k-ten Raums der Welt (0-basiert), in Zeichnungskoordinaten.
func place(k: int) -> Vector2:
	return _slots[k]["p"] if k >= 0 and k < _slots.size() else Vector2.ZERO

func place_count() -> int:
	return _slots.size()

func _process(delta: float) -> void:
	if ObjectArt.reduced():
		if _beat != 0:
			_beat = 0
			queue_redraw()
		return
	_clock += delta
	var b := int(_clock * ObjectArt.fps(STRIP))
	if b != _beat:
		_beat = b
		queue_redraw()

func _draw() -> void:
	# Leinen: eine je Reihe, durchhängend
	var rows: Dictionary = {}
	for sl: Dictionary in _slots:
		rows[(sl["p"] as Vector2).y] = true
	var lv := 0
	for y: float in rows:
		lv += 1
		var pts := PackedVector2Array()
		for i in 25:
			var t := float(i) / 24.0
			pts.append(Vector2(t * _width, y - 4.0 + 7.0 * sin(PI * t) + 2.0 * sin(t * 9.0 + float(lv))))
		draw_polyline(pts, STRING, 2.0, true)
	for i in _slots.size():
		var p: Vector2 = _slots[i]["p"]
		if i >= _done:
			draw_circle(p + Vector2(0, -3.0), 3.4, HOOK)   # leerer Platz
			continue
		var f := posmod(i * 3 + _beat, ObjectArt.frames(STRIP))
		ObjectArt.draw(self, STRIP, f, Rect2(p + Vector2(-SIZE * 0.5, -4.0), Vector2(SIZE, SIZE)),
			ObjectArt.FULL, TINT)
