extends SceneTree

## Geschichte (Runde 5): Fetzen und Bildfolgen.
##   - jedes Level, das es gibt, hat genau einen Tropfen; in den fertigen
##     Welten (FULL_WORLDS) gehört zu jedem ein Fetzen mit Text
##   - die Texte einer fertigen Welt sind eine Umordnung von 1..13, Texte
##     9..13 an ihrem Platz, in Welt 3 und 5 (PLAN 5.2/5.3) schon 7..13
##     (Ausnahme MOVED: Welt 3 Text 6 und 8)
##   - eine Welt im Bau (seit T1.0: Welt 4 „Regen“) darf Lücken haben und noch
##     keine Fetzen-Texte; hat sie welche, gelten dieselben Regeln je Level
##   - ein gefundener Fetzen steht im Reiter „Geschichte“ an seiner Stelle,
##     ein fehlender ist eine Lücke
##   - die fünf Bildfolgen starten zum richtigen Zeitpunkt, sind
##     überspringbar und danach im Reiter wieder abspielbar
##   godot --headless --path game --script res://../tools/dev/story_test.gd

## Welten, die fertig sein MÜSSEN: 13 Level, 13 Fetzen. Für sie wird nichts
## abgeschwächt. Seit Lauf B, Teil 3 vier Welten: 52 Fetzen. Seit T1.0 ist
## das Tuschebild Welt 5; Welt 4 (Regen) ist im Bau und hat keine Texte.
const FULL_WORLDS := [1, 2, 3, 5]
## Ab welchem Text die Texte einer Welt an ihrem Platz liegen (Standard 9).
const FIXED_FROM := {3: 7, 5: 7}
## Begründete Ausnahmen davon (DECISIONS.md, Lauf B, Teil 3): Level -> Text.
## Die Schere kommt in Welt 3 erst in Level 8, Text 6 nennt sie.
const MOVED := {"w03_06": 8, "w03_08": 6}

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
	for w in range(1, catalog.WORLD_COUNT + 1):
		var numbers := {}
		var ids_w: PackedStringArray = catalog.ids_for_world(w)
		var with_text := 0
		for id: String in ids_w:
			if story.has_scrap(id):
				with_text += 1
		scraps_of[w] = with_text
		if not FULL_WORLDS.has(w):
			# Welt im Bau: entweder noch gar keine Fetzen oder für jedes Level einer
			check(with_text == 0 or with_text == ids_w.size(),
				"Welt %d (im Bau, %d Level): kein Fetzen oder einer je Level (%d)" % [w, ids_w.size(), with_text])
		for id: String in ids_w:
			levels += 1
			if with_text > 0:
				total += 1
			var m = manifest_cls.load_from_file(catalog.path_for(id))
			var drops := 0
			for rid: String in m.room_ids:
				var d = data_cls.load_from_file("res://levels/rooms/%s.txt" % rid)
				if d.drop_cell.x >= 0:
					drops += 1
			if drops != 1:
				check(false, "%s hat %d Tropfen statt genau einem" % [id, drops])
			if with_text == 0:
				continue
			if story.scrap_text(id) == "":
				check(false, "%s hat keinen Fetzentext" % id)
			numbers[story.scrap_number(id)] = id
			var n: int = catalog.number_of(id)
			if MOVED.has(id):
				if story.scrap_number(id) != int(MOVED[id]):
					check(false, "%s: Text %d erwartet (Ausnahme), liegt %d" % [id, MOVED[id], story.scrap_number(id)])
			elif n >= int(FIXED_FROM.get(w, 9)) and story.scrap_number(id) != n:
				check(false, "%s: Text %d liegt nicht an seinem Platz" % [id, n])
		if FULL_WORLDS.has(w):
			check(ids_w.size() == 13 and numbers.size() == 13, "Welt %d: 13 verschiedene Texte für 13 Level" % w)
		elif with_text > 0:
			check(numbers.size() == ids_w.size(), "Welt %d: %d verschiedene Texte für %d Level" % [w, numbers.size(), ids_w.size()])
	check(total >= 13 * FULL_WORLDS.size() and story.total_count() == total,
		"%d Level, %d davon mit Fetzen; der Zähler nennt %d" % [levels, total, story.total_count()])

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
	# Die Titelanimation ist hier nicht Thema (flow_test prüft sie): Endzustand.
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", true)
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.3)
	await tap(button("Spielen"))
	await wait(0.8)
	var seq: Node = current_scene
	check(seq.get_script().resource_path.ends_with("story_sequence.gd") and seq.sequence == "intro",
		"intro startet vor dem ersten Level")
	check(story.frames("intro").size() == 4, "intro hat 4 Bilder")
	await tap(seq.find_child("Skip", true, false))
	await wait(1.0)
	check(current_scene.get_script().resource_path.ends_with("world_map.gd") and story.seen("intro"),
		"Überspringen führt auf die Karte und merkt sich die Folge")
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.3)
	await tap(button("Spielen"))
	await wait(0.8)
	check(current_scene.get_script().resource_path.ends_with("world_map.gd"), "intro kommt kein zweites Mal von selbst")
	# Nach dem Abschlusslevel von Welt N kommt `weltN`, nach dem der LETZTEN
	# Welt `finale`. Eine Welt im Bau ohne Abschlusslevel spielt nichts.
	var expected := {1: "welt1", 2: "welt2", 3: "welt3", catalog.WORLD_COUNT: "finale"}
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
		check(done != null and done.sequence == expected[w],
			"Nach dem Abschlusslevel von Welt %d startet %s" % [w, expected[w]])
		if done == null:
			continue
		check(story.frames(expected[w]).size() == (4 if expected[w] == "finale" else 3), "%s hat die verlangte Bildzahl" % expected[w])
		# einmal weitertippen, dann überspringen
		done.advance()
		await wait(0.7)
		check(done.index == 1, "Ein Tap geht zum nächsten Bild")
		await tap(done.find_child("Skip", true, false))
		await wait(0.9)
		check(story.seen(expected[w]), "%s ist überspringbar und gilt als gesehen" % expected[w])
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
	check(played.has("welt1") and played.has("welt2") and played.has("welt3") and replay == played.size(),
		"Alle %d gesehenen Folgen sind im Reiter wieder abspielbar" % played.size())
	var again: Button = p3.find_child("Seq_welt2", true, false)
	if again != null:
		again.pressed.emit()
		await wait(0.6)
		var playing := false
		for child in p3.get_children():
			if child.get_script() != null and child.get_script().resource_path.ends_with("story_sequence.gd"):
				playing = child.sequence == "welt2"
		check(playing, "Eine gesehene Folge startet aus dem Reiter erneut")
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
