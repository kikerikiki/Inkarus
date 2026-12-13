extends SceneTree
## Runde 6, Phase 1: Jede Todesart einmal über Touch-Ereignisse auslösen.
## Geprüft wird: die Animation der Art läuft, der Raum setzt zurück, Undo
## stellt den Zustand vor dem tödlichen Zug wieder her. Dazu die Wegsuche
## (nie DURCH Tödliches) und die ehrliche Wurfvorschau.
## Aufruf: Godot --headless --path game --script res://../tools/dev/death_test.gd

const DIR := "res://../build/death_rooms/"

## name: [Raumtext, Tinte, Vorab-Tipp (oder null), tödliche Aktion, erwartete Art]
## Aktion: ["tap", x, y] oder ["throw", x, y, ...]
## Presse und Lichtfalle: zwei Schritte vorab, damit der Stempel beim Betreten
## oben ist (gerader Takt) und mit dem Schritt hinein zuschlägt.
const CASES := {
	"pfuetze": ["######\n#S..E#\n###~##\n######", 1, [2, 1], ["tap", 3, 2], "puddle"],
	"radiergummi": ["#######\n#S.x.E#\n#######", 1, [2, 1], ["tap", 3, 1], "eraser"],
	"dornen": ["#######\n#S...E#\n###.###\n###^###\n#######", 1, [2, 1], ["tap", 3, 3], "spikes"],
	"dornen_seite": ["#######\n#S.^.E#\n#######", 1, [2, 1], ["tap", 3, 1], "spikes"],
	"presse": ["########\n#S..z.E#\n########", 1, [3, 1], ["tap", 4, 1], "press"],
	"abgrund": ["#######\n#S...E#\n###.###", 1, [2, 1], ["tap", 3, 2], "abyss"],
	"aufloesen": ["########\n#......#\n#S....E#\n########", 1, [2, 2], ["throw", 4, 2, 3, 2], "dissolve"],
	"sperrzone": ["#######\n#S.f.E#\n#######", 1, [2, 1], ["tap", 3, 1], "zone"],
	"lichtfalle": ["########\n#S..L.E#\n########", 1, [3, 1], ["tap", 4, 1], "light"],
	"sauger": ["#######\n#S.V.E#\n#######", 0, [2, 1], ["tap", 3, 1], "dissolve"],
}

var failures := 0
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag_to(cell: Vector2i, release := true) -> void:
	var from: Vector2 = scene.cell_screen(scene.state.player)
	var to: Vector2 = scene.cell_screen(cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(to, false)

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame

func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

func load_room(name: String, text: String, ink: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s\n" % [name, ink, text])
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/death-progress.save"
	create_timer(240).timeout.connect(func() -> void: quit(1))
	root.get_node("GameState").wipe()
	root.size = Vector2i(360, 800)
	await process_frame

	for name: String in CASES:
		var c: Array = CASES[name]
		await load_room(name, c[0], c[1])
		var initial: String = scene.state.key()
		scene.anim.last_death = ""
		await tap(Vector2i(c[2][0], c[2][1]))
		await idle()
		var before: String = scene.state.key()
		check(before != initial, "%s: Vorab-Schritt ausgeführt" % name)
		var act: Array = c[3]
		if act[0] == "tap":
			await tap(Vector2i(act[1], act[2]))
			await idle()
		else:
			for i in range(1, act.size(), 2):
				await drag_to(Vector2i(act[i], act[i + 1]))
				if i + 2 < act.size():
					await idle()
					before = scene.state.key()
			await idle()
		check(scene.anim.last_death == c[4], "%s: Todesart '%s' gespielt (war '%s')" % [name, c[4], scene.anim.last_death])
		check(scene.state.key() == initial and not scene.state.dead, "%s: Raum beginnt neu" % name)
		check(scene.player_node.visible and scene.player_sprite.modulate.a > 0.2
			and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y)),
			"%s: Inky steht wieder ganz da" % name)
		# Das erste Auflösen überhaupt bringt die Karte „Das letzte Stück“,
		# egal in welchem Raum; das zweite (Sauger) nicht mehr.
		if name == "aufloesen":
			for i in 30:
				await process_frame
			check(scene.hud.notes_visible(), "aufloesen: Karte 'Das letzte Stück' erscheint nach dem ersten Auflösen")
		if name == "sauger":
			check(not scene.hud.notes_visible(), "sauger: beim zweiten Auflösen keine Karte mehr")
		await key(KEY_Z)
		check(scene.state.key() == before, "%s: Undo stellt den Zustand vor dem Tod wieder her" % name)

	# Eigene Animation für jede Art, die im Spiel vorkommen kann.
	var own: Array = load("res://scripts/puzzle/level_animator.gd").DEATH_OWN
	for cause in ["puddle", "eraser", "spikes", "press", "abyss", "dissolve", "light"]:
		check(own.has(cause), "eigene Animation für '%s'" % cause)

	# Lauf A, A3: die Schere. Sie ist die Lichtfalle 'L' in der Einkleidung von
	# Welt 3 und hat ihre eigene Todes-Animation ("light").
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_cls.theme_override_world = 3
	await load_room("schere", "########\n#S..L.E#\n########", 1)
	var schere: Node = scene.current_room().paper_at(Vector2i(4, 1))
	check(schere != null and schere.has_method("warns") and schere.warns(),
		"schere: in Welt 3 steht auf 'L' die Schere und warnt")
	var schere_start: String = scene.state.key()
	scene.anim.last_death = ""
	await tap(Vector2i(2, 1))
	await idle()
	check(not schere.warns(), "schere: nach einer Aktion hat sie geschnappt und warnt nicht")
	await tap(Vector2i(3, 1))
	await idle()
	var schere_before: String = scene.state.key()
	check(schere.warns(), "schere: warnt wieder, der nächste Schnitt steht bevor")
	await tap(Vector2i(4, 1))
	await idle()
	check(scene.anim.last_death == "light", "schere: Todesart 'light' gespielt (war '%s')" % scene.anim.last_death)
	check(scene.state.key() == schere_start and not scene.state.dead, "schere: Raum beginnt neu")
	check(scene.player_node.visible and scene.player_sprite.modulate.a > 0.2
		and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y)),
		"schere: Inky steht wieder ganz da")
	await key(KEY_Z)
	check(scene.state.key() == schere_before, "schere: Undo stellt den Zustand vor dem Tod wieder her")
	level_cls.theme_override_world = 0

	# Wegsuche (Lauf D, Teil 2): Ein Tipp ist ein Auftrag. Tödliches ist
	# antippbar, Inky geht hin und stirbt dort. Hinter der Pfütze gibt es
	# keinen Weg, auch keinen tödlichen.
	await load_room("weg", "######\n#S..E#\n###~##\n######", 1)
	var start: String = scene.state.key()
	await tap(Vector2i(4, 1))
	await idle()
	check(scene.state.key() == start and scene.feedback.text == "Kein Weg",
		"Tipp hinter die Pfütze: kein Schritt, 'Kein Weg' (war '%s')" % scene.feedback.text)
	scene.anim.last_death = ""
	await tap(Vector2i(3, 1))
	await idle()
	check(scene.anim.last_death == "puddle", "Tipp auf die Luft über der Pfütze: hinein und tot")
	check(scene.state.key() == start, "danach beginnt der Raum neu")
	# Nicht benachbart: Inky läuft hin und macht den letzten Schritt mit.
	scene.anim.last_death = ""
	await tap(Vector2i(3, 2))
	await idle()
	check(scene.anim.last_death == "puddle", "Tipp direkt auf die Pfütze aus der Ferne: hinlaufen und hinein")
	# Hinter der Schere: Der kürzeste Weg führt hinein, Inky wartet nicht.
	level_cls.theme_override_world = 3
	await load_room("schere_weg", "########\n#S..L.E#\n########", 1)
	scene.anim.last_death = ""
	await tap(Vector2i(5, 1))
	await idle()
	check(scene.anim.last_death == "light",
		"Tipp hinter die schnappende Schere: Inky geht hinein und stirbt (war '%s')" % scene.anim.last_death)
	level_cls.theme_override_world = 0

	# Schlechter Wurf: Vorschau sagt es, Wurf ist gültig, Tinte bleibt weg.
	await load_room("verloren", "#######\n#S.x.E#\n#######", 2)
	await drag_to(Vector2i(3, 1), false)
	check(scene.feedback.text == "Dieses Echo geht verloren", "Vorschau: 'Dieses Echo geht verloren' (war '%s')" % scene.feedback.text)
	await touch(scene.cell_screen(Vector2i(3, 1)), false)
	await idle()
	check(scene.state.spent == 1 and scene.state.statues.is_empty() and not scene.state.dead,
		"Wurf auf den Radiergummi: Echo weg, Tinte verbraucht, Inky lebt")
	await drag_to(Vector2i(2, 1))
	await idle()
	check(scene.last_piece(), "Budget erschöpft: nur noch Inky selbst")
	check(scene.player_sprite.modulate.a < 0.9, "Inky ist blass (Lauf R1: in allen Welten bis 0,4)")
	await drag_to(Vector2i(2, 0), false)
	await touch(scene.cell_screen(Vector2i(2, 0)), false)
	# Lauf R1, A3: Keine Anzeige beim letzten Wurf; die Karte „Das letzte Stück“ kommt
	# genau beim ersten Auflösen, einmal je Spielstand.
	var gs := root.get_node("GameState")
	gs.notes = {}
	await load_room("letztes", "########\n#......#\n#S....E#\n########", 1)
	check(not scene.hud.notes_visible() and not scene.data.notes.has("letztes"), "Raum ohne Ereigniskarte: nichts liegt da")
	await drag_to(Vector2i(3, 2))
	await idle()
	check(not gs.note_seen("letztes") and not scene.hud.notes_visible(), "normaler Wurf: keine Karte „Das letzte Stück“")
	await drag_to(Vector2i(2, 2), false)
	check(scene.feedback.text == "Loslassen: werfen", "Vorschau vor dem letzten Wurf: kein Hinweis auf das letzte Stück (war '%s')" % scene.feedback.text)
	await touch(scene.cell_screen(Vector2i(2, 2)), false)
	await idle()
	for i in 5:
		await process_frame
	check(scene.anim.last_death == "dissolve", "Inky löst sich auf")
	check(scene.hud.notes_visible() and gs.note_seen("letztes"), "erstes Auflösen: Karte „Das letzte Stück“ liegt da")
	check(load("res://scripts/universally/notes.gd").text("letztes").split(" ").size() <= 12, "Karte „Das letzte Stück“: höchstens zwölf Wörter")
	scene.hud.hide_notes()
	await drag_to(Vector2i(3, 2))
	await idle()
	await drag_to(Vector2i(2, 2), false)
	await touch(scene.cell_screen(Vector2i(2, 2)), false)
	await idle()
	for i in 5:
		await process_frame
	check(not scene.hud.notes_visible(), "zweites Auflösen: die Karte kommt nicht noch einmal")
	# Header `note: letztes` lädt nicht
	await load_room("letztes_kopf", "# note: budget,letztes\n########\n#S....E#\n########", 1)
	check(scene.data.notes == PackedStringArray(["budget"]) or scene.data.notes == ["budget"],
		"Kopfzeile `note: ...,letztes`: nur die übrigen Karten werden geladen (%s)" % str(scene.data.notes))

	print("== %d Fehler ==" % failures)
	quit(1 if failures else 0)
