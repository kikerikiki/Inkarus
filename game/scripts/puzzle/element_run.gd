class_name ElementRun
extends Node2D

## Ein zusammenhängender Lauf eines Elements (Leiter, Sand, Stacheln, dünnes
## Papier) aus den Streifen des Grafikpakets, ein Bild pro Zelle. Reine
## Darstellung; Regeln stecken in PuzzleRules.

## Wie lange der Riss im Papier zu sehen ist (Bild 2), in Bildern zu 12 fps.
const TEAR := [1, 1]
const PAPER_STRETCH := 1.5

var kind := "H"
var cells: Array[Vector2i] = []   # geordnet: oben->unten bzw. links->rechts
var cs: float
var data: PuzzleLevelData
var ink := Color(0.10, 0.09, 0.08)
## Welt 3: Seidenpapier (eigener Streifen mit eigener Kante).
var silk := false
## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
var n7_welt := 0
var _flags: Dictionary = {}      # Zelle -> bool (Sand gefüllt, Papier gerissen)
var _spr: Dictionary = {}        # Zelle -> StripSprite
var _loose_parts: Dictionary = {}   # Lauf N9 E: Zelle -> Bildteile des losen gemalten Sands

## Zerlegt die Zellen eines Zeichens in Läufe: Leitern senkrecht, alles
## andere waagrecht (Sand zusätzlich zeilenweise, Flächen grenzen aneinander).
static func runs_of(kind_ch: String, all: Array[Vector2i]) -> Array:
	var todo: Dictionary = {}
	for c in all:
		todo[c] = true
	var step := Vector2i(0, 1) if kind_ch == "H" else Vector2i(1, 0)
	var out: Array = []
	var sorted := all.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.x < b.x or (a.x == b.x and a.y < b.y)) if kind_ch == "H" \
			else (a.y < b.y or (a.y == b.y and a.x < b.x)))
	for c: Vector2i in sorted:
		if not todo.has(c):
			continue
		var run: Array[Vector2i] = []
		var cur := c
		while todo.has(cur):
			run.append(cur)
			todo.erase(cur)
			cur += step
		out.append(run)
	return out

func setup(p_kind: String, p_cells: Array[Vector2i], p_grid: PuzzleGrid,
		p_theme: WorldTheme, p_data: PuzzleLevelData, own_look: int = -1) -> void:
	kind = p_kind
	cells = p_cells
	data = p_data
	ink = p_theme.wall_ink
	silk = kind == "p" and (p_theme.look if own_look < 0 else own_look) == 3
	cs = PuzzleGrid.CELL_SIZE
	position = p_grid.cell_center(cells[0])
	for c in cells:
		var s := StripSprite.make(str({"H": "leiter", "a": "sand", "^": "stacheln",
			"p": "seidenpapier" if silk else "duennes_papier"}[kind]), Vector2(c - cells[0]) * cs)
		s.n7_welt = n7_welt
		match kind:
			"H":
				s.set_n7("leiter")       # kachelt senkrecht, Bild für Bild
			"^":
				s.set_n7("stacheln")     # Decke, Wand und Boden drehen das Bild wie den Streifen
			"a":
				s.set_n7("sand")
			"p":
				if silk:
					s.set_n7("seidenpapier")
					# Lauf N8: nach dem Reißen (Bild 1 und 2 des Streifens) das Bild `seidenpapier_gerissen`
					s.n7_wechsel = {1: "seidenpapier_gerissen", 2: "seidenpapier_gerissen"}
		match kind:
			"a":
				# Alle Sandzellen laufen gemeinsam, sonst sieht man Nähte. Die
				# Oberkante zeigt nur die oberste Zelle einer Säule.
				if data.at(c + Vector2i.UP) == "a":
					s.parts = [[Rect2(-cs * 0.5, -cs * 0.5, cs, cs), Rect2(0, 0.1, 1, 0.9)]]
					# gemalt: ohne die Wellenkante oben, sonst klafft die Naht zur Zelle darüber
					var side := cs * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
					var cut := 44.0 / N7Stil.ELEMENT_BILD
					s.n7_parts = [[Rect2(-side * 0.5, -cs * 0.5, side, side * 0.5 + cs * 0.5),
						Rect2(0, cut, 1, 1.0 - cut)]]
				_loose_parts[c] = s.n7_parts
				s.loop()
			"^":
				s.rotation = _spike_angle()
				s.loop(ObjectArt.start_of("stacheln", c))
			"p":
				# Das Blatt ist im Streifen sehr dünn: kräftiger gezeichnet, dazu
				# eine Tuschekante oben (_draw).
				s.parts = [[Rect2(-cs * 0.5, -cs * 0.5, cs, cs), Rect2(0, 0, 1, 1.0 / PAPER_STRETCH)]]
				s.show_behind_parent = true
		add_child(s)
		_spr[c] = s

## Lauf N9 E: Bildteile des gemalten festen Sands. `sand_fest` ist ein Sandkasten mit Tinte; die Tinte
## endet im Bild bei Bildpunkt 128 (die Zelle bei 160), darunter ist es leer. Damit nichts klafft,
## wird die Tinte bis zur Zellkante weitergeführt (ein Streifen aus der Mitte der Tinte, in
## Originalgröße). Liegt Sand darüber, besteht die Zelle nur aus dieser Tinte, damit keine
## Sandkante mitten in der Säule steht.
const FEST_TINTE_VON := 84.0
const FEST_TINTE_BIS := 116.0
const FEST_BODEN := 128.0

func _fest_parts(c: Vector2i) -> Array:
	var k := cs / N7Stil.ELEMENT_ZELLE
	var full := N7Stil.ELEMENT_BILD
	var out: Array = []
	var strip_h := FEST_TINTE_BIS - FEST_TINTE_VON
	var y := FEST_BODEN if data.at(c + Vector2i.UP) != "a" else 32.0
	if data.at(c + Vector2i.UP) != "a":
		out.append([Rect2(-full * k * 0.5, (0.0 - full * 0.5) * k, full * k, FEST_BODEN * k),
			Rect2(0, 0, 1, FEST_BODEN / full)])
	while y < 160.0 - 0.01:
		var h := minf(strip_h, 160.0 - y)
		out.append([Rect2(-full * k * 0.5, (y - full * 0.5) * k, full * k, h * k),
			Rect2(0, FEST_TINTE_VON / full, 1, h / full)])
		y += h
	return out

## Stacheln stehen dort, wo sie befestigt sind. An der Decke (Wand darüber,
## Luft darunter) hängen sie mit der Spitze nach unten, an einer Seitenwand
## zeigen sie in den Raum. Die Regel kennt keine Richtung.
func _spike_angle() -> float:
	var hanging := true
	var floor_any := false
	for c in cells:
		if data.at(c + Vector2i.UP) != "#" or data.at(c + Vector2i.DOWN) == "#":
			hanging = false
		if data.at(c + Vector2i.DOWN) == "#":
			floor_any = true
	if hanging:
		return PI
	if not floor_any and cells.size() == 1:
		if data.at(cells[0] + Vector2i.LEFT) == "#":
			return PI * 0.5
		if data.at(cells[0] + Vector2i.RIGHT) == "#":
			return -PI * 0.5
	return 0.0

## `snap`: ohne Animation (Undo, Neustart). `held`: Sandzellen, deren Füllung
## noch fliegt, beim Papier die Zellen, die erst mit dem Aufschlag des Wurfs
## reißen (Lauf D, 4.1; RoomView.hold_paper). `pending` (ein Wurf fliegt
## noch) wird nicht mehr gebraucht und bleibt nur für die Aufrufer.
func refresh(s: PuzzleState, snap: bool = false, held: Dictionary = {}, pending: bool = false) -> void:
	if kind != "a" and kind != "p":
		return
	for c in cells:
		var flag := false
		if kind == "a":
			flag = s.filled.has(c)
			if flag and held.has(c):
				continue
		else:
			flag = s.used.has(PuzzleState.used_key(c, "p"))
			if flag and held.has(c) and not snap:
				continue
		if bool(_flags.get(c, false)) == flag:
			continue
		_flags[c] = flag
		queue_redraw()
		var spr: StripSprite = _spr[c]
		if kind == "a":
			spr.swap("sand_fest" if flag else "sand")
			# Lauf N9 E: gibt es das gemalte `sand_fest` der Welt, ersetzt es den Sand samt Tinte;
			# sonst liegt wie bisher die alte Tinte über dem gemalten Sand.
			var painted := flag and N7Stil.hat_element(n7_welt, "sand_fest")
			spr.set_n7("sand_fest" if painted else "sand")
			spr.n7_unter = flag and not painted
			spr.n7_parts = _fest_parts(c) if painted else (_loose_parts.get(c, []) as Array)
			if flag:
				spr.still(0)
			else:
				spr.loop()
		elif not flag:
			spr.still(0)
		elif snap:
			spr.still(2)
		else:
			spr.once(PackedInt32Array(TEAR + [2]))
			RoomView.cue_from(self, "paper_rip")

## Tuschekanten des heilen Papiers, der Bauch folgt dem Streifen.
func _draw() -> void:
	if kind != "p" or silk:
		return
	var h := cs * 0.5
	for c in cells:
		if bool(_flags.get(c, false)):
			continue
		var x := float(c.x - cells[0].x) * cs - h
		for y: float in [5.2, 14.6]:
			var pts := PackedVector2Array()
			for i in 9:
				var t := float(i) / 8.0
				pts.append(Vector2(x + t * cs, -h + y + 6.4 * t * (1.0 - t)))
			draw_polyline(pts, ink, 2.2, true)
