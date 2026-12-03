extends SceneTree

## Bilder der Platzhalter von Lauf A, A3 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/a3_shot.gd
## Je Mechanik ein kleiner Raum in jedem Zustand, dazu die zwei Elementräume
## der Welten 3 und 4. Ergebnis: build/a3/<name>.png; mit `-- jpg` zusätzlich
## die Auswahl für den Bericht nach docs/screenshots/lauf_a/<name>.jpg.

const OUT := "res://../build/a3/"
const DOC := "res://../docs/screenshots/lauf_a/"

const FOLD := "##########\n#........#\n#S.P..Q.E#\n###UU#WW##\n###..#..##\n##########"
const SHIP := "##########\n#........#\n#S......E#\n##b~~~~###\n##########"
const FROG := "##########\n#........#\n#........#\n#S......E#\n##)#######\n##########"
const FROG_CHAIN := "##########\n#........#\n#........#\n#S.B.....E\n####)##)##\n##########"
const SCISSORS := "##########\n#........#\n#S.L..L.E#\n##########"
const BRIDGE := "##########\n#........#\n#S......E#\n##e~~~~###\n##########"
const LADDER := "#########\n#....#E##\n#....####\n#....####\n#S.n.####\n#########"
const KOI := "##########\n#........#\n#S......E#\n##C~~~~###\n##########"
const BAMBOO := "#########\n#.......#\n#.......#\n#.......#\n#S.....E#\n###Y#Y###"

var gs: Node
var cls: GDScript
var jpg := false
var s: Node
var _drag_at := Vector2.ZERO

func _init() -> void:
	_run()

func snap(name: String, doc := "") -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	if jpg and doc != "":
		img.save_jpg(DOC + doc + ".jpg", 0.9)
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
	jpg = OS.get_cmdline_user_args().has("jpg")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/a3-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)

	# Faltboden
	await room("faltboden", FOLD, 3)
	await snap("faltboden_1_weg")
	await tap(v(3, 2))
	await wait(0.05)
	await snap("faltboden_2_klappt")
	await wait(0.6)
	await snap("faltboden_3_fest", "faltboden")
	await room("faltboden_umgekehrt", FOLD, 3, 3, "# fold: inverse\n")
	await tap(v(3, 2))
	await wait(0.6)
	await snap("faltboden_4_umgekehrt")

	# Schiff
	await room("schiff", SHIP, 3)
	await snap("schiff_1_ufer")
	await tap(v(2, 2))
	await wait(0.22)
	await snap("schiff_2_fahrt", "schiff")
	await wait(0.8)
	await snap("schiff_3_drueben")

	# Frosch
	await room("frosch", FROG, 3)
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("frosch_1_vorschau", "frosch")
	await drop()
	await wait(0.34)
	await snap("frosch_2_echo_fliegt")
	await wait(1.4)
	await snap("frosch_3_echo_liegt")
	await room("frosch_inky", FROG, 3)
	await tap(v(2, 3))
	await wait(0.2)
	await snap("frosch_4_inky_fliegt")
	await wait(0.8)
	await snap("frosch_5_inky_gelandet")
	await room("frosch_block", FROG_CHAIN, 3)
	await tap(v(3, 3))
	await wait(0.22)
	await snap("frosch_6_block_fliegt")
	await wait(0.2)
	await snap("frosch_6b_block_fliegt")
	await wait(1.0)
	await snap("frosch_7_block_liegt")

	# Schere
	await room("schere", SCISSORS, 3, 1)
	await snap("schere_1_offen", "schere_offen")
	await tap(v(2, 2))
	await wait(0.6)
	await snap("schere_2_zu", "schere_zu")
	await drag(v(1, 2))
	await wait(1.4)
	await tap(v(3, 2))
	for k in 5:
		await wait(0.04)
		await snap("schere_3_tod_%d" % k)
	await wait(0.9)

	# Pinsel und Strich
	await room("pinsel", BRIDGE, 4)
	await snap("pinsel_1_punkt")
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("pinsel_2_vorschau", "pinsel_vorschau")
	await drop()
	await wait(0.52)
	await snap("pinsel_3_zieht")
	await wait(1.3)
	await snap("pinsel_4_strich")
	await tap(v(5, 2))
	await wait(0.8)
	await snap("pinsel_5_bruecke", "pinsel_strich")
	await room("pinsel_nass", BRIDGE, 4, 3, "# wet: on\n")
	await drag(v(2, 3), false)
	await wait(0.25)
	await snap("pinsel_6_vorschau_nass")
	await drop()
	await wait(1.6)
	await snap("pinsel_7_nass_kein_strich")
	await room("pinsel_umgekehrt", "##########\n#........#\n#S....w.E#\n##~~~~.###\n##########", 4, 3, "# stroke: inverse\n")
	await snap("pinsel_8_umgekehrt")

	# Strich als Leiter
	await room("leiter", LADDER, 4)
	await drag(v(3, 4), false)
	await wait(0.25)
	await snap("leiter_1_vorschau")
	await drop()
	await wait(1.6)
	await snap("leiter_2_steht")
	await tap(v(3, 2))
	await wait(1.0)
	await snap("leiter_3_klettert", "strich_leiter")

	# Koi
	await room("koi", KOI, 4)
	await snap("koi_1_start")
	await tap(v(2, 2))
	await wait(0.9)
	await snap("koi_2_traegt", "koi")
	await drag(v(2, 2))
	await wait(1.6)
	await drag(v(2, 2))
	await wait(1.6)
	await snap("koi_3_wende")

	# Bambus
	await room("bambus", BAMBOO, 4, 3, "# bamboo: 2\n")
	await snap("bambus_1_spross")
	await tap(v(2, 4))
	await wait(0.7)
	await snap("bambus_2_gewachsen")
	await drag(v(3, 3))
	await wait(1.6)
	await snap("bambus_3_echo_obenauf", "bambus")
	await tap(v(1, 4))
	await wait(0.7)
	await snap("bambus_4_hoch")

	# Erklärkarten: die zwölf neuen Symbole und die Titel je Welt
	for pair in [[3, "faltboden,schiff,schiff_stopp"], [3, "frosch,frosch_wurf,schere"], [3, "papier,wind"],
			[4, "pinsel,pinsel_hoch,pinsel_weg"], [4, "pinsel_nass,koi,bambus"], [4, "nass,lampe,presse"]]:
		await room("karten", SHIP, pair[0], 3, "# note: %s
" % pair[1])
		s._show_notes()
		await wait(0.6)
		await snap("karten_w%d_%s" % [pair[0], str(pair[1]).get_slice(",", 0)])

	# Elementräume der Welten 3 und 4
	await level("res://levels/test_elements.level", 3, 3)
	await snap("welt3_raum", "welt3_raum")
	await level("res://levels/test_elements.level", 4, 4)
	await snap("welt4_raum", "welt4_raum")
	cls.theme_override_world = 0
	gs.clear_run("test_elements")
	quit(0)
