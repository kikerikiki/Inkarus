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
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var world_count: int = catalog.worlds().size()
	_check(world_count >= 1 and cards.get_child_count() == world_count,
		"Eine Karte pro Welt (%d)" % world_count)
	var last: Control = cards.get_child(cards.get_child_count() - 1)
	scroll.ensure_control_visible(last)
	await process_frame
	_check(scroll.get_global_rect().encloses(last.get_global_rect()), "Letzte Welt vollständig sichtbar")

	change_scene_to_file("res://scenes/ui/level_select.tscn")
	await _snap("select")
	_check(_scene_is("level_select.gd"), "Level-Auswahl lädt")
	var tiles: int = current_scene.get("grid").get_child_count()
	var level_count: int = catalog.ids_for_world(1).size()
	_check(level_count >= 11 and tiles == level_count,
		"Eine Kachel pro Level von Welt 1 (%d, ist %d)" % [level_count, tiles])

	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("next_level_path", "res://levels/w01_01.level")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await _snap("level")
	_check(_scene_is("puzzle_level.gd"), "Level lädt aus Auswahlpfad")
	_check(current_scene.manifest.id == "w01_01", "w01_01 geladen")

	# Das erste Level löst sich durch je einen Tap auf den Ausgang jedes Raums.
	var scene: Node = current_scene
	_check(scene.rooms.size() == 3, "Level hat 3 Räume")
	for room in 3:
		scene._on_tap(scene.grid.cell_center(scene.data.exit_cell))
		for i in 600:
			await process_frame
			if not scene._busy and not scene._transitioning:
				break
	for i in 30:
		await process_frame
	_check(scene.level_done, "w01_01 per Taps gelöst")
	_check(scene.win_overlay != null, "Level-Ende sichtbar")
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

	cls.set("next_level_path", "res://levels/w01_02.level")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await _snap("echo")
	scene = current_scene
	await _throw(scene, Vector2i(4, 5))
	await create_timer(0.04).timeout
	scene.restart_level()
	await create_timer(0.5).timeout
	_check(scene.state.spent == 0 and scene.state.statues.is_empty(), "Neustart bricht Wurf ab und stellt Tinte wieder her")
	_check(scene._effects.get_child_count() == 0, "Keine Wurfreste nach Neustart")
	await _throw(scene, Vector2i(2, 5))
	await create_timer(0.5).timeout
	_check(scene.state.peak == 1 and scene.state.statues.has(Vector2i(2, 5)), "Wurf nach Neustart setzt das Echo")
	scene._on_tap(scene.grid.cell_center(scene.data.exit_cell))
	await create_timer(1.6).timeout
	_check(scene.room_index == 1 and scene.run_thrifty, "Echo-Raum nach Neustart per Taps gelöst, nächster Raum erreicht")

	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await _snap("settings")
	_check(_scene_is("settings_menu.gd"), "Einstellungen laden")

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
