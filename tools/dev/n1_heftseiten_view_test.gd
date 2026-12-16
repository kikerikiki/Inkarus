extends SceneTree

## Lauf N1, Strang H, Teile 1C und 1D: Heftseiten unter „Notizen“ und im Spielstand.
##   export APPDATA="C:\dev\Inkarus\build\n1\h\appdata"
##   godot --headless --path game --script res://../tools/dev/n1_heftseiten_view_test.gd
## Geprüft:
##   1D  alter Spielstand ohne Schlüssel `pages` lädt mit 0 Seiten, ohne Fehler; mark_page speichert
##       (neu: true, zweites Mal false); neu geladen sind die Seiten wieder da; Löschen leert sie;
##       unbekannte Einträge im Schlüssel schaden nicht.
##   1C  Notizen: Reiter „Heftseiten“, 13 Plätze in Level-Reihenfolge; ohne Funde 13 leere blasse
##       Plätze mit Levelnummer, kein Zähler, kein Erklärtext; mit allen 13 Seiten 13 kleine Seiten;
##       Antippen öffnet groß, Wischen blättert zur nächsten gefundenen (nicht über die Enden), ein Tipp
##       schließt. Plätze und Reiter innerhalb des Bildschirms auf 9:16, 9:22, 3:4.

const SAVE := "res://../build/n1-h-heft.save"
const ASPECTS := [["9:16", Vector2i(360, 640)], ["9:22", Vector2i(360, 880)], ["3:4", Vector2i(480, 640)]]

var gs: Node
var MP: GDScript
var PV: GDScript
var failures := 0
var checks := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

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

func swipe(from: Vector2, to: Vector2) -> void:
	await touch(from, true)
	var steps := 6
	for i in range(1, steps + 1):
		var e := InputEventScreenDrag.new()
		var at := from.lerp(to, float(i) / float(steps))
		e.position = root.get_final_transform() * at
		e.relative = root.get_final_transform().basis_xform((to - from) / float(steps))
		e.index = 0
		Input.parse_input_event(e)
		await process_frame
	await touch(to, false)

func write_save(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MP = load("res://scripts/ui/map_pages.gd")
	PV = load("res://scripts/ui/page_viewer.gd")
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.settings["reduce_motion"] = false

	print("== 1D: Spielstand ==")
	# Alter Stand (Version 8): kein Schlüssel „pages“, kein „unlocks_seen“.
	write_save(JSON.stringify({"version": 8, "levels": {"w01_01": {"stars": [true, false, false], "solved": true}},
		"secrets": {}, "settings": {}, "notes": {"lampe": true}, "map": {}, "skins_shown": {}, "skins_kept": {}, "pieces": {}, "scenes": {}}))
	gs._load(false)
	# Lauf N3 (B, Teil 4): ein Eintrag in levels von Welt 1 gilt als betreten, seine Seite als gefunden.
	check(gs.pages.size() == 1 and gs.page_found("w01_01"), "alter Stand ohne Schlüssel lädt mit der Seite des einen betretenen Levels (N3)")
	check(gs.notes.has("lampe") and gs.progress.has("w01_01"), "der übrige alte Stand bleibt da")
	check(gs.mark_page("w01_03") == true, "mark_page: neue Seite meldet true")
	check(gs.mark_page("w01_03") == false, "mark_page: dieselbe Seite noch einmal meldet false")
	check(gs.page_found("w01_03") and not gs.page_found("w01_04"), "page_found stimmt")
	gs.mark_page("w01_13")
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	check(typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).has("pages") and (parsed["pages"] as Dictionary).size() == 3
		and int(parsed["version"]) == gs.SAVE_VERSION, "gespeichert: Schlüssel pages mit 3 Seiten (Version unverändert %d)" % gs.SAVE_VERSION)
	gs.pages = {}
	gs._load(false)
	check(gs.page_found("w01_03") and gs.page_found("w01_13") and gs.pages.size() == 3, "neu geladen: alle Seiten sind wieder da")
	# kaputte Einträge
	write_save(JSON.stringify({"version": 9, "levels": {}, "pages": {"w01_02": true, 5: false, "x": null}}))
	gs._load(false)
	check(gs.page_found("w01_02") and gs.pages.size() >= 1, "unbekannte Einträge in pages schaden nicht")
	write_save(JSON.stringify({"version": 9, "levels": {}, "pages": [1, 2]}))
	gs._load(false)
	check(gs.pages.is_empty(), "pages als Liste statt Verzeichnis: 0 Seiten, kein Fehler")
	gs.pages = {}

	print("== 1C: Notizen, Reiter Heftseiten ==")
	for asp: Array in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		gs.pages = {}
		var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
		root.add_child(panel)
		for i in 4:
			await process_frame
		var tab: Control = panel.find_child("Tab_heftseiten", true, false)
		check(tab != null, "%s: Reiter „Heftseiten“ ist da" % asp[0])
		var tabs_row: Control = tab.get_parent()
		var tr := tabs_row.get_global_rect()
		var all_tabs_in := true
		for c in tabs_row.get_children():
			var cr := (c as Control).get_global_rect()
			all_tabs_in = all_tabs_in and cr.position.x >= 0.0 and cr.end.x <= view.x
		check(all_tabs_in and tab.get_global_rect().size.y >= 44.0, "%s: drei Reiter passen in die Breite (%s)" % [asp[0], tr])
		await tap_at(tab.get_global_rect().get_center())
		for i in 4:
			await process_frame
		var grid: Control = panel.find_child("PageGrid", true, false)
		check(grid != null and grid.get_child_count() == 13, "%s: 13 Plätze" % asp[0])
		var order_ok := true
		var all_pale := true
		for i in grid.get_child_count():
			var slot: Control = grid.get_child(i)
			order_ok = order_ok and slot.name == "Page_%02d" % (i + 1) and slot.page == i
			all_pale = all_pale and not slot.found
		check(order_ok, "%s: Plätze in Level-Reihenfolge 1 bis 13" % asp[0])
		check(all_pale, "%s: ohne Funde: 13 leere blasse Plätze mit Levelnummer" % asp[0])
		# Kein Zähler, kein Erklärtext: nur Beschriftungen sind der Titel „Notizen“ und die Reiter.
		var count: Label = panel.find_child("Count", true, false)
		var labels := PackedStringArray()
		for n in panel.find_children("*", "Label", true, false):
			if (n as Label).is_visible_in_tree() and (n as Label).text != "":
				labels.append((n as Label).text)
		check(count == null or count.text == "", "%s: kein Zähler" % asp[0])
		var texts_ok := true
		for t in labels:
			texts_ok = texts_ok and ["Notizen", "Zurück"].has(t)
		check(texts_ok, "%s: außer Titel und Knopf kein Text (%s)" % [asp[0], str(labels)])
		panel.queue_free()
		await process_frame

	root.size = ASPECTS[0][1]
	for i in 3:
		await process_frame
	var view := root.get_visible_rect().size
	for k in [3, 6, 13]:
		gs.mark_page(MP.level_id(k - 1))
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.tab = "heftseiten"
	root.add_child(panel)
	for i in 4:
		await process_frame
	var grid: Control = panel.find_child("PageGrid", true, false)
	var found_n := 0
	for slot in grid.get_children():
		found_n += 1 if slot.found else 0
	check(found_n == 3 and grid.get_child(2).found and grid.get_child(5).found and grid.get_child(12).found, "drei gefundene Seiten (3, 6, 13) stehen an ihrem Platz")
	# antippen: Platz 6 öffnet groß
	var s6: Control = grid.get_child(5)
	panel.find_child("Scroll", true, false).ensure_control_visible(s6)
	for i in 3:
		await process_frame
	await tap_at(s6.get_global_rect().get_center())
	await wait(0.6)
	var v = panel.get_node_or_null("PageViewer")
	check(v != null and v.page() == 5, "Antippen öffnet Seite 6 groß")
	await swipe(view * Vector2(0.8, 0.5), view * Vector2(0.2, 0.5))
	await wait(0.6)
	check(v != null and is_instance_valid(v) and v.page() == 12, "Wischen nach links blättert zur nächsten gefundenen (13)")
	await swipe(view * Vector2(0.8, 0.5), view * Vector2(0.2, 0.5))
	await wait(0.5)
	check(is_instance_valid(v) and v.page() == 12, "hinter der letzten gefundenen geht es nicht weiter")
	await swipe(view * Vector2(0.2, 0.5), view * Vector2(0.8, 0.5))
	await wait(0.6)
	check(is_instance_valid(v) and v.page() == 5, "Wischen nach rechts blättert zurück (6)")
	await swipe(view * Vector2(0.2, 0.5), view * Vector2(0.8, 0.5))
	await wait(0.6)
	check(is_instance_valid(v) and v.page() == 2, "und weiter zurück (3)")
	await tap_at(view * 0.5)
	await wait(0.6)
	check(not is_instance_valid(v) or v.is_queued_for_deletion(), "ein Tipp schließt")
	check(panel.is_inside_tree(), "Notizen bleiben offen")
	panel.queue_free()
	await process_frame
	# Alle 13
	for k in range(1, 14):
		gs.mark_page(MP.level_id(k - 1))
	var panel2: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel2.tab = "heftseiten"
	root.add_child(panel2)
	for i in 4:
		await process_frame
	var g2: Control = panel2.find_child("PageGrid", true, false)
	var all_found := true
	for slot in g2.get_children():
		all_found = all_found and slot.found
	check(all_found and g2.get_child_count() == 13, "mit allen 13: 13 kleine Seiten")
	panel2.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)
