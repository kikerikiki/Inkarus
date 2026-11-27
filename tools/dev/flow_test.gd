extends SceneTree

## Der Weg durchs Spiel über echte Touch-Ereignisse, bei 16:9, 20:9 und 21:9:
## Titel -> Weltkarte -> Levelkarte -> Inky läuft zum Level -> Erklärkarte
## erscheint, verschwindet, lässt sich wieder aufrufen -> Level-Ende ->
## Rückkehr zur Karte mit Sternen -> Farbe wechseln -> Notizen -> Einstellungen.
## Dazu: Buttons halten Abstand zu den Displayrändern, Neustart bricht
## laufende Aktionen ab.
##   godot --headless --path game --script res://../tools/dev/flow_test.gd
## Mit Fenster entstehen die Screenshots unter docs/screenshots/.

const SHOTS := "res://../docs/screenshots/%s.png"

var failures := 0
var gs: Node
var shots := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		failures += 1
		print("  FAIL ", message)

func is_scene(script_file: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap_at(at: Vector2) -> void:
	await touch(at, true)
	await touch(at, false)

## Tippt auf ein Control und prüft dabei, dass es die Randzonen frei lässt.
func press(control: Control, label: String) -> void:
	if control == null:
		check(false, label + ": Control fehlt")
		return
	await process_frame
	await process_frame
	var rect := control.get_global_rect()
	var view := root.get_visible_rect().size
	check(rect.position.y >= 48.0 and rect.end.y <= view.y - 48.0,
		"%s hält Abstand zu den Displayrändern (%s in %s)" % [label, rect, view])
	await tap_at(control.get_global_transform_with_canvas() * (control.size * 0.5))

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func button(text: String) -> Button:
	for b: Button in current_scene.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null

func snap(label: String) -> void:
	if not shots:
		return
	await wait(0.3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(SHOTS % label)

## Tippt auf einen Level-Knoten der Karte (Kartenkoordinaten -> Bildschirm).
func tap_node(id: String) -> void:
	var map: Node = current_scene
	map._center_on(id, false)
	await process_frame
	await tap_at(map.canvas.get_global_transform_with_canvas() * map.canvas.points[id])

func level_idle(scene: Node) -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return
	check(false, "Level kommt zur Ruhe")

func _run() -> void:
	await process_frame
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/flow-progress.save"
	for height in [640, 800, 840]:
		root.size = Vector2i(360, height)
		shots = height == 800 and DisplayServer.get_name() != "headless"
		print("== Höhe %d ==" % height)
		await _pass()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _pass() -> void:
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["skin"] = "schwarz"
	await process_frame

	# --- Titel
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.2)
	check(is_scene("title_screen.gd"), "Titel lädt")
	await snap("title")
	await press(button("Spielen"), "Spielen")
	await wait(0.6)
	check(is_scene("story_sequence.gd") and current_scene.sequence == "intro",
		"Beim ersten Start kommt die Bildfolge intro")
	for i in 4:
		await tap_at(Vector2(360, 400))
		await wait(0.7)
	await wait(0.8)
	check(is_scene("world_map.gd"), "Spielen öffnet die Karte")

	# --- Levelkarte
	var map: Node = current_scene
	check(not map.overview and map.canvas != null, "Die Karte zeigt die Levelkarte von Welt 1")
	check(map.canvas.ids.size() == 12, "12 Knoten auf dem Hauptpfad (ist %d)" % map.canvas.ids.size())
	check(not map.canvas.bonus_visible(), "Bonus-Abzweig ist ohne geheimen Ausgang nicht da")
	check(map.current_id == "w01_01" and map.start_panel.visible, "Inky steht auf Level 1, Start ist sichtbar")
	check(map.canvas.custom_minimum_size.y > root.get_visible_rect().size.y, "Die Karte ist höher als der Bildschirm und scrollt")
	await snap("map_level")

	# --- Weltkarte
	await press(map.worlds_button, "Welten")
	await wait(0.2)
	check(map.overview and map.world_canvas != null, "Welten öffnet die Weltkarte")
	await snap("map_worlds")
	var wc: Control = map.world_canvas
	await tap_at(wc.get_global_transform_with_canvas() * wc.center_of(2))
	check(map.overview and map.hint.text != "", "Gesperrte Welt nennt ihre Bedingung: " + map.hint.text)
	await tap_at(wc.get_global_transform_with_canvas() * wc.center_of(1))
	await wait(0.5)
	check(not map.overview and map.canvas != null, "Tipp auf Welt 1 fährt in ihre Levelkarte")

	# --- gesperrtes Level
	await tap_node("w01_03")
	check(map.current_id == "w01_01" and map.hint.text != "", "Gesperrtes Level bleibt zu und sagt warum")

	# --- Level 1 starten: zweiter Tap auf denselben Knoten
	await tap_node("w01_01")
	await wait(0.6)
	check(is_scene("puzzle_level.gd"), "Zweiter Tap auf den Knoten startet das Level")
	var level: Node = current_scene
	check(level.manifest.id == "w01_01" and level.rooms.size() == 3, "Level 1 mit 3 Räumen geladen")

	# --- Erklärkarte
	await wait(0.4)
	check(level.hud.notes_visible(), "Erklärkarte erscheint beim ersten Betreten")
	check(gs.note_seen("laufen"), "Gesehene Karte ist gemerkt")
	check(level.hud.help_button.visible, "Fragezeichen-Knopf ist da")
	await snap("note_card")
	await tap_at(level.grid.cell_center(level.data.exit_cell))
	await wait(0.4)
	check(not level.hud.notes_visible(), "Karte verschwindet mit der ersten Aktion")
	await level_idle(level)
	check(level.room_index == 1, "Raum 1 geschafft")
	check(level.hud.notes_visible(), "Raum 2 zeigt seine eigene Karte")
	await tap_at(level.grid.cell_center(level.data.exit_cell))
	await level_idle(level)
	check(level.room_index == 2, "Raum 2 geschafft")
	# Karte wegtippen und über das Fragezeichen zurückholen, ohne Spielzug
	await press(level.hud.help_button, "Fragezeichen")
	await wait(0.3)
	check(not level.hud.notes_visible(), "Fragezeichen blendet die Karte aus")
	await press(level.hud.help_button, "Fragezeichen")
	await wait(0.3)
	check(level.hud.notes_visible() and level.state.player == level.data.spawn,
		"Fragezeichen holt die Karte zurück, ohne zu spielen")

	# --- Pausemenü und Notizen
	var menu: Button = null
	for b: Button in level.find_children("*", "Button", true, false):
		if b.get("glyph") == "menu":
			menu = b
	await press(menu, "Menü")
	check(level.hud.pause_open(), "Menü öffnet die Pause")
	await press(button("Notizen"), "Notizen (Pause)")
	await wait(0.2)
	var panel: Control = null
	for n in level.hud.get_children():
		var ns: Script = n.get_script()
		if ns != null and ns.resource_path.ends_with("notes_panel.gd"):
			panel = n
	check(panel != null and panel.get_node("Scroll/Cards").get_child_count() >= 3,
		"Notizen sammeln die gesehenen Karten")
	await snap("notes")
	if panel != null:
		await press(button("Zurück"), "Notizen zurück")
		await wait(0.2)
	await press(button("Weiter"), "Pause weiter")
	check(not level.hud.pause_open() and level.room_index == 2, "Weiter schließt die Pause, der Raum steht noch")

	# --- Neustart bricht einen laufenden Laufweg ab
	await tap_at(level.grid.cell_center(level.data.exit_cell))
	await wait(0.04)
	level.restart_level()
	await wait(0.6)
	check(level.state.player == level.data.spawn and not level._busy and not level.level_done,
		"Neustart bricht den Laufweg ab")

	# --- Level-Ende und Rückkehr zur Karte
	await tap_at(level.grid.cell_center(level.data.exit_cell))
	await level_idle(level)
	await wait(0.8)
	check(level.level_done and level.win_overlay != null, "Level geschafft: Level-Ende sichtbar")
	check(gs.star_flags("w01_01") == [true, true, false], "Sterne gespeichert: geschafft und sparsam")
	await snap("level_end")
	await press(button("Weiter"), "Level-Ende weiter")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Weiter führt zurück auf die Karte")
	map = current_scene
	await wait(2.4)
	check(map.current_id == "w01_02", "Inky geht von selbst zum nächsten Level")
	check(map.canvas.star_override.is_empty() and map.star_label.text.begins_with("2 "),
		"Die neuen Sterne sind angekommen: " + map.star_label.text)
	await snap("map_after_level")

	# --- Inky läuft wirklich, ein zweiter Tap überspringt
	await tap_node("w01_01")
	await process_frame
	check(map.is_walking(), "Tipp auf ein anderes Level: Inky läuft")
	var mid: Vector2 = map.inky.position
	await wait(0.6)
	check(map.current_id == "w01_01" and not map.is_walking() and map.inky.position != mid,
		"Inky ist angekommen")
	await tap_node("w01_02")
	await process_frame
	await tap_at(map.canvas.get_global_transform_with_canvas() * map.canvas.points["w01_02"])
	check(map.current_id == "w01_02" and not map.is_walking(), "Ein zweiter Tap überspringt die Bewegung")
	check(is_scene("world_map.gd"), "Überspringen startet das Level nicht")

	# --- Farben
	await press(button("Farben"), "Farben")
	await wait(0.5)
	check(is_scene("skin_select.gd"), "Farben öffnet die Auswahl")
	var grid: Control = current_scene.grid
	check(grid.get_child_count() >= 6, "Mindestens 6 Farben")
	await tap_at(grid.get_child(1).get_global_transform_with_canvas() * (grid.get_child(1).size * 0.5))
	check(gs.setting("skin") == "schwarz" and current_scene.info.text.contains("Noch"),
		"Gesperrte Farbe nennt die Schwelle: " + current_scene.info.text)
	# genug Sterne für die zweite Farbe
	for i in 6:
		gs.progress["x%d" % i] = {"done": true, "thrifty": true, "drop": false}
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await wait(0.2)
	grid = current_scene.grid
	await tap_at(grid.get_child(1).get_global_transform_with_canvas() * (grid.get_child(1).size * 0.5))
	check(gs.setting("skin") == "nachtblau", "Freigeschaltete Farbe lässt sich wählen")
	await snap("skins")
	await press(button("Zurück"), "Farben zurück")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Zurück führt auf die Karte")
	map = current_scene
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	check(map.inky.material == skins.material_for("nachtblau"), "Inky trägt die Farbe auf der Karte")

	# --- Notizen und Einstellungen von der Karte
	await press(button("Notizen"), "Notizen (Karte)")
	await wait(0.2)
	check(button("Zurück") != null, "Notizen öffnen von der Karte")
	await press(button("Zurück"), "Notizen zurück")
	await wait(0.2)
	await press(button("Einstellungen"), "Einstellungen")
	await wait(0.5)
	check(is_scene("settings_menu.gd"), "Einstellungen öffnen von der Karte")
	await press(button("Zurück"), "Einstellungen zurück")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Einstellungen führen zurück auf die Karte")

	# --- Die Farbe geht mit ins Level
	map = current_scene
	await press(map.start_button, "Start")
	await wait(0.6)
	check(is_scene("puzzle_level.gd") and current_scene.manifest.id == "w01_02", "Start öffnet Level 2")
	check(current_scene.player_sprite.material == skins.material_for("nachtblau"),
		"Inky trägt die Farbe im Level")
	await snap("level_skin")
	gs.settings["skin"] = "schwarz"

	# --- Abschlussmoment und Weltwechsel
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var map_script: GDScript = load("res://scripts/ui/world_map.gd")
	var boss: String = catalog.boss_of(1)
	for id: String in catalog.path_ids(1):
		if id != boss:
			gs.complete_level(id, false, false)
	var before: Array = gs.star_flags(boss)
	gs.complete_level(boss, false, false)
	map_script.pending_result = {"id": boss, "before": before}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(3.2)
	map = current_scene
	var done: Node = map.get_node_or_null("WorldDone")
	check(done != null and done.sequence == "welt1", "Nach dem Abschlusslevel startet die Bildfolge welt1")
	await wait(0.6)
	if done != null:
		check(done.is_placeholder(), "Fehlt das Bild, steht ein Platzhalter mit Beschreibung da")
		await snap("story_sequence")
		await press(done.find_child("Skip", true, false), "Bildfolge überspringen")
		await wait(0.6)
		check(map.overview, "Der Abschlussmoment führt auf die Weltkarte")
		var wc2: Control = map.world_canvas
		await tap_at(wc2.get_global_transform_with_canvas() * wc2.center_of(2))
		await wait(1.6)
		if map.overview:
			await tap_at(wc2.get_global_transform_with_canvas() * wc2.center_of(2))
			await wait(1.0)
		check(not map.overview and map.world == 2, "Welt 2 ist offen und lässt sich betreten")
		check(map.current_id == "w02_01", "Inky steht auf dem ersten Level von Welt 2")
		await snap("map_world2")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	check(current_scene.get_node_or_null("WorldDone") == null, "Der Abschlussmoment erscheint nur einmal")
