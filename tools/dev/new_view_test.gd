extends SceneTree
## Lauf A, A3 und Lauf B, Teil 1: die Darstellung der neuen Mechaniken von Welt 3 und 4.
## Für jede Mechanik: Nach einer Aktion steht gezeichnet, was der Zustand
## nennt (Inky nach Sprung, Fahrt und Tragen; Schiff, Koi, Bambus, Strich,
## Faltboden), auch nach Undo und Neustart. Die Wurfvorschau markiert die
## Endzelle der Regeln. Unterwegs wird mitgemessen, dass der Bogen wirklich
## geflogen und die Fahrt Zelle für Zelle gefahren wird.
##   godot --headless --path game --script res://../tools/dev/new_view_test.gd

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const DIR := "res://../build/new_view_rooms/"
const CS := 72.0

const FROG := "##########\n#........#\n#........#\n#S......E#\n##)#######\n##########"
const FROG_CHAIN := "##########\n#........#\n#........#\n#S.......E\n##)##)####\n##########"
const FROG_DEATH := "##########\n#........#\n#...x....#\n#S......E#\n##)#######\n##########"
const FROG_BLOCK := "##########\n#........#\n#........#\n#S.B.....E\n####)#####\n##########"
const FROG_STEP := "##########\n#........#\n#..#.....#\n#S......E#\n##)#######\n##########"
const FROG_IMPACT := "##########\n#........#\n#...#....#\n#S......E#\n##)#######\n##########"
const SHIP := "##########\n#........#\n#S......E#\n##b~~~~###\n##########"
const SHIP_DEATH := "##########\n#........#\n#S...x..E#\n##b~~~~###\n##########"
const BRIDGE := "##########\n#........#\n#S......E#\n##e~~~~###\n##########"
const BRIDGE_WET := "##########\n#........#\n#.S.....E#\n###e~~~###\n##########"
const LADDER := "#########\n#....#E##\n#....####\n#....####\n#S.n.####\n#########"
const KOI := "##########\n#........#\n#S......E#\n##C~~~~###\n##########"
const KOI_ECHO := "##########\n#........#\n#.S.....E#\n###C~~~###\n##########"
const KOI_TURN := "##########\n#........#\n#S......E#\n###C######\n##########"
const BAMBOO := "#########\n#.......#\n#.......#\n#.......#\n#S..Y..E#\n#########"
const CARGO := "##########\n#........#\n#........#\n#S......E#\n##b~~~~###\n##########"
const KOI_FALL := "##########\n#........#\n#S.......#\n##......E#\n##C~~~~###\n##########"
const KOI_STACK := "##########\n#........#\n#........#\n#.S.....E#\n###C~~~###\n##########"
const FOLD := "##########\n#........#\n#S.P....E#\n#####U####\n#####.####\n##########"
const TAKT := "##########\n#........#\n#S...L.zE#\n##########"

var failures := 0
var scene: Node
var cls: GDScript
## Zur Laufzeit geladen: Die Klassen brauchen die Autoloads des Spiels.
var art: GDScript
var notes: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

## Ziehen von `from` (Inky oder ein Echo) nach `cell`; ohne `release` bleibt
## der Finger liegen (Vorschau).
func drag(from: Vector2i, cell: Vector2i, release := true) -> void:
	var to: Vector2 = scene.cell_screen(cell)
	await touch(scene.cell_screen(from), true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(to, false)

func throw_at(cell: Vector2i) -> void:
	await drag(scene.state.player, cell)

func idle() -> void:
	for i in 2000:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

## Aktion zu Ende und alles Sichtbare ausgelaufen.
func settle() -> void:
	await idle()
	await create_timer(0.7).timeout

func load_room(name: String, text: String, ink := 2, extra := "", world := 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func room() -> Node:
	return scene.current_room()

## Steht Inky gezeichnet in der Zelle, die der Zustand nennt?
func inky_at_state() -> bool:
	return scene.player_node.position.distance_to(scene.cell_pos(scene.state.player)) < 0.5

func obj_node(kind: String, cell: Vector2i) -> Node2D:
	return room()._obj_nodes.get("%s:%s" % [kind, cell])

func node_in_cell(n: Node2D, cell: Vector2i) -> bool:
	return n != null and n.position.distance_to(room().grid.cell_center(cell)) < 0.5

func ships_match() -> bool:
	var shown: Array = room().ship_cells_shown()
	if shown.size() != scene.state.ships.size():
		return false
	for cell: Vector2i in shown:
		if not scene.state.ships.has(cell) or not node_in_cell(room().ship_node(cell), cell):
			return false
	return true

func koi_match() -> bool:
	var nodes: Array = room().koi_nodes()
	if nodes.size() != scene.state.koi.size():
		return false
	for i in nodes.size():
		var k: Array = scene.state.koi[i]
		if nodes[i].cell != k[0] or nodes[i].dir != int(k[1]) or not node_in_cell(nodes[i], k[0]):
			return false
	return true

func strokes_match() -> bool:
	var layer: Node = room().stroke_layer
	var shown: Dictionary = layer.shown()
	if shown.size() != scene.state.strokes.size():
		return false
	for owner: Vector2i in scene.state.strokes:
		if not shown.has(owner) or shown[owner] != scene.state.strokes[owner] \
				or layer.progress(owner) < 0.0:   # Lauf N14 A1: wächst bis 3 s, hier zählt nur, dass er steht
			return false
	return true

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame

# ---------------------------------------------------------------- Frosch

func _frog() -> void:
	print("Frosch")
	await load_room("frosch", FROG)
	var start: Vector2 = scene.player_node.position
	var frog: Node = room().paper_at(v(2, 4))
	check(frog != null and frog.dir == 1, "Frosch ')' steht als Zelle da und schaut nach rechts")
	await tap(v(2, 3))
	var top := start.y
	var far := start.x
	for i in 3000:
		await process_frame
		top = minf(top, scene.player_node.position.y)
		far = maxf(far, scene.player_node.position.x)
		if not scene._busy:
			break
	await settle()
	check(scene.state.player == v(5, 3) and inky_at_state(), "Inky steht nach dem Sprung in der Zielzelle")
	check(top < start.y - CS * 0.9, "Inky ist den Bogen geflogen (%.0f px hoch)" % (start.y - top))
	check(frog.springs == 1, "der Frosch hat einmal gefedert")
	await key(KEY_Z)
	check(scene.state.player == v(1, 3) and inky_at_state(), "Undo: Inky steht wieder am Start")
	await tap(v(2, 3))
	await settle()
	await key(KEY_R)
	check(scene.state.player == v(1, 3) and inky_at_state(), "Neustart: Inky steht am Start")

	await load_room("frosch_kette", FROG_CHAIN)
	frog = room().paper_at(v(5, 4))
	await tap(v(2, 3))
	await settle()
	check(scene.state.player == v(8, 3) and inky_at_state() and frog.springs == 1,
		"Kettensprung: Inky landet nach zwei Fröschen in der Endzelle")

	# Tod im Bogen: Inky stirbt dort, wo der Radiergummi liegt.
	await load_room("frosch_tod", FROG_DEATH)
	scene.anim.last_death = ""
	scene.act_step(1)   # die Wegsuche geht diesen Weg nicht: Schritt direkt
	far = 0.0
	for i in 3000:
		await process_frame
		far = maxf(far, scene.player_node.position.x)
		if scene.anim.last_death != "":
			break
	check(scene.anim.last_death == "eraser", "Tod im Bogen: Todesart Radiergummi (war '%s')" % scene.anim.last_death)
	check(absf(far - scene.cell_pos(v(4, 2)).x) < 3.0,
		"Tod im Bogen: Der Flug endet in der Bogenzelle mit dem Radiergummi")
	await settle()
	check(scene.state.player == v(1, 3) and inky_at_state() and not scene.state.dead, "danach beginnt der Raum neu")

	# Echo: Vorschau und Flug
	await load_room("frosch_wurf", FROG)
	await drag(scene.state.player, v(2, 3), false)
	var shown: Dictionary = room().board.preview()
	var out: Dictionary = Rules.throw_outcome(scene.data, scene.state, v(2, 3))
	check(shown.get("mark") == out["cell"] and out["cell"] == v(5, 3),
		"Vorschau: Rahmen auf der Endzelle nach dem Froschsprung")
	check(shown.has("path") and (shown["path"] as PackedVector2Array).size() > 4
		and (shown["path"] as PackedVector2Array)[-1].distance_to(room().grid.cell_center(v(5, 3))) < 0.5,
		"Vorschau: der Bogen ist angedeutet und endet in der Endzelle")
	check(shown.get("line_to") == room().grid.cell_center(v(2, 3)), "Vorschau: die Wurflinie endet auf dem Frosch")
	await touch(scene.cell_screen(v(2, 3)), false)
	var shot_top := INF
	var shot_far := 0.0
	for i in 5000:
		await process_frame
		for shot: Node2D in scene.anim.shots():
			if shot.visible:
				shot_top = minf(shot_top, shot.position.y)
				shot_far = maxf(shot_far, shot.position.x)
		if not scene._busy and scene.anim.shots().is_empty():
			break
	await settle()
	check(scene.state.statues.has(v(5, 3)) and node_in_cell(room().echo_node(v(5, 3)), v(5, 3))
		and room().echo_node(v(2, 3)) == null, "das Echo steht in der Endzelle, nicht auf dem Frosch")
	check(shot_top < room().cell_center(v(3, 2)).y + CS * 0.6 and shot_far > room().cell_center(v(4, 3)).x,
		"das Geschoss ist den Bogen bis zur Endzelle geflogen")
	check(room().paper_at(v(2, 4)).springs == 1, "der Frosch hat für das Echo gefedert")
	await key(KEY_Z)
	check(room().echo_sprites().is_empty() and scene.state.statues.is_empty(), "Undo: kein Echo mehr im Raum")

	# Block: geschoben, geschleudert
	await load_room("frosch_block", FROG_BLOCK)
	var block := obj_node("b", v(3, 3))
	var by: float = block.position.y
	await tap(v(3, 3))
	var block_top := by
	for i in 3000:
		await process_frame
		block_top = minf(block_top, block.position.y)
		if not scene._busy:
			break
	for i in 60:
		await process_frame
		block_top = minf(block_top, block.position.y)
	await settle()
	check(scene.state.blocks.has(v(7, 3)) and obj_node("b", v(7, 3)) == block and node_in_cell(block, v(7, 3)),
		"der geschobene Block liegt drei Zellen hinter dem Frosch (derselbe Node)")
	check(block_top < by - CS * 0.9, "der Block ist den Bogen geflogen (%.0f px hoch)" % (by - block_top))
	await key(KEY_Z)
	check(node_in_cell(obj_node("b", v(3, 3)), v(3, 3)), "Undo: der Block steht wieder vor dem Frosch")

	# Blockierter Frosch = Stufe: Inky steht auf seinem Rücken, nicht darüber.
	await load_room("frosch_stufe", FROG_STEP)
	await tap(v(2, 3))
	await settle()
	check(scene.state.player == v(2, 3) and inky_at_state(), "blockierter Bogen: Inky bleibt auf dem Frosch stehen")
	frog = room().paper_at(v(2, 4))
	check(frog.springs == 1,
		"Lauf D 1.2: erste Bahnzelle belegt: Der Frosch federt, Inky hüpft nur (springs %d, ducks %d)"
		% [frog.springs, frog.ducks])

	frog.blink()
	check(frog.blinks >= 1 and not frog.resting(), "der Frosch blinzelt")
	frog.spring()
	var count: int = frog.blinks
	frog.blink()
	check(frog.blinks == count, "kein Blinzeln während des Schleuderns")
	check(is_equal_approx(scene.stand_drop(), art.FROG_DROP), "Inky steht auf dem Rücken des Froschs (Versatz %.1f)" % scene.stand_drop())

	# Lauf D 1.2: verkürzter Flug, Aufprall an der Wand, dann Fall.
	await load_room("frosch_aufprall", FROG_IMPACT)
	await tap(v(2, 3))
	var fl_top := INF
	var right := -INF
	for i in 3000:
		await process_frame
		fl_top = minf(fl_top, scene.player_node.position.y)
		right = maxf(right, scene.player_node.position.x)
		if not scene._busy:
			break
	await settle()
	check(scene.state.player == v(3, 3) and inky_at_state(),
		"Lauf D 1.2: Inky fliegt bis vor die Wand und fällt davor (steht auf %s)" % scene.state.player)
	check(absf(fl_top - scene.cell_pos(v(3, 2)).y) < CS * 0.15,
		"Lauf D 1.2: der Flug erreicht die erste Bahnzelle (Höhe %.0f px)" % (scene.cell_pos(v(3, 3)).y - fl_top))
	check(right > scene.cell_pos(v(3, 2)).x + CS * 0.1 and right < scene.cell_pos(v(4, 2)).x - CS * 0.5,
		"Lauf D 1.2: Aufprall: ein Stück auf die Wand zu, nie in sie hinein (%.0f px)"
		% (right - scene.cell_pos(v(3, 2)).x))

# ---------------------------------------------------------------- Schiff

func _ship() -> void:
	print("Schiff")
	await load_room("schiff", SHIP)
	check(ships_match(), "das Schiff steht in seiner Wasserzelle")
	var ship: Node2D = room().ship_node(v(2, 3))
	await tap(v(2, 2))
	var apart := 0.0
	var rode := 0
	var ship_x := ship.position.x
	for i in 5000:
		await process_frame
		if ship.driven and ship.position.x > ship_x + 0.5:
			# das Schiff fährt: Inky steht genau darüber
			rode += 1
			apart = maxf(apart, absf(ship.position.x + room().position.x - scene.player_node.position.x))
		if not scene._busy:
			break
	await settle()
	check(scene.state.player == v(6, 2) and inky_at_state(), "Inky steht nach der Fahrt über dem Schiff")
	check(ships_match() and room().ship_node(v(6, 3)) == ship and not ship.driven,
		"das Schiff steht in der Endzelle (derselbe Node)")
	check(rode > 3 and apart < 1.0, "Schiff und Inky gleiten gemeinsam (größter Abstand %.2f px)" % apart)
	check(is_equal_approx(scene.stand_drop(), art.SHIP_DROP), "Inky steht auf dem Schiff (Versatz %.1f)" % scene.stand_drop())
	await key(KEY_Z)
	check(scene.state.player == v(1, 2) and inky_at_state() and ships_match() and scene.state.ships.has(v(2, 3)),
		"Undo: Inky und Schiff stehen wieder am Ufer")
	await tap(v(2, 2))
	await settle()
	await key(KEY_R)
	check(inky_at_state() and ships_match() and scene.state.ships.has(v(2, 3)), "Neustart: Schiff am Ufer")

	# Fracht (Lauf B, 0.5): Schiff, Echo und Inky fahren gemeinsam.
	await load_room("schiff_fracht", CARGO)
	await throw_at(v(2, 3))
	await settle()
	ship = room().ship_node(v(2, 4))
	var echo: Node2D = room().echo_node(v(2, 3))
	await tap(v(2, 2))
	var loose := 0.0
	var seen := 0
	for i in 5000:
		await process_frame
		if ship.driven and ship.position.x > room().grid.cell_center(v(2, 4)).x + 0.5:
			seen += 1
			loose = maxf(loose, absf(ship.position.x - echo.position.x))
		if not scene._busy:
			break
	await settle()
	check(scene.state.player == v(6, 2) and scene.state.statues.has(v(6, 3)) and inky_at_state() and ships_match(),
		"Fracht: Inky steht nach der Fahrt auf dem Echo auf dem Schiff")
	check(room().echo_node(v(6, 3)) == echo and node_in_cell(echo, v(6, 3)) and room().echo_sprites().size() == 1,
		"Fracht: das Echo steht auf dem Schiff (derselbe Node)")
	check(seen > 3 and loose < 1.0, "Fracht: Schiff und Echo gleiten gemeinsam (größter Abstand %.2f px)" % loose)
	await key(KEY_Z)
	check(node_in_cell(room().echo_node(v(2, 3)), v(2, 3)) and ships_match() and inky_at_state(),
		"Fracht: Undo stellt alles zurück")

	await load_room("schiff_tod", SHIP_DEATH)
	scene.anim.last_death = ""
	scene.act_step(1)   # die Wegsuche geht diesen Weg nicht: Schritt direkt
	var far := 0.0
	for i in 5000:
		await process_frame
		far = maxf(far, scene.player_node.position.x)
		if scene.anim.last_death != "":
			break
	check(scene.anim.last_death == "eraser" and absf(far - scene.cell_pos(v(5, 2)).x) < 3.0,
		"Tod auf der Fahrt: am Radiergummi, dort wo er liegt")
	await settle()
	check(inky_at_state() and ships_match() and scene.state.ships.has(v(2, 3)), "danach stehen Inky und Schiff am Start")

# ---------------------------------------------------------------- Pinsel

func _brush() -> void:
	print("Pinselpunkt und Strich")
	await load_room("pinsel", BRIDGE, 2, "", 5)
	check(room().paper_at(v(2, 3)) != null, "der Pinselpunkt steht als Zelle da")
	await drag(scene.state.player, v(2, 3), false)
	var shown: Dictionary = room().board.preview()
	var out: Dictionary = Rules.throw_outcome(scene.data, scene.state, v(2, 3))
	check(shown.get("mark") == out["cell"] and (shown["outcome"] as Dictionary).get("stroke") == out["stroke"]
		and (out["stroke"] as Array).size() == 4, "Vorschau: Endzelle und der Strich, der entstehen würde")
	await touch(scene.cell_screen(v(2, 3)), false)
	var partly := 0
	for i in 3000:
		await process_frame
		var drawn: float = room().stroke_layer.progress(v(2, 3))
		if drawn > 0.0 and drawn < 1.0:
			partly += 1
		if drawn >= 1.0:
			break
	await settle()
	check(partly > 2, "der Strich zieht sich von der Quelle her auf (%d Bilder unterwegs)" % partly)
	check(strokes_match() and (scene.state.strokes[v(2, 3)] as Array).size() == 4, "der Strich steht, wie der Zustand ihn nennt")
	await tap(v(5, 2))
	await settle()
	check(scene.state.player == v(5, 2) and inky_at_state() and scene.stand_drop() > 0.0,
		"Inky steht auf dem Strich, Füße auf der Ranke (seit N15 tiefer)")
	await tap(v(3, 2))
	await settle()
	await drag(v(2, 3), scene.state.player)
	await settle()
	check(scene.state.strokes.is_empty() and strokes_match(), "zurückgeholt: der Strich ist weg")
	check(scene.state.dead or inky_at_state(), "Inky ist mit dem Strich gefallen")
	await load_room("pinsel2", BRIDGE, 2, "", 5)
	await throw_at(v(2, 3))
	await settle()
	await drag(v(2, 3), scene.state.player)
	var fading := 0
	for i in 600:
		await process_frame
		fading += room().stroke_layer.leaving()
		if not scene._busy and room().stroke_layer.leaving() == 0 and fading > 0:
			break
	check(fading > 2, "zurückgeholt: der Strich zieht sich zusammen (%d Bilder)" % fading)
	await settle()
	check(scene.state.strokes.is_empty() and strokes_match() and room().echo_sprites().is_empty(),
		"vom Ufer zurückgeholt: Strich und Echo sind weg")
	await key(KEY_Z)
	check(strokes_match() and scene.state.strokes.has(v(2, 3)), "Undo: der Strich steht sofort wieder")
	await key(KEY_R)
	check(strokes_match() and scene.state.strokes.is_empty(), "Neustart: kein Strich")

	await load_room("pinsel_nass", BRIDGE_WET, 2, "# wet: on\n", 5)
	await drag(scene.state.player, v(3, 3), false)
	check(bool((room().board.preview()["outcome"] as Dictionary).get("stroke_wet", false)),
		"nasser Raum: die Vorschau weiß, dass der Strich erst beim Trocknen kommt")
	await touch(scene.cell_screen(v(3, 3)), false)
	await settle()
	check(scene.state.strokes.is_empty() and strokes_match(), "nasser Raum: nach dem Wurf noch kein Strich")
	check(scene.hud.ink_row.drops.wet() == 1 and scene.wet_ink() == scene.state.wet.size(),
		"Kopfzeile: ein Echo liegt und ist nass (Lauf C, Teil 2)")
	await tap(v(1, 2))
	await settle()
	check(scene.state.strokes.is_empty() and strokes_match(), "nasser Raum: eine Aktion später noch keiner")
	await tap(v(2, 2))
	await settle()
	check(scene.state.strokes.has(v(3, 3)) and (scene.state.strokes[v(3, 3)] as Array).size() == 3
		and strokes_match(), "nasser Raum: beim Trocknen steht der Strich")
	check(scene.hud.ink_row.drops.wet() == 0 and scene.bound_ink() == 1, "Kopfzeile: das Echo ist trocken, liegt noch")

	await load_room("leiter", LADDER, 2, "", 5)
	await throw_at(v(3, 4))
	await settle()
	check(strokes_match() and (scene.state.strokes[v(3, 4)] as Array).size() == 3, "senkrechter Strich steht als Leiter")
	await tap(v(3, 2))
	await settle()
	check(scene.state.player == v(3, 2) and inky_at_state(), "Inky klettert an der Tuscheleiter und hängt dort")

# ---------------------------------------------------------------- Koi

func _koi() -> void:
	print("Koi")
	await load_room("koi", KOI, 2, "", 5)
	check(koi_match(), "der Koi steht in seiner Wasserzelle und schaut nach rechts")
	await tap(v(2, 2))
	await settle()
	check(scene.state.player == v(3, 2) and inky_at_state(), "der Koi hat Inky eine Zelle getragen")
	check(koi_match() and scene.state.koi[0][0] == v(3, 3), "der Koi steht, wo der Zustand ihn nennt")
	check(is_equal_approx(scene.stand_drop(), art.koi_drop(5)), "Inky steht auf dem Rücken des Koi (Versatz %.1f)" % scene.stand_drop())
	await key(KEY_Z)
	check(scene.state.player == v(1, 2) and inky_at_state() and koi_match() and scene.state.koi[0][0] == v(2, 3),
		"Undo: Inky am Ufer, der Koi am Start")
	await tap(v(2, 2))
	await settle()
	await key(KEY_R)
	check(inky_at_state() and koi_match() and scene.state.koi[0][0] == v(2, 3), "Neustart: der Koi am Start")

	await load_room("koi_wende", KOI_TURN, 2, "", 5)
	await throw_at(v(2, 2))
	await settle()
	check(scene.state.koi[0][1] == -1 and koi_match(), "eingeklemmt: Der Koi hat sichtbar umgedreht")

	# Das Echo fährt mit: erst geworfen (kommt am Ziel an), dann getragen.
	await load_room("koi_echo", KOI_ECHO, 2, "", 5)
	await throw_at(v(3, 2))
	await settle()
	check(scene.state.statues.has(v(4, 2)) and node_in_cell(room().echo_node(v(4, 2)), v(4, 2))
		and room().echo_sprites().size() == 1 and koi_match(),
		"Wurf auf den Koi: Das Echo steht dort, wohin er es getragen hat")
	var echo: Node2D = room().echo_node(v(4, 2))
	var koi: Node2D = room().koi_nodes()[0]
	await tap(v(1, 2))
	var apart := 0.0
	for i in 400:
		await process_frame
		apart = maxf(apart, absf(echo.position.x - koi.position.x))
	await settle()
	check(scene.state.statues.has(v(5, 2)) and room().echo_node(v(5, 2)) == echo and node_in_cell(echo, v(5, 2))
		and koi_match(), "nächste Aktion: Der Koi trägt das Echo weiter (derselbe Node)")
	check(apart < 1.0, "Echo und Koi bewegen sich gemeinsam (größter Abstand %.2f px)" % apart)
	await key(KEY_Z)
	check(node_in_cell(room().echo_node(v(4, 2)), v(4, 2)) and koi_match(), "Undo: Echo und Koi eine Zelle zurück")

	# Lauf B, 0.3 und 0.4: auf den Koi fallen, Stapel
	await load_room("koi_fall", KOI_FALL, 2, "", 5)
	await tap(v(2, 2))
	await settle()
	check(scene.state.player == v(3, 3) and not scene.state.dead and inky_at_state() and koi_match(),
		"Sprung auf den Koi: Inky steht auf ihm, eine Zelle weiter")
	await load_room("koi_stapel", KOI_STACK, 2, "", 5)
	await throw_at(v(3, 3))
	await settle()
	await throw_at(v(4, 2))
	await settle()
	check(scene.state.statues.has(v(5, 3)) and scene.state.statues.has(v(5, 2)) and koi_match()
		and node_in_cell(room().echo_node(v(5, 3)), v(5, 3)) and node_in_cell(room().echo_node(v(5, 2)), v(5, 2))
		and room().echo_sprites().size() == 2, "Stapel: beide Echos stehen, wohin der Koi sie getragen hat")
	var low: Node2D = room().echo_node(v(5, 3))
	var top: Node2D = room().echo_node(v(5, 2))
	await tap(v(1, 3))
	await settle()
	check(room().echo_node(v(6, 3)) == low and room().echo_node(v(6, 2)) == top
		and node_in_cell(low, v(6, 3)) and node_in_cell(top, v(6, 2)) and koi_match(),
		"Stapel: der Koi trägt beide weiter (dieselben Nodes)")
	await key(KEY_Z)
	check(node_in_cell(room().echo_node(v(5, 3)), v(5, 3)) and node_in_cell(room().echo_node(v(5, 2)), v(5, 2))
		and koi_match(), "Stapel: Undo")

# ---------------------------------------------------------------- Bambus, Faltboden, Takt

func _bamboo() -> void:
	print("Bambus")
	await load_room("bambus", BAMBOO, 2, "", 5)
	var cell: Node = room().paper_at(v(4, 4))
	check(not cell.awake_shown() and absf(cell.tilt()) > 0.1, "schläft: leicht geneigt")
	check(cell.shown_height() == 0 and not cell.grows_next_shown(), "Spross: Höhe 0, schläft, kündigt nichts an")
	await tap(v(3, 4))
	await settle()
	check(scene.state.awake.has(v(4, 4)) and cell.grows_next_shown() and cell.shown_height() == 0,
		"Inky daneben: wach, kündigt das Wachsen an")
	check(cell.awake_shown() and is_zero_approx(cell.tilt()), "wach: steht gerade")
	await tap(v(2, 4))
	await settle()
	check(scene.state.bamboo.get(v(4, 4), 0) == 1 and cell.shown_height() == 1
		and is_equal_approx(cell._shown, 1.0), "nach der nächsten Aktion ist ein Glied gewachsen")
	check(cell.grows_next_shown() == Rules.bamboo_grows_next(scene.data, scene.state, v(4, 4))
		and not cell.grows_next_shown(), "jetzt kündigt er nichts an (gerader Takt folgt)")
	await tap(v(1, 4))
	await settle()
	check(cell.grows_next_shown(), "eine Aktion später kündigt er wieder an")
	await key(KEY_Z)
	await key(KEY_Z)
	check(cell.shown_height() == 0 and is_zero_approx(cell._shown) and cell.grows_next_shown(),
		"Undo: der Bambus ist wieder ein (wacher) Spross")
	await tap(v(2, 4))
	await settle()
	await key(KEY_R)
	check(cell.shown_height() == 0 and is_zero_approx(cell._shown) and not cell.grows_next_shown(),
		"Neustart: Spross, schläft")
	check(not cell.awake_shown() and absf(cell.tilt()) > 0.1, "Neustart: wieder geneigt")

func _fold() -> void:
	print("Faltboden")
	await load_room("faltboden", FOLD, 2, "", 3)
	var fold: Node = room().fold_at(v(5, 3))
	check(fold != null and not fold.shown_solid() and is_zero_approx(fold.amount()) and fold.frame() == 0, "ohne Platte: weggefaltet")
	await tap(v(3, 2))
	await settle()
	check(Rules.fold_solid(scene.data, scene.state, v(5, 3)) and fold.shown_solid()
		and is_equal_approx(fold.amount(), 1.0) and fold.frame() == 3, "Inky auf der Platte: aufgefaltet")
	await tap(v(2, 2))
	await settle()
	check(not fold.shown_solid() and is_zero_approx(fold.amount()), "Platte frei: wieder weg")
	await key(KEY_Z)
	check(fold.shown_solid() and is_equal_approx(fold.amount(), 1.0), "Undo: sofort wieder fest")
	await key(KEY_R)
	check(not fold.shown_solid() and is_zero_approx(fold.amount()), "Neustart: weggefaltet")
	await load_room("faltboden_umgekehrt", FOLD, 2, "# fold: inverse\n", 3)
	fold = room().fold_at(v(5, 3))
	check(fold.shown_solid() == Rules.fold_solid(scene.data, scene.state, v(5, 3)) and fold.shown_solid(),
		"fold: inverse: ohne Platte fest")
	# Ein Echo auf der Platte faltet erst, wenn es steht (nicht schon im Flug).
	await load_room("faltboden_wurf", FOLD, 2, "", 3)
	fold = room().fold_at(v(5, 3))
	await tap(v(2, 2))
	await settle()
	await throw_at(v(3, 1))
	await settle()
	check(scene.state.statues.has(v(3, 2)) and fold.shown_solid(), "Echo auf der Platte: aufgefaltet")

func _takt() -> void:
	print("Schere und Siegel")
	await load_room("takt3", TAKT, 2, "", 3)
	var sc: Node = room().paper_at(v(5, 2))
	check(is_instance_of(sc, art.ScissorCell) and room()._mechs.has(v(7, 2)), "Welt 3: 'L' ist die Schere, 'z' bleibt die Presse")
	check(sc.warns() and sc.snips == 0 and sc.art.frame == 1 and Rules.takt_strikes_next(scene.state), "Bild 2: der nächste Schnitt steht bevor")
	await tap(v(2, 2))
	await settle()
	check(sc.snips == 1 and not sc.warns() and not sc.snapping() and sc.art.frame == 0,
		"nach der ersten Aktion hat sie geschnappt und steht auf Bild 1")
	await tap(v(3, 2))
	await settle()
	check(sc.snips == 1 and sc.warns() and sc.art.frame == 1, "nach der zweiten Aktion: kein Schnapp, Bild 2 warnt")
	await key(KEY_Z)
	check(sc.snips == 1 and not sc.warns() and sc.art.frame == 0, "Undo: wieder Bild 1, ohne Schnapp")
	await key(KEY_R)
	check(sc.warns() and sc.art.frame == 1, "Neustart: Bild 2")
	# Ein Echo in der Schere ist zu sehen, bis sie schnappt, dann ist es weg.
	await load_room("schere_echo", "########
#......#
#S..L.E#
########", 2, "", 3)
	await tap(v(2, 2))
	await settle()
	await throw_at(v(4, 2))
	await settle()
	check(scene.state.statues.has(v(4, 2)) and room().echo_node(v(4, 2)) != null, "Echo in der offenen Schere")
	await tap(v(1, 2))
	await settle()
	await create_timer(0.8).timeout
	check(not scene.state.statues.has(v(4, 2)) and room().echo_node(v(4, 2)) == null
		and room().echo_sprites().is_empty(), "nach dem Schnapp ist das Echo auch gezeichnet weg")
	await load_room("takt4", TAKT, 2, "", 5)
	check(is_instance_of(room().paper_at(v(7, 2)), art.SealCell) and room()._mechs.has(v(5, 2)),
		"Welt 5: 'z' ist das Siegel, 'L' bleibt die Lichtfalle")
	await load_room("takt1", TAKT, 2, "", 1)
	check(room().paper_at(v(5, 2)) == null and room()._mechs.has(v(5, 2)) and room()._mechs.has(v(7, 2)),
		"Welt 1: beide bleiben, wie sie waren")
	# Tod in der Schere: eigene Animation, Raum beginnt neu
	await load_room("schere_tod", "########\n#S..L.E#\n########", 1, "", 3)
	scene.anim.last_death = ""
	await tap(v(3, 1))
	await settle()
	await tap(v(4, 1))
	await settle()
	await create_timer(0.5).timeout
	check(scene.anim.last_death == "light" and scene.anim.DEATH_OWN.has("light"),
		"Schere: eigene Todes-Animation gespielt (war '%s')" % scene.anim.last_death)
	check(scene.state.player == v(1, 1) and inky_at_state() and not scene.state.dead, "danach beginnt der Raum neu")

## Lauf R1, B5: Die Last fährt mit ihrer Schale, Inky und die Dinge hinauf wie hinab.
func _scale() -> void:
	print("Waage: die Last fährt mit")
	var text := "##########\n#........#\n#........#\n#S....B.E#\n##<##.>###\n##.##..###\n##########"
	await load_room("waage", text, 2, "# radius: 9\n", 2)
	await settle()
	check(scene.state.blocks.has(v(6, 4)), "der Block hat seine Schale gesenkt")
	var node: Node2D = obj_node("b", v(6, 4))
	var low: Vector2 = scene.cell_pos(v(6, 4))
	scene.act_step(1)
	var highest := INF
	for i in 400:
		await process_frame
		highest = minf(highest, scene.player_node.position.y)
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await create_timer(0.3).timeout
	check(scene.state.player == v(2, 3) and scene.state.blocks.has(v(6, 3)), "Inky sinkt, der Block steigt (Regel)")
	check(scene.player_node.position.is_equal_approx(scene.cell_pos(v(2, 3))) and highest < scene.cell_pos(v(2, 3)).y - 60.0,
		"Inky steht erst auf der gehobenen Schale und sinkt mit ihr")
	check(is_instance_valid(node) and obj_node("b", v(6, 3)) == node
		and node.position.is_equal_approx(room().grid.cell_center(v(6, 3))), "derselbe Block ist mit hinaufgefahren")
	check(low.y > scene.cell_pos(v(6, 3)).y, "die Schale hing vorher tiefer")
	await load_room("waage_hebt", text.replace("B", "."), 2, "# radius: 9\n", 2)
	await settle()
	scene.act_step(1)
	await settle()
	check(scene.state.player == v(2, 4), "Inky hängt auf der gesenkten Schale")
	scene.act_throw(v(6, 1))
	await settle()
	check(scene.state.player == v(2, 3) and scene.player_node.position.is_equal_approx(scene.cell_pos(v(2, 3))),
		"das Echo gegenüber hebt ihn, auch im Bild")

## Lauf R1, A9: Der Brocken rollt zur ersten Zelle ohne Boden und fällt dann.
func _boulder_drop() -> void:
	print("Brocken: erst rollen, dann fallen")
	await load_room("brocken_faellt", "##########\n#SO......#\n#####.####\n#####.###E\n##########", 2, "", 2)
	await settle()
	var node: Node2D = obj_node("o", v(2, 1))
	var start: Vector2 = node.position
	var goal: Vector2 = room().grid.cell_center(v(5, 3))
	scene.act_step(1)
	var diagonal := false
	var rolled := false
	for i in 400:
		await process_frame
		if not is_instance_valid(node):
			break
		rolled = rolled or node.position.x > start.x + 1.0
		if node.position.y > start.y + 0.5 and absf(node.position.x - goal.x) > 0.5:
			diagonal = true
		if node.position.is_equal_approx(goal):
			break
	check(is_instance_valid(node) and node.position.is_equal_approx(goal) and scene.state.boulders.has(v(5, 3)),
		"derselbe Brocken liegt im Loch")
	check(rolled and not diagonal, "er fällt erst, wenn er über dem Loch ist (nie schräg)")

func _wind() -> void:
	print("Wind: Fächer und Vorschau")
	var text := "##########\n#........#\n#S......E#\n##########"
	await load_room("faecher", text, 2, "# wind: 1\n", 3)
	check(room().fan != null and room().fan.position.x < room().grid.cell_center(v(1, 1)).x,
		"Welt 3, Wind nach rechts: der Fächer steht am linken Rand")
	await drag(scene.state.player, v(3, 2), false)
	var shown: Dictionary = room().board.preview()
	check(Rules.throw_outcome(scene.data, scene.state, v(3, 2))["cell"] == v(4, 2) and shown.get("mark") == v(3, 2)
		and shown["outcome"]["cell"] == v(3, 2) and shown["line_to"] == scene.gesture.position and not shown.has("path"),
		"Wind: Die Vorschau zeigt den Wurf ohne Wind (Lauf R1, A10)")
	await touch(scene.cell_screen(v(3, 2)), false)
	await settle()
	await load_room("faecher_links", text, 2, "# wind: -1\n", 3)
	check(room().fan != null and room().fan.position.x > room().grid.cell_center(v(8, 1)).x,
		"Wind nach links: der Fächer steht am rechten Rand")
	await load_room("kein_faecher", text, 2, "# wind: 1\n", 2)
	check(room().fan == null and room().wind_layer != null, "Welt 2: Wind ohne Fächer, wie bisher")
	# Lauf F, 2.4: Stärke 1 und 2 unterscheiden sich; 2.7: Bewegung reduzieren
	var gs := root.get_node("GameState")
	var open := "##########
#........#
#........#
#........#
#S......E#
##########"
	# Lauf N7 E: In Welt 3 ersetzen die gemalten Windlinien die Wellen, darum laufen die Wellen-Tests in Welt 2
	await load_room("wind1", open, 2, "# wind: 1
", 2)
	var w1: Array = await _waves(2.0)
	check(w1[0] >= 4 and w1[0] <= 11 and w1[1] <= 6 and is_equal_approx(room().wind_layer.travel(), 1.5),
		"Wind Stärke 1: alle 0,2 bis 0,4 s eine Welle (%d in 2 s), höchstens 6 zugleich (%d), 1,5 Zellen" % w1)
	gs.settings["reduce_motion"] = true
	await create_timer(0.1).timeout
	var fan_still: int = room().fan.frame if room().fan != null else 0
	var exit_still: int = room().exit_node.get_child(0).frame
	var calm: Array = await _waves(1.0)
	check(calm[1] == 0 and (room().fan == null or room().fan.frame == fan_still) and fan_still == 0
		and room().exit_node.get_child(0).frame == exit_still and exit_still == 0,
		"Bewegung reduzieren im offenen Raum: keine Wellen, Fächer und Wirbel stehen auf Bild 1")
	gs.settings["reduce_motion"] = false
	var back: Array = await _waves(1.0)
	check(back[0] > 0, "Bewegung wieder an: die Wellen kommen zurück")
	await load_room("wind2", open, 2, "# wind: 2
", 2)
	var w2: Array = await _waves(2.0)
	check(w2[0] >= 8 and w2[0] <= 21 and w2[1] <= 10 and w2[0] > w1[0] and is_equal_approx(room().wind_layer.travel(), 2.5),
		"Wind Stärke 2: alle 0,1 bis 0,2 s (%d in 2 s), höchstens 10 zugleich (%d), 2,5 Zellen" % w2)

## Windwellen über `t` Sekunden: [neu entstanden, höchstens zugleich].
func _waves(t: float) -> Array:
	var wl: Node = room().wind_layer
	var born := 0
	var top := 0
	var last: int = wl.wave_count()
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		var n: int = wl.wave_count()
		born += maxi(0, n - last)
		top = maxi(top, n)
		last = n
	return [born, top]

func _cards() -> void:
	print("Erklärkarten")
	await load_room("karten3", SHIP, 2, "", 3)
	check(notes.title("papier") == "Seidenpapier" and notes.title("wind_rechts") == "Fächer"
		and notes.title("presse") == "Presse", "Welt 3: Seidenpapier und Fächer")
	await load_room("karten4", SHIP, 2, "", 5)
	check(notes.title("nass") == "Frische Tusche" and notes.title("lampe") == "Papierlaterne"
		and notes.title("presse") == "Siegel" and notes.title("papier") == "Dünnes Papier",
		"Welt 5: Frische Tusche, Papierlaterne, Siegel")
	await load_room("karten1", SHIP, 2, "", 1)
	check(notes.title("presse") == "Presse" and notes.title("nass") == "Nasse Tinte", "Welt 1: die alten Titel")
	for id in ["faltboden", "schiff", "schiff_stopp", "frosch", "frosch_wurf", "schere", "pinsel",
			"pinsel_hoch", "pinsel_weg", "pinsel_nass", "koi", "bambus", "bambus_schlaf"]:
		check(notes.call("has", id), "Karte '%s' gibt es" % id)

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/new-view-progress.save"
	create_timer(420).timeout.connect(func() -> void: quit(1))
	root.get_node("GameState").wipe()
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	art = load("res://scripts/puzzle/paper_art.gd")
	notes = load("res://scripts/universally/notes.gd")
	await process_frame
	await _frog()
	await _ship()
	await _brush()
	await _koi()
	await _bamboo()
	await _fold()
	await _takt()
	await _wind()
	await _scale()
	await _boulder_drop()
	await _cards()
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
