class_name RoomView
extends Node2D

## Die Darstellung EINES Raums: Papierblatt, Wände, Elemente, Objekt-Nodes und
## das dynamische Overlay (Wurfziele, Ablehnung). Alle Räume eines Levels
## stehen nebeneinander; die Level-Szene verschiebt nur den gemeinsamen
## Container, sodass immer genau einer sichtbar ist.
##
## Koordinaten: Das `grid` eines Raums rechnet in Raum-lokalen Koordinaten, die
## — sobald die Kamera auf dem Raum steht — identisch mit Bildschirmkoordinaten
## sind. Nur darstellend: keine Regel, kein Zustand außer Node-Buchführung.

var scene: PuzzleLevelScene
## Die Einkleidung der Welt des Levels (WorldTheme.look), unabhängig von der
## Optik des Raums (`skin`, `look`): bestimmt Schere, Siegel, Seidenpapier, Fächer.
var own_look := 0
## Lauf N7 E: Welt, deren gemalte Elementbilder der Raum zeigt (`look`/`skin`, sonst die eigene
## Welt; 0 = Testraum ohne Welt, dann bleiben die alten Bilder).
var n7_welt := 0
## Klebestreifen auf Faltboden und Schiff (Lauf T4 B): -1 keiner, 0 oder 1.
var tape_stage := -1
## Für Tests und Bilder: diese Levelnummer statt der aus der Level-ID (0 = aus).
static var tape_level_override := 0

## Welt 3 „Origami“: Bild 0 ab Level 7, Bild 1 ab Level 10 und im Abschluss.
## Nicht in einem Raum mit fremder Optik (`skin`, `look`).
static func tape_stage_for(level_id: String, level_type: String, appearance: int,
		world_look: int) -> int:
	if world_look != 3 or appearance > 0:
		return -1
	var n := tape_level_override
	if n <= 0 and level_id.begins_with("w") and level_id.contains("_"):
		n = LevelCatalog.number_of(level_id)
	if level_type == "boss" or n >= 10:
		return 1
	return 0 if n >= 7 else -1

var index := 0
var data: PuzzleLevelData
var grid: PuzzleGrid
var theme_res: WorldTheme

var board: Board
var wall_painter: WallPainter
## Lauf N7 R: helle Funken in Welt 2 (höchstens SparkLayer.MAX), nur außerhalb der Bodenfläche.
var sparks: SparkLayer
var exit_node: ExitCell
var drop_node: DropCell
var _runs: Array[ElementRun] = []
## Die Uhr aller Streifen-Animationen dieses Raums.
var strip_player := StripPlayer.new()
## Der nächste refresh steht sofort, ohne Animation (Undo, Neustart, neuer Raum).
var _snap := true
## Vergrößerung, mit der die Kamera diesen Raum zeigt (Runde 5, F4): kleine
## Räume füllen den Bildschirm, statt winzig in der Seite zu sitzen.
var zoom := 1.0
## Lauf N15: So weit liegt die Raummitte unter (+) oder über (-) der Schirmmitte (siehe `frame`).
var shift := 0.0

## Lauf N15: kleiner Rand links und rechts, wo in der äußersten Spalte keine Wand steht (auch der
## Ausgang), und Abstand zwischen Raum und Oberfläche (Kopfkarte, Tipp, untere Knöpfe).
const EDGE_MARGIN := 12.0
const UI_GAP := 6.0

const ZOOM_MAX := 1.7
const SIDE_MARGIN := 22.0     # fester Mindestrand links und rechts
const TOP_RESERVED := 250.0   # Titel, Punkte, Regelzeile
const BOTTOM_RESERVED := 215.0  # Undo, Restart, Meldungen

static func fit_zoom(cols: int, rows: int, view: Vector2) -> float:
	var cs := PuzzleGrid.CELL_SIZE
	var by_w := (view.x - 2.0 * SIDE_MARGIN) / (float(cols) * cs)
	var push := SafeArea.level_push(view)
	var by_h := (view.y - TOP_RESERVED - BOTTOM_RESERVED - push.x - push.y) / (float(rows) * cs)
	return clampf(minf(by_w, by_h), 1.0, ZOOM_MAX)

## Lauf N15: Maßstab und Lage, mit denen alle Zellen zu sehen sind und nichts der Oberfläche über
## ihnen liegt. Wie bisher (`fit_zoom`, Mitte zwischen Kopfzeile und Knöpfen); nur wenn der Raum so
## unter die Kopfkarte, den Tipp (`tip_bottom`, 0 = keiner) oder die Knöpfe reichte, rückt er, und nur
## wenn auch das nicht reicht (oder eine Randspalte ohne Wand am Bildrand klebte), wird er kleiner.
func frame(view: Vector2, tip_bottom: float = 0.0) -> void:
	var cs := PuzzleGrid.CELL_SIZE
	var push := SafeArea.level_push(view)
	var top := maxf(LevelHud.HEAD_BOTTOM + push.x, tip_bottom) + UI_GAP
	var bottom := view.y - push.y - LevelHud.BUTTONS_TOP - UI_GAP
	var insets := SafeArea.insets(view)
	var wide := view.x - 2.0 * maxf(insets.z, insets.w)
	if _open_at_side():
		wide -= 2.0 * EDGE_MARGIN
	zoom = minf(fit_zoom(data.cols, data.rows, view),
		minf(wide / (float(data.cols) * cs), (bottom - top) / (float(data.rows) * cs)))
	var half := float(data.rows) * cs * zoom * 0.5
	var mid := view.y * 0.5 + SafeArea.room_shift(view)
	if mid - half < top:
		mid = minf(ceilf(top + half), bottom - half)
	elif mid + half > bottom:
		mid = maxf(floorf(bottom - half), top + half)
	shift = mid - view.y * 0.5
	if wall_painter != null:
		wall_painter.refit(zoom)

## Steht in der linken oder rechten Spalte etwas anderes als Wand?
func _open_at_side() -> bool:
	for y in data.rows:
		for x: int in [0, data.cols - 1]:
			var c := Vector2i(x, y)
			if data.at(c) != "#" or c == data.exit_cell:
				return true
	return false

var _puddles: Dictionary = {}   # Vector2i -> PuddleCell
var _doors: Dictionary = {}     # Vector2i -> DoorCell
var _plates: Dictionary = {}    # Vector2i -> PlateCell
var _door_solid: Dictionary = {} # Vector2i -> bool, wie die Tür zuletzt gezeichnet wurde
var wind_layer: WindLayer
## Welt 4 „Regen“ (Lauf T1): Regen und Wolke, Dunkelheit (RainLayer, RainArt).
var rain_layer: RainLayer
## Lauf T2: Der Raum hat Haken 'J' (ein Echo daran hängt tiefer).
var has_hook := false
var dark_layer: RainArt.DarkLayer
var _mechs: Dictionary = {}     # Vector2i -> MechCell
var point_cells: Array[Vector2i] = []
# Objekt-Nodes: "kind:cell" -> Node2D. Echos (trocken wie nass) stehen unter
# "e:cell" als EchoSprite, Blöcke unter "b:", Brocken unter "o:".
var _obj_nodes: Dictionary = {}
## Würfe, die unterwegs sind: Zelle -> Nummer der Aktion. Das Echo dieser
## Zelle entsteht erst, wenn das Geschoss ankommt (`spawn_echo`), nicht schon
## beim Resync.
var _echo_holds: Dictionary = {}
## Eine Pfütze, die das Geschoss erst noch füllt.
var _fill_hold: Dictionary = {}
## Seidenpapier (Lauf D, 4.1): Zellen, die laut Regeln schon gerissen sind,
## aber erst reißen, wenn das geworfene Echo aufgeschlagen ist.
var _paper_hold: Dictionary = {}
## Lauf D, 4.4: Block oder Brocken, der in dieser Aktion ins Wasser fällt:
## Zelle seines Nodes -> Wasserzelle. Er löst sich dort auf, statt zu verblassen.
var _water_sinks: Dictionary = {}
## Blickrichtung der Echos nach Zelle (nach links geworfen = gespiegelt).
## Reine Darstellung; überlebt Undo, damit ein Echo sich dabei nicht umdreht.
var _echo_facing: Dictionary = {}
var _eater_nodes: Array = []
var _objects: Node2D
# Welt 3 und 4 (Streifen und Zell-Klassen: PaperArt).
var _folds: Dictionary = {}     # Vector2i -> PaperArt.FoldCell
var _papers: Dictionary = {}    # Vector2i -> PaperArt.Cell (Frosch, Schere, Siegel, Pinselpunkt, Bambus)
var stroke_layer: PaperArt.StrokeLayer
var fan: StripSprite
## Lauf N7 E: die Windlinien neben dem gemalten Fächer (Welt 3); null = alte Windanzeige.
var wind_lines: FanArt.WindLines
var _floaters: Node2D           # Schiffe und Koi: über dem Wasser, unter den Objekten
var _ship_nodes: Dictionary = {}   # Vector2i -> PaperArt.ShipNode
var _koi_nodes: Array[PaperArt.KoiNode] = []   # in der Reihenfolge von state.koi
## Der Animator spielt die Koi-Ereignisse dieser Aktion noch: Bis dahin
## bleiben die Koi stehen, wo sie gezeichnet sind.
var _koi_wait := false
## Was ein Koi oder Schiff in dieser Aktion noch trägt: Zielzelle -> Zelle, auf der das
## Objekt bis zum Koi-Ereignis gezeichnet bleibt.
var _carry_holds: Dictionary = {}
## Froschsprünge von Objekten dieser Aktion (nicht die eines Wurfs): Der
## Objekt-Abgleich fliegt sie als Bogen. [{"kind": "e"|"b", "jumps": [frog-Ereignisse]}]
var _flings: Array = []
## Tinte, die die Schere erst am Ende dieser Aktion zerschneidet: Zelle -> true.
var _gone_holds: Dictionary = {}
## Lauf T7, B3: Reihenfolge nach einer Landung. Platte, dann Tür/Faltboden/Waage,
## dann das, was fällt. `_follow_hold`: Türen und Faltböden zeigen den Stand noch
## nicht; `_gate`: die Fälle in `_gate_dests` (Zielzellen) und die Schalen warten;
## `_lift_holds`: Zelle -> Aktion eines Echos, das gerade abhebt (die Platte
## darunter bleibt gedrückt, bis es oben ist); `_scale_moves`: Zielzelle -> Dauer
## der Fracht einer Waagefahrt (läuft mit Inky im selben Takt); `_push_dur`: Dauer
## des Schiebens in dieser Aktion (Inkys Schritt).
## Der Zustand am Ende der Aktion, deren Folgen noch warten: Er wird gezeigt,
## auch wenn die nächste Aktion ihren Zustand schon gesetzt hat.
var _staged: PuzzleState
var _follow_hold := false
var _gate := false
var _gate_dests: Dictionary = {}
var _gated_tweens: Array[Tween] = []
var _lift_holds: Dictionary = {}
var _scale_moves: Dictionary = {}
var _push_dur := 0.0
var _plate_flip_t := -1.0
var _plate_flipped := false
var _door_moved := 0.0
## Zeitmarken für den Test (t7_ablauf_view_test): [Name, Zeit in Mikrosekunden].
var trace_log: Array = []
var trace_on := false
var hint: GestureHint
## Welt 2 (Lauf T3): Glut und rissige Wand; Flecken an der Wand hinter einem
## gelandeten Echo und unter Inky nach einem Fall (EmberArt).
var ember_layer: EmberArt.EmberLayer
var wall_stains: Node2D
var floor_stains: Node2D

func setup(p_scene: PuzzleLevelScene, p_index: int, p_data: PuzzleLevelData,
		p_theme: WorldTheme, viewport_size: Vector2) -> void:
	scene = p_scene
	index = p_index
	data = p_data
	theme_res = p_theme
	# Optik (theme_res: Wände, Hintergrund, Gefühl) kann von `skin`/`look` kommen;
	# was die Dinge sind (Schere, Seidenpapier, Fächer), bestimmt die Welt des Levels.
	own_look = scene.theme_res.look if scene != null and scene.theme_res != null else p_theme.look
	n7_welt = N7Stil.welt_des_raums(data.appearance(), scene._world_number() if scene != null else 0)
	tape_stage = tape_stage_for(scene.manifest.id if scene != null and scene.manifest != null else "",
		scene.manifest.type if scene != null and scene.manifest != null else "normal",
		data.appearance(), own_look)
	grid = PuzzleGrid.new(data.cols, data.rows, viewport_size)
	frame(viewport_size)
	strip_player.room = self
	add_child(strip_player)
	_build_paper()
	wall_stains = Node2D.new()
	wall_stains.name = "WallStains"
	add_child(wall_stains)
	wall_painter = WallPainter.new()
	add_child(wall_painter)
	if theme_res.pinsel:
		# Welt 5: die Wandfüllung wird mit der Levelnummer heller.
		wall_painter.fill_tint = PinselArt.fill_tint(PinselArt.step_of(
			scene.manifest.id if scene != null and scene.manifest != null else "", data.free))
	var lid := scene.manifest.id if scene != null and scene.manifest != null else ""
	wall_painter.setup(data, grid, theme_res, viewport_size, "%s_%d" % [lid, index], lid)
	if wall_painter.welt == 2:
		sparks = SparkLayer.new()
		sparks.name = "Funken"
		sparks.room = self
		add_child(sparks)
	if data.has_ember or data.has_crack:
		ember_layer = EmberArt.EmberLayer.new()
		add_child(ember_layer)
		ember_layer.setup(self)
	floor_stains = Node2D.new()
	floor_stains.name = "FloorStains"
	add_child(floor_stains)
	_build_elements()
	_build_trace()
	if theme_res.look == 3:
		_build_crane()
	if data.wind != 0:
		wind_layer = WindLayer.new()
		wind_layer.name = "Wind"
		add_child(wind_layer)
		wind_layer.setup(self)
		if own_look == 3:
			_build_fan()
	if data.rain > 0:
		rain_layer = RainLayer.new()
		add_child(rain_layer)
		rain_layer.setup(self)
	if data.dark_k > 0:
		dark_layer = RainArt.DarkLayer.new()
		add_child(dark_layer)
		dark_layer.setup(self)
	if data.has_brush:
		stroke_layer = PaperArt.StrokeLayer.new()
		stroke_layer.name = "Strokes"
		stroke_layer.grid = grid
		stroke_layer.data = data
		stroke_layer.room = self
		stroke_layer.set_process(false)
		add_child(stroke_layer)
	_floaters = Node2D.new()
	_floaters.name = "Floaters"
	add_child(_floaters)
	board = Board.new()
	board.scene = scene
	board.room = self
	add_child(board)
	_objects = Node2D.new()
	_objects.name = "Objects"
	add_child(_objects)
	if data.hint_kind != "":
		hint = GestureHint.new()
		hint.room = self
		add_child(hint)

func cell_center(cell: Vector2i) -> Vector2:
	return position + grid.cell_center(cell)

# ---------------------------------------------------------------- Ton

## Ein Mechanik-Ton (SoundBank.cue, Ton-Auftrag), nur aus dem Raum, in dem
## gerade gespielt wird. Die Elemente melden ihren Moment selbst (Platte
## gedrückt, Tür schwingt, Presse schlägt ...); die Regeln bleiben unberührt.
func cue(slot: String) -> void:
	if scene != null and not scene.rooms.is_empty() and scene.current_room() != self:
		return
	SoundBank.cue(slot)

## Für Elemente unter einem Raum: sucht den Raum und meldet dort.
static func cue_from(n: Node, slot: String) -> void:
	var at := n
	while at != null and not at is RoomView:
		at = at.get_parent()
	if at != null:
		(at as RoomView).cue(slot)
	else:
		SoundBank.cue(slot)

# ---------------------------------------------------------------- Aufbau

func _build_paper() -> void:
	# Lauf N7 R: Kein Blatt und keine herausgerissene Seite mehr hinter dem Feld: Boden und Rand
	# zeichnet der WallPainter, die Heftseiten-Zeichnung liegt im Hintergrund (LevelBackdrop).
	pass

## Das Blatt eines Bonuslevels: die herausgerissene letzte Seite.
class TornSheet:
	extends Node2D
	var rect := Rect2()
	func _draw() -> void:
		var pts := PackedVector2Array()
		var step := 22.0
		var x := rect.position.x
		var i := 0
		while x < rect.end.x:
			pts.append(Vector2(x, rect.position.y - 4.0 - 12.0 * WallPainter._h01(i, 1, 21)))
			x += step
			i += 1
		var y := rect.position.y
		while y < rect.end.y:
			pts.append(Vector2(rect.end.x + 3.0 + 9.0 * WallPainter._h01(i, 2, 22), y))
			y += step
			i += 1
		x = rect.end.x
		while x > rect.position.x:
			pts.append(Vector2(x, rect.end.y + 4.0 + 12.0 * WallPainter._h01(i, 3, 23)))
			x -= step
			i += 1
		y = rect.end.y
		while y > rect.position.y:
			pts.append(Vector2(rect.position.x - 3.0 - 9.0 * WallPainter._h01(i, 4, 24), y))
			y -= step
			i += 1
		var shadow := PackedVector2Array()
		for p in pts:
			shadow.append(p + Vector2(7, 9))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.16))
		draw_colored_polygon(pts, Color(0.975, 0.94, 0.83))
		var ly := rect.position.y + 30.0
		while ly < rect.end.y - 10.0:
			draw_line(Vector2(rect.position.x + 8, ly), Vector2(rect.end.x - 8, ly), Color(0.5, 0.6, 0.78, 0.25), 1.5)
			ly += 36.0
		pts.append(pts[0])
		draw_polyline(pts, Color(0.35, 0.27, 0.16, 0.75), 2.0, true)

## Jedes Spielelement bekommt seinen Streifen (ObjectArt), in allen Welten
## denselben. Ein Bild ist eine Zelle — die Zellgröße richtet sich nie nach
## der Grafik.
func _build_elements() -> void:
	var holder := Node2D.new()
	holder.name = "Elements"
	add_child(holder)
	var run_cells: Dictionary = {}
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			var ch := data.at(cell)
			if r == data.rows - 1 and ch != "#" and not "()Yg%".contains(ch):
				_add_abyss(holder, cell)
			if _add_paper(holder, ch, cell):
				continue
			match ch:
				"x":
					_add_strip(holder, "radiergummi", cell).set_n7("radiergummi")
					if data.at(cell + Vector2i.DOWN) != "#":
						# frei in der Luft: der rote Rand zeigt die ganze Zelle
						_add_strip(holder, "gefahr_rand", cell)
				"~":
					var puddle := PuddleCell.new()
					puddle.n7_welt = n7_welt
					holder.add_child(puddle)
					var first := cell
					while data.at(first + Vector2i.LEFT) == "~":
						first += Vector2i.LEFT
					puddle.setup(cell, grid.cell_top_left(cell), theme_res, first, data)
					_puddles[cell] = puddle
				"P", "Q":
					var plate := PlateCell.new()
					plate.n7_welt = n7_welt
					holder.add_child(plate)
					plate.setup(cell, grid.cell_top_left(cell), theme_res, data)
					_plates[cell] = plate
				"D", "F":
					var door := DoorCell.new()
					door.n7_welt = n7_welt
					holder.add_child(door)
					door.setup(cell, grid.cell_top_left(cell), theme_res, data)
					_doors[cell] = door
				"H", "a", "^", "p":
					# zusammenhängende Läufe werden unten als EIN Objekt gezeichnet
					if not run_cells.has(ch):
						run_cells[ch] = [] as Array[Vector2i]
					(run_cells[ch] as Array[Vector2i]).append(cell)
				"i", "V", "L", "R", "N", "c", "l", "z", \
				"f", "G", "j", "m", "h", "t", "[", "]", "<", ">":
					var mech := MechCell.new()
					mech.n7_welt = n7_welt
					holder.add_child(mech)
					if ch == "<" or ch == ">":
						holder.move_child(mech, 0)  # die Kette hängt hinter allem
					mech.setup(ch, cell, grid.cell_top_left(cell), theme_res, data)
					_mechs[cell] = mech
				"*":
					drop_node = DropCell.new()
					holder.add_child(drop_node)
					drop_node.n7_welt = n7_welt
					drop_node.setup(grid.cell_center(cell),
						"traene" if theme_res != null and theme_res.pinsel else "fetzen")
				"X":
					# Geheimer Ausgang: ein Riss im Papier, klein und ruhig.
					_add_strip(holder, "ausgang_geheim", cell)
				_:
					if cell == data.exit_cell:
						exit_node = ExitCell.new()
						exit_node.n7_welt = n7_welt
						holder.add_child(exit_node)
						exit_node.setup(cell, grid.cell_top_left(cell))
					elif ch == "o" and data.has_placement_points:
						point_cells.append(cell)
						_add_strip(holder, "wurfpunkt", cell).set_n7("platzierungspunkt")
	_build_runs(holder, run_cells)
	# Lauf T4 B: die leere Stelle (`_`), ein nasser Fleck, wo ein Frosch säße.
	# Reine Deko, die Zelle ist Luft; der Fleck liegt unten in der Zelle auf
	# dem Boden darunter und bleibt hinter Inky und den Echos.
	for spot: Vector2i in data.empty_spots:
		var mark := StripSprite.make("leere_stelle", grid.cell_center(spot))
		mark.name = "EmptySpot"
		mark.set_n7("leere_stelle")
		mark.still(0)
		holder.add_child(mark)
		holder.move_child(mark, 0)

## Zellen der Welten 3 und 4 (PaperArt). Die Schere ist die Lichtfalle 'L' im
## Origami-Stil, das Siegel die Presse 'z' im Tuschebild-Stil; in den anderen
## Welten bleiben beide, wie sie waren (MechCell). Rückgabe: true = erledigt.
func _add_paper(holder: Node2D, ch: String, cell: Vector2i) -> bool:
	var node: PaperArt.Cell = null
	match ch:
		"U", "W":
			node = PaperArt.FoldCell.new()
		"(", ")":
			node = PaperArt.FrogCell.new()
		"e", "w", "n":
			node = PaperArt.BrushCell.new()
		"Y":
			node = PaperArt.BambooCell.new()
		"u":
			node = RainArt.SoftCell.new()
		"v":
			node = RainArt.BlotCell.new()
		"I":
			node = RainArt.StopperCell.new()
		"J":
			node = RainArt.HookCell.new()
			has_hook = true
		"L":
			if own_look == 3:
				node = PaperArt.ScissorCell.new()
		"z":
			if own_look == 4:
				node = PaperArt.SealCell.new()
	if node == null:
		return false
	node.n7_welt = n7_welt
	holder.add_child(node)
	node.setup(ch, cell, grid.cell_top_left(cell), theme_res, data)
	if node is PaperArt.FoldCell:
		_folds[cell] = node
		(node as PaperArt.FoldCell).tape = -1   # Lauf N12 W (C3): Pflaster trägt nur der Frosch
	else:
		_papers[cell] = node
	if node is PaperArt.FrogCell and data.frog_uses > 0:
		# Lauf T4 B: Taucht der Frosch ab, ist seine Zelle Wasser. Die Pfütze
		# liegt schon da, unsichtbar, und gehört dem Frosch (er zeigt sie).
		var puddle := PuddleCell.new()
		puddle.n7_welt = n7_welt
		holder.add_child(puddle)
		puddle.setup(cell, grid.cell_top_left(cell), theme_res, cell, data)
		puddle.visible = false
		_puddles[cell] = puddle
		(node as PaperArt.FrogCell).water = puddle
	return true

## Der Fächer (Welt 3): am Raumrand auf der Seite, von der der Wind kommt, in
## der Wand auf halber Höhe, und er weht in den Raum. Lauf E: Er fächelt (6
## Bilder, 10 je Sekunde), liegt ganz in seiner Zelle, und sein Bild bläst
## nach links: für Wind nach rechts gespiegelt.
const FAN_SIZE := 1.0

func _build_fan() -> void:
	var dir := signi(data.wind)
	var col := 0 if dir > 0 else data.cols - 1
	var row := data.rows / 2
	var gemalt := N7Stil.hat_element(n7_welt, "faecher")
	for k in data.rows:
		var r := row + (k + 1) / 2 * (1 if k % 2 == 0 else -1)
		if r >= 1 and r < data.rows - 1 and data.at(Vector2i(col, r)) == "#" \
				and (not gemalt or (data.at(Vector2i(col, r - 1)) == "#" and data.at(Vector2i(col, r + 1)) == "#")):
			row = r
			break
	fan = StripSprite.make("faecher", grid.cell_center(Vector2i(col, row)))
	fan.name = "Fan"
	fan.z_index = 4
	fan.loop()
	if gemalt:
		# Lauf N7 E: der gemalte Fächer steht mit seiner flachen Seite an der Außenkante der
		# Wandzelle, sein Bogen zeigt in den Raum, daneben drei Windlinien. Das ersetzt die
		# Wellen und den Fächer-Streifen.
		var edge := grid.cell_top_left(Vector2i(col, row)) + Vector2(0.0 if dir > 0 else PuzzleGrid.CELL_SIZE,
			PuzzleGrid.CELL_SIZE * 0.5)
		fan.position = edge
		fan.rotation = FanArt.rotation_for(dir)
		fan.n7_welt = n7_welt
		fan.n7_parts = FanArt.parts()
		fan.set_n7("faecher")
		fan.material = N12Anim.fan_material()   # Lauf N12 W (C2): schwenkt +-8 Grad in 1,2 s
		add_child(fan)
		wind_lines = FanArt.WindLines.new()
		add_child(wind_lines)
		wind_lines.setup(self, edge)
		if wind_layer != null:
			wind_layer.hide_waves()
		return
	fan.scale = Vector2(FAN_SIZE * float(-dir), FAN_SIZE)
	add_child(fan)
	if wind_layer != null:
		wind_layer.set_fan_cell(Vector2i(col, row))

## Ein Kranich am Faden (Welt 3), reine Deko und sparsam: höchstens einer je
## Raum und nicht in jedem. Er hängt unter der Decke in freier Luft; rundum
## liegt kein Spielelement und niemand kann dort stehen.
func _build_crane() -> void:
	if WallPainter._h01(data.cols, data.rows + index * 7, data.display_name.length()) < 0.34:
		return
	var best := Vector2i(-1, -1)
	var best_score := -1.0
	for r in range(1, data.rows - 2):
		for c in range(1, data.cols - 1):
			var at := Vector2i(c, r)
			if data.at(at + Vector2i.UP) != "#":
				continue
			var free := true
			for dy in range(0, 3):
				for dx in range(-1, 2):
					if data.at(at + Vector2i(dx, dy)) != ".":
						free = false
			var score := WallPainter._h01(c, r, 91)
			if free and score > best_score:
				best_score = score
				best = at
	if best.x < 0:
		return
	var crane := StripSprite.make("kranich", grid.cell_center(best))
	crane.name = "Crane"
	crane.modulate = Color(1, 1, 1, 0.6)
	add_child(crane)

## Der Erste als stumme Spur (Runde 5, E2): ab Welt 2, Level 4 liegt in
## jedem dritten Level ein dunkler, trockener Fleck in Helmform; Welt 3 und 5
## haben ihr eigenes Bild (`spur_w3`, `spur_w5`). Welt 4 (Regen) hat keine. Reine Dekoration mitten in einer Wandfläche (nie auf
## oder neben einer Zelle, die man betreten kann), ohne Regel und ohne Solver.
static func trace_level(level_id: String) -> bool:
	var world := LevelCatalog.world_of(level_id)
	var n := LevelCatalog.number_of(level_id)
	if world == 2:
		return n >= 4 and (n - 4) % 3 == 0
	if world == 3 or world == 5:
		return (n - 1) % 3 == 0
	return false

func _build_trace() -> void:
	if scene == null or scene.manifest == null or index != 1:
		return
	if not trace_level(scene.manifest.id):
		return
	var best := Vector2i(-1, -1)
	var best_score := -1.0
	for r in range(1, data.rows - 1):
		for c in range(1, data.cols - 1):
			var cell := Vector2i(c, r)
			var deep := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if data.at(cell + Vector2i(dx, dy)) != "#":
						deep = false
			if deep:
				var score := WallPainter._h01(c, r, 77)
				if score > best_score:
					best_score = score
					best = cell
	if best.x < 0:
		return
	var mark: Node2D
	match theme_res.look:
		3:
			mark = StripSprite.make("spur_w3")   # zerdrückte Faltfigur, Tintenfleck
		4:
			mark = StripSprite.make("spur_w5")   # Helm mit Goldrand
		_:
			mark = HelmetStain.new()
	mark.position = grid.cell_center(best)
	mark.name = "FirstTrace"
	add_child(mark)

class HelmetStain:
	extends Node2D
	func _draw() -> void:
		var dark := Color(0.13, 0.11, 0.10, 0.82)
		var r := PuzzleGrid.CELL_SIZE * 0.36
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI + PI * float(i) / 12.0
			pts.append(Vector2.from_angle(a) * r + Vector2(0, -r * 0.1))
		pts.append(Vector2(r * 1.05, r * 0.55))
		pts.append(Vector2(r * 0.35, r * 0.75))
		pts.append(Vector2(-r * 0.35, r * 0.75))
		pts.append(Vector2(-r * 1.05, r * 0.55))
		draw_colored_polygon(pts, dark)
		draw_line(Vector2(-r * 0.6, r * 0.12), Vector2(r * 0.6, r * 0.12), Color(0.93, 0.91, 0.86, 0.55), 3.0, true)
		draw_circle(Vector2(r * 0.9, r * 1.0), r * 0.12, dark)
		draw_circle(Vector2(-r * 0.7, r * 1.15), r * 0.08, dark)

func _build_runs(holder: Node2D, run_cells: Dictionary) -> void:
	for ch: String in run_cells:
		for run: Array[Vector2i] in ElementRun.runs_of(ch, run_cells[ch]):
			var node := ElementRun.new()
			node.n7_welt = n7_welt
			holder.add_child(node)
			node.setup(ch, run, grid, theme_res, data, own_look)
			_runs.append(node)

## Offener Boden: Wer hier hinausfällt, stirbt. In jeder offenen Zelle der
## untersten Reihe stehen dieselben Stacheln wie überall (Korrektur C7; vorher
## kleine rote Zähne, in Welt 1 die einzigen "Stacheln"). Wo die Zelle schon
## selbst tötet (Pfütze, Radiergummi, Stacheln), liegt nur die Kante darunter.
class AbyssMark:
	extends Node2D
	var cs: float
	func _draw() -> void:
		draw_rect(Rect2(0, 0, cs, 18), Color(0.08, 0.07, 0.07, 0.9))

func _add_abyss(holder: Node2D, cell: Vector2i) -> void:
	if abyss_spikes(data, cell):
		_add_strip(holder, "stacheln", cell)
		return
	var mark := AbyssMark.new()
	mark.cs = PuzzleGrid.CELL_SIZE
	mark.position = grid.cell_top_left(cell) + Vector2(0, PuzzleGrid.CELL_SIZE)
	mark.z_index = 2
	holder.add_child(mark)

static func abyss_spikes(d: PuzzleLevelData, cell: Vector2i) -> bool:
	# Frosch und Bambus-Spross sind fest wie Wand: Dort fällt niemand hinaus.
	return cell.y == d.rows - 1 and not "#~ax^()Y".contains(d.at(cell))

## Ein Streifen in einer Zelle, der immer läuft (Startbild aus der Zelle).
func _add_strip(holder: Node2D, strip: String, cell: Vector2i) -> StripSprite:
	var spr := StripSprite.make(strip, grid.cell_center(cell))
	spr.n7_welt = n7_welt
	spr.loop(ObjectArt.start_of(strip, cell))
	if strip == "stacheln":
		spr.set_n7("stacheln")   # Abgrund: Spitzen nach oben, wie die Streifen
	holder.add_child(spr)
	return spr

# ---------------------------------------------------------------- Zustand

## "Zustand hat sich geändert": Overlay, Element-Texturen, Objekt-Nodes.
func sync(state: PuzzleState, show_targets: bool) -> void:
	if state != null and show_targets and not state.dead and not state.won:
		board.update_targets(PuzzleRules.valid_throw_targets(data, state))
	else:
		var none: Array[Vector2i] = []
		board.update_targets(none)
	board.queue_redraw()
	refresh_elements(state)
	sync_objects(state)
	if hint != null:
		hint.refresh(state, scene.current_room() == self and show_targets)

## Zustandsabhängige Texturen nachziehen (Tür, Platte, Pfütze, Tropfen).
func refresh_elements(state: PuzzleState) -> void:
	if state == null:
		return
	var snap := _snap
	_snap = false
	# Eine Platte zeigt "gedrückt", wenn ihre Gruppe laut Regeln gedrückt ist
	# UND auf genau dieser Platte etwas Drückendes steht (wie
	# PuzzleRules.plate_pressed: Player, Statue, Block, Brocken).
	var ps := _plate_state(state)
	var pending := _echo_pending()
	# Lauf T7, B3: Folgt in dieser Aktion etwas auf eine Landung, zeigen Tür,
	# Faltboden und Waage den Stand erst, wenn die Platte sichtbar gedrückt ist
	# (`_follow_hold`) und was fallen muss, erst danach (`_gate`).
	var hold_followers := _follow_hold and not snap
	for run in _runs:
		run.refresh(state, snap, _paper_hold if run.kind == "p" else _fill_hold, pending)
	for cell: Vector2i in _plates:
		var plate: PlateCell = _plates[cell]
		var here := ps.player == cell or ps.statues.has(cell) \
			or ps.blocks.has(cell) or ps.boulders.has(cell)
		var was := plate.is_pressed()
		plate.set_pressed(here and PuzzleRules.plate_pressed(data, ps, plate.group), snap)
		if not snap and was != plate.is_pressed():
			cue("plate")
			_plate_flip_t = _clock()
			_plate_flipped = true
			_trace("plate")
	for cell: Vector2i in _puddles:
		if _fill_hold.has(cell) and state.filled.has(cell):
			continue  # das Geschoss ist noch unterwegs
		(_puddles[cell] as PuddleCell).set_filled(state.filled.has(cell))
	for cell: Vector2i in _doors:
		if hold_followers:
			break   # die Tür wartet auf die Platte
		var solid := not _door_open(ps, cell)
		if not snap and _door_solid.has(cell) and _door_solid[cell] != solid:
			cue("door")
			_door_moved = maxf(_door_moved, DoorCell.OPEN_TIME)
			_trace("door")
		_door_solid[cell] = solid
		(_doors[cell] as DoorCell).set_solid(solid, snap)
	# Faltboden wie die Tür: nach dem Plattenstand, den man sieht.
	for cell: Vector2i in _folds:
		if hold_followers:
			break
		var fold := _folds[cell] as PaperArt.FoldCell
		var was_fold := fold.shown_solid()
		fold.refresh(ps, snap)
		if not snap and fold.shown_solid() != was_fold:
			_door_moved = maxf(_door_moved, PaperArt.FOLD_TIME)
			_trace("fold")
	for cell: Vector2i in _papers:
		# Lauf N12 C (C5): Das Löschblatt wird erst dunkel, wenn das Echo darauf gelandet ist (wie die Platte).
		(_papers[cell] as PaperArt.Cell).refresh(ps if _papers[cell] is RainArt.BlotCell else state, snap)
	if stroke_layer != null:
		stroke_layer.sync(state, ps, snap)
	if rain_layer != null:
		rain_layer.refresh(state, snap)
	if dark_layer != null:
		dark_layer.refresh(state, snap)
	if ember_layer != null:
		ember_layer.refresh(state, snap)
	for cell: Vector2i in _mechs:
		# Kaffeefleck und Licht merken ein Echo erst, wenn es angekommen ist.
		var mech: MechCell = _mechs[cell]
		if _gate and not snap and (mech.ch == "<" or mech.ch == ">"):
			continue   # die Schalen fahren mit dem, was fällt
		mech.refresh(ps if mech.ch == "c" or mech.ch == "l" or mech.ch == "<" or mech.ch == ">" else state, snap)
	if drop_node != null:
		drop_node.set_collected(state.drop, grid.cell_center(state.player))
	if exit_node != null:
		var reachable := state.won or state.player == data.exit_cell \
			or TapPath.clean(data, state, data.exit_cell)
		exit_node.set_reachable(reachable)

## Ob eine Tür offen gezeichnet wird. Die Regeln haben dafür (Runde 6, Phase
## 5a) eine eigene Funktion `PuzzleRules.door_open`: Eine Tür, in der etwas
## steckt, ist verklemmt offen, obwohl die Zelle durch das Objekt fest ist.
## Gibt es die Funktion nicht, gilt wie bisher is_solid.
static var _door_open_known := -1

func _door_open(state: PuzzleState, cell: Vector2i) -> bool:
	if _door_open_known < 0:
		_door_open_known = 0
		for m: Dictionary in (PuzzleRules as Script).get_script_method_list():
			if m["name"] == "door_open":
				_door_open_known = 1
	if _door_open_known == 1:
		return bool((PuzzleRules as Script).call("door_open", data, state, cell))
	return not PuzzleRules.is_solid(data, state, cell)

func puddle_at(cell: Vector2i) -> PuddleCell:
	return _puddles.get(cell)

## Für Tests und Dev-Bilder: die gezeichnete Tür/Platte einer Zelle.
func door_at(cell: Vector2i) -> DoorCell:
	return _doors.get(cell)

func plate_at(cell: Vector2i) -> PlateCell:
	return _plates.get(cell)

## Lauf N8: die gezeichnete Mechanik-Zelle (Tintenfass, Rift, Haftnotiz, Lampe, Presse, Sperrzone ...).
func mech_at(cell: Vector2i) -> MechCell:
	return _mechs.get(cell)

func fold_at(cell: Vector2i) -> PaperArt.FoldCell:
	return _folds.get(cell)

## Lauf N12 W: Türen, Faltböden und der abgehende Frosch springen ans Ende ihrer Animation (der Spieler macht
## weiter). Der Regelzustand ist längst da; das ändert nur die Ansicht.
func finish_elements() -> void:
	for cell: Vector2i in _doors:
		(_doors[cell] as DoorCell).finish()
	for cell: Vector2i in _folds:
		(_folds[cell] as PaperArt.FoldCell).finish()
	for cell: Vector2i in _papers:
		if _papers[cell] is PaperArt.FrogCell:
			(_papers[cell] as PaperArt.FrogCell).finish()

## Frosch, Schere, Siegel, Pinselpunkt oder Bambus einer Zelle (null = keins).
func paper_at(cell: Vector2i) -> PaperArt.Cell:
	return _papers.get(cell)

## Der Frosch auf `cell` duckt sich und federt (er schleudert gerade etwas).
## `left`: seine übrigen Würfe nach diesem Sprung (Ereignis `frog`, -1 = nicht
## bekannt); die Zahl über ihm springt mit.
func frog_spring(cell: Vector2i, left: int = -1) -> void:
	var frog := _papers.get(cell) as PaperArt.FrogCell
	if frog != null:
		frog.spring(left)
	cue("frog")

## Ereignis `frog_dive`: der Frosch auf `cell` taucht ab, die Zelle wird Wasser.
func frog_dive(cell: Vector2i) -> void:
	var frog := _papers.get(cell) as PaperArt.FrogCell
	if frog != null:
		frog.dive()   # der Ton kommt mit dem Ereignis (SoundBank.EVENT_SLOTS)

## Vor einer Aktion: Die Zahl über dem Frosch bleibt bei `n`, bis er springt.
func frog_hold(cell: Vector2i, n: int) -> void:
	var frog := _papers.get(cell) as PaperArt.FrogCell
	if frog != null:
		frog.hold_left(n)

func frog_at(cell: Vector2i) -> PaperArt.FrogCell:
	return _papers.get(cell) as PaperArt.FrogCell

## Wo die Schiffe gezeichnet sind: Zelle -> Node.
func ship_node(cell: Vector2i) -> PaperArt.ShipNode:
	return _ship_nodes.get(cell)

func ship_cells_shown() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in _ship_nodes:
		out.append(cell)
	return out

func koi_nodes() -> Array[PaperArt.KoiNode]:
	return _koi_nodes

## Alle dynamischen Nodes sofort weg (Reset, Undo).
func clear_objects() -> void:
	for n: Node in _obj_nodes.values():
		n.queue_free()
	_obj_nodes.clear()
	for n: Node in _eater_nodes:
		n.queue_free()
	_eater_nodes.clear()
	for n: Node in _ship_nodes.values():
		n.queue_free()
	_ship_nodes.clear()
	for n: Node in _koi_nodes:
		n.queue_free()
	_koi_nodes.clear()
	release_holds()
	_snap = true
	_echo_facing.clear()
	_purge_stray_echoes()
	for holder: Node2D in [wall_stains, floor_stains]:
		if holder != null:
			for n: Node in holder.get_children():
				n.queue_free()

## Echos, die gerade zerfließen (zurückgeholt oder verschwunden), gehören zu
## keiner Zelle mehr. Nach Undo oder Neustart darf keines davon stehen
## bleiben: Was im Raum steht, entspricht genau dem Zustand.
func _purge_stray_echoes() -> void:
	if _objects == null:
		return
	var known: Dictionary = {}
	for n: Node in _obj_nodes.values():
		known[n] = true
	for n: Node in _objects.get_children():
		if (n is EchoSprite or n.has_meta("dissolving")) and not known.has(n):
			n.queue_free()

## Zellen aller Echos, die gerade als Node stehen (für den Saugstrom beim
## Raumwechsel).
func echo_cells(state: PuzzleState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in state.statues:
		out.append(cell)
	for cell: Vector2i in state.wet:
		out.append(cell)
	return out

## Das stehende Echo einer Zelle (null = keins). Für Animator und Tests.
## Welches Objekt hier gezeichnet ist: "e" Echo, "b" Block, "o" Brocken, "".
func object_kind_at(cell: Vector2i) -> String:
	for kind: String in ["e", "b", "o"]:
		if _obj_nodes.has("%s:%s" % [kind, cell]):
			return kind
	return ""

func echo_node(cell: Vector2i) -> EchoSprite:
	return _obj_nodes.get("e:%s" % cell)

## Steht dieses Echo (noch) auf dem Blatt, oder zerfließt es gerade?
func holds_echo(n: EchoSprite) -> bool:
	return _obj_nodes.get("e:%s" % n.get_meta("cell", Vector2i(-1, -1))) == n

## Alle Echo-Nodes des Raums, auch solche, die gerade zerfließen.
func echo_sprites() -> Array[EchoSprite]:
	var out: Array[EchoSprite] = []
	for n: Node in _objects.get_children():
		if n is EchoSprite and not n.is_queued_for_deletion():
			out.append(n)
	return out

# ---------------------------------------------------------------- Wurf unterwegs

## Ein Wurf beginnt: Das Echo auf `cell` (bzw. die Füllung der Pfütze)
## erscheint erst mit der Ankunft des Geschosses.
func hold_echo(cell: Vector2i, action: int = 0) -> void:
	_echo_holds[cell] = action

## Das Echo eines laufenden Wurfs entsteht nicht auf `from`, sondern auf `to`
## (ein Koi trägt es in derselben Aktion weiter).
func move_echo_hold(from: Vector2i, to: Vector2i) -> void:
	if _echo_holds.has(from):
		_echo_holds[to] = _echo_holds[from]
		_echo_holds.erase(from)

func hold_fill(cell: Vector2i) -> void:
	_fill_hold[cell] = true

func release_fill(cell: Vector2i) -> void:
	_fill_hold.erase(cell)
	if scene != null and scene.state != null and scene.current_room() == self:
		for run in _runs:
			if run.cells.has(cell):
				run.refresh(scene.state, false, _fill_hold)

## Das Papier unter `cell` reißt erst mit dem Aufschlag des Wurfs (4.1).
func hold_paper(cell: Vector2i) -> void:
	_paper_hold[cell] = true

## Aufschlag: Jetzt reißt das Papier.
func release_paper(cell: Vector2i) -> void:
	if not _paper_hold.erase(cell):
		return
	if scene != null and scene.state != null and scene.current_room() == self:
		for run in _runs:
			if run.cells.has(cell):
				run.refresh(scene.state, false, _paper_hold)

func has_holds() -> bool:
	return not _echo_holds.is_empty()

## Lauf T7, B3: Die Aktion beginnt. `fall_to`: Zielzellen der Objekte, die erst
## nach der Landung fallen; `scale_to`: Zielzelle -> Dauer der Waagefracht;
## `push`: Dauer von Inkys Schritt, wenn er etwas schiebt (0 = nichts).
func begin_staging(state: PuzzleState, fall_to: Dictionary, scale_to: Dictionary, push: float) -> void:
	end_staging()
	_staged = state
	_follow_hold = true
	_gate = not fall_to.is_empty() or not scale_to.is_empty()
	_gate_dests = fall_to
	_scale_moves = scale_to
	_push_dur = push
	_plate_flipped = false
	_door_moved = 0.0

## Lauf T7, B4: Zielzelle des Brockens -> {"at": Wand, "from": Zelle darüber}.
var _crack_stops: Dictionary = {}
## Wände, die schon gebrochen gezeigt wurden (diese Aktion).
var cracked_at: Dictionary = {}

## Brocken, die diese Aktion verschwinden, bleiben stehen, bis `_crack_fall_gone` sie
## durch die zerschlagene Wand fallen ließ.
var hold_boulders := false

func set_crack_stops(stops: Dictionary) -> void:
	_crack_stops = stops
	cracked_at.clear()

func _crack_hit(wall: Vector2i) -> void:
	cracked_at[wall] = true
	if scene != null and scene.current_room() == self:
		EmberArt.crack(scene, self, wall)

## Läuft noch ein Brocken (Fall, Rollen, gehaltener Sturz)?
func objects_moving() -> bool:
	for key: String in _obj_nodes:
		var n: Node2D = _obj_nodes[key]
		if n.has_meta("move"):
			var mv: Variant = n.get_meta("move")
			if mv is Tween and (mv as Tween).is_valid() \
					and ((mv as Tween).is_running() or _gated_tweens.has(mv)):
				return true
	return false

## Wie lange die gerade gedrückte (oder gehobene) Platte noch läuft.
func plate_settle_left() -> float:
	if not _plate_flipped or _plate_flip_t < 0.0:
		return 0.0
	return maxf(0.0, PLATE_TIME - (_clock() - _plate_flip_t))

## Die Uhr der Darstellung (Sekunden, vom Animator gezählt).
func _clock() -> float:
	return scene.anim.clock if scene != null and scene.anim != null else 0.0

## Türen und Faltböden zeigen jetzt den Stand. Rückgabe: wie lange sie brauchen
## (0 = nichts bewegt sich).
func release_followers() -> float:
	if not _follow_hold:
		return 0.0
	_follow_hold = false
	_door_moved = 0.0
	var st := _staged if _staged != null else (scene.state if scene != null else null)
	if st != null and scene.current_room() == self:
		refresh_elements(st)
	return _door_moved

## Was fallen muss, fällt jetzt: die gehaltenen Objekte und die Waagschalen.
func release_gate() -> void:
	if not _gate:
		return
	_gate = false
	_gate_dests.clear()
	_trace("fall")
	for tw in _gated_tweens:
		if tw.is_valid():
			tw.play()
	_gated_tweens.clear()
	var st := _staged if _staged != null else (scene.state if scene != null else null)
	if st != null and scene.current_room() == self:
		refresh_elements(st)

## Alles frei: Ende der Aktion, Abbruch oder nächste Aktion.
func end_staging() -> void:
	release_followers()
	release_gate()
	_staged = null
	_scale_moves.clear()
	_push_dur = 0.0

func _trace(what: String) -> void:
	if trace_on:
		trace_log.append([what, _clock()])

## So lange läuft das Drücken einer Platte (3 Bilder, `PlateCell.set_pressed`).
const PLATE_TIME := 0.15

func release_holds() -> void:
	var had_followers := _follow_hold
	hold_boulders = false
	_crack_stops.clear()
	_lift_holds.clear()
	_staged = null
	_scale_moves.clear()
	_push_dur = 0.0
	_follow_hold = false
	_gate = false
	_gate_dests.clear()
	for tw in _gated_tweens:
		if tw.is_valid():
			tw.play()
	_gated_tweens.clear()
	_echo_holds.clear()
	_fill_hold.clear()
	_paper_hold.clear()
	_water_sinks.clear()
	_koi_wait = false
	_carry_holds.clear()
	_flings.clear()
	_gone_holds.clear()
	for n: PaperArt.ShipNode in _ship_nodes.values():
		n.driven = false
	for c: Vector2i in _papers:
		if _papers[c] is PaperArt.FrogCell:
			(_papers[c] as PaperArt.FrogCell).release()
	# Lauf T7: Türen und Faltböden, die noch auf die Platte warteten, zeigen jetzt
	# sofort den echten Zustand (Undo, Neustart), ohne Bewegung und ohne Ton: Die
	# Aktion ist abgebrochen. `_snap` bleibt für den Abgleich danach stehen.
	if had_followers and scene != null and scene.state != null and scene.current_room() == self:
		var snap_next := _snap
		_snap = true
		refresh_elements(scene.state)
		_snap = snap_next

## Zustand für Platten und Türen: Solange ein Wurf DIESER Aktion noch fliegt,
## drückt sein Echo noch keine Platte — die Tür geht auf, wenn das Echo
## steht, nicht 0,3 s vorher. Sobald die nächste Aktion läuft, gilt sofort
## der echte Zustand (Inky darf durch die Tür, also ist sie offen).
func _plate_state(state: PuzzleState) -> PuzzleState:
	if (_echo_holds.is_empty() and _lift_holds.is_empty()) or scene == null or scene.anim == null:
		return state
	var shown: PuzzleState = null
	for cell: Vector2i in _lift_holds:
		if int(_lift_holds[cell]) != scene.anim.action_seq:
			return state
		if shown == null:
			shown = state.clone()
		shown.statues[cell] = true   # das Echo hebt erst ab: die Platte bleibt unten
	for cell: Vector2i in _echo_holds:
		if int(_echo_holds[cell]) != scene.anim.action_seq:
			return state
		if state.statues.has(cell) or state.wet.has(cell):
			if shown == null:
				shown = state.clone()
			shown.statues.erase(cell)
			shown.wet.erase(cell)
	return shown if shown != null else state

## Lauf T7, B3: Wartet etwas auf eine Landung dieser Aktion (ein Echo fliegt
## noch, eine Füllung, ein reißendes Papier) oder auf das Abheben eines Echos?
func landing_pending() -> bool:
	if scene == null or scene.anim == null:
		return false
	return _echo_pending() or not _fill_hold.is_empty() or not _paper_hold.is_empty() \
		or not _lift_holds.is_empty()

## Ein Echo wird zurückgeholt: Die Platte unter ihm bleibt gedrückt, bis es
## abgehoben hat (`release_lift`).
func hold_lift(cell: Vector2i) -> void:
	_lift_holds[cell] = scene.anim.action_seq

func release_lift(cell: Vector2i) -> void:
	if not _lift_holds.erase(cell):
		return
	_trace("lift")
	if scene != null and scene.state != null and scene.current_room() == self:
		scene.sync_board()

## Fliegt ein Wurf der laufenden Aktion noch?
func _echo_pending() -> bool:
	if scene == null or scene.anim == null:
		return false
	for cell: Vector2i in _echo_holds:
		if int(_echo_holds[cell]) == scene.anim.action_seq:
			return true
	return false

## Das Geschoss ist angekommen: Das Echo wächst aus der Lache (echo_spawn).
## Steht laut Regeln dort keines (mehr), passiert nichts; den Rest gleicht
## der Resync ab.
func spawn_echo(cell: Vector2i, state: PuzzleState, facing: int, boost: float = 1.0,
		ride_to: Vector2i = Vector2i(-1, -1)) -> void:
	_echo_holds.erase(cell)
	_echo_holds.erase(ride_to)
	_echo_facing[cell] = facing
	var key := "e:%s" % cell
	if state == null or _obj_nodes.has(key):
		return
	# Lauf N12 B5: Landet es auf einer Waagschale, steht es laut Regeln schon in `ride_to`
	# (die Schale fährt mit ihm); gezeichnet wird es erst dort, wo es landet.
	var at := ride_to if ride_to.x >= 0 else cell
	var is_wet := state.wet.has(at)
	if not is_wet and not state.statues.has(at):
		return
	var n := _add_echo(cell)
	_sink_object(n, scene.cargo_drop(cell), false)
	_update_rides(0.0)
	var frog := _papers.get(cell + Vector2i.DOWN) as PaperArt.FrogCell
	if frog != null:
		frog.duck()   # gelandet und liegen geblieben: sein Bogen ist blockiert
	n.spawn(is_wet, boost)
	if is_wet:
		n.set_drops(_drops_left(state, at))

func _add_echo(cell: Vector2i) -> EchoSprite:
	var n := EchoSprite.make(int(_echo_facing.get(cell, 1)))
	n.set_rain(maxi(data.rain, 0))   # Welt 4: der Zähler als Regentropfen, die nasse Gestalt
	n.position = grid.cell_center(cell)
	n.set_meta("cell", cell)
	_objects.add_child(n)
	_obj_nodes["e:%s" % cell] = n
	return n

func _drops_left(state: PuzzleState, cell: Vector2i) -> int:
	if data.wet_forever:
		return 3
	if data.rain > 0:
		return int(state.wet.get(cell, 1))   # Regen: der Zähler selbst (1 bis rain)
	return clampi(int(state.wet.get(cell, 1)), 1, 3)

## Diff-Synchronisation aller Objekt-Nodes (Echos "e", Schiebeblöcke "b",
## Boulder "o") mit dem Regelzustand. Echos stehen danach genau so, wie der
## Zustand sie nennt: trocken als starres echo_dry, nass auf dem letzten
## nassen Bild mit ihren Tropfen. Ein Echo, das die Regeln trocknen, trocknet
## sichtbar; eines, das verschwindet, zerfließt. Ohne `animate` (Undo) steht
## alles sofort.
func sync_objects(state: PuzzleState, animate: bool = true) -> void:
	if state == null:
		return
	if not animate:
		_snap = true
		release_holds()
		_purge_stray_echoes()
	var desired: Dictionary = {}
	for cell: Vector2i in state.statues:
		desired["e:%s" % cell] = [cell, "e"]
	for cell: Vector2i in state.wet:
		desired["e:%s" % cell] = [cell, "e"]
	for cell: Vector2i in state.blocks:
		desired["b:%s" % cell] = [cell, "b"]
	for cell: Vector2i in state.boulders:
		desired["o:%s" % cell] = [cell, "o"]
	# Was ein Koi in dieser Aktion noch trägt, bleibt bis zu seinem Ereignis
	# stehen, wo es gezeichnet ist. `shown_at`: gezeichnete Zelle -> Zelle im
	# Zustand.
	var shown_at: Dictionary = {}
	for dest: Vector2i in _carry_holds:
		var src: Vector2i = _carry_holds[dest]
		for kind: String in ["e", "b", "o"]:
			var dk := "%s:%s" % [kind, dest]
			var sk := "%s:%s" % [kind, src]
			if desired.has(dk) and _obj_nodes.has(sk) and not desired.has(sk):
				desired.erase(dk)
				desired[sk] = [src, kind]
				shown_at[src] = dest
	if animate:
		_move_objects(desired)
	for key: String in _obj_nodes.keys():
		if not desired.has(key):
			if animate and key.begins_with("e:") \
					and _gone_holds.has((_obj_nodes[key] as Node2D).get_meta("cell")):
				continue   # die Schere schneidet erst am Ende der Aktion
			if animate and hold_boulders and key.begins_with("o:"):
				continue   # Lauf T7, B4: er fällt erst noch durch die Lücke (_crack_fall_gone)
			var n: Node2D = _obj_nodes[key]
			_obj_nodes.erase(key)
			if not animate:
				n.queue_free()
			elif n is EchoSprite:
				(n as EchoSprite).dissolve()
			elif _water_sinks.has(n.get_meta("cell")):
				_dissolve_in_water(n, _water_sinks[n.get_meta("cell")])
				_water_sinks.erase(n.get_meta("cell"))
			else:
				var tw := n.create_tween()
				tw.tween_property(n, "modulate:a", 0.0, 0.15)
				tw.finished.connect(n.queue_free)
	for key: String in desired:
		if _obj_nodes.has(key):
			continue
		var cell: Vector2i = desired[key][0]
		var kind: String = desired[key][1]
		if kind == "e":
			if animate and _echo_holds.has(cell):
				continue  # entsteht mit der Ankunft des Geschosses
			_add_echo(cell).settle(state.wet.has(cell))
			continue
		var n := _make_object_node(kind)
		n.position = grid.cell_center(cell)
		n.set_meta("cell", cell)
		_objects.add_child(n)
		_obj_nodes[key] = n
		if animate:
			_settle_bounce(n)
	# Nass oder trocken, und der Zeitzünder (Runde 6, F): Ein nasses Echo
	# trägt so viele Tropfen, wie ihm Aktionen bleiben, bis es trocknet.
	for key: String in _obj_nodes:
		var en := _obj_nodes[key] as EchoSprite
		if en == null:
			continue
		var cell: Vector2i = en.get_meta("cell")
		var at: Vector2i = shown_at.get(cell, cell)
		var is_wet := state.wet.has(at)
		en.set_old(PuzzleRules.is_old_echo(data, state, at))
		en.set_wet(is_wet, animate)
		if is_wet:
			en.set_drops(_drops_left(state, at))
		if not animate:
			_stop_move(en)
			en.position = grid.cell_center(cell)
	for key: String in _obj_nodes:
		var on: Node2D = _obj_nodes[key]
		var oc: Vector2i = on.get_meta("cell")
		_sink_object(on, scene.cargo_drop(shown_at.get(oc, oc)), animate)
	_sync_floaters(state, animate)
	_update_rides(0.0 if animate else -1.0)
	# Ink Eater aus dem Zustand
	while _eater_nodes.size() < state.eaters.size():
		var en := _make_object_node("k")
		_objects.add_child(en)
		_eater_nodes.append(en)
	while _eater_nodes.size() > state.eaters.size():
		(_eater_nodes.pop_back() as Node).queue_free()
	for i in state.eaters.size():
		var e: Array = state.eaters[i]
		var node: Node2D = _eater_nodes[i]
		var target: Vector2 = grid.cell_center(e[0])
		if node.position.distance_to(target) > 1.0:
			if animate:
				var tw2 := node.create_tween()
				tw2.tween_property(node, "position", target, 0.12)
			else:
				node.position = target
		node.scale.x = absf(node.scale.x) * float(e[1])

## Lauf D, 4.4: Der Block (Brocken) aus `cell` fällt ins Wasser `water`.
func sink_into_water(cell: Vector2i, water: Vector2i) -> void:
	_water_sinks[cell] = water

## Lauf E, 7: Er fällt bis zur Wasserlinie (SINK_MOVE), dort ist sein Bild
## sofort weg und an der Wasserzelle läuft einmal der Streifen `aufloesen`
## (6 Bilder, 14 je Sekunde). Ersetzt die Übergangslösung aus Lauf D, 4.4.
const SINK_MOVE := 0.1

func _dissolve_in_water(n: Node2D, water: Vector2i) -> void:
	_stop_move(n)
	if n.has_meta("sink_tween"):
		(n.get_meta("sink_tween") as Tween).kill()
		n.remove_meta("sink_tween")
	n.set_meta("dissolving", true)
	var cs := PuzzleGrid.CELL_SIZE
	# auf dem Wasser: die Unterkante an der Wasserlinie
	var top := grid.cell_center(water) + Vector2(0, PaperArt.waterline(n7_welt) - cs * 0.5)
	var melt := func() -> void:
		cue("dissolve")
		n.queue_free()
		var fx := StripSprite.make("aufloesen", grid.cell_center(water))
		fx.name = "Aufloesen"
		fx.set_meta("dissolving", true)
		_objects.add_child(fx)
		fx.once(PackedInt32Array(range(ObjectArt.frames("aufloesen"))), fx.queue_free)
	if n.position.distance_to(top) > 1.0:
		var tw := n.create_tween()
		tw.tween_property(n, "position", top, SINK_MOVE) 			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.finished.connect(melt)
	else:
		melt.call()

## Objekt um `drop` px tiefer zeichnen (Fracht auf Schiff, Koi, Frosch). Der
## Node bleibt in seiner Zelle, nur seine Kinder rücken.
func _sink_object(n: Node2D, drop: float, animate: bool) -> void:
	if is_equal_approx(float(n.get_meta("sink_goal", 0.0)), drop):
		return
	n.set_meta("sink_goal", drop)
	var put := func(v: float) -> void:
		var by := v - float(n.get_meta("sink", 0.0))
		n.set_meta("sink", v)
		for c in n.get_children():
			if c is Node2D:
				(c as Node2D).position.y += by
	if n.has_meta("sink_tween"):
		(n.get_meta("sink_tween") as Tween).kill()
		n.remove_meta("sink_tween")
	if not animate:
		put.call(drop)
		return
	var tw := n.create_tween()
	n.set_meta("sink_tween", tw)
	tw.tween_method(put, float(n.get_meta("sink", 0.0)), drop, 0.12)

## Eine Aktion ist fertig gespielt (LevelAnimator.play): Schere schnappt,
## Bambus wacht auf, ein blockierter Frosch duckt sich.
func action_end(state: PuzzleState) -> void:
	if state == null:
		return
	for cell: Vector2i in _papers:
		(_papers[cell] as PaperArt.Cell).action_end(state, _echo_holds.has(cell + Vector2i.UP))

## Das Echo auf `cell` bleibt sichtbar, bis die Schere schnappt.
func hold_gone(cell: Vector2i) -> void:
	if _obj_nodes.has("e:%s" % cell):
		_gone_holds[cell] = true

func release_gone(cell: Vector2i) -> bool:
	return _gone_holds.erase(cell)

# ---------------------------------------------------------------- Schiff, Koi

## Schiffe und Koi nach dem Zustand. Ein Schiff, das fährt, führt der Animator
## (`driven`); Koi, deren Ereignis noch kommt, bleiben stehen (`_koi_wait`).
## Ohne `animate` steht alles sofort, wo der Zustand es nennt.
func _sync_floaters(state: PuzzleState, animate: bool) -> void:
	var missing: Array[Vector2i] = []
	for cell: Vector2i in state.ships:
		if not _ship_nodes.has(cell):
			missing.append(cell)
	for cell: Vector2i in _ship_nodes.keys():
		if state.ships.has(cell):
			continue
		var ship: PaperArt.ShipNode = _ship_nodes[cell]
		_ship_nodes.erase(cell)
		var best := Vector2i(-1, -1)
		for m in missing:
			if m.y == cell.y and (best.x < 0 or absi(m.x - cell.x) < absi(best.x - cell.x)):
				best = m
		if best.x < 0:
			ship.queue_free()
			continue
		missing.erase(best)
		_ship_nodes[best] = ship
		ship.cell = best
		if animate and not ship.driven:
			ship.stop()
			ship.move = ship.create_tween()
			ship.move.tween_property(ship, "position", grid.cell_center(best),
				clampf(0.05 * float(absi(best.x - cell.x)), 0.05, 0.25))
	for cell in missing:
		var ship := PaperArt.ShipNode.new()
		ship.n7_welt = n7_welt
		ship.tape = -1   # Lauf N12 W (C3): das Schiffchen hat nie ein Pflaster
		ship.cell = cell
		ship.position = grid.cell_center(cell)
		_floaters.add_child(ship)
		_ship_nodes[cell] = ship
	if not animate:
		for cell: Vector2i in _ship_nodes:
			var ship: PaperArt.ShipNode = _ship_nodes[cell]
			ship.stop()
			ship.driven = false
			ship.position = grid.cell_center(cell)
	while _koi_nodes.size() < state.koi.size():
		var k: Array = state.koi[_koi_nodes.size()]
		var node := PaperArt.KoiNode.new()
		node.n7_welt = n7_welt
		node.position = grid.cell_center(k[0])
		node.cell = k[0]
		node.face(int(k[1]), true)
		_floaters.add_child(node)
		_koi_nodes.append(node)
	while _koi_nodes.size() > state.koi.size():
		(_koi_nodes.pop_back() as Node).queue_free()
	for i in state.koi.size():
		_koi_nodes[i].pool = _koi_pool(state, state.koi[i][0])
	if animate and _koi_wait:
		return
	for i in state.koi.size():
		var k: Array = state.koi[i]
		_koi_nodes[i].swim_to(grid.cell_center(k[0]), k[0], not animate)
		_koi_nodes[i].face(int(k[1]), not animate)

## Lauf N16 E: linke und rechte Wand des offenen Wassers, in dem `cell` liegt (x im Raum).
func _koi_pool(state: PuzzleState, cell: Vector2i) -> Vector2:
	var ends: Array[Vector2i] = [cell, cell]
	for i in 2:
		var step := Vector2i.LEFT if i == 0 else Vector2i.RIGHT
		var next := ends[i] + step
		while data.in_bounds(next) and PuzzleRules.cell_at(data, state, next) == "~" and not state.filled.has(next):
			ends[i] = next
			next += step
	var cs := PuzzleGrid.CELL_SIZE
	return Vector2(grid.cell_top_left(ends[0]).x, grid.cell_top_left(ends[1]).x + cs)

## Lauf N16 E: Was auf einem Koi steht (auch ein ganzer Stapel), hebt und senkt sich mit seinem Rücken.
## `delta` < 0: ohne Übergang.
func _update_rides(delta: float) -> void:
	if _koi_nodes.is_empty():
		return
	var at: Dictionary = {}
	for key: String in _obj_nodes:
		at[(_obj_nodes[key] as Node2D).get_meta("cell")] = true
	for key: String in _obj_nodes:
		var n: Node2D = _obj_nodes[key]
		var top: Vector2i = n.get_meta("cell")
		var below := top + Vector2i.DOWN
		var brush := PuzzleRules.is_brush(data.at(top))
		while at.has(below):
			brush = brush or PuzzleRules.is_brush(data.at(below))
			below += Vector2i.DOWN
		if brush:
			below = Vector2i(-1, -1)   # im Pinselpunkt steht es auf dessen Sockel, nicht auf dem Koi
		var goal := 0.0
		for koi in _koi_nodes:
			if koi.cell == below:
				goal = koi.rise()
		var old := float(n.get_meta("ride", 0.0))
		# Neu entstanden: gleich auf dem Rücken; sonst gleitet es hinauf oder herunter.
		var v := goal if delta < 0.0 or not n.has_meta("ride") else move_toward(old, goal, KOI_RIDE_RATE * delta)
		n.set_meta("ride", v)
		if v != old:
			for c in n.get_children():
				if c is Node2D:
					(c as Node2D).position.y += v - old

const KOI_RIDE_RATE := 40.0

func _process(delta: float) -> void:
	_update_rides(delta)

## Eine Schiffsfahrt beginnt: Das Schiff auf `from` gehört bis zum Ende der
## Fahrt dem Animator und steht danach auf `to`. Rückgabe: sein Node.
func ship_ride(from: Vector2i, to: Vector2i) -> PaperArt.ShipNode:
	var ship: PaperArt.ShipNode = _ship_nodes.get(from)
	if ship == null:
		return null
	_ship_nodes.erase(from)
	_ship_nodes[to] = ship
	ship.cell = to
	ship.stop()
	ship.driven = true
	return ship

## Die Koi-Ereignisse dieser Aktion spielt der Animator (`koi_event`).
func koi_hold(on: bool) -> void:
	_koi_wait = on

## Ein Koi-Ereignis der Regeln: Der Koi schwimmt (koi_move) oder dreht nur um
## (koi_turn). Was er trägt, wandert im selben Tempo mit.
func koi_event(e: Dictionary, state: PuzzleState) -> void:
	var from: Vector2i = e["from"] if e["t"] == "koi_move" else e["at"]
	for node in _koi_nodes:
		if node.cell != from:
			continue
		if e["t"] == "koi_move":
			node.swim_to(grid.cell_center(e["to"]), e["to"], false)
		node.face(int(e["dir"]), false)
		break
	if e["t"] != "koi_move":
		return
	for c: Dictionary in e["carried"]:
		_release_carry(c["to"], PaperArt.KOI_TIME)
	sync_objects(state)

## Was bis jetzt an seiner alten Stelle gezeichnet blieb (hold_carry), gehört
## ab jetzt zur Zelle `dest` und gleitet in `dur` dorthin (0 = steht schon da).
func _release_carry(dest: Vector2i, dur: float) -> void:
	if not _carry_holds.has(dest):
		return
	var src: Vector2i = _carry_holds[dest]
	_carry_holds.erase(dest)
	for kind: String in ["e", "b", "o"]:
		var sk := "%s:%s" % [kind, src]
		var dk := "%s:%s" % [kind, dest]
		if not _obj_nodes.has(sk) or _obj_nodes.has(dk):
			continue
		var n: Node2D = _obj_nodes[sk]
		_obj_nodes.erase(sk)
		_obj_nodes[dk] = n
		n.set_meta("cell", dest)
		if kind == "e":
			_echo_facing[dest] = (n as EchoSprite).facing
		_stop_move(n)
		if dur <= 0.0:
			n.position = grid.cell_center(dest)
			continue
		var tw := n.create_tween()
		n.set_meta("move", tw)
		tw.tween_property(n, "position", grid.cell_center(dest), dur) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.finished.connect(func() -> void:
			if is_instance_valid(n) and n.has_meta("move") and n.get_meta("move") == tw:
				n.remove_meta("move"))

## Fracht einer Schiffsfahrt: der Node, der noch auf `src` gezeichnet ist und
## nach `dest` fährt (null = keiner gehalten). Der Animator bewegt ihn.
func carried_node(src: Vector2i, dest: Vector2i) -> Node2D:
	if _carry_holds.get(dest, Vector2i(-1, -1)) != src:
		return null
	for kind: String in ["e", "b", "o"]:
		var key := "%s:%s" % [kind, src]
		if _obj_nodes.has(key):
			return _obj_nodes[key]
	return null

## Ende der Fahrt: Die Fracht steht auf `dest`.
func land_carry(dest: Vector2i) -> void:
	_release_carry(dest, 0.0)

## Ein Koi (oder Schiff) trägt in dieser Aktion das Objekt von `src` nach `dest`. Nur wenn es
## dort schon steht: Was erst in dieser Aktion ankommt (ein Wurf), entsteht
## gleich am Ziel.
func hold_carry(src: Vector2i, dest: Vector2i) -> void:
	for kind: String in ["e", "b", "o"]:
		if _obj_nodes.has("%s:%s" % [kind, src]):
			_carry_holds[dest] = src
			return

## Froschsprünge von Objekten in dieser Aktion (siehe `_flings`).
func set_flings(chains: Array) -> void:
	_flings = chains

func _take_fling(kind: String, dest: Vector2i) -> Array:
	for i in _flings.size():
		var chain: Dictionary = _flings[i]
		var jumps: Array = chain["jumps"]
		var last: Vector2i = jumps[jumps.size() - 1]["to"]
		if chain["kind"] == kind and last.x == dest.x and dest.y >= last.y:
			_flings.remove_at(i)
			return jumps
	return []

## Ein Objekt fliegt seine Froschsprünge: zum ersten Frosch rutschen und
## fallen, je Sprung ein flacher Bogen, danach fallen bis `dest`.
func _fling_path(n: Node2D, tw: Tween, from: Vector2i, jumps: Array, dest: Vector2i) -> void:
	var cur := from
	for j: Dictionary in jumps:
		var start: Vector2i = j["from"]
		if start.x != cur.x:
			tw.tween_property(n, "position:x", grid.cell_center(start).x, 0.05)
		if start.y != cur.y:
			tw.tween_property(n, "position:y", grid.cell_center(start).y,
				clampf(0.05 * float(absi(start.y - cur.y)), 0.05, 0.25)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(frog_spring.bind(j["frog"], int(j.get("left", -1))))
		# Lauf D, 1.2: den Bahnzellen entlang, am Hindernis anstoßen.
		var way: Array = [grid.cell_center(start)]
		for c: Vector2i in j["path"]:
			way.append(grid.cell_center(c))
		if way.size() > 1:
			# Lauf T8, B3: das Bild streift die Ecke einer tödlichen Zelle nicht
			var dodge := _frog_dodge(way, j["path"], start)
			tw.tween_method(func(t: float) -> void:
				n.position = ShotArc.frog_point(way, t, dodge), 0.0, 1.0,
				PaperArt.FLING_TIME * float(way.size() - 1) / 3.0)
		var hit: Vector2i = j.get("hit", Vector2i(-1, -1))
		if hit.x >= 0:
			var at: Vector2 = way[way.size() - 1]
			var hp := grid.cell_center(hit)
			tw.tween_callback(cue.bind("frog_bonk"))
			tw.tween_method(func(t: float) -> void:
				n.position = PaperArt.impact_point(at, hp, t), 0.0, 1.0, PaperArt.IMPACT_TIME)
		cur = j["to"]
	if dest.y > cur.y:
		tw.tween_property(n, "position:y", grid.cell_center(dest).y,
			clampf(0.05 * float(dest.y - cur.y), 0.06, 0.28)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## Lauf T8, B3: Ausweichbeule für den Flug eines Objekts (Echo, Block) über die Bahnzellen
## `path`, nach dem Stand vor der Aktion. Leer = alte Bahn. Gestalt: ein Kasten von
## 0,8 Zellen (ein Echo ist so hoch wie Inky, ein Block bis zur Zelle).
func _frog_dodge(way: Array, path: Array, start: Vector2i) -> Dictionary:
	if scene == null or scene.anim == null or scene.anim.play_before() == null or path.is_empty():
		return {}
	# Lauf W1, D: Der Plan liegt im Voraus bereit (ArcPlans); ist er es nicht, bleibt der alte Bogen.
	var res := ArcPlans.frog_get(data, scene.anim.play_before(), grid.cell_top_left(Vector2i.ZERO), ArcPrefetch.box_tag(),
		ArcPrefetch.box_fig_make(), way, 1.0, [start, path[path.size() - 1]], false, "objekt")
	var st := str(res.get("status", ""))
	if st == "ausgewichen":
		ShotArc.dodged += 1
		return res["dodge"]
	if st == "bleibt":
		ShotArc.failed += 1
	return {}

func _stop_move(n: Node2D) -> void:
	if n.has_meta("move"):
		var old: Tween = n.get_meta("move")
		if old != null and old.is_valid():
			old.kill()
		n.remove_meta("move")

## Block und Brocken BEWEGEN sich (Runde 6, Phase 5a): Verschwindet einer an
## seiner Zelle und steht ein gleicher weiter unten oder daneben neu im
## Zustand, ist es derselbe — sein Node rutscht und fällt dorthin, statt oben
## auszublenden und unten aufzutauchen (vorher standen kurz zwei Blöcke im
## Schacht, einer davon mitten durch das Echo). Reine Darstellung: Das Ziel
## ist immer die Zelle aus dem Regelzustand.
## Dasselbe gilt für Echos (Auftrag Wurf/Echo): Ein geschobenes nasses Echo,
## eines, das fällt, oder eines, das ein Magnet zieht, ist derselbe Node und
## wandert mit — auch nach oben oder zur Seite. Das Echo eines laufenden
## Wurfs (`_echo_holds`) nimmt daran nicht teil.
func _move_objects(desired: Dictionary) -> void:
	var has_scale := data.scale_l.x >= 0
	for key: String in _obj_nodes.keys():
		if desired.has(key):
			continue
		var kind := key.substr(0, 1)
		if kind != "b" and kind != "o" and kind != "e":
			continue
		var n: Node2D = _obj_nodes[key]
		var from: Vector2i = n.get_meta("cell", Vector2i(-1, -1))
		var best := ""
		var best_cost := 999
		for dk: String in desired:
			if _obj_nodes.has(dk) or desired[dk][1] != kind:
				continue
			var to: Vector2i = desired[dk][0]
			if kind == "e":
				if _echo_holds.has(to):
					continue
			elif to.y < from.y and not _lifted(has_scale, from, to):
				continue
			var cost := absi(to.x - from.x) + absi(to.y - from.y) if has_scale \
				else absi(to.x - from.x) + (to.y - from.y)
			if cost < best_cost:
				best_cost = cost
				best = dk
		if best == "":
			continue
		var dest: Vector2i = desired[best][0]
		_obj_nodes.erase(key)
		_obj_nodes[best] = n
		n.set_meta("cell", dest)
		if kind == "e":
			_echo_facing[dest] = (n as EchoSprite).facing
		_stop_move(n)
		var tw := n.create_tween()
		n.set_meta("move", tw)
		var dx := absi(dest.x - from.x)
		var dy := dest.y - from.y
		var lands := dy > 0
		var jumps := _take_fling(kind, dest)
		if not jumps.is_empty():
			# vom Frosch geschleudert: Bogen statt Rutschen
			_fling_path(n, tw, from, jumps, dest)
			dx = 0
			dy = 0
			lands = true
		if kind == "o" and dx > 0:
			_roll(n, from.x, dest.x)
		if dx > 0:
			# Lauf T7, B2: Was Inky schiebt, gleitet in seinem Schritt mit.
			var slide := clampf(0.05 * float(dx), 0.05, 0.2)
			if _push_dur > 0.0 and kind != "o" and dx == 1:
				slide = _push_dur
			tw.tween_property(n, "position:x", grid.cell_center(dest).x, slide)
		if _scale_moves.has(dest) and dx == 0 and dy != 0:
			# Die Fracht einer Waage fährt mit Inky und der Schale im selben Takt.
			tw.tween_property(n, "position:y", grid.cell_center(dest).y, float(_scale_moves[dest])) \
				.set_trans(ScaleMotion.trans()).set_ease(ScaleMotion.ease_type())
		elif dy > 0 and _crack_stops.has(dest):
			# Lauf T7, B4: Der Brocken fällt bis auf die rissige Wand, sie bricht,
			# dann fällt er durch die Lücke weiter bis dorthin, wo er liegt.
			var stop: Dictionary = _crack_stops[dest]
			var above: Vector2i = stop["from"]
			var wall: Vector2i = stop["at"]
			_crack_stops.erase(dest)
			tw.tween_property(n, "position:y", grid.cell_center(above).y,
				clampf(0.05 * float(maxi(above.y - from.y, 1)), 0.06, 0.28)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(_crack_hit.bind(wall))
			tw.tween_interval(0.12)
			tw.tween_property(n, "position:y", grid.cell_center(dest).y,
				clampf(0.05 * float(maxi(dest.y - wall.y, 1)), 0.06, 0.28)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		elif dy > 0:
			tw.tween_property(n, "position:y", grid.cell_center(dest).y, clampf(0.05 * float(dy), 0.06, 0.28)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		elif dy < 0:
			tw.tween_property(n, "position:y", grid.cell_center(dest).y, clampf(0.05 * float(-dy), 0.05, 0.2))
		tw.tween_property(n, "position", grid.cell_center(dest), 0.0)
		if lands and kind != "e" and scene != null and scene.fx != null:
			tw.tween_callback(scene.fx.dust.bind(cell_center(dest)))   # Block, Brocken setzt auf
		if kind == "o" and (lands or dx > 0) and theme_res.wut and scene != null:
			# Welt 2 (B3): Der Brocken schlägt auf oder bleibt liegen, das Bild ruckt.
			tw.tween_callback(func() -> void: EmberArt.shake(scene, 4.0))
		# Der Tween endet und ist dann weg: Ein stehendes Echo hat keinen.
		tw.finished.connect(func() -> void:
			if is_instance_valid(n) and n.has_meta("move") and n.get_meta("move") == tw:
				n.remove_meta("move"))
		if _gate and _gate_dests.has(dest):
			tw.pause()   # Lauf T7, B3: fällt erst nach der Landung (release_gate)
			_gated_tweens.append(tw)

## Nach oben kommt ein Block oder Brocken nur mit einer steigenden Waagschale:
## ein, zwei Zellen in derselben Spalte (Lauf R1, B5).
func _lifted(has_scale: bool, from: Vector2i, to: Vector2i) -> bool:
	return has_scale and to.x == from.x and to.y < from.y and from.y - to.y <= 2

## Der Brocken dreht sich, solange er rollt: ein Umlauf des Streifens auf
## seinen Umfang (rund 2,7 Zellen). Nach links laufen die Bilder rückwärts.
func _roll(n: Node2D, from_x: int, to_x: int) -> void:
	var spr := n.get_child(0) as StripSprite
	if spr == null or ObjectArt.reduced():
		return
	if spr.n7_tex() != null:
		# Lauf N8 E: das gemalte Bild rollt: ein Umlauf auf den Umfang (rund 2,7 Zellen)
		var turn := float(to_x - from_x) * TAU / 2.7
		var start_rot := spr.rotation
		n.create_tween().tween_method(func(v: float) -> void: spr.rotation = start_rot + v,
			0.0, turn, clampf(0.05 * absf(float(to_x - from_x)), 0.1, 0.25))
		return
	var start := spr.frame
	var total := float(to_x - from_x) * 6.0 / 2.7
	var step := func(v: float) -> void:
		spr.still(posmod(start + roundi(v), ObjectArt.frames("brocken")))
	n.create_tween().tween_method(step, 0.0, total, clampf(0.05 * absf(float(to_x - from_x)), 0.1, 0.25))

## Ein Echo wird zurückgeholt: Es wird wieder nass und zerfließt zur Lache
## (echo_dissolve); die Tinte fliegt danach als Geschoss zu Inky. Der Node
## gehört ab hier nicht mehr zum Raumzustand — was auf dem Echo lag, fällt
## durch freie Luft. Rückgabe: der zerfließende Node (null = keiner da).
func take_echo(cell: Vector2i, boost: float = 1.0) -> EchoSprite:
	var key := "e:%s" % cell
	if not _obj_nodes.has(key):
		return null
	var n: EchoSprite = _obj_nodes[key]
	_obj_nodes.erase(key)
	_stop_move(n)
	n.dissolve(boost)
	return n

## Block und Brocken setzen mit einem kurzen Nachfedern auf. Echos nicht:
## Die haben ihre eigenen Bilder.
func _settle_bounce(n: Node2D) -> void:
	n.scale = Vector2(0.6, 0.6)
	var pop := n.create_tween()
	pop.tween_property(n, "scale", Vector2.ONE, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _make_object_node(kind: String) -> Node2D:
	var n := Node2D.new()
	match kind:
		"b":
			var blk := StripSprite.make("schiebeblock")
			blk.set_n7("block")
			n.add_child(blk)
		"o":
			var rock := StripSprite.make("brocken")
			rock.n7_welt = n7_welt
			rock.set_n7("brocken")
			n.add_child(rock)
		"k":
			if N7Stil.hat_element(n7_welt, "tintenfresser"):
				# Lauf N8 E: gemalt; gespiegelt wird der Node nach der Laufrichtung (sync_objects)
				var eater := StripSprite.make("dunkel")
				eater.n7_welt = n7_welt
				eater.set_n7("tintenfresser")
				n.add_child(eater)
				return n
			var spr := Sprite2D.new()
			var ktex := load("res://textures/quirks/InkEater.png") as Texture2D
			spr.texture = ktex
			if ktex != null:
				var ksc := PuzzleGrid.CELL_SIZE * 0.9 / float(ktex.get_height())
				spr.scale = Vector2(ksc, ksc)
			# Lauf T6, B9: Farbe und ausfransender Rand der Dunkelheit (Welt 4)
			spr.material = eater_material()
			n.add_child(spr)
	return n

## Lauf T6, B9: Der Tintenfresser (eine Welt-1-Mechanik) ist dasselbe Motiv
## wie die Dunkelheit: Farbe #100e18, Rand wie `dunkel_rand`.
const EATER_SHADER := "res://shaders/eater_dark.gdshader"

static func eater_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(EATER_SHADER)
	m.set_shader_parameter("dark", Color("#100e18"))
	m.set_shader_parameter("motion", 0.0 if ObjectArt.reduced() else 1.0)
	return m

## Tintentropfen '*': der Fetzen der letzten Seite (Streifen `fetzen`), der
## ruhig schwebt. Eingesammelt: springt kurz auf und verschwindet, das Papier
## flattert zu Inky.
class DropCell:
	extends Node2D
	var _collected := false
	var _home := Vector2.ZERO
	## Streifen des Tropfens: der Fetzen, in Welt 5 (Lauf T5) die Träne.
	var strip := "fetzen"
	var n7_welt := 0

	func setup(center: Vector2, p_strip: String = "fetzen") -> void:
		_home = center
		position = center
		strip = p_strip
		var spr := StripSprite.make(strip)
		spr.n7_welt = n7_welt
		spr.set_n7("tropfen")
		spr.loop()
		add_child(spr)
		var bob := create_tween().set_loops()
		bob.tween_property(self, "position:y", center.y - 4.0, 0.9) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(self, "position:y", center.y + 2.0, 0.9) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func set_collected(value: bool, target: Vector2 = Vector2.INF) -> void:
		if _collected == value:
			return
		_collected = value
		if value:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(self, "scale", Vector2(1.7, 1.7), 0.18) 				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(self, "modulate:a", 0.0, 0.18)
			if target != Vector2.INF and get_parent() != null:
				var scrap := ScrapFlutter.new()
				scrap.strip = strip
				scrap.n7 = N7Stil.element_tex(n7_welt, "tropfen")
				scrap.position = _home
				scrap.z_index = 30
				get_parent().add_child(scrap)
				scrap.fly_to(target)
		else:
			# Undo oder Reset: der Tropfen liegt wieder da
			scale = Vector2.ONE
			modulate.a = 1.0

## Das Papierstück, das beim Einsammeln eines Fetzens zu Inky flattert.
class ScrapFlutter:
	extends Node2D
	var strip := "fetzen"
	var n7: Texture2D
	func fly_to(target: Vector2) -> void:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "position", target, 0.5) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "rotation", 2.6, 0.5)
		tw.tween_property(self, "scale", Vector2(0.5, 0.5), 0.5)
		tw.tween_property(self, "modulate:a", 0.0, 0.18).set_delay(0.36)
		tw.chain().tween_callback(queue_free)
	func _draw() -> void:
		var cs := PuzzleGrid.CELL_SIZE
		if n7 != null:
			var side := cs * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
			draw_texture_rect(n7, Rect2(-side * 0.5, -side * 0.5, side, side), false)
			return
		ObjectArt.draw(self, strip, 0, Rect2(-cs * 0.5, -cs * 0.5, cs, cs))

## Textloser Gesten-Hinweis für die Lehrräume von Welt 1 (F3: ohne jeden
## Text verständlich). Ein gezeichneter Fingerring wandert in einer Schleife
## vor, was zu tun ist:
##   throw — vom Ritter zur Zielzelle ziehen (solange noch kein Echo steht)
##   suck  — vom Echo zum Ritter ziehen (sobald die Tinte aufgebraucht ist)
##   tap   — auf die Zielzelle tippen
## Der Hinweis verschwindet, sobald die Geste einmal gelungen ist.
class GestureHint:
	extends Node2D
	var room: RoomView
	var done := false
	var _from := Vector2.ZERO
	var _to := Vector2.ZERO
	var _t := 0.0
	var _loop: Tween

	func mark_done(kind: String) -> void:
		if kind == room.data.hint_kind:
			done = true
			_stop()

	func refresh(state: PuzzleState, active: bool) -> void:
		var kind := room.data.hint_kind
		var show := active and not done and state != null and not state.dead and not state.won
		if show and kind == "throw":
			# Lauf R1, B7: nur, wenn der Wurf auf die Hinweiszelle von hier aus jetzt gilt
			show = state.spent == 0 and not PuzzleRules.throw_outcome(room.data, state, room.data.hint_cell).is_empty()
			_from = room.grid.cell_center(state.player)
			_to = room.grid.cell_center(room.data.hint_cell)
		elif show and kind == "suck":
			var echoes := state.statues.keys()
			show = not echoes.is_empty() 				and state.spent >= PuzzleRules.budget_of(room.data, state) 				and PuzzleRules.can_suck(room.data, state, echoes[0])
			if show:
				_from = room.grid.cell_center(echoes[0])
				_to = room.grid.cell_center(state.player)
		elif show:
			show = state.player != room.data.hint_cell
			_from = room.grid.cell_center(room.data.hint_cell)
			_to = _from
		if not show:
			_stop()
			return
		if _loop == null:
			_t = 0.0
			_loop = create_tween().set_loops()
			_loop.tween_interval(0.9)
			_loop.tween_method(_set_t, 0.0, 1.0, 0.9) 				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_loop.tween_interval(0.35)
			_loop.tween_callback(_set_t.bind(0.0))
		queue_redraw()

	func _set_t(v: float) -> void:
		_t = v
		queue_redraw()

	func _stop() -> void:
		if _loop != null:
			_loop.kill()
			_loop = null
		_t = 0.0
		queue_redraw()

	func _draw() -> void:
		if _loop == null:
			return
		var accent := PuzzleLevelScene.COLOR_ACCENT
		if _from == _to:
			# Tippen: ein Ring zieht sich auf die Zelle zusammen
			var r := lerpf(34.0, 14.0, _t)
			draw_arc(_to, r, 0.0, TAU, 28, Color(accent, 0.25 + 0.55 * _t), 3.0, true)
			draw_circle(_to, 5.0, Color(accent, 0.5))
			return
		var pos := _from.lerp(_to, _t)
		# gepunktete Spur bis zur aktuellen Fingerposition
		var n := 9
		for i in n:
			var f := float(i) / float(n - 1)
			if f <= _t:
				draw_circle(_from.lerp(_to, f), 3.0, Color(accent, 0.45))
		draw_arc(_from, 20.0, 0.0, TAU, 24, Color(accent, 0.35), 2.0, true)
		draw_arc(pos, 17.0, 0.0, TAU, 24, Color(accent, 0.9), 3.5, true)
		draw_circle(pos, 6.0, Color(accent, 0.6))

## Ausgang: Torbogen aus einem Pinselzug mit drehendem Tuschewirbel (Streifen
## `ausgang`, Lauf E: in allen Welten, ohne Pfeile und ohne Glühen aus dem
## Code) und ein kurzer Puls, wenn der Raum geschafft ist. `set_reachable`
## merkt sich nur noch den Zustand (Tests), gezeichnet wird dafür nichts.
class ExitCell:
	extends Node2D
	var cell: Vector2i
	var cs: float
	var n7_welt := 0
	var _reachable := false
	var _pulse := 0.0

	func setup(p_cell: Vector2i, top_left: Vector2) -> void:
		cell = p_cell
		cs = PuzzleGrid.CELL_SIZE
		position = top_left
		var spr := StripSprite.make("ausgang", Vector2(cs, cs) * 0.5)
		spr.n7_welt = n7_welt
		spr.set_n7("ausgang")
		spr.loop()
		add_child(spr)
		queue_redraw()

	func set_reachable(value: bool) -> void:
		_reachable = value

	## "Raum geschafft": ein Tintenring läuft in 0,3 s nach außen.
	func pulse() -> void:
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			_pulse = v
			queue_redraw(), 0.001, 1.0, 0.3)
		tw.tween_callback(func() -> void:
			_pulse = 0.0
			queue_redraw())

	func _draw() -> void:
		var center := Vector2(cs, cs) * 0.5
		if _pulse > 0.0:
			draw_arc(center, cs * (0.35 + _pulse * 0.75), 0.0, TAU, 36,
				Color(PuzzleLevelScene.COLOR_ACCENT, 0.7 * (1.0 - _pulse)), 5.0 * (1.0 - _pulse) + 1.0, true)

## Dynamisches Overlay eines Raums, alles gezeichnet: Gesten-Vorschau,
## Wurfziel-Ringe (blühen beim Erscheinen kurz auf) und der rote Ablehnungs-Klecks. Redraws nur
## bei Zustandswechseln und während der kurzen Bloom-/Trocken-Tweens.
class Board:
	extends Node2D
	var scene: PuzzleLevelScene
	var room: RoomView
	var _targets: Array[Vector2i] = []
	var _bloom := 1.0
	var _reject_cell := Vector2i(-1, -1)
	var _reject_strength := 0.0
	var _tw_bloom: Tween
	var _tw_reject: Tween

	## Neue Wurfziel-Menge: bei Änderung blühen die Ringe einmal kurz auf.
	func update_targets(t: Array[Vector2i]) -> void:
		if t != _targets:
			_targets = t
			if _tw_bloom != null:
				_tw_bloom.kill()
			if not _targets.is_empty():
				_bloom = 0.0
				_tw_bloom = create_tween()
				_tw_bloom.tween_method(func(v: float) -> void:
					_bloom = v
					queue_redraw(), 0.0, 1.0, 0.2)
		queue_redraw()

	## Grauer Tintenklecks (Lauf R1, B7), der in ~0.28 s wegtrocknet.
	func flash_reject(cell: Vector2i) -> void:
		_reject_cell = cell
		if _tw_reject != null:
			_tw_reject.kill()
		_tw_reject = create_tween()
		_tw_reject.tween_method(func(v: float) -> void:
			_reject_strength = v
			queue_redraw(), 1.0, 0.0, 0.28)

	## Lauf N5, K: Der ungültige Bogen bleibt nach dem Loslassen kurz stehen (blass grau
	## gestrichelt); seine Spitze zittert leicht. Mit „Bewegung reduzieren“ ohne Zittern.
	var _inv_strength := 0.0
	var _inv_from := Vector2.ZERO
	var _inv_tip := Vector2.ZERO
	var _inv_phase := 0.0
	var _tw_invalid: Tween

	func flash_invalid(source: Vector2i, tip: Vector2, drop: float) -> void:
		_inv_from = room.grid.cell_center(source) + Vector2(0, drop)
		_inv_tip = tip
		if _tw_invalid != null:
			_tw_invalid.kill()
		_tw_invalid = create_tween()
		_tw_invalid.tween_method(func(v: float) -> void:
			_inv_strength = v
			_inv_phase = (1.0 - v) * INVALID_TIME
			queue_redraw(), 1.0, 0.0, INVALID_TIME)

	## Spitze des ungültigen Bogens beim Loslassen: um höchstens 3 px (2 px je Richtung), ca. 0,3 s, klingt ab.
	func invalid_tip() -> Vector2:
		if bool(GameState.setting("reduce_motion")):
			return _inv_tip
		var k := _inv_strength
		return _inv_tip + Vector2(sin(_inv_phase * 70.0), cos(_inv_phase * 56.0)) * (2.0 * k)

	## Wasserring (Lauf N5, K): zwei flache Ellipsen auf dem Wasser der Koi-Zelle, blau (gut für dich).
	## Er steht still: keine Bewegung, also nichts, was „Bewegung reduzieren“ ändern müsste.
	func _draw_water_ring(cell: Vector2i) -> void:
		var cs := PuzzleGrid.CELL_SIZE
		var c := room.grid.cell_center(cell) + Vector2(0, PaperArt.waterline(room.n7_welt) + 7.0 * PaperArt.U if PaperArt.n7_koi(room.n7_welt) else PaperArt.KOI_SINK * 0.5)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, cs * 0.46, 0.0, TAU, 40, Color(PuzzleLevelScene.COLOR_ACCENT, 0.85), 3.5, true)
		draw_arc(Vector2.ZERO, cs * 0.27, 0.0, TAU, 32, Color(PuzzleLevelScene.COLOR_ACCENT, 0.55), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Gestrichelte Linie in der blassen Grauen des ungültigen Ziels.
	func _draw_invalid_line(a: Vector2, b: Vector2, alpha: float) -> void:
		draw_dashed_line(a, b, Color(PuzzleLevelScene.COLOR_REJECT, alpha), 4.0, 11.0, true)

	## Was die Vorschau zeigt, solange der Finger zieht: {} = nichts, sonst
	## {"valid", "mark" (gerahmte Zelle), "line_to", "outcome"}. Lauf R1, A10:
	## Wind ändert daran nichts, die Vorschau zeigt den Wurf wie überall ohne ihn
	## (EmberArt.throw_preview). Nach Froschsprüngen (Lauf A, A3) liegen Rahmen
	## und Ring auf der Endzelle. Die Linie endet dort, wo der Wurf ankommt, von da an zeigt
	## "path" (Feldkoordinaten) blass den Weg über die Frösche.
	func preview() -> Dictionary:
		var gesture := scene.gesture
		if gesture.finger == -1 or gesture.intent == "" or not gesture.dragged \
				or gesture.intent == "walk":
			return {}
		var target := scene.input.target_cell(gesture.intent, gesture.position,
			scene.figure_at(gesture.position))
		var valid: bool = room.grid.in_bounds(target) \
			and scene.input.gesture_reason(gesture.intent, gesture.source, target) == ""
		var out := {"valid": valid, "mark": target, "line_to": gesture.position, "outcome": {}}
		if valid and gesture.intent == "throw":
			out["outcome"] = EmberArt.throw_preview(room.data, scene.state, target)
			# Lauf N5, K: Liegt das Ziel im Fangbereich eines Koi, zeigt ein Wasserring sein Fangfeld.
			out["koi"] = KoiCatch.field(room.data, scene.state, target)
			# Welt 4: Steht das Echo am Ziel im Regen? (-1 nein, sonst sein Zähler)
			out["rain"] = RainArt.throw_wet(room.data, scene.state, target) \
				if out["outcome"].get("kind", "") == "rest" else -1
			var flings: Array = out["outcome"].get("flings", [])
			if not flings.is_empty():
				var entry: Vector2i = out["outcome"].get("entry", target)
				out["mark"] = out["outcome"]["cell"]
				out["line_to"] = room.grid.cell_center(entry)
				out["path"] = fling_path(entry, flings, out["outcome"]["cell"])
		return out

	const INVALID_TIME := 0.32

	var _leg_cache: Dictionary = {}
	var _leg_state_key := ""

	## Beule eines Froschbogens des Echos wie im Flug (LevelAnimator.ShotFx._leg_dodge). Zwischengespeichert:
	## die Vorschau zeichnet jedes Bild, geplant wird nur einmal je Wurf und Stand.
	func _leg_dodge(f: Dictionary, path: Array, cut: float) -> Dictionary:
		var g := room.grid
		var key := "%s|%s|%s|%s" % [_leg_state_key, f["from"], path, cut]
		var c: Dictionary
		if _leg_cache.has(key):
			c = _leg_cache[key]
		else:
			var drop := Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)
			var floor_pts: Array = [g.cell_center(f["from"]) + drop]
			for cell: Vector2i in path:
				floor_pts.append(g.cell_center(cell) + drop)
			var ex: Array = [f["from"], path[ShotArc.frog_end_index(cut, path.size())]]
			var origin := g.cell_top_left(Vector2i.ZERO)
			var prefix := ArcPlans.frog_key(room.data, scene.state, origin, "shot", ex, true)
			var nums := ArcPlans.frog_nums(floor_pts, cut)
			c = {"prefix": prefix, "nums": nums, "pin": ArcPlans.pin_key(room.data, scene.state, ex, cut),
				"done": false, "dodge": {}}
			if ShotArc.enabled:
				# Der Spieler zeigt gerade darauf: vor allen anderen Aufträgen planen.
				ArcPlans.request(prefix, nums, "bein_v", room.data, scene.state.clone(), origin,
					ArcPlans.frog_make(ArcPrefetch.shot_fig_make(), floor_pts, cut, ex, true), true)
			else:
				c["done"] = true
			if _leg_cache.size() > 24:
				_leg_cache.clear()
			_leg_cache[key] = c
		# Lauf W1, D: Ist der Plan noch nicht fertig, zeigt die Vorschau den alten Bogen und wechselt,
		# sobald er fertig ist. Welchen sie zuletzt zeigte, merkt sich ArcPlans: Der Flug bleibt dabei.
		if not c["done"]:
			var res := ArcPlans.peek(c["prefix"], c["nums"])
			if not res.is_empty():
				c["done"] = true
				c["dodge"] = res["dodge"] if str(res["status"]) == "ausgewichen" else {}
		ArcPlans.note_shown(c["pin"], c["done"])
		return c["dodge"]

	## Der Weg eines Echos über die Frösche als Linienzug: fallen bis auf den
	## Frosch, je Wurf den Bahnzellen entlang (Lauf D, 1.2: verkürzt bis vor
	## das Hindernis, ein Hüpfer bleibt auf dem Frosch), am Ende fallen bis zur
	## Endzelle.
	func fling_path(entry: Vector2i, flings: Array, final_cell: Vector2i) -> PackedVector2Array:
		var g := room.grid
		if scene.state != null:
			_leg_state_key = scene.state.key()
		var pts := PackedVector2Array([g.cell_center(entry)])
		for n in flings.size():
			var f: Dictionary = flings[n]
			var path: Array = f["path"]
			var way: Array = [g.cell_center(f["from"])]
			for c: Vector2i in path:
				way.append(g.cell_center(c))
			pts.append(way[0])
			var cut := 1.0
			for k in path.size() - 1:
				if final_cell == path[k] and n == flings.size() - 1:
					cut = float(k + 1) / float(path.size())   # geht im Flug verloren
			if path.size() > 0:
				var steps := 4 * path.size()
				# Lauf T8, B3: dieselbe Ausweichbeule wie im Flug (Stand jetzt = vor dem Wurf), gerechnet
				# auf denselben Punkten wie der Flug (Boden der Zellen), nur gezeichnet über den Mitten.
				var dodge: Dictionary = {}
				if scene.state != null:
					dodge = _leg_dodge(f, path, cut)
				for i in range(1, steps + 1):
					pts.append(ShotArc.frog_point(way, cut * float(i) / float(steps), dodge))
			if cut < 1.0:
				return pts
		pts.append(g.cell_center(final_cell))
		return pts

	func _draw() -> void:
		var g := room.grid
		if scene.rooms.size() <= scene.room_index or scene.current_room() != room:
			return
		var s := scene.state
		if s == null:
			return
		var gesture := scene.gesture
		var live := gesture.finger != -1 and gesture.intent != ""
		var shown := preview()
		if not shown.is_empty():
			var target: Vector2i = shown["mark"]
			var valid: bool = shown["valid"]
			# Lauf N5, K: ungültig = blass grau gestrichelt (Rot heißt tödlich)
			var color := PuzzleLevelScene.COLOR_ACCENT if valid else PuzzleLevelScene.COLOR_REJECT
			# Säulen auf Koi und Schiff sind tiefer gezeichnet (Lauf R1, A16)
			var start := g.cell_center(gesture.source) + Vector2(0, scene.cargo_drop(gesture.source))
			if valid:
				draw_line(start, shown["line_to"], Color(color, 0.75), 4, true)
			else:
				_draw_invalid_line(start, shown["line_to"], 0.5)
			if shown.has("path"):
				var path: PackedVector2Array = shown["path"]
				draw_polyline(path, Color(color, 0.42), 3.0, true)
			if valid and gesture.intent == "throw" and (shown["outcome"] as Dictionary).has("stroke"):
				# Pinselpunkt: der Strich, der entstehen würde, aus seinen Bildern
				# halb durchsichtig (nass: blasser, er kommt erst beim Trocknen)
				var oc: Dictionary = shown["outcome"]
				PaperArt.stroke_preview(self, g, oc["cell"], oc["stroke"],
					bool(oc.get("stroke_wet", false)), color)
			if g.in_bounds(target):
				var frame := g.cell_rect(target).grow(-5)
				if gesture.intent == "suck" and valid:
					frame.position.y += scene.cargo_drop(target)
				if valid:
					draw_rect(frame, color, false, 4)
				else:
					var fc := [frame.position, Vector2(frame.end.x, frame.position.y), frame.end,
						Vector2(frame.position.x, frame.end.y)]
					for k in 4:
						_draw_invalid_line(fc[k], fc[(k + 1) % 4], 0.5)
				if valid and gesture.intent == "throw":
					var outcome: Dictionary = shown["outcome"]
					var land := g.cell_center(outcome.cell)
					if outcome.get("kind", "") == "lost":
						# geht verloren: gestrichelter Ring mit Kreuz
						var danger := PuzzleLevelScene.COLOR_DANGER
						for k in 8:
							draw_arc(land, 24, TAU * float(k) / 8.0, TAU * (float(k) + 0.55) / 8.0, 6, danger, 3, true)
						draw_line(land - Vector2(11, 11), land + Vector2(11, 11), danger, 4, true)
						draw_line(land + Vector2(11, -11), land + Vector2(-11, 11), danger, 4, true)
					else:
						draw_arc(land, 24, 0, TAU, 30, color, 3, true)
						if int(shown.get("rain", -1)) >= 0:
							RainArt.draw_preview(self, land, int(shown["rain"]), room.data.rain)
					if bool(outcome.get("dissolve", false)):
						# das letzte Stück: Inkys Umriss, gestrichelt
						var me := g.cell_rect(s.player).grow(-8)
						var q := [me.position, Vector2(me.end.x, me.position.y), me.end, Vector2(me.position.x, me.end.y)]
						for k in 4:
							draw_dashed_line(q[k], q[(k + 1) % 4], PuzzleLevelScene.COLOR_DANGER, 3.5, 9.0, true)
		# Wasserring auf dem Fangfeld des Koi, solange man zieht (Lauf N5, K): zwei flache Ringe
		if not shown.is_empty() and bool(shown["valid"]) and gesture.intent == "throw" \
				and shown.get("koi", KoiCatch.NONE) != KoiCatch.NONE:
			_draw_water_ring(shown["koi"])
		# Ungültig losgelassen: der Bogen bleibt kurz stehen, die Spitze zittert (Lauf N5, K)
		if _inv_strength > 0.0 and not live:
			_draw_invalid_line(_inv_from, invalid_tip(), 0.5 * _inv_strength)
		# Wurfziele: Ring mit Aufblüh-Animation
		if not s.dead and not s.won and live and gesture.intent == "throw":
			var radius := lerpf(4.5, 10.0, _bloom)
			var alpha := lerpf(0.95, 0.6, _bloom)
			for t in _targets:
				draw_arc(g.cell_center(t), radius, 0.0, TAU, 22,
					Color(PuzzleLevelScene.COLOR_ACCENT, alpha), 2.2, true)
		# Ablehnung: unregelmäßiger grauer Klecks + zwei Spritzer (Lauf R1, B7: nicht rot)
		if _reject_strength > 0.0 and _reject_cell.x >= 0:
			var c := g.cell_center(_reject_cell)
			var pts := PackedVector2Array()
			var n := 9
			for i in n:
				var ang := TAU * float(i) / float(n)
				var rad := 13.0 + WallPainter._h01(_reject_cell.x, _reject_cell.y, i) * 9.0
				pts.append(c + Vector2.from_angle(ang) * rad)
			draw_colored_polygon(pts, Color(PuzzleLevelScene.COLOR_REJECT, 0.55 * _reject_strength))
			for i in 2:
				var off := Vector2(WallPainter._hs(_reject_cell.x, _reject_cell.y, 20 + i),
					WallPainter._hs(_reject_cell.x, _reject_cell.y, 30 + i)) * 24.0
				draw_circle(c + off, 3.5 * _reject_strength,
					Color(PuzzleLevelScene.COLOR_REJECT, 0.45 * _reject_strength))
