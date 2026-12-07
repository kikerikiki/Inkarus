extends SceneTree

## Bilder zu Lauf C, Teil 2 bis 4 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_c_shot.gd [-- doc]
## Kopfzeile (Tinte frei, im Echo, nass, letztes Stück), Weltkarte mit allen
## Sternen, Knotenkarte Welt 4, Bildfolge `welt3`, Bambus schlafend und wach,
## die zwei Bambus-Karten, Strich über eine Zelle, Echo auf gefülltem Wasser.
## Ergebnis: build/lc/<name>.png; mit `-- doc` die Auswahl verkleinert nach
## docs/screenshots/lauf_c/<name>.png.

const OUT := "res://../build/lc/"
const DOC := "res://../docs/screenshots/lauf_c/"

const STROKES := "##########\n#........#\n#S......E#\n##.w~~e.##\n##~~~~~~##\n##########"
const FILLED := "#########\n#.......#\n#.......#\n#S.....E#\n###~~####\n#########"
const BAMBOO := "#########\n#.......#\n#.......#\n#.......#\n#S..Y.E.#\n#########"
const WET := "##########
#........#
#........#
#...S...E#
##########"

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node

func _init() -> void:
	_run()

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild, verkleinert auf 360 x 800).
func snap(name: String, doc := false, crop := Rect2i()) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	img.save_png(OUT + name + ".png")
	if doc_too and doc:
		if crop.size == Vector2i.ZERO:
			img.resize(360, 800, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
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

func drag(cell: Vector2i) -> void:
	await touch(s.cell_screen(s.state.player), true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * s.cell_screen(cell)
	Input.parse_input_event(e)
	await process_frame
	await touch(s.cell_screen(cell), false)

func tap(cell: Vector2i) -> void:
	await touch(s.cell_screen(cell), true)
	await touch(s.cell_screen(cell), false)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

## Die Kopfzeile in Fensterpixeln (540 breit).
func head() -> Rect2i:
	return Rect2i(110, 40, 320, 210)

func _run() -> void:
	await process_frame
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/lc-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var all := not (which.has("kopf") or which.has("raum") or which.has("karte") or which.has("folge"))

	if all or which.has("kopf"):
		# Kopfzeile: frei, ein Echo nass, eins trocken, dann das letzte Stück
		await room("kopf", WET, 5, 3, "# wet: on\n")
		await snap("kopf_1_voll", false, head())
		await drag(v(2, 3))
		await settle()
		await snap("kopf_2_nass", false, head())
		await snap("kopf_nachher_raum", true)
		await tap(v(5, 3))
		await settle()
		await tap(v(4, 3))
		await settle()
		await drag(v(6, 3))
		await settle()
		await snap("kopf_3_trocken_und_nass", false, head())
		await drag(v(2, 2))
		await settle()
		await wait(0.3)
		await snap("kopf_4_letztes_stueck", false, head())

	if all or which.has("raum"):
		# Strich über eine Zelle
		await room("pinsel_kurz", STROKES, 5)
		await drag(v(3, 3))
		await settle()
		await snap("strich_eine_zelle", false)
		await snap("strich_eine_zelle_nah", true, Rect2i(0, 420, 540, 360))
		# Echo auf gefülltem Wasser, Inky daneben auf gefülltem Wasser
		for w in [5, 1]:
			await room("gefuellt_w%d" % w, FILLED, w, 4)
			await drag(v(3, 3))
			await settle()
			await drag(v(4, 3))
			await settle()
			await drag(v(3, 3))
			await settle()
			await tap(v(4, 3))
			await settle()
			await snap("echo_auf_gefuelltem_wasser_w%d" % w, false)
			await snap("echo_auf_gefuelltem_wasser_w%d_nah" % w, true, Rect2i(0, 420, 540, 360))
		# Bambus: schläft, wach (ein Schritt daneben)
		await room("bambus", BAMBOO, 5, 3, "# bamboo: 3\n")
		await snap("bambus_schlaeft", true, Rect2i(0, 400, 540, 420))
		await tap(v(3, 4))
		await settle()
		await tap(v(2, 4))
		await settle()
		await tap(v(1, 4))
		await settle()
		await snap("bambus_wach", true, Rect2i(0, 400, 540, 420))
		# der erste Bambus-Raum, wie er ist
		await level("res://levels/w05_08.level", 0, 0)
		await snap("raum_w04_08_01", true)

	if all or which.has("karte"):
		# die zwei Bambus-Karten, wie sie im ersten Bambus-Raum kommen
		await room("karten", BAMBOO, 5, 3, "# note: bambus_schlaf,bambus\n")
		s._show_notes()
		await wait(0.6)
		await snap("karten_bambus", true)
		# Weltkarte: alles geschafft, alle Sterne
		cls.theme_override_world = 0
		var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		for w in range(1, cat.WORLD_COUNT + 1):
			for id: String in cat.ids_for_world(w):
				gs.complete_level(id, true, true)
			gs.mark_secret(w)
		(load("res://scripts/ui/world_map.gd") as GDScript).set("open_overview", true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.6)
		await snap("weltkarte", true)
		gs.set_map_pos(5, "w05_11")   # Inky am Knoten 11, Abschluss frei sichtbar
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.6)
		await snap("knotenkarte_w4_oben", true)
		var map: Node = current_scene
		if map.get("scroll") is ScrollContainer:
			map.scroll.scroll_vertical = 0
			await wait(0.4)
			await snap("knotenkarte_w4_anfang", false)

	if all or which.has("folge"):
		for seq_seen: String in ["intro", "welt1", "welt2", "welt3"]:
			gs.mark_note("seq:" + seq_seen)
		var seq: Control = (load("res://scripts/ui/story_sequence.gd") as GDScript).new()
		seq.sequence = "welt3"
		seq.z_index = 50
		current_scene.add_child(seq)
		await wait(1.0)
		for i in range(1, 4):
			await snap("folge_welt3_%02d" % i, true)
			seq.advance()
			await wait(1.0)
	quit(0)
