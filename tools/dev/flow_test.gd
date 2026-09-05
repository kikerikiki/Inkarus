extends SceneTree

## UI-Flow-Test: Titel -> Level-Auswahl -> Level starten -> Tap ausführen.
## Screenshots nach build/flow_*.png. Exit 0 nur wenn alles lädt.
## Touch-Hit-Testing bei 16:9/20:9/21:9: zusätzlich touch_aspect_test.gd ausführen.
##   godot --path game --script res://../tools/dev/flow_test.gd

var failures := 0

func _throw(scene: Node, target: Vector2i) -> void:
	var start: Vector2 = scene.grid.cell_center(scene.state.player)
	var end: Vector2 = scene.grid.cell_center(target)
	var down := InputEventScreenTouch.new()
	down.position = root.get_final_transform() * start
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var move := InputEventScreenDrag.new()
	move.position = root.get_final_transform() * end
	Input.parse_input_event(move)
	await process_frame
	var up := InputEventScreenTouch.new()
	up.position = root.get_final_transform() * end
	Input.parse_input_event(up)

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	for i in 20:
		await process_frame
	if DisplayServer.get_name() != "headless":
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("res://../build/flow_%s.png" % name)

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)

func _scene_is(script_file: String) -> bool:
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/flow-progress.save"
	root.get_node("GameState").progress = {}
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await _snap("title")
	_check(_scene_is("title_screen.gd"), "Titelbildschirm lädt")

	change_scene_to_file("res://scenes/ui/world_select.tscn")
	await _snap("worlds")
	_check(_scene_is("world_select.gd"), "Weltauswahl lädt")
	var scroll: ScrollContainer = current_scene.get_node("WorldScroll")
	var cards: VBoxContainer = scroll.get_node("WorldCards")
	_check(cards.get_child_count() == 5, "Alle fünf Welten vorhanden")
	scroll.ensure_control_visible(cards.get_child(4))
	await process_frame
	_check(scroll.scroll_vertical > 0, "Welt 5 lässt sich in den sichtbaren Bereich scrollen")
	_check(scroll.get_global_rect().encloses(cards.get_child(4).get_global_rect()), "Letzte Welt vollständig sichtbar")

	change_scene_to_file("res://scenes/ui/level_select.tscn")
	await _snap("select")
	_check(_scene_is("level_select.gd"), "Level-Auswahl lädt")
	var tiles: int = current_scene.get("grid").get_child_count()
	_check(tiles == 20, "20 Kacheln für Welt 1 (ist %d)" % tiles)

	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("next_level_path", "res://levels/w1_01.txt")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await _snap("level")
	_check(_scene_is("puzzle_level.gd"), "Level lädt aus Auswahlpfad")
	_check(current_scene.data.id == "w1_01", "w1_01 geladen")

	# Aktueller Einstieg: Treppe durch einen Tap auf den Ausgang lösen.
	var scene: Node = current_scene
	scene._on_tap(scene.grid.cell_center(scene.data.exit_cell))
	for i in 400:
		await process_frame
		if not scene._busy:
			break
	for i in 30:
		await process_frame
	_check(scene.state.won, "w1_01 per Taps gelöst")
	_check(scene.win_overlay != null, "Sterne-Overlay sichtbar")
	await _snap("win")

	# Restart während eines langen Laufwegs darf keinen alten Zug fortsetzen.
	scene.restart_level()
	scene._on_tap(scene.grid.cell_center(scene.data.exit_cell))
	await create_timer(0.04).timeout
	scene.restart_level()
	await create_timer(0.8).timeout
	_check(scene.state.player == scene.data.spawn and not scene.state.won, "Neustart bricht Laufweg ab")
	_check(scene.player_node.position == scene.grid.cell_center(scene.data.spawn), "Keine alte Animation verschiebt den Spieler")
	_check(not scene._busy and scene.win_overlay == null, "Neustart bleibt eingabebereit ohne altes Siegfenster")

	cls.set("next_level_path", "res://levels/w1_03.txt")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await _snap("echo")
	scene = current_scene
	await _throw(scene, Vector2i(2, 3))
	await create_timer(0.04).timeout
	scene.restart_level()
	await create_timer(0.5).timeout
	_check(scene.state.spent == 0 and scene.state.statues.is_empty(), "Neustart bricht Wurf ab und stellt Tinte wieder her")
	_check(scene._effects.get_child_count() == 0, "Keine Wurfreste nach Neustart")
	await _throw(scene, Vector2i(2, 3))
	await create_timer(0.5).timeout
	scene._on_tap(scene.grid.cell_center(scene.data.exit_cell))
	await create_timer(0.8).timeout
	_check(scene.state.won and scene.state.peak == 1, "Aktuelles Echo-Level nach Neustart per Taps lösbar")

	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await _snap("settings")
	_check(_scene_is("settings_menu.gd"), "Einstellungen laden")

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
