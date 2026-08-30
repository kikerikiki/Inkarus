extends SceneTree

## UI-Flow-Test: Titel -> Level-Auswahl -> Level starten -> Tap ausführen.
## Screenshots nach tools/dev/flow_*.png. Exit 0 nur wenn alles lädt.
##   godot --path game --script res://../tools/dev/flow_test.gd

var failures := 0

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	for i in 20:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://../tools/dev/flow_%s.png" % name)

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
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await _snap("title")
	_check(_scene_is("title_screen.gd"), "Titelbildschirm lädt")

	change_scene_to_file("res://scenes/ui/world_select.tscn")
	await _snap("worlds")
	_check(_scene_is("world_select.gd"), "Weltauswahl lädt")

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

	# Referenzlösung w1_01: hinlaufen (Radius!), werfen, hochsteigen
	var scene: Node = current_scene
	scene._on_tap(scene.grid.cell_center(Vector2i(6, 12)))
	for i in 400:
		await process_frame
		if not scene._busy:
			break
	scene._on_tap(scene.grid.cell_center(Vector2i(7, 11)))
	for i in 200:
		await process_frame
		if not scene._busy:
			break
	scene._on_tap(scene.grid.cell_center(Vector2i(8, 10)))
	for i in 400:
		await process_frame
		if not scene._busy:
			break
	for i in 30:
		await process_frame
	_check(scene.state.won, "w1_01 per Taps gelöst")
	_check(scene.win_overlay != null, "Sterne-Overlay sichtbar")
	await _snap("win")

	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await _snap("settings")
	_check(_scene_is("settings_menu.gd"), "Einstellungen laden")

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
