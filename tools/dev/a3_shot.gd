extends SceneTree

## Bilder der Mechaniken von Welt 3 und 4 (Lauf A, A3; seit Lauf B, Teil 1 mit
## der echten Grafik; nur mit Fenster):
##   godot --path game --script res://../tools/dev/a3_shot.gd
## Je Mechanik ein kleiner Raum in jedem Zustand, dazu Elementräume, ganze
## Räume, die Boss-Ebenen (Abschlusslevel von Welt 1 und 2 mit dem Thema von 3
## und 5, bis T1.0 Welt 4) und die Weltkarte. Ergebnis: build/a3/<name>.png; mit `-- doc`
## zusätzlich die Auswahl für den Bericht, verkleinert, nach
## docs/screenshots/lauf_b/<name>.png.

const OUT := "res://../build/a3/"
const DOC := "res://../docs/screenshots/lauf_b/"

const FOLD := "##########\n#........#\n#S.P..Q.E#\n###UU#WW##\n###..#..##\n##########"
const SHIP := "##########\n#........#\n#S......E#\n##b~~~~###\n##########"
const FROG := "##########\n#........#\n#........#\n#S......E#\n##)#######\n##########"
const FROG_CHAIN := "##########\n#........#\n#........#\n#S.B.....E\n####)##)##\n##########"
const SCISSORS := "##########\n#........#\n#S.L..L.E#\n##########"
const BRIDGE := "##########\n#........#\n#S......E#\n##e~~~~###\n##########"
const LADDER := "#########\n#....#E##\n#....####\n#....####\n#S.n.####\n#########"
const KOI := "##########\n#........#\n#S......E#\n##C~~~~###\n##########"
const BAMBOO := "#########\n#.......#\n#.......#\n#.......#\n#S..Y.E.#\n#########"
const FOLDS := "##########\n#........#\n#S.P..Q.E#\n###UU#WW##\n###..#..##\n##########"
const CARGO := "##########\n#........#\n#........#\n#S......E#\n##b~~~~###\n##########"
const STACK := "##########\n#........#\n#........#\n#S......E#\n##C~~~~###\n##########"
const STROKES := "##########
#........#
#S......E#
##.w~~e.##
##~~~~~~##
##########"
const LEFT := "##########\n#........#\n#E......S#\n###~~~~w##\n##########"
const FROG_LEFT := "##########\n#........#\n#E......S#\n#######(##\n##########"
const FROG_STEP := "##########\n#........#\n#..#.....#\n#S......E#\n##)#######\n##########"
const SEAL := "##########\n#........#\n#S.l.z..E#\n#........#\n##########"
const SILK := "##########\n#........#\n#S......E#\n##pppp####\n##....####\n##########"

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node
var _drag_at := Vector2.ZERO

func _init() -> void:
	_run()

func snap(name: String, doc := "") -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	if doc_too and doc != "":
		img.resize(360, 800, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + doc + ".png")
	print("Bild: ", name)

func wait(t: float) -> void:
	await create_timer(t).timeout

func room(name: String, text: String, world: int, ink := 3, extra := "") -> void:
	var path := OUT + "raum_" + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	await level(path, 0, world)

func level(path: String, index: int, world: int) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	if path.ends_with(".level"):
		var id := path.get_file().get_basename()
		gs.clear_run(id)
		if index > 0:
			gs.save_run(id, index, true, false)
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.9)
	s = current_scene
	s.hud.hide_notes()
	await wait(0.35)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

func drag(cell: Vector2i, release := true) -> void:
	await touch(s.cell_screen(s.state.player), true)
	var e := InputEventScreenDrag.new()
	_drag_at = s.cell_screen(cell)
	e.position = root.get_final_transform() * _drag_at
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(s.cell_screen(cell), false)

func drop() -> void:
	await touch(_drag_at, false)

func tap(cell: Vector2i) -> void:
	await touch(s.cell_screen(cell), true)
	await touch(s.cell_screen(cell), false)

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func _run() -> void:
	await process_frame
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/a3-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)

	# Faltboden, beide Gruppen
	await room("faltboden", FOLDS, 3)
	await snap("faltboden_1_weg", "faltboden_gefaltet")
	await tap(v(3, 2))
	await wait(0.06)
	await snap("faltboden_2_klappt")
	await wait(0.6)
	await snap("faltboden_3_fest", "faltboden_gruppe1_fest")
	await room("faltboden_umgekehrt", FOLDS, 3, 3, "# fold: inverse\n")
	await wait(0.2)
	await snap("faltboden_4_umgekehrt", "faltboden_beide_fest")

	# Schiff, mit und ohne Fracht
	await room("schiff", SHIP, 3)
	await snap("schiff_1_ufer")
	await tap(v(2, 2))
	await wait(0.22)
	await snap("schiff_2_fahrt", "schiff_fahrt")
	await wait(0.8)
	await snap("schiff_3_drueben")
	await room("schiff_fracht", CARGO, 3)
	await drag(v(2, 3))
	await wait(1.4)
	await snap("schiff_4_fracht")
	await tap(v(2, 2))
	await wait(0.35)
	await snap("schiff_5_fracht_faehrt", "schiff_fracht")
	await wait(0.8)
	await snap("schiff_6_fracht_da")

	# Frosch
	await room("frosch", FROG, 3)
	await snap("frosch_0_ruhe", "frosch_ruhe")
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("frosch_1_vorschau")
	await drop()
	await wait(0.34)
	await snap("frosch_2_echo_fliegt")
	await wait(1.4)
	await snap("frosch_3_echo_liegt")
	await room("frosch_inky", FROG, 3)
	await tap(v(2, 3))
	await wait(0.16)
	await snap("frosch_4_inky_fliegt", "frosch_schleudert")
	await wait(0.8)
	await snap("frosch_5_inky_gelandet")
	await room("frosch_links", FROG_LEFT, 3)
	s.current_room().paper_at(v(7, 3)).blink()
	await wait(0.16)
	await snap("frosch_6_links_blinzelt", "frosch_links_blinzelt")
	await room("frosch_block", FROG_CHAIN, 3)
	await tap(v(3, 3))
	await wait(0.22)
	await snap("frosch_7_block_fliegt")
	await wait(1.0)
	await room("frosch_stufe", FROG_STEP, 3)
	await tap(v(2, 3))
	await wait(0.2)
	await snap("frosch_8_blockiert_duckt", "frosch_blockiert")
	await wait(0.6)
	await drag(v(3, 3))
	await wait(0.2)
	await room("frosch_stufe_echo", FROG_STEP, 3)
	await drag(v(2, 3))
	await wait(1.5)
	await snap("frosch_9_echo_auf_frosch")

	# Schere: Warnung, Schnapp, offen und harmlos
	await room("schere", SCISSORS, 3, 2)
	await snap("schere_1_warnung", "schere_warnung")
	await tap(v(2, 2))
	for k in 5:
		await wait(0.045)
		await snap("schere_2_schnapp_%d" % k, "schere_schnapp" if k == 3 else "")
	await wait(0.5)
	await snap("schere_3_harmlos", "schere_harmlos")
	await tap(v(3, 2))
	await wait(0.5)
	await snap("schere_4_inky_darin_warnung")
	await room("schere_echo", SCISSORS, 3, 2)
	await tap(v(2, 2))
	await wait(0.5)
	await drag(v(3, 2))
	await wait(1.6)
	await snap("schere_5_echo_darin")
	await tap(v(1, 2))
	for k in 4:
		await wait(0.04)
		await snap("schere_6_echo_zerschnitten_%d" % k)
	await room("schere_tod", "########\n#S..L.E#\n########", 3, 1)
	await tap(v(3, 1))
	await wait(0.6)
	await tap(v(4, 1))
	for k in 5:
		await wait(0.04)
		await snap("schere_7_tod_%d" % k)
	await wait(0.9)

	# Seidenpapier, Fächer, Kranich
	await room("seidenpapier", SILK, 3, 3)
	await snap("seidenpapier_1")
	await drag(v(4, 2))
	await wait(1.6)
	await snap("seidenpapier_2_gerissen", "seidenpapier")
	await room("faecher", FROG, 3, 3, "# wind: 1\n")
	await wait(0.6)
	await snap("faecher_rechts", "faecher_rechts")
	await room("faecher_links", FROG, 3, 3, "# wind: -1\n")
	await wait(0.6)
	await snap("faecher_links", "faecher_links")

	# Pinsel und Strich
	await room("pinsel", BRIDGE, 5)
	await snap("pinsel_1_punkt")
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("pinsel_2_vorschau", "pinsel_vorschau")
	await drop()
	await wait(0.42)
	for k in 4:
		await wait(0.05)
		await snap("pinsel_3_zieht_%d" % k, "pinsel_zieht" if k == 2 else "")
	await wait(1.3)
	await snap("pinsel_4_strich")
	await tap(v(5, 2))
	await wait(0.8)
	await snap("pinsel_5_bruecke", "pinsel_strich")
	await room("pinsel_links", LEFT, 5)
	await drag(v(7, 3))
	await wait(1.8)
	await snap("pinsel_6_links", "pinsel_strich_links")
	await room("pinsel_kurz", STROKES, 5)
	await drag(v(3, 3))
	await wait(1.8)
	await snap("pinsel_7_eine_zelle", "pinsel_eine_zelle")
	await room("pinsel_nass", BRIDGE, 5, 3, "# wet: on\n")
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("pinsel_8_vorschau_nass")
	await drop()
	await wait(1.6)
	await snap("pinsel_9_nass_kein_strich")

	# Strich als Leiter
	await room("leiter", LADDER, 5)
	await drag(v(3, 4), false)
	await wait(0.25)
	await snap("leiter_1_vorschau")
	await drop()
	await wait(1.6)
	await snap("leiter_2_steht")
	await tap(v(3, 2))
	await wait(1.0)
	await snap("leiter_3_klettert", "strich_leiter")

	# Koi, mit Stapel
	await room("koi", KOI, 5)
	await snap("koi_1_start")
	await tap(v(2, 2))
	await wait(0.9)
	await snap("koi_2_traegt", "koi_traegt")
	await drag(v(2, 2))
	await wait(1.6)
	await drag(v(2, 2))
	await wait(1.6)
	await snap("koi_3_wende", "koi_links")
	await room("koi_stapel", STACK, 5)
	await drag(v(2, 3))
	await wait(1.6)
	await drag(v(3, 2))
	await wait(1.6)
	await snap("koi_4_stapel", "koi_stapel")

	# Bambus: schläft, wacht auf (Inky daneben), kündigt an, wächst
	await room("bambus", BAMBOO, 5, 3, "# bamboo: 3\n")
	await snap("bambus_1_schlaeft", "bambus_schlaeft")
	await tap(v(3, 4))
	await wait(0.8)
	await snap("bambus_2_wach_waechst_gleich", "bambus_waechst_gleich")
	await tap(v(2, 4))
	await wait(0.08)
	await snap("bambus_3_waechst")
	await wait(0.7)
	await snap("bambus_4_gewachsen", "bambus_wach")
	for k in 4:
		await tap(v(1 if k % 2 == 0 else 2, 4))
		await wait(0.6)
	await snap("bambus_5_ausgewachsen", "bambus_ausgewachsen")
	await room("bambus_echo", BAMBOO, 5, 3, "# bamboo: 3\n")
	await tap(v(2, 4))
	await wait(0.6)
	await drag(v(4, 3))
	await wait(1.6)
	await tap(v(3, 4))
	await wait(0.6)
	await snap("bambus_6_gedeckelt", "bambus_gedeckelt")

	# Siegel und Papierlaterne
	await room("siegel", SEAL, 5)
	await snap("siegel_1_haengt", "siegel_laterne")
	await tap(v(2, 3))
	await wait(0.1)
	await snap("siegel_2_schlaegt")
	await wait(0.6)
	await snap("siegel_3_unten", "siegel_unten")

	# Erklärkarten: die zwölf neuen und die Titel je Welt
	for pair in [[3, "faltboden,schiff,schiff_stopp"], [3, "frosch,frosch_wurf,schere"], [3, "papier,wind"],
			[4, "pinsel,pinsel_hoch,pinsel_weg"], [4, "pinsel_nass,koi,bambus"], [4, "nass,lampe,presse"],
			[3, "schere"], [3, "schiff"], [4, "bambus"], [4, "koi"]]:
		await room("karten", SHIP, pair[0], 3, "# note: %s\n" % pair[1])
		s._show_notes()
		await wait(0.6)
		var first := str(pair[1]).get_slice(",", 0)
		await snap("karten_w%d_%s%s" % [pair[0], first, "" if "," in str(pair[1]) else "_allein"],
			"karten_" + first if "," in str(pair[1]) else "")

	# Elementräume, Pilot-Räume, Boss-Ebenen, Spur
	await level("res://levels/test_elements.level", 3, 3)
	await snap("welt3_elemente", "welt3_elemente")
	await level("res://levels/test_elements.level", 4, 5)
	await snap("welt4_elemente", "welt4_elemente")
	for id in ["w03_01", "w03_05", "w03_10", "w05_01", "w05_06", "w05_10"]:
		for k in 3:
			await level("res://levels/%s.level" % id, k, 0)
			await snap("raum_%s_%02d" % [id, k + 1],
				"raum_%s_%02d" % [id, k + 1] if k == 1 else "")
	for w in [3, 5]:
		await level("res://levels/w0%d_12.level" % (1 if w == 3 else 2), 0, w)
		await snap("boss_w%d" % w, "boss_w%d" % w)
	root.size = Vector2i(540, 960)
	await level("res://levels/w02_05.level", 0, 5)
	await snap("welt4_16zu9")
	root.size = Vector2i(540, 1200)
	await level("res://levels/w05_01.level", 0, 0)
	s.wipe.cover(create_tween())
	await wait(0.2)
	await snap("wechsel_w4")

	# Weltkarte: einmal, wie sie ist, einmal alles offen
	cls.theme_override_world = 0
	for open in [false, true]:
		if open:
			var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
			for w in range(1, cat.WORLD_COUNT + 1):
				for id: String in cat.ids_for_world(w):
					gs.complete_level(id, true, true)
		(load("res://scripts/ui/world_map.gd") as GDScript).set("open_overview", true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.6)
		await snap("weltkarte_%s" % ("offen" if open else "start"), "weltkarte" if open else "weltkarte_gesperrt")
	gs.clear_run("test_elements")
	quit(0)
