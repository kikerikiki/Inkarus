extends SceneTree
## Lauf N5, Strang R, 1.2: Das Regenbild steht ab dem ersten Bild eines Raums, wie es der
## Zustand vorgibt (in_rain, nicht fest), für alle Räume von Welt 4: gezeichnete Regenzellen
## (RainLayer) vor dem ersten Zug = Zellen laut PuzzleRules; die Flächen, die wirklich
## gezeichnet werden, sind vor und nach einem Zug dieselben (ausser Zellen, die der Zug ändert).
##   godot --headless --path game --script res://../tools/dev/regen_start_view_test.gd

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
var failures := 0
var cls: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failures += 1

func want_cells(d, st) -> Array:
	var want: Array = []
	for r in d.rows:
		for c in d.cols:
			var cell := Vector2i(c, r)
			if Rules.in_rain(d, st, cell) and not Rules.is_solid(d, st, cell):
				want.append(cell)
	want.sort()
	return want

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/regen-start-progress.save"
	create_timer(900).timeout.connect(func() -> void: quit(1))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var dir := DirAccess.open("res://levels/rooms")
	var names: Array = []
	for f in dir.get_files():
		if f.begins_with("w04_") and f.ends_with(".txt"):
			names.append(f)
	names.sort()
	var n_rain := 0
	var n_cards := 0
	var n_cells := 0
	for f: String in names:
		cls.theme_override_world = 4
		cls.next_level_path = "res://levels/rooms/" + f
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await process_frame
		await process_frame
		var scene: Node = current_scene
		var d = scene.data
		if d.rain <= 0:
			continue
		n_rain += 1
		# erstes Bild, Erklärkarte (falls der Raum eine hat) liegt noch: nichts fehlt
		var rl = scene.current_room().rain_layer
		var want := want_cells(d, scene.state)
		check(rl.rain_cells() == want, "%s Regenzellen beim Laden %s, Zustand %s" % [f, rl.rain_cells(), want])
		check(want.is_empty() or rl.drawn_screen_rects().size() == want.size(),
			"%s: gezeichnet %d von %d Regenzellen vor dem ersten Zug (Karte: %s)" % [f, rl.drawn_screen_rects().size(), want.size(), scene.hud.notes_visible()])
		if scene.hud.notes_visible():
			n_cards += 1
		# nach dem Zug, der die Karte wegnimmt, ändert sich an der Anzahl nichts, wenn der Zustand gleich bleibt
		scene.hud.hide_notes()
		await process_frame
		check(rl.drawn_screen_rects().size() == rl.rain_cells().size(), "%s: nach dem Ausblenden der Karte gleich viele Flächen" % f)
		n_cells += want.size()
	# Löschblatt (1.3): Echo darauf ist trocken, der Regen läuft dahinter weiter
	cls.theme_override_world = 4
	cls.next_level_path = "res://../tools/dev/fixtures_t1/loeschblatt.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var sc: Node = current_scene
	sc.hud.hide_notes()
	sc.act_throw(Vector2i(3, 2))
	for i in 600:
		await process_frame
		if not sc._busy:
			break
	var rl2 = sc.current_room().rain_layer
	check(sc.state.statues.has(Vector2i(3, 2)) and sc.state.wet.is_empty(), "Löschblatt: das Echo ist trocken (Regel)")
	check(rl2.back_cells() == [Vector2i(3, 2)] and not rl2.has_rain(Vector2i(3, 2)),
		"Löschblatt: Hintergrund regnet hinter dem Echo weiter, die Zelle bleibt ohne Regel-Regen (%s)" % [rl2.back_cells()])
	print("Karten beim Laden: %d, Regenzellen gesamt: %d" % [n_cards, n_cells])
	print("Regenräume: %d von %d, %d Fehler" % [n_rain, names.size(), failures])
	cls.theme_override_world = 0
	quit(1 if failures > 0 else 0)
