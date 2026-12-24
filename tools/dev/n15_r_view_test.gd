extends SceneTree

## Lauf N15, Strang R (Teil A, 1): Jeder Raum ist mit allen Zellen, dem Ausgang und einem kleinen
## Rand ganz sichtbar, und nichts der Oberfläche verdeckt eine Zelle. Gemessen wird am echten Aufbau
## (Level-Szene geladen, Raum betreten, globale Rechtecke), für alle Räume aller Level.
##   export APPDATA="C:\dev\Inkarus\build\n15\r\appdata\<eigener>" INKARUS_LANG=de
##   godot --headless [--main-pack <pck>] --path game --script res://../tools/dev/n15_r_view_test.gd -- <Argumente>
##     --format=916 | 1955      1080x1920 oder 1080x2340 (Standard 916)
##     --teil=k/n               nur jedes n-te Level ab k (0-basiert), zum Aufteilen auf Prozesse
##     --notch                  dazu den Rand eines iPhone 15 (59/34 pt bei 393 pt) nachstellen
##     --liste=<Datei>          je Raum eine Zeile: Maßstab, Lage, Befunde (für den Vergleich)
## Alle Maße in Bildpunkten bei 1080 Breite. Exit 0 = alles grün.
##
## Geprüft je Raum:
##   angeschnitten  das Raster (alle Zellen) reicht über den Bildschirm (sicheren Bereich) hinaus
##   Rolle          (Welt 2) die Schriftrolle reicht bis an beide Bildränder (zählt zu „angeschnitten“)
##   Rand           eine Zelle, die keine Wand ist (auch der Ausgang), hat weniger als MARGIN zum Bildrand
##   verdeckt       Kopfkarte, Pause-, Hilfe-, Rückgängig-, Neustart-Knopf oder ein Tipp des Raums
##                  liegt über einer Zelle
##   Treffen        die Bildschirmmitte jeder Zelle führt über `to_field` wieder auf dieselbe Zelle
## Die Erklärkarten zählen nicht (sie liegen nur bis zum ersten Zug), ebenso die Schildchen über
## nassen Echos (Regen-Anzeige, `regen_anzeige_view_test`): sie gehören in den Raum.

const MARGIN := 17.0   # Bildpunkte bei 1080 (kleiner Rand; Ziel im Spiel: 12 Bühneneinheiten = 18)

var fmt := "916"
var part := 0
var parts := 1
var notch := false
var list_path := ""
var lines: PackedStringArray = []
var failures := 0
var rooms_seen := 0
var counts := {"angeschnitten": 0, "rand": 0, "verdeckt": 0, "treffen": 0}

var gs: Node
var cls: GDScript
var LC: GDScript
var NT: GDScript
var SA: GDScript

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--format="):
			fmt = a.substr(9)
		elif a.begins_with("--teil="):
			part = int(a.substr(7).get_slice("/", 0))
			parts = int(a.substr(7).get_slice("/", 1))
		elif a == "--notch":
			notch = true
		elif a.begins_with("--liste="):
			list_path = a.substr(8)
	_run()

func _run() -> void:
	await process_frame
	root.size = Vector2i(1080, 2340 if fmt == "1955" else 1920)
	gs = root.get_node("GameState")
	gs.save_path = "user://n15-r-%s-%d.save" % [fmt, part]
	gs.wipe()
	gs.settings["reduce_motion"] = true
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	NT = load("res://scripts/universally/notes.gd")
	SA = load("res://scripts/ui/safe_area.gd")
	if notch:
		SA.simulate(59.0, 34.0, 393.0)
	await process_frame
	var ids: PackedStringArray = LC.all_ids()
	for i in ids.size():
		if i % parts != part:
			continue
		await _level(ids[i])
	if part == 0:
		await _touch()
	gs.wipe()
	if list_path != "":
		var f := FileAccess.open(list_path, FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		f.close()
	print("Format %s Teil %d/%d: %d Raeume, angeschnitten %d, ohne Rand %d, verdeckt %d, Treffen falsch %d" % [
		fmt, part, parts, rooms_seen, counts["angeschnitten"], counts["rand"], counts["verdeckt"], counts["treffen"]])
	print("OK   alles ganz sichtbar" if failures == 0 else "FAIL %d Befunde" % failures)
	quit(1 if failures > 0 else 0)

func _level(lid: String) -> void:
	gs.notes = {}
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	if scene == null or not ("rooms" in scene) or scene.rooms.is_empty():
		print("FAIL Level laedt nicht: ", lid)
		failures += 1
		return
	for i in scene.rooms.size():
		scene._enter_room(i)
		scene.apply_camera(i)
		scene._place_player()
		scene.hud.hide_notes()
		await process_frame
		_room(scene, lid, i)

## Echte Eingaben durch die Engine (Fensterpixel), am stärksten verkleinerten Raum w05_12_05: Ein
## Finger auf jeder Zelle kommt in derselben Zelle an, und ein Tipp neben Inky lässt ihn gehen.
func _touch() -> void:
	gs.wipe()
	gs.save_run("w05_12", 4, true, false)
	gs.notes = {}
	cls.set("next_level_path", LC.path_for("w05_12"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	scene.hud.hide_notes()
	await process_frame
	var room: Node2D = scene.current_room()
	var bad := 0
	var total := 0
	for y in int(room.grid.rows):
		for x in int(room.grid.cols):
			var c := Vector2i(x, y)
			_finger(room, c, true)
			await process_frame
			total += 1
			if scene.gesture.finger != 0 or room.grid.world_to_cell(scene.gesture.origin) != c:
				bad += 1
			_finger(room, c, false, true)
			await process_frame
	_say(bad == 0, "Finger auf jeder Zelle von %s: %d/%d in der richtigen Zelle" % [scene.data.id, total - bad, total])
	# Laufen: in w05_13_01 (in w05_12_05 steht Inky am Start zwischen zwei Wänden).
	gs.wipe()
	gs.notes = {}
	cls.set("next_level_path", LC.path_for("w05_13"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await process_frame
	room = scene.current_room()
	var from: Vector2i = scene.state.player
	for dx: int in [1, -1]:
		var to := from + Vector2i(dx, 0)
		_finger(room, to, true)
		await process_frame
		_finger(room, to, false)
		for f in 120:
			await process_frame
			if not scene.is_busy():
				break
		if scene.state.player != from:
			_say(scene.state.player.x == to.x, "Tipp neben Inky: %s -> %s (getippt %s)" % [from, scene.state.player, to])
			return
	_say(false, "Tipp neben Inky: er bleibt auf %s" % from)

func _finger(room: Node2D, cell: Vector2i, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = pressed
	e.canceled = canceled
	var k := float(root.size.x) / root.get_visible_rect().size.x
	e.position = (room.get_global_transform_with_canvas() * room.grid.cell_center(cell)) * k
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _say(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

## Rechteck eines Controls auf der Bühne.
func _screen(c: Control, local: Rect2) -> Rect2:
	return c.get_global_transform_with_canvas() * local

func _ui(scene: Node) -> Dictionary:
	var hud: Node = scene.hud
	var out := {}
	out["Kopfkarte"] = _screen(hud.head_paper, hud.head_paper.card_rect())
	for pair: Array in [["Pause", hud.back_button], ["Hilfe", hud.help_button],
			["Rueckgaengig", hud.undo_button], ["Neustart", hud.restart_button]]:
		var b: Control = pair[1]
		out[pair[0]] = _screen(b, Rect2(Vector2.ZERO, b.size))
	# Jeder Tipp, den dieser Raum beim ersten Betreten zeigen kann.
	var data: Object = scene.data
	var tips: PackedStringArray = PackedStringArray(data.notes)
	tips.append_array(cls.rule_notes(data))
	var keep: String = hud.tip_text()
	for id in tips:
		var text: String = NT.tip(id)
		if text == "":
			continue
		hud.set_tip(text)
		var t: Control = hud.tip_slip
		var r := _screen(t, Rect2(Vector2.ZERO, t.size))
		out["Tipp"] = r if not out.has("Tipp") else (out["Tipp"] as Rect2).merge(r)
	hud.set_tip(keep)
	return out

func _room(scene: Node, lid: String, idx: int) -> void:
	rooms_seen += 1
	var room: Node2D = scene.rooms[idx]
	var grid: Object = room.grid
	var data: Object = room.data
	var view: Vector2 = root.get_visible_rect().size
	var k := float(root.size.x) / view.x
	var safe: Rect2 = SA.rect(view)
	var xf: Transform2D = room.get_global_transform_with_canvas()
	var field: Rect2 = xf * Rect2(grid.origin, Vector2(grid.cols, grid.rows) * 72.0)
	var found: PackedStringArray = []

	# 1. Alle Zellen auf dem Bildschirm (im sicheren Bereich).
	var cut := [safe.position.x - field.position.x, field.end.x - safe.end.x,
		safe.position.y - field.position.y, field.end.y - safe.end.y]
	var names := ["links", "rechts", "oben", "unten"]
	var cuts: PackedStringArray = []
	for s in 4:
		if cut[s] > 0.5:
			cuts.append("%s %d px" % [names[s], roundi(cut[s] * k)])
	if not cuts.is_empty():
		counts["angeschnitten"] += 1
		found.append("angeschnitten: " + ", ".join(cuts))

	# 2. Kleiner Rand um jede Zelle, die keine Wand ist (und um den Ausgang).
	var worst := INF
	var side := ""
	var off := 0
	for y in int(grid.rows):
		for x in int(grid.cols):
			var c := Vector2i(x, y)
			var r: Rect2 = xf * grid.cell_rect(c)
			if str(data.at(c)) != "#" or c == data.exit_cell:
				var d := [r.position.x, view.x - r.end.x, r.position.y, view.y - r.end.y]
				for s in 4:
					if float(d[s]) * k < worst:
						worst = float(d[s]) * k
						side = names[s]
			var back: Vector2i = grid.world_to_cell(scene.to_field(r.get_center()))
			if back != c:
				off += 1
	if worst < MARGIN:
		counts["rand"] += 1
		found.append("Rand %s nur %d px" % [side, roundi(worst)])
	if off > 0:
		counts["treffen"] += 1
		found.append("Treffen: %d Zellen falsch" % off)

	# Welt 2: Die Schriftrolle reicht (wie bisher) bis an beide Bildränder, keine Lücke daneben.
	var wp: Node2D = room.wall_painter
	if wp.welt == 2:
		var roll: Rect2 = wp.get_global_transform_with_canvas() * wp.rolle_rect()
		var gap := maxf(roll.position.x, view.x - roll.end.x)
		if gap > 0.5:
			counts["angeschnitten"] += 1
			found.append("Rolle endet %d px vor dem Bildrand" % roundi(gap * k))

	# 3. Oberfläche über Zellen.
	var covered: PackedStringArray = []
	var ui := _ui(scene)
	for nm: String in ui:
		var u: Rect2 = ui[nm]
		var n := 0
		var open := 0
		var deep := 0.0
		for y in int(grid.rows):
			for x in int(grid.cols):
				var c := Vector2i(x, y)
				var r: Rect2 = (xf * grid.cell_rect(c)).grow(-0.25)
				if not r.intersects(u):
					continue
				n += 1
				if str(data.at(c)) != "#":
					open += 1
				var i := r.intersection(u)
				deep = maxf(deep, i.size.y + 0.25)
		if n > 0:
			covered.append("%s ueber %d Zellen (%d keine Wand), bis %d px" % [nm, n, open, ceili(deep * k)])
	if not covered.is_empty():
		counts["verdeckt"] += 1
		found.append("verdeckt: " + ", ".join(covered))

	if not found.is_empty():
		failures += 1
	lines.append("%s_%02d\t%dx%d\t%.4f\t%.1f\t%.1f\t%.1f\t%.1f\t%s\t%s" % [lid, idx + 1, grid.cols, grid.rows,
		room.zoom, field.position.x * k, field.position.y * k, field.size.x * k, field.size.y * k,
		"Tipp" if ui.has("Tipp") else "-", " | ".join(found)])
