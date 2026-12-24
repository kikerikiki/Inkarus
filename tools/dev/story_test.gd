extends SceneTree

## Geschichte (Runde 5, seit Lauf T6 B6 nur die Plätze, T7 mit Videos): Fetzen und Bildfolgen.
##   - jedes Level, das es gibt, hat genau einen Tropfen
##   - jede Welt hat 6 Fetzen, am Ende der Level 1, 3, 5, 7, 9 und 12, in
##     dieser Reihenfolge (Kennung welt.nummer), zusammen 30; jeder hat Text,
##     bis Kiki schreibt den Platzhalter „[Fetzen 2.3]“
##   - die alten Texte stehen unverändert in story.json (`scraps`, `sequences`)
##   - ein gefundener Fetzen steht im Reiter „Geschichte“ an seiner Stelle,
##     ein fehlender ist eine Lücke
##   - die sechs Bildfolgen haben die Bildzahl aus story.json (`bildfolgen`),
##     zeigen ohne Bild ein leeres Blatt mit Nummer, starten zum richtigen
##     Zeitpunkt, sind überspringbar und danach im Reiter wieder abspielbar
##   godot --headless --path game --script res://../tools/dev/story_test.gd

## Stand der Regie (Auftrag T6, B6): Bilder je Folge.
const FRAMES := {"intro": 4, "welt1": 3, "welt2": 3, "welt3": 3, "welt4": 3, "finale": 4}
## Level mit Fetzen.
const SCRAP_LEVELS := [1, 3, 5, 7, 9, 12]
## Fertige Welten (alle fünf haben ihre Plätze).
const FULL_WORLDS := [1, 2, 3, 4, 5]

var failures := 0
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		failures += 1
		print("  FAIL ", message)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func tap(control: Control) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * (control.get_global_transform_with_canvas() * (control.size * 0.5))
	e.index = 0
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await process_frame
	await process_frame

func button(text: String) -> Button:
	for b: Button in current_scene.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null

func _run() -> void:
	await process_frame
	create_timer(200).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/story-progress.save"
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	root.size = Vector2i(360, 800)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var story: GDScript = load("res://scripts/universally/story.gd")
	var manifest_cls: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var data_cls: GDScript = load("res://scripts/puzzle/puzzle_level_data.gd")
	var map_script: GDScript = load("res://scripts/ui/world_map.gd")

	print("== Fetzen ==")
	var total := 0          # Level mit Fetzen
	var levels := 0         # alle Level
	var scraps_of := {}     # Welt -> Zahl der Fetzen
	check(story.scrap_levels() == SCRAP_LEVELS, "Fetzen liegen am Ende der Level %s" % [SCRAP_LEVELS])
	for w in range(1, catalog.WORLD_COUNT + 1):
		var ids_w: PackedStringArray = catalog.ids_for_world(w)
		var with_text := 0
		var bad := 0
		for id: String in ids_w:
			levels += 1
			var m = manifest_cls.load_from_file(catalog.path_for(id))
			var drops := 0
			for rid: String in m.room_ids:
				var d = data_cls.load_from_file("res://levels/rooms/%s.txt" % rid)
				if d.drop_cell.x >= 0:
					drops += 1
			if drops != 1:
				check(false, "%s hat %d Tropfen statt genau einem" % [id, drops])
			var n: int = catalog.number_of(id)
			var k: int = SCRAP_LEVELS.find(n) + 1
			if story.has_scrap(id):
				with_text += 1
				total += 1
				var text: String = story.scrap_text(id)
				if k == 0 or story.scrap_number(id) != k or story.scrap_id(id) != "%d.%d" % [w, k]:
					bad += 1
				elif story.is_placeholder(text) and text != "[Fetzen %d.%d]" % [w, k]:
					bad += 1
			elif k > 0:
				bad += 1
		scraps_of[w] = with_text
		check(with_text == 6 and bad == 0, "Welt %d: 6 Fetzen an Level 1, 3, 5, 7, 9, 12, Kennung %d.1 bis %d.6 (%d, %d falsch)"
			% [w, w, w, with_text, bad])
	check(total == 30 and story.total_count() == 30, "%d Level, 30 Fetzen; der Zähler nennt %d" % [levels, story.total_count()])
	check(story.scrap_text("w02_05") == "Das ist nicht fair. Es war nie fair..." and not story.is_placeholder(story.scrap_text("w02_05")),
		"Welt 2, Level 5 zeigt Kikis dritten Text, keinen Platzhalter (Lauf T7, A2)")
	# Die alte Geschichte steht unverändert in der Datei.
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	check((raw["scraps"]["1"] as Array).size() == 13 and (raw["sequences"]["intro"]["frames"] as Array).size() == 4,
		"Die alten Fetzen und Folgen stehen noch in story.json")
	for name: String in FRAMES:
		check(story.frame_count(name) == int(FRAMES[name])
			and int(raw["bildfolgen"][name]["bilder"]) == int(FRAMES[name]),
			"%s: %d Bilder, die Zahl steht in story.json" % [name, FRAMES[name]])

	print("== Reiter Geschichte ==")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	await tap(button("Notizen"))
	await wait(0.2)
	var panel: Node = current_scene.find_child("Tab_geschichte", true, false).get_parent().get_parent()
	await tap(current_scene.find_child("Tab_geschichte", true, false))
	await wait(0.2)
	check(panel.tab == "geschichte", "Der Reiter „Geschichte“ öffnet")
	check(panel.find_child("Gap_w01_01", true, false) != null
		and panel.find_child("Scrap_w01_01", true, false) == null, "Ohne Fund steht eine Lücke mit Levelnummer da")
	panel.queue_free()
	await process_frame
	# jeden Fetzen einzeln finden und seine Stelle prüfen
	var wrong := 0
	for w in range(1, catalog.WORLD_COUNT + 1):
		for id: String in catalog.ids_for_world(w):
			gs.complete_level(id, false, true)
	var panel_cls: GDScript = load("res://scripts/ui/notes_panel.gd")
	var p2: Control = panel_cls.new()
	p2.tab = "geschichte"
	current_scene.add_child(p2)
	await wait(0.2)
	for w in range(1, catalog.WORLD_COUNT + 1):
		var page: Node = p2.find_child("Page%d" % w, true, false)
		var ids: Array = story.levels_in_text_order(w)
		if int(scraps_of[w]) == 0:
			# eine Welt ohne Fetzen hat keine Seite
			if page != null:
				wrong += 1
			continue
		if page == null:
			wrong += 1
			continue
		var labels: Array = []
		for child in page.get_child(0).get_children():
			if str(child.name).begins_with("Scrap_"):
				labels.append(child)
		if labels.size() != int(scraps_of[w]) or ids.size() != labels.size():
			wrong += 1
			continue
		for k in labels.size():
			var want: String = story.scrap_text(ids[k])
			if labels[k].text != want or str(labels[k].name) != "Scrap_" + str(ids[k]):
				wrong += 1
	check(wrong == 0, "Alle %d Fetzen stehen im Reiter an der richtigen Stelle" % total)
	check(p2._count.text.begins_with("%d von %d" % [total, total]), "Der Zähler nennt %d von %d" % [total, total])
	p2.queue_free()

	print("== Bildfolgen ==")
	gs.progress = {}
	gs.notes = {}
	# Das Titelvideo ist hier nicht Thema (titel_view_test prüft es): Schleife sofort.
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", true)
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.3)
	current_scene.tap()   # Titel (Lauf N1): Antippen irgendwo = Spielen
	await wait(0.8)
	var seq: Node = current_scene
	check(seq.get_script().resource_path.ends_with("story_sequence.gd") and seq.sequence == "intro",
		"intro startet vor dem ersten Level")
	check(story.frames("intro").size() == 4, "intro hat 4 Bilder")
	check(seq.current_slot() != null and not seq.is_placeholder(), "Mit Video und Standbild: kein leeres Blatt")
	await tap(seq.find_child("Skip", true, false))
	await wait(1.0)
	check(current_scene.get_script().resource_path.ends_with("world_map.gd") and story.seen("intro"),
		"Überspringen führt auf die Karte und merkt sich die Folge")
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.3)
	current_scene.tap()   # Titel (Lauf N1): Antippen irgendwo = Spielen
	await wait(0.8)
	check(current_scene.get_script().resource_path.ends_with("world_map.gd"), "intro kommt kein zweites Mal von selbst")
	# Nach dem Abschlusslevel von Welt N kommt `weltN`, nach dem der LETZTEN
	# Welt `finale`. Eine Welt im Bau ohne Abschlusslevel spielt nichts.
	var expected := {1: "welt1", 2: "welt2", 3: "welt3", 4: "welt4", catalog.WORLD_COUNT: "finale"}
	var played: Array = ["intro"]
	check(story.sequence_after("w01_12") == "welt1" and story.sequence_after("w02_12") == "welt2"
		and story.sequence_after("w03_12") == "welt3"
		and story.sequence_after("w01_05") == "" and story.sequence_after("w02_13") == ""
		and story.sequence_after("w03_13") == "",
		"welt1 bis welt3 gehören zu den Abschlussleveln von Welt 1 bis 3, sonst kommt nichts")
	var last_boss: String = catalog.boss_of(catalog.WORLD_COUNT)
	check(not catalog.is_finale("w02_12") and not catalog.is_finale("w01_12") and not catalog.is_finale("w03_12")
		and (last_boss == "" or (catalog.is_finale(last_boss) and story.sequence_after(last_boss) == "finale")),
		"Das Finale ist das Abschlusslevel der letzten Welt (%d), nicht das von Welt 1 bis 3" % catalog.WORLD_COUNT)
	for w in range(1, catalog.WORLD_COUNT + 1):
		for id: String in catalog.path_ids(w):
			if id != catalog.boss_of(w):
				gs.complete_level(id, false, false)
		var boss: String = catalog.boss_of(w)
		if boss == "":
			check(not FULL_WORLDS.has(w), "Welt %d hat (noch) kein Abschlusslevel: keine Bildfolge" % w)
			continue
		if not expected.has(w):
			check(story.sequence_after(boss) == "", "Welt %d: ihre Bildfolge gibt es noch nicht, es kommt nichts" % w)
			gs.complete_level(boss, false, false)
			continue
		played.append(expected[w])
		var before: Array = gs.star_flags(boss)
		gs.complete_level(boss, false, false)
		map_script.pending_result = {"id": boss, "before": before}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(3.4)
		var done: Node = current_scene.get_node_or_null("WorldDone")
		# seit N14 A5 zieht die Levelauswahl von Welt 5 erst Weg und Siegel, dann kommt die Bildfolge
		for _n14 in range(30):
			if done != null:
				break
			await wait(0.2)
			done = current_scene.get_node_or_null("WorldDone")
		if w == catalog.WORLD_COUNT:
			await wait(1.0)
		check(done != null and done.sequence == expected[w],
			"Nach dem Abschlusslevel von Welt %d startet %s" % [w, expected[w]])
		if done == null:
			continue
		check(story.frames(expected[w]).size() == int(FRAMES[expected[w]]), "%s hat die verlangte Bildzahl" % expected[w])
		# einmal weitertippen, dann überspringen
		done.advance()
		await wait(0.7)
		check(done.index == 1, "Ein Tap geht zum nächsten Bild")
		await tap(done.find_child("Skip", true, false))
		await wait(0.9)
		check(story.seen(expected[w]), "%s ist überspringbar und gilt als gesehen" % expected[w])
		# Lauf S1: Mit der Bildfolge von Welt 3 wird der Frosch frei, seine Karte kommt davor.
		var card: Node = current_scene.get_node_or_null("SkinReveal")
		check((card != null) == (expected[w] == "welt3" or expected[w] == "welt4"), "Skin-Karte nur nach welt3 (Frosch) und welt4 (Erstes Licht, Lauf N5) (%s)" % expected[w])
		if card != null:
			check(load("res://scripts/universally/skins.gd").is_unlocked("frosch"), "Frosch ist mit der Bildfolge frei")
			# Lauf N15, A9: erst „Wechseln“ / „Behalten“, dann „Weiter“
			var rv: Node = card.find_child("Card", true, false).find_child("Hero", true, false).get_parent()
			for _i in range(60):
				if rv.choice_row.visible:
					break
				await wait(0.1)
			check(rv.choice_row.visible and not card.find_child("Continue", true, false).visible,
				"Karte fragt „Wechseln“ / „Behalten“, „Weiter“ erst danach")
			rv.keep_button.pressed.emit()
			await wait(0.2)
			card.find_child("Continue", true, false).pressed.emit()
			await wait(0.9)
			check(gs.skin_shown("frosch") and current_scene.get_node_or_null("SkinReveal") == null,
				"Weiter schließt die Frosch-Karte")
		if expected[w] == "finale":
			check(current_scene.get_node_or_null("Credits") != null, "Nach dem Finale kommt der Abspann")
		else:
			check(current_scene.get_node_or_null("Credits") == null and current_scene.overview,
				"Nach %s kommt die Weltkarte, kein Abspann" % expected[w])
	# wieder abspielbar
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	var p3: Control = panel_cls.new()
	p3.tab = "geschichte"
	current_scene.add_child(p3)
	await wait(0.2)
	var replay := 0
	for name: String in story.SEQUENCES:
		if p3.find_child("Seq_" + name, true, false) != null:
			replay += 1
			check(played.has(name), "%s steht nur im Reiter, wenn sie zu sehen war" % name)
	check(played.has("welt1") and played.has("welt2") and played.has("welt3") and played.has("welt4")
		and replay == played.size(),
		"Alle %d gesehenen Folgen sind im Reiter wieder abspielbar" % played.size())
	var again: Control = p3.find_child("Frame_welt2_1", true, false)
	if again != null:
		again.pressed.emit()
		await wait(0.6)
		var playing := false
		for child in p3.get_children():
			if child.get_script() != null and child.get_script().resource_path.ends_with("story_sequence.gd"):
				playing = child.sequence == "welt2" and child.only == 0
		check(playing, "Eine gesehene Folge startet aus dem Reiter erneut")
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
