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

const STATUE_TEX := "res://textures/player/inky_dry.png"
const STATUE_WET_TEX := "res://textures/player/HalfEcho.png"

var scene: PuzzleLevelScene
var index := 0
var data: PuzzleLevelData
var grid: PuzzleGrid
var theme_res: WorldTheme

var board: Board
var wall_painter: WallPainter
var exit_node: ExitCell
var drop_node: DropCell
var _runs: Array[ElementRun] = []
## Vergrößerung, mit der die Kamera diesen Raum zeigt (Runde 5, F4): kleine
## Räume füllen den Bildschirm, statt winzig in der Seite zu sitzen.
var zoom := 1.0

const ZOOM_MAX := 1.7
const SIDE_MARGIN := 22.0     # fester Mindestrand links und rechts
const TOP_RESERVED := 250.0   # Titel, Punkte, Regelzeile
const BOTTOM_RESERVED := 215.0  # Undo, Restart, Meldungen

static func fit_zoom(cols: int, rows: int, view: Vector2) -> float:
	var cs := PuzzleGrid.CELL_SIZE
	var by_w := (view.x - 2.0 * SIDE_MARGIN) / (float(cols) * cs)
	var by_h := (view.y - TOP_RESERVED - BOTTOM_RESERVED) / (float(rows) * cs)
	return clampf(minf(by_w, by_h), 1.0, ZOOM_MAX)
# Zustandsbehaftete Element-Sprites: {"cell", "kind", "sprite"}
var _elements: Array[Dictionary] = []
var _puddles: Dictionary = {}   # Vector2i -> PuddleCell
var _doors: Dictionary = {}     # Vector2i -> DoorCell
var _plates: Dictionary = {}    # Vector2i -> PlateCell
var wind_layer: WindLayer
var _mechs: Dictionary = {}     # Vector2i -> MechCell
var point_cells: Array[Vector2i] = []
# Objekt-Nodes (Statuen/nasse Echos/Blöcke/Boulder): "kind:cell" -> Node2D
var _obj_nodes: Dictionary = {}
var _eater_nodes: Array = []
var _objects: Node2D
var hint: GestureHint

func setup(p_scene: PuzzleLevelScene, p_index: int, p_data: PuzzleLevelData,
		p_theme: WorldTheme, viewport_size: Vector2) -> void:
	scene = p_scene
	index = p_index
	data = p_data
	theme_res = p_theme
	grid = PuzzleGrid.new(data.cols, data.rows, viewport_size)
	zoom = fit_zoom(data.cols, data.rows, viewport_size)
	_build_paper()
	wall_painter = WallPainter.new()
	add_child(wall_painter)
	wall_painter.setup(data, grid, theme_res)
	_build_elements()
	_build_trace()
	if data.wind != 0:
		wind_layer = WindLayer.new()
		wind_layer.name = "Wind"
		add_child(wind_layer)
		wind_layer.setup(self)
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

# ---------------------------------------------------------------- Aufbau

func _build_paper() -> void:
	var is_bonus := scene != null and scene.manifest != null and scene.manifest.type == "bonus"
	if is_bonus:
		# Bonuslevel spielen auf der herausgerissenen Seite selbst: ein
		# vergilbtes Blatt mit Risskanten rundum statt des sauberen Feldes.
		var m := PuzzleGrid.CELL_SIZE * 0.35
		var torn := TornSheet.new()
		torn.rect = Rect2(grid.cell_top_left(Vector2i.ZERO) - Vector2(m, m),
			Vector2(data.cols, data.rows) * PuzzleGrid.CELL_SIZE + Vector2(m, m) * 2.0)
		add_child(torn)
		return
	if theme_res.field_paper == null:
		return
	var paper := TextureRect.new()
	paper.texture = theme_res.field_paper
	paper.modulate = theme_res.field_paper_modulate
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := PuzzleGrid.CELL_SIZE * 0.35
	paper.position = grid.cell_top_left(Vector2i.ZERO) - Vector2(margin, margin)
	paper.size = Vector2(data.cols, data.rows) * PuzzleGrid.CELL_SIZE + Vector2(margin, margin) * 2.0
	paper.clip_contents = true
	add_child(paper)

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

## Jedes Spielelement bekommt sein Sprite aus dem WorldTheme. Sprites werden
## in die Zelle eingepasst — die Zellgröße richtet sich nie nach der Grafik.
func _build_elements() -> void:
	var holder := Node2D.new()
	holder.name = "Elements"
	add_child(holder)
	var run_cells: Dictionary = {}
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			var ch := data.at(cell)
			if r == data.rows - 1 and ch != "#":
				_add_abyss(holder, cell)
			match ch:
				"x":
					_add_element(holder, cell, "deadly", theme_res.deadly)
				"~":
					var puddle := PuddleCell.new()
					holder.add_child(puddle)
					puddle.setup(cell, grid.cell_top_left(cell), theme_res)
					_puddles[cell] = puddle
				"P", "Q":
					var plate := PlateCell.new()
					holder.add_child(plate)
					plate.setup(cell, grid.cell_top_left(cell), theme_res, data)
					_plates[cell] = plate
				"D", "F":
					var door := DoorCell.new()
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
					holder.add_child(mech)
					mech.setup(ch, cell, grid.cell_top_left(cell), theme_res, data)
					_mechs[cell] = mech
				"*":
					drop_node = DropCell.new()
					holder.add_child(drop_node)
					drop_node.setup(grid.cell_center(cell))
				"X":
					# Der geheime Ausgang ist nicht markiert (F5) — nur ein
					# kaum sichtbarer Tintenspritzer für aufmerksame Augen.
					var hint := SecretHint.new()
					holder.add_child(hint)
					hint.setup(cell, grid.cell_center(cell), theme_res.wall_ink)
				_:
					if cell == data.exit_cell:
						exit_node = ExitCell.new()
						holder.add_child(exit_node)
						exit_node.setup(cell, grid.cell_top_left(cell), theme_res)
					elif ch == "o" and data.has_placement_points:
						point_cells.append(cell)
	_build_runs(holder, run_cells)

## Der Erste als stumme Spur (Runde 5, E2): ab Welt 2, Level 4 liegt in
## jedem dritten Level ein dunkler, trockener Fleck in Helmform, in Welt 3
## mit goldenem Rand. Reine Dekoration mitten in einer Wandfläche (nie auf
## oder neben einer Zelle, die man betreten kann), ohne Regel und ohne Solver.
static func trace_level(level_id: String) -> bool:
	var world := LevelCatalog.world_of(level_id)
	var n := LevelCatalog.number_of(level_id)
	if world == 2:
		return n >= 4 and (n - 4) % 3 == 0
	if world == 3:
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
	var mark := HelmetStain.new()
	mark.gold_rim = LevelCatalog.world_of(scene.manifest.id) == 3
	mark.position = grid.cell_center(best)
	mark.name = "FirstTrace"
	add_child(mark)

class HelmetStain:
	extends Node2D
	var gold_rim := false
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
		if gold_rim:
			pts.append(pts[0])
			draw_polyline(pts, Color(0.95, 0.78, 0.22, 0.9), 2.5, true)

func _build_runs(holder: Node2D, run_cells: Dictionary) -> void:
	for ch: String in run_cells:
		for run: Array[Vector2i] in ElementRun.runs_of(ch, run_cells[ch]):
			var node := ElementRun.new()
			holder.add_child(node)
			node.setup(ch, run, grid, theme_res, data)
			_runs.append(node)

## Offener Boden: Wer hier hinausfällt, stirbt. Unter jeder offenen Zelle der
## untersten Reihe sitzt ein gezeichneter Abgrund (Risskante mit Zähnen).
class AbyssMark:
	extends Node2D
	var cs: float
	var seed_x := 0
	func _draw() -> void:
		var danger := Color(0.78, 0.22, 0.16)
		draw_rect(Rect2(0, 0, cs, 18), Color(0.08, 0.07, 0.07, 0.9))
		var pts := PackedVector2Array([Vector2(0, 0)])
		var n := 6
		for i in n:
			var x1 := cs * (float(i) + 0.5) / float(n)
			pts.append(Vector2(x1, -9.0 - 3.0 * WallPainter._h01(seed_x, i, 3)))
			pts.append(Vector2(cs * float(i + 1) / float(n), 0))
		draw_colored_polygon(pts, danger)
		draw_polyline(pts, Color(0.08, 0.07, 0.07), 2.0, true)

func _add_abyss(holder: Node2D, cell: Vector2i) -> void:
	var mark := AbyssMark.new()
	mark.cs = PuzzleGrid.CELL_SIZE
	mark.seed_x = cell.x
	mark.position = grid.cell_top_left(cell) + Vector2(0, PuzzleGrid.CELL_SIZE)
	mark.z_index = 2
	holder.add_child(mark)

func _add_element(holder: Node2D, cell: Vector2i, kind: String, tex: Texture2D) -> void:
	var spr := Sprite2D.new()
	_fit_element(spr, tex, kind, cell)
	holder.add_child(spr)
	_elements.append({"cell": cell, "kind": kind, "sprite": spr})

func _fit_element(spr: Sprite2D, tex: Texture2D, kind: String, cell: Vector2i) -> void:
	spr.texture = tex
	if tex == null:
		return
	var cs := PuzzleGrid.CELL_SIZE
	var ts := tex.get_size()
	var center := grid.cell_center(cell)
	match kind:
		"deadly":
			# bodenbündig, volle Zellbreite (Spikes-Zickzack / Radierer)
			var sc := minf(cs * 0.94 / ts.x, cs * 0.94 / ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center + Vector2(0, cs * 0.5 - ts.y * sc * 0.5 - 2.0)
			spr.modulate = theme_res.deadly_modulate
		_:
			var sc := cs / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center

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
	if state != null:
		for run in _runs:
			run.refresh(state)
	if state == null:
		return
	# Eine Platte zeigt "gedrückt", wenn ihre Gruppe laut Regeln gedrückt ist
	# UND auf genau dieser Platte etwas Drückendes steht (wie
	# PuzzleRules.plate_pressed: Player, Statue, Block, Brocken).
	for cell: Vector2i in _plates:
		var plate: PlateCell = _plates[cell]
		var here := state.player == cell or state.statues.has(cell) 			or state.blocks.has(cell) or state.boulders.has(cell)
		plate.set_pressed(here and PuzzleRules.plate_pressed(data, state, plate.group))
	for cell: Vector2i in _puddles:
		(_puddles[cell] as PuddleCell).set_filled(state.filled.has(cell))
	for cell: Vector2i in _doors:
		(_doors[cell] as DoorCell).set_solid(not _door_open(state, cell))
	for cell: Vector2i in _mechs:
		(_mechs[cell] as MechCell).refresh(state)
	if drop_node != null:
		drop_node.set_collected(state.drop, grid.cell_center(state.player))
	if exit_node != null:
		var reachable := state.won or state.player == data.exit_cell \
			or not PuzzleRules.pathfind(data, state, data.exit_cell).is_empty()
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

## Alle dynamischen Nodes sofort weg (Reset, Undo).
func clear_objects() -> void:
	for n: Node in _obj_nodes.values():
		n.queue_free()
	_obj_nodes.clear()
	for n: Node in _eater_nodes:
		n.queue_free()
	_eater_nodes.clear()

## Zellen aller Echos, die gerade als Node stehen (für den Saugstrom beim
## Raumwechsel).
func echo_cells(state: PuzzleState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in state.statues:
		out.append(cell)
	for cell: Vector2i in state.wet:
		out.append(cell)
	return out

## Diff-Synchronisation aller Objekt-Nodes (Statuen "s", nasse Echos "w",
## Schiebeblöcke "b", Boulder "o") mit dem Regelzustand. Neue Objekte setzen
## mit einem kurzen Nachfedern auf, verschwundene blenden aus.
func sync_objects(state: PuzzleState, animate: bool = true) -> void:
	if state == null:
		return
	var desired: Dictionary = {}
	for cell: Vector2i in state.statues:
		desired["s:%s" % cell] = [cell, "s"]
	for cell: Vector2i in state.wet:
		desired["w:%s" % cell] = [cell, "w"]
	for cell: Vector2i in state.blocks:
		desired["b:%s" % cell] = [cell, "b"]
	for cell: Vector2i in state.boulders:
		desired["o:%s" % cell] = [cell, "o"]
	if animate:
		_move_objects(desired)
	for key: String in _obj_nodes.keys():
		if not desired.has(key):
			var n: Node2D = _obj_nodes[key]
			_obj_nodes.erase(key)
			if animate:
				var tw := n.create_tween()
				tw.tween_property(n, "modulate:a", 0.0, 0.15)
				tw.finished.connect(n.queue_free)
			else:
				n.queue_free()
	for key: String in desired:
		if _obj_nodes.has(key):
			continue
		var cell: Vector2i = desired[key][0]
		var kind: String = desired[key][1]
		var n := _make_object_node(kind)
		n.position = grid.cell_center(cell)
		n.set_meta("cell", cell)
		_objects.add_child(n)
		_obj_nodes[key] = n
		if animate:
			_settle_bounce(n, kind)
	# Zeitzünder ablesbar (Runde 6, F): Ein nasses Echo trägt so viele
	# Tropfen, wie ihm Aktionen bleiben, bis es trocknet. Niemand zählt mit.
	for cell: Vector2i in state.wet:
		var wn: Node2D = _obj_nodes.get("w:%s" % cell)
		if wn != null and wn.has_node("Mark"):
			var m: EchoMark = wn.get_node("Mark")
			var left := clampi(int(state.wet[cell]), 1, 3)
			if data.wet_forever:
				left = 3
			if m.drops != left:
				m.drops = left
				m.queue_redraw()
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

## Block und Brocken BEWEGEN sich (Runde 6, Phase 5a): Verschwindet einer an
## seiner Zelle und steht ein gleicher weiter unten oder daneben neu im
## Zustand, ist es derselbe — sein Node rutscht und fällt dorthin, statt oben
## auszublenden und unten aufzutauchen (vorher standen kurz zwei Blöcke im
## Schacht, einer davon mitten durch das Echo). Reine Darstellung: Das Ziel
## ist immer die Zelle aus dem Regelzustand.
func _move_objects(desired: Dictionary) -> void:
	for key: String in _obj_nodes.keys():
		if desired.has(key):
			continue
		var kind := key.substr(0, 1)
		if kind != "b" and kind != "o":
			continue
		var n: Node2D = _obj_nodes[key]
		var from: Vector2i = n.get_meta("cell", Vector2i(-1, -1))
		var best := ""
		var best_cost := 999
		for dk: String in desired:
			if _obj_nodes.has(dk) or desired[dk][1] != kind:
				continue
			var to: Vector2i = desired[dk][0]
			if to.y < from.y:
				continue
			var cost := absi(to.x - from.x) + (to.y - from.y)
			if cost < best_cost:
				best_cost = cost
				best = dk
		if best == "":
			continue
		var dest: Vector2i = desired[best][0]
		_obj_nodes.erase(key)
		_obj_nodes[best] = n
		n.set_meta("cell", dest)
		if n.has_meta("move"):
			var old: Tween = n.get_meta("move")
			if old != null and old.is_valid():
				old.kill()
		var tw := n.create_tween()
		n.set_meta("move", tw)
		var dx := absi(dest.x - from.x)
		var dy := dest.y - from.y
		if dx > 0:
			tw.tween_property(n, "position:x", grid.cell_center(dest).x, clampf(0.05 * float(dx), 0.05, 0.2))
		if dy > 0:
			tw.tween_property(n, "position:y", grid.cell_center(dest).y, clampf(0.05 * float(dy), 0.06, 0.28)) 				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "position", grid.cell_center(dest), 0.0)

## Ein Echo wird zurückgeholt: Seine Figur zieht sich sofort zusammen, während
## die Tinte zu Inky strömt — was auf ihm lag, fällt danach durch freie Luft.
func take_echo(cell: Vector2i) -> void:
	for kind: String in ["s", "w"]:
		var key := "%s:%s" % [kind, cell]
		if _obj_nodes.has(key):
			var n: Node2D = _obj_nodes[key]
			_obj_nodes.erase(key)
			var tw := n.create_tween().set_parallel(true)
			tw.tween_property(n, "scale", Vector2(0.3, 0.3), 0.1)
			tw.tween_property(n, "modulate:a", 0.0, 0.1)
			tw.chain().tween_callback(n.queue_free)

## Aufsetzen: Das Echo staucht kurz und federt nach (E3). Der Drehpunkt
## liegt am Zellboden, damit es nicht in den Boden sinkt.
func _settle_bounce(n: Node2D, kind: String) -> void:
	var half := PuzzleGrid.CELL_SIZE * 0.5
	if kind != "s" and kind != "w":
		n.scale = Vector2(0.6, 0.6)
		var pop := n.create_tween()
		pop.tween_property(n, "scale", Vector2.ONE, 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	# Skalierung um den Fußpunkt: Node an den Boden, Inhalt nach oben versetzt
	n.position.y += half
	for child: Node2D in n.get_children():
		child.position.y -= half
	n.scale = Vector2(1.18, 0.72)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2(0.94, 1.08), 0.07) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector2.ONE, 0.09) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _make_object_node(kind: String) -> Node2D:
	var n := Node2D.new()
	var spr := Sprite2D.new()
	match kind:
		"s":
			# Die Figur ist so groß wie Inky (80 % der Zelle) und steht auf
			# einem Tintensockel: zusammen füllt das Echo die Zelle, auf der
			# Inky dann steht.
			_fit_top(spr, load(STATUE_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.8)
			spr.material = Skins.material()
			n.add_child(_plinth(false))
		"w":
			# nasses Echo: heller HalfEcho, bläulich — trocknet sichtbar via
			# Resync (w-Node weg, s-Node da)
			# Nass: aufgehellte Skin-Farbe, dazu Tropfen und blauer Rand
			# (EchoMark) — der Unterschied trägt über Form UND Helligkeit.
			_fit_top(spr, load(STATUE_WET_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.72)
			spr.material = Skins.material(true)
			n.add_child(_plinth(true))
		"b":
			n.add_child(DrawnObject.new("block", theme_res.wall_ink))
		"o":
			n.add_child(DrawnObject.new("boulder", theme_res.wall_ink))
		"k":
			var ktex := load("res://textures/quirks/InkEater.png") as Texture2D
			spr.texture = ktex
			if ktex != null:
				var ksc := PuzzleGrid.CELL_SIZE * 0.9 / float(ktex.get_height())
				spr.scale = Vector2(ksc, ksc)
	n.add_child(spr)
	if kind == "s" or kind == "w":
		var mark := EchoMark.new()
		mark.name = "Mark"
		mark.wet = kind == "w"
		n.add_child(mark)
	return n

## Schiebeblock und Felsbrocken, gezeichnet (Runde 5, F1). Der Block ist
## eine Kiste, die die Zelle füllt; der Brocken ein runder Stein. Vorher war
## der Brocken ein Tintenklecks und sah aus wie ein Tropfen.
class DrawnObject:
	extends Node2D
	var kind := "block"
	var ink := Color(0.10, 0.09, 0.08)
	func _init(p_kind: String, p_ink: Color) -> void:
		kind = p_kind
		ink = p_ink
	func _draw() -> void:
		var cs := PuzzleGrid.CELL_SIZE
		if kind == "block":
			var r := Rect2(-cs * 0.43, -cs * 0.36, cs * 0.86, cs * 0.86)
			draw_rect(r, Color(0.80, 0.72, 0.58))
			draw_rect(r, ink, false, 3.5)
			draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), Color(ink, 0.55), 2.5, true)
			draw_line(Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4),
				Color(ink, 0.55), 2.5, true)
		else:
			var c := Vector2(0, cs * 0.06)
			var pts := PackedVector2Array()
			for i in 14:
				var a := TAU * float(i) / 14.0
				pts.append(c + Vector2.from_angle(a) * cs * (0.40 + 0.035 * WallPainter._hs(i, 3, 31)))
			draw_colored_polygon(pts, Color(0.55, 0.50, 0.44))
			pts.append(pts[0])
			draw_polyline(pts, ink, 3.5, true)
			draw_polyline(PackedVector2Array([c + Vector2(-cs * 0.2, -cs * 0.12), c + Vector2(-cs * 0.02, cs * 0.02),
				c + Vector2(-cs * 0.1, cs * 0.2)]), Color(ink, 0.6), 2.0, true)
			draw_arc(c + Vector2(cs * 0.1, -cs * 0.1), cs * 0.14, -1.2, 0.3, 8, Color(1, 1, 1, 0.45), 2.5, true)

## Figur oben bündig in der Zelle (darunter steht der Sockel).
static func _fit_top(spr: Sprite2D, tex: Texture2D, target_h: float) -> void:
	spr.texture = tex
	if tex == null:
		return
	var sc := target_h / float(tex.get_height())
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, -PuzzleGrid.CELL_SIZE * 0.5 + target_h * 0.5 + 1.0)

## Sockel eines Echos: ein flacher Tintenblock in Inkys Farbe.
func _plinth(wet: bool) -> Node2D:
	var p := Plinth.new()
	p.wet = wet
	return p

class Plinth:
	extends Node2D
	var wet := false
	func _draw() -> void:
		var cs := PuzzleGrid.CELL_SIZE
		var col := Skins.color()
		if wet:
			col = col.lerp(Color(0.75, 0.82, 0.95), 0.45)
		var h := cs * (0.3 if wet else 0.22)
		var r := Rect2(-cs * 0.4, cs * 0.5 - h, cs * 0.8, h)
		draw_rect(r, Color(col, 0.95))
		draw_rect(r, Color(0.08, 0.07, 0.07, 0.9), false, 2.5)

## Anker unten in der Zelle, damit Statue-Sprites bodenbündig stehen.
static func _fit_bottom(spr: Sprite2D, tex: Texture2D, target_h: float) -> void:
	spr.texture = tex
	if tex == null:
		return
	var sc := target_h / float(tex.get_height())
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - target_h * 0.5)

# ---------------------------------------------------------------- Bausteine

## Form UND Farbe: flüssiger Rand und Tropfen (nass) gegen geraden Sockel
## (trocken).
class EchoMark:
	extends Node2D
	var wet := false
	## Restaktionen bis zum Trocknen (1 bis 3): so viele Tropfen hängen dran.
	var drops := 3
	func _draw() -> void:
		if wet:
			var blue := Color(0.12, 0.46, 0.74)
			# Der letzte Tropfen ist rot: Mit der nächsten Aktion trocknet es.
			var col := PuzzleLevelScene.COLOR_DANGER if drops <= 1 else blue
			draw_arc(Vector2(0, 26), 23, 0, PI, 20, blue, 5, true)
			var xs: Array = [[0], [-10, 10], [-16, 0, 16]][clampi(drops, 1, 3) - 1]
			for x: float in xs:
				draw_line(Vector2(x, 23), Vector2(x, 34), col, 4, true)
				draw_circle(Vector2(x, 35), 4.5, col)
			draw_arc(Vector2(8, -9), 8, -PI, -PI * 0.4, 10, Color.WHITE, 3, true)
		else:
			draw_line(Vector2(-24, 32), Vector2(24, 32), PuzzleLevelScene.COLOR_PAPER, 9, true)
			draw_line(Vector2(-24, 32), Vector2(24, 32), Skins.color(), 4, true)

## Tintentropfen '*': gezeichneter Tropfen im Akzentblau, der ruhig schwebt.
## Eingesammelt: springt kurz auf und verschwindet.
class DropCell:
	extends Node2D
	## Der Tropfen ist ein Fetzen der herausgerissenen Seite (Runde 5): er
	## bleibt als Tropfen lesbar und trägt eine kleine Papierecke. Beim
	## Einsammeln flattert das Papier zu Inky.
	var _collected := false
	var _home := Vector2.ZERO

	func setup(center: Vector2) -> void:
		_home = center
		position = center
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
				scrap.position = _home
				scrap.z_index = 30
				get_parent().add_child(scrap)
				scrap.fly_to(target)
		else:
			# Undo oder Reset: der Tropfen liegt wieder da
			scale = Vector2.ONE
			modulate.a = 1.0

	func _draw() -> void:
		draw_scrap(self, Vector2(3, 5), 17.0, 0.35)
		PuzzleLevelScene.draw_drop(self, Vector2.ZERO, 15.0,
			PuzzleLevelScene.COLOR_ACCENT, true)

	## Ein kleines Stück Papier mit Risskante (links oben gerissen).
	static func draw_scrap(ci: CanvasItem, c: Vector2, r: float, tilt: float) -> void:
		var raw := [Vector2(-0.9, -0.5), Vector2(-0.55, -0.85), Vector2(-0.2, -0.6),
			Vector2(0.15, -0.95), Vector2(0.95, -0.7), Vector2(1.0, 0.9), Vector2(-0.8, 1.0)]
		var pts := PackedVector2Array()
		for v: Vector2 in raw:
			pts.append(c + (v * r).rotated(tilt))
		ci.draw_colored_polygon(pts, Color(0.985, 0.97, 0.92))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(0.10, 0.09, 0.08, 0.8), 1.6, true)
		for k in 2:
			var y := 0.25 + 0.35 * float(k)
			ci.draw_line(c + (Vector2(-0.5, y) * r).rotated(tilt), c + (Vector2(0.65, y) * r).rotated(tilt),
				Color(0.10, 0.09, 0.08, 0.35), 1.2, true)

## Das Papierstück, das beim Einsammeln eines Fetzens zu Inky flattert.
class ScrapFlutter:
	extends Node2D
	func fly_to(target: Vector2) -> void:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "position", target, 0.5) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "rotation", 2.6, 0.5)
		tw.tween_property(self, "scale", Vector2(0.5, 0.5), 0.5)
		tw.tween_property(self, "modulate:a", 0.0, 0.18).set_delay(0.36)
		tw.chain().tween_callback(queue_free)
	func _draw() -> void:
		DropCell.draw_scrap(self, Vector2.ZERO, 20.0, 0.2)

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
			show = state.spent == 0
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

## Kaum sichtbarer Spritzer am geheimen Ausgang.
class SecretHint:
	extends Node2D
	var cell: Vector2i
	var ink := Color.BLACK

	func setup(p_cell: Vector2i, center: Vector2, p_ink: Color) -> void:
		cell = p_cell
		position = center
		ink = p_ink

	func _draw() -> void:
		# Eine verdächtige Stelle, kein Schild: die Zelle ist eine Spur
		# anders schraffiert als ihre Umgebung, dazu drei Tintenspritzer.
		var h := PuzzleGrid.CELL_SIZE * 0.5
		var k := -h
		while k < h:
			draw_line(Vector2(maxf(-h, k), maxf(-h, -k)), Vector2(minf(h, k + h), minf(h, h - k)),
				Color(ink, 0.10), 1.5, true)
			k += 11.0
		for i in 3:
			var off := Vector2(WallPainter._hs(cell.x, cell.y, 40 + i),
				WallPainter._hs(cell.x, cell.y, 50 + i)) * 14.0
			draw_circle(off + Vector2(0, 18), 1.8 + WallPainter._h01(cell.x, cell.y, 60 + i) * 1.6,
				Color(ink, 0.28))

## Ausgang: ParchmentOpen-Sprite in einem gezeichneten Tintenrahmen, mit
## dezentem Glühen, sobald er für den Player erreichbar ist, und einem
## kurzen Puls, wenn der Raum geschafft ist.
class ExitCell:
	extends Node2D
	var cell: Vector2i
	var cs: float
	var ink := Color(0.10, 0.09, 0.08)
	var _reachable := false
	var _pulse := 0.0

	func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme) -> void:
		cell = p_cell
		cs = PuzzleGrid.CELL_SIZE
		position = top_left
		ink = p_theme.wall_ink
		var spr := Sprite2D.new()
		var tex := p_theme.exit_open
		if tex != null:
			spr.texture = tex
			var sc := cs * 0.82 / maxf(tex.get_size().x, tex.get_size().y)
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(cs, cs) * 0.5
		add_child(spr)
		queue_redraw()

	func set_reachable(value: bool) -> void:
		if _reachable != value:
			_reachable = value
			queue_redraw()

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
		if _reachable:
			# dezentes Glühen hinter dem Pergament
			for i in 3:
				draw_circle(center, cs * (0.32 + float(i) * 0.09),
					Color(PuzzleLevelScene.COLOR_ACCENT, 0.10 - float(i) * 0.025))
		if _pulse > 0.0:
			draw_arc(center, cs * (0.35 + _pulse * 0.75), 0.0, TAU, 36,
				Color(PuzzleLevelScene.COLOR_ACCENT, 0.7 * (1.0 - _pulse)), 5.0 * (1.0 - _pulse) + 1.0, true)
		# gezeichneter Rahmen: leicht wackelndes Rechteck, damit der Ausgang
		# als Ziel liest und nicht als herumliegendes Objekt
		var inset := 4.0
		var corners := [
			Vector2(inset, inset), Vector2(cs - inset, inset),
			Vector2(cs - inset, cs - inset), Vector2(inset, cs - inset),
		]
		for i in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var mid := a.lerp(b, 0.5) + (b - a).orthogonal().normalized() \
				* WallPainter._hs(cell.x + i, cell.y, 9) * 1.8
			var pts := PackedVector2Array([a, mid, b])
			draw_polyline(pts, Color(ink, 0.85), 2.4, true)

## Dynamisches Overlay eines Raums, alles gezeichnet: Gesten-Vorschau,
## Wurfziel-Ringe (blühen beim Erscheinen kurz auf), statische
## Platzierungspunkt-Ringe ('o') und der rote Ablehnungs-Klecks. Redraws nur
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

	## Roter Tintenklecks, der in ~0.28 s wegtrocknet.
	func flash_reject(cell: Vector2i) -> void:
		_reject_cell = cell
		if _tw_reject != null:
			_tw_reject.kill()
		_tw_reject = create_tween()
		_tw_reject.tween_method(func(v: float) -> void:
			_reject_strength = v
			queue_redraw(), 1.0, 0.0, 0.28)

	func _draw() -> void:
		var g := room.grid
		# Platzierungspunkte: dünne, ruhige Tintenringe
		for p in room.point_cells:
			draw_arc(g.cell_center(p), 12.0, 0.0, TAU, 26,
				Color(PuzzleLevelScene.COLOR_INK, 0.7), 2.6, true)
			draw_circle(g.cell_center(p), 2.6, Color(PuzzleLevelScene.COLOR_INK, 0.6))
		if scene.rooms.size() <= scene.room_index or scene.current_room() != room:
			return
		var s := scene.state
		if s == null:
			return
		var gesture := scene.gesture
		var live := gesture.finger != -1 and gesture.intent != ""
		if live and gesture.dragged and gesture.intent != "walk":
			var target := g.world_to_cell(gesture.position)
			var valid := g.in_bounds(target) \
				and scene.input.gesture_reason(gesture.intent, gesture.source, target) == ""
			var color := PuzzleLevelScene.COLOR_ACCENT if valid else PuzzleLevelScene.COLOR_DANGER
			var start := g.cell_center(gesture.source)
			draw_line(start, gesture.position, Color(color, 0.75), 4, true)
			if g.in_bounds(target):
				draw_rect(g.cell_rect(target).grow(-5), color, false, 4)
				if not valid:
					var c := g.cell_center(target)
					draw_line(c - Vector2(10, 10), c + Vector2(10, 10), color, 4, true)
				if valid and gesture.intent == "throw":
					var outcome := PuzzleRules.throw_outcome(room.data, s, target)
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
					if bool(outcome.get("dissolve", false)):
						# das letzte Stück: Inkys Umriss, gestrichelt
						var me := g.cell_rect(s.player).grow(-8)
						var q := [me.position, Vector2(me.end.x, me.position.y), me.end, Vector2(me.position.x, me.end.y)]
						for k in 4:
							draw_dashed_line(q[k], q[(k + 1) % 4], PuzzleLevelScene.COLOR_DANGER, 3.5, 9.0, true)
		# Wurfziele: Ring mit Aufblüh-Animation
		if not s.dead and not s.won and live and gesture.intent == "throw":
			var radius := lerpf(4.5, 10.0, _bloom)
			var alpha := lerpf(0.95, 0.6, _bloom)
			for t in _targets:
				draw_arc(g.cell_center(t), radius, 0.0, TAU, 22,
					Color(PuzzleLevelScene.COLOR_ACCENT, alpha), 2.2, true)
		# Ablehnung: unregelmäßiger roter Klecks + zwei Spritzer
		if _reject_strength > 0.0 and _reject_cell.x >= 0:
			var c := g.cell_center(_reject_cell)
			var pts := PackedVector2Array()
			var n := 9
			for i in n:
				var ang := TAU * float(i) / float(n)
				var rad := 13.0 + WallPainter._h01(_reject_cell.x, _reject_cell.y, i) * 9.0
				pts.append(c + Vector2.from_angle(ang) * rad)
			draw_colored_polygon(pts, Color(PuzzleLevelScene.COLOR_DANGER, 0.55 * _reject_strength))
			for i in 2:
				var off := Vector2(WallPainter._hs(_reject_cell.x, _reject_cell.y, 20 + i),
					WallPainter._hs(_reject_cell.x, _reject_cell.y, 30 + i)) * 24.0
				draw_circle(c + off, 3.5 * _reject_strength,
					Color(PuzzleLevelScene.COLOR_DANGER, 0.45 * _reject_strength))
