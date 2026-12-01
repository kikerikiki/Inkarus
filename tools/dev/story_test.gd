extends SceneTree

## Geschichte (Runde 5): Fetzen und Bildfolgen.
##   - jedes der 39 Level hat genau einen Tropfen (Fetzen) mit Text
##   - die Texte einer Welt sind eine Umordnung von 1..13, Texte 9..13 an
##     ihrem Platz
##   - ein gefundener Fetzen steht im Reiter „Geschichte“ an seiner Stelle,
##     ein fehlender ist eine Lücke
##   - die vier Bildfolgen starten zum richtigen Zeitpunkt, sind
##     überspringbar und danach im Reiter wieder abspielbar
##   godot --headless --path game --script res://../tools/dev/story_test.gd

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
	var total := 0
	for w in range(1, 4):
		var numbers := {}
		for id: String in catalog.ids_for_world(w):
			total += 1
			var m = manifest_cls.load_from_file(catalog.path_for(id))
			var drops := 0
			for rid: String in m.room_ids:
				var d = data_cls.load_from_file("res://levels/rooms/%s.txt" % rid)
				if d.drop_cell.x >= 0:
					drops += 1
			if drops != 1:
				check(false, "%s hat %d Tropfen statt genau einem" % [id, drops])
			if story.scrap_text(id) == "":
				check(false, "%s hat keinen Fetzentext" % id)
			numbers[story.scrap_number(id)] = id
			var n: int = catalog.number_of(id)
			if n >= 9 and story.scrap_number(id) != n:
				check(false, "%s: Text %d liegt nicht an seinem Platz" % [id, n])
		check(numbers.size() == 13, "Welt %d: 13 verschiedene Texte für 13 Level" % w)
	check(total == 39 and story.total_count() == 39, "39 Level, 39 Fetzen")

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
	for w in range(1, 4):
		for id: String in catalog.ids_for_world(w):
			gs.complete_level(id, false, true)
	var panel_cls: GDScript = load("res://scripts/ui/notes_panel.gd")
	var p2: Control = panel_cls.new()
	p2.tab = "geschichte"
	current_scene.add_child(p2)
	await wait(0.2)
	for w in range(1, 4):
		var page: Node = p2.find_child("Page%d" % w, true, false)
		var ids: Array = story.levels_in_text_order(w)
		var labels: Array = []
		for child in page.get_child(0).get_children():
			if str(child.name).begins_with("Scrap_"):
				labels.append(child)
		if labels.size() != 13:
			wrong += 1
			continue
		for k in 13:
			var want: String = story.scrap_text(ids[k])
			if labels[k].text != want or str(labels[k].name) != "Scrap_" + str(ids[k]):
				wrong += 1
	check(wrong == 0, "Alle 39 Fetzen stehen im Reiter an der richtigen Stelle")
	check(p2._count.text.begins_with("39 von 39"), "Der Zähler nennt 39 von 39")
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
	var expected := {1: "welt1", 2: "welt2", 3: "finale"}
	for w in range(1, 4):
		for id: String in catalog.path_ids(w):
			if id != catalog.boss_of(w):
				gs.complete_level(id, false, false)
		var boss: String = catalog.boss_of(w)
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
		check(story.frames(expected[w]).size() == (4 if w == 3 else 3), "%s hat die verlangte Bildzahl" % expected[w])
		# einmal weitertippen, dann überspringen
		done.advance()
		await wait(0.7)
		check(done.index == 1, "Ein Tap geht zum nächsten Bild")
		await tap(done.find_child("Skip", true, false))
		await wait(0.9)
		check(story.seen(expected[w]), "%s ist überspringbar und gilt als gesehen" % expected[w])
		if w == 3:
			check(current_scene.get_node_or_null("Credits") != null, "Nach dem Finale kommt der Abspann")
	# wieder abspielbar
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	var p3: Control = panel_cls.new()
	p3.tab = "geschichte"
	current_scene.add_child(p3)
	await wait(0.2)
	var replay := 0
	for name: String in ["intro", "welt1", "welt2", "finale"]:
		if p3.find_child("Seq_" + name, true, false) != null:
			replay += 1
	check(replay == 4, "Alle vier Folgen sind im Reiter wieder abspielbar")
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
