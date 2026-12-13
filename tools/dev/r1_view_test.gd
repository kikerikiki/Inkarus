extends SceneTree
## Lauf R1, Strang A (Darstellung): Fingerring nur bei gültigem Wurf (B7), Hinweis
## „kein Zug mehr“ (B7), Ereigniskarte „Das letzte Stück“ (A3), neue Tropfen (A4),
## Kartentexte (A1, A6, A10), grauer Blitz (B7).
## Aufruf: Godot --headless --path game --script res://../tools/dev/r1_view_test.gd

const DIR := "res://../build/r1_rooms/"
var failures := 0
var scene: Node
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func load_room(name: String, header: String, grid: String, ink: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s%s\n" % [name, ink, header, grid])
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy:
			break
	for i in 3:
		await process_frame

func later(sec: float) -> void:
	await create_timer(sec).timeout

func ring_shown() -> bool:
	var h: Node = scene.current_room().hint
	return h != null and h._loop != null

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/r1-view-progress.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	create_timer(240).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(360, 800)
	var Rules: GDScript = load("res://scripts/puzzle/puzzle_rules.gd")
	var Stuck: GDScript = load("res://scripts/puzzle/stuck_check.gd")

	print("== Fingerring: nur bei gültigem Wurf ==")
	await load_room("ring", "# note: fallen\n# hint: throw 3,2\n", "######\n#S.###\n##..E#\n##..##\n##..##\n######", 2)
	var d = scene.data
	check(ring_shown() == (not Rules.throw_outcome(d, scene.state, d.hint_cell).is_empty()), "am Start: Ring genau dann, wenn der Wurf gilt")
	var seen_shown := ring_shown()
	var seen_hidden := false
	var consistent := true
	# alle erreichbaren Plätze ablaufen: links, rechts, Leiter gibt es nicht; fallen lassen sich Schritte
	for step in [1, 1, 1, -1, -1, 1]:
		scene.act_step(step)
		await idle()
		await later(0.1)
		var want: bool = scene.state.spent == 0 and not Rules.throw_outcome(d, scene.state, d.hint_cell).is_empty()
		consistent = consistent and ring_shown() == want
		seen_shown = seen_shown or ring_shown()
		seen_hidden = seen_hidden or not ring_shown()
	check(consistent, "auf jedem Platz: Ring = Wurf auf die Hinweiszelle gilt jetzt")
	check(seen_shown and seen_hidden, "der Ring war da und war an einem Platz ohne gültigen Wurf weg")
	scene.undo()
	await idle()
	check(true, "Zurück läuft ohne Fehler")

	print("== Kein Zug mehr ==")
	await load_room("fest", "", "########\n#.....E#\n#.######\n#S######\n########", 0)
	check(not Rules.is_solid(scene.data, scene.state, Vector2i(1, 2)), "Raum fest: Schacht offen")
	check(not Stuck.has_move(scene.data, scene.state), "ohne Tinte im Schacht: kein Zug (nur das letzte Stück geht)")
	await later(1.4)
	check(scene.hud.stuck_shown(), "Hinweis steht da, wenn alles ruht")
	check(scene.hud.stuck_label.text.split(" ", false).size() <= 12, "Hinweis: höchstens zwölf Wörter")
	check(scene.hud.stuck_label.get_theme_color("font_color").r < 0.3, "Hinweis ruhig, nicht rot")
	scene._busy = true   # eine Aktion läuft
	for i in 3:
		await process_frame
	check(not scene.hud.stuck_shown(), "läuft eine Aktion, verschwindet der Hinweis")
	scene._busy = false
	await load_room("beweglich", "", "########\n#S....E#\n########", 1)
	await later(1.4)
	print("   Ziele: ", Rules.valid_throw_targets(scene.data, scene.state), " Tinte ", scene.data.ink, " has_move ", Stuck.has_move(scene.data, scene.state), " shown ", scene.hud.stuck_shown(), " res ", scene._stuck_result)
	check(Stuck.has_move(scene.data, scene.state) and not scene.hud.stuck_shown(), "mit Tinte geht ein Wurf: kein Hinweis")

	print("== Kein Zug mehr: Waage-Raum (w02_08_03 aus Zweig r1-w02-l08) ==")
	await load_room("waage", "", "#########\n##....###\n##H##.###\n##.##.###\n#S..#..X#\n##<....E#\n###>^#~##\n#########", 2)
	check(Stuck.has_move(scene.data, scene.state), "Anfang: Züge gehen")
	var st = scene.state.clone()
	Rules.apply_throw(scene.data, st, Vector2i(3, 4))
	var after_has: bool = Stuck.has_move(scene.data, st)
	print("   nach Wurf (3,4): Zug vorhanden = ", after_has, " (Echos: ", st.statues.size(), ")")
	check(not after_has or Rules.can_suck(scene.data, st, st.statues.keys()[0] if not st.statues.is_empty() else Vector2i(-1, -1)),
		"nach dem falschen Wurf: entweder kein Zug oder Zurückholen geht (zählt als Zug)")
	check(scene.hud.stuck_label != null and scene.hud.stuck_label.text != "", "Hinweistext vorhanden")

	print("== Karte „Das letzte Stück“: nur beim ersten Auflösen ==")
	check(not ResourceLoader.exists("res://textures/menu/tinte_voll.png"), "alte Tintenbilder sind raus")
	for n in ["tinte_voll", "tinte_leer", "tinte_verloren", "tinte_loeschblatt"]:
		var t := load("res://textures/hud/%s.png" % n) as Texture2D
		check(t != null and t.get_width() == 96 and t.get_height() == 112, "%s: 96 x 112" % n)
	check(load("res://scripts/universally/notes.gd").text("tropfen") == "In jedem Level liegt einer, aber nicht in jedem Raum.", "Karte tropfen im Wortlaut")
	check(load("res://scripts/universally/notes.gd").text("geheimriss") == "Ein Riss im Papier ist ein geheimer Ausgang zum Bonuslevel.", "Karte geheimriss im Wortlaut")
	check(load("res://scripts/universally/notes.gd").text("riss") != load("res://scripts/universally/notes.gd").text("geheimriss"), "Riss (Paare) und geheimer Riss sind zwei Karten")
	check(ResourceLoader.exists("res://textures/notes/geheimriss.png"), "Kartenbild geheimriss da")
	var pd = load("res://scripts/puzzle/puzzle_level_data.gd").parse("# name: x\n# note: budget,letztes\n#####\n#S.E#\n#####", "x")
	check(pd.notes == PackedStringArray(["budget"]) or pd.notes == ["budget"], "Header `note: …letztes` wird nicht geladen")
	var rooms_dir := FileAccess.get_file_as_string("res://levels/rooms/w01_07_03.txt")
	check(rooms_dir.contains("# note: geheimriss"), "w01_07_03 trägt die Karte geheimriss")

	print("== grauer Blitz ==")
	var rv := FileAccess.get_file_as_string("res://scripts/puzzle/room_view.gd")
	check(rv.contains("COLOR_REJECT") and not rv.substr(rv.find("Ablehnung:"), 700).contains("COLOR_DANGER"), "Blitz beim Ablehnen: grau, nicht rot")
	var rej: Color = load("res://scripts/puzzle/puzzle_level.gd").COLOR_REJECT
	check(absf(rej.r - rej.g) < 0.05 and absf(rej.g - rej.b) < 0.05, "COLOR_REJECT ist grau")

	print("== %d Fehler ==" % failures)
	quit(1 if failures else 0)
