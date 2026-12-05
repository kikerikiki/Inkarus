extends SceneTree

## Raumwechsel Welt 2 als Schriftrolle. Spielt w02_01 Raum 1 (bekannte Lösung)
## und misst ab dem letzten Zug; Vergleichswert ist der Tintenwisch.
##   godot --headless --path game --script res://../tools/dev/scroll_test.gd
## Gemessen wird Spielzeit (Summe der Bild-Deltas), nicht Bilder: Ohne
## --fixed-fps läuft headless ungebremst, Bilder sind dann kein Zeitmaß.
## Mit Fenster (ohne --fixed-fps) und `-- shots`: Bilder unter build/rollen/.

var failures := 0
var scene: Node
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func is_scroll() -> bool:
	return scene.wipe.get_script().resource_path.ends_with("scroll_wipe.gd")

func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return
	check(false, "kommt zur Ruhe")

func load_level(id: String, ink := false) -> void:
	gs.notes = {}
	gs.clear_run(id)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = "res://levels/%s.level" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	if ink:
		var w: Node = load("res://scripts/puzzle/ink_wipe.gd").new()
		scene.add_child(w)
		scene.wipe = w

## Bis vor den letzten Zug.
func play_room() -> void:
	var sol: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tools/dev/solutions.json"))
	var acts: Array = sol["w02_01_01"]["actions"]
	for i in acts.size() - 1:
		var a: Array = acts[i]
		if a[0] == "m":
			await tap(scene.state.player + Vector2i(int(a[1]), 0))
		else:
			var to := Vector2i(int(a[1][0]), int(a[1][1]))
			await touch(scene.cell_screen(scene.state.player), true)
			var e := InputEventScreenDrag.new()
			e.position = root.get_final_transform() * scene.cell_screen(to)
			Input.parse_input_event(e)
			await process_frame
			await touch(scene.cell_screen(to), false)
		await idle()

## Wartet `seconds` Spielzeit (mindestens ein Bild).
func wait_time(seconds: float) -> void:
	var run := 0.0
	while run < seconds:
		await process_frame
		run += root.get_process_delta_time()

## [s bis Eingabe, s bis alles ruht, längstes Bild in s]
func change() -> Array:
	await tap(scene.data.exit_cell)
	for i in 300:
		if scene._transitioning:
			break
		await process_frame
	var run := 0.0
	var step := 0.0
	var free := -1.0
	for i in 2000:
		await process_frame
		var d := root.get_process_delta_time()
		run += d
		step = maxf(step, d)
		if free < 0.0 and not scene._busy and not scene._transitioning:
			free = run
		if free >= 0.0 and not scene.wipe.is_running():
			return [free, run, step]
	return [free, -1.0, step]

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/scroll-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 1170)
	if "shots" in OS.get_cmdline_user_args():
		await _shots()
		quit(0)
		return
	await load_level("w01_04")
	check(not is_scroll(), "Welt 1: Tintenwisch")
	# Welt 3 und 4 (im Bau) wechseln vorerst mit dem Tintenwisch: Es zählt das
	# Welt-Thema, und nur das von Welt 2 trägt `scroll_wipe`.
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, catalog.WORLD_COUNT + 1):
		var path := "res://themes/world_%d.tres" % w
		if ResourceLoader.exists(path):
			check((load(path) as WorldTheme).scroll_wipe == (w == 2), "Thema Welt %d: Schriftrolle nur in Welt 2" % w)
		var first: PackedStringArray = catalog.ids_for_world(w)
		if w >= 3 and not first.is_empty():
			await load_level(first[0])
			check(not is_scroll(), "Welt %d: Tintenwisch" % w)
	for id in ["w02_12", "w02_13"]:
		await load_level(id)
		check(is_scroll(), "%s: Schriftrolle" % id)
	await load_level("w02_01", true)
	await play_room()
	var old := await change()
	await load_level("w02_01")
	check(scene.wipe.layer < scene.hud.layer, "HUD liegt über den Rollen")
	await play_room()
	var now := await change()
	print("Sekunden bis zur ersten Eingabe / bis zur Ruhe / längstes Bild: Tintenwisch %s, Rolle %s" % [old, now])
	# Beide sind gleich lang angelegt (Tinte 0,1 + 0,3 + 0,3 s, Rolle 0,3 + 0,1
	# + 0,3 s). Das Ende fällt auf ein Bild, dessen Länge schwankt: zwei Bilder
	# (mindestens 1/30 s) Spiel.
	var slack: float = maxf(2.0 * maxf(old[2], now[2]), 1.0 / 30.0)
	check(now[0] >= 0.0 and now[0] <= old[0] + slack, "erste Eingabe nicht später")
	check(now[1] >= 0.0 and now[1] <= old[1] + slack, "ganzer Übergang nicht länger")
	check(scene.room_index == 1, "Raum 2 ist da")
	check(is_equal_approx(scene.backdrop.front.modulate.a, 1.0), "Rollen des Hintergrunds wieder da")
	# Eingabe, während die Rollen noch auslaufen
	await load_level("w02_01")
	await play_room()
	await tap(scene.data.exit_cell)
	for i in 300:
		await process_frame
		if not scene._busy and not scene._transitioning and scene.room_index == 1:
			break
	check(scene.wipe.is_running(), "Rollen laufen noch, Eingaben zählen schon")
	var key: String = scene.state.key()
	for dx in [1, -1]:
		if scene.state.key() == key:
			await tap(scene.state.player + Vector2i(dx, 0))
			await idle()
	check(scene.state.key() != key, "Schritt während des Aufrollens wirkt")
	# Neustart mitten im Zurollen wird wie bisher nicht angenommen, der Wechsel
	# läuft zu Ende; im Aufrollen wirkt er, und nichts bleibt stehen.
	await load_level("w02_01")
	await play_room()
	await tap(scene.data.exit_cell)
	for i in 300:
		if scene._transitioning:
			break
		await process_frame
	for i in 8:
		await process_frame
	scene.restart_level()
	await idle()
	check(scene.room_index == 1, "Neustart im Zurollen stört den Wechsel nicht")
	check(scene.wipe.is_running(), "Rollen laufen noch")
	scene.restart_level()
	# Aufrollen dauert MEET_TIME + OPEN_TIME (0,4 s); 0,7 s Spielzeit reichen.
	await wait_time(0.7)
	check(not scene.wipe.is_running() and is_equal_approx(scene.backdrop.front.modulate.a, 1.0),
		"Neustart im Aufrollen: am Ende ist alles aufgeräumt")
	# Pause ist während des Zurollens antippbar
	await load_level("w02_01")
	await play_room()
	await tap(scene.data.exit_cell)
	for i in 300:
		if scene._transitioning:
			break
		await process_frame
	var fired := [false]
	scene.hud.menu_pressed.connect(func() -> void: fired[0] = true)
	for c in scene.hud.get_children():
		if c is Button and c.get("glyph") == "menu":
			var at: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
			await touch(at, true)
			await touch(at, false)
	check(fired[0] and scene._transitioning, "Pause-Knopf reagiert im Zurollen")
	gs.settings["reduce_motion"] = true
	await load_level("w02_01")
	await play_room()
	await tap(scene.data.exit_cell)
	var rolled := false
	for i in 120:
		await process_frame
		rolled = rolled or scene.wipe._rolls.visible
	check(not rolled and scene.room_index == 1, "Bewegung reduzieren: keine Rollen")
	print("== %d Fehler ==" % failures)
	quit(1 if failures else 0)

func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/rollen"))
	for reduced in [false, true]:
		gs.settings["reduce_motion"] = reduced
		await load_level("w02_01")
		await play_room()
		await tap(scene.data.exit_cell)
		for i in 300:
			if scene._transitioning:
				break
			await process_frame
		var marks: Array = [265] if reduced else [100, 200, 300, 400, 500, 600, 700]
		# Speichern dauert länger als ein Bild: so lange steht die Zeit.
		var run := 0.0
		for m: int in marks:
			while run < float(m) / 1000.0:
				await process_frame
				run += root.get_process_delta_time()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			Engine.time_scale = 0.0
			img.save_png("res://../build/rollen/%s%d.png" % ["reduziert_" if reduced else "", m])
			await process_frame
			await process_frame
			Engine.time_scale = 1.0
			print(m, " -> ", int(run * 1000.0))
		await create_timer(1.0).timeout
		if not reduced:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../build/rollen/ende.png")
