extends SceneTree

## Bilder zu Lauf D, Teil 4 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_d_shot.gd [-- doc] [koi|karte|block|papier|frosch]
## Koi im Wasser mit Echo und Inky darauf, eine Karte oben mittig und zwei
## nacheinander, ein Block, der sich im Wasser auflöst (Bild mitten in der
## Animation), Seidenpapier: Flug, Aufschlag, Riss, Fall.
## Ergebnis: build/ld/<name>.png; mit `-- doc` verkleinert nach
## docs/screenshots/lauf_d/<name>.png.

const OUT := "res://../build/ld/"
const DOC := "res://../docs/screenshots/lauf_d/"

const KOI := "##########\n#........#\n#S.......#\n##C~~~~#E#\n##########"
const CARD := "#########\n#.......#\n#.......#\n#.......#\n#S..Y..E#\n#########"
const BLOCK := "#########\n#.......#\n#S.B...E#\n####~~###\n#########"
const BOULDER := "#########\n#.......#\n#S.O...E#\n####~~###\n#########"
# Lauf D, 1.2: Bahn (3,2) (4,2) Ziel (5,3) ist Wand: der Flug endet in (4,2)
const FROG := "##########
#........#
#........#
#S...#..E#
##)#######"
const PAPER := "#########\n#.......#\n#S.....E#\n####p####\n####.####\n#########"

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node

func _init() -> void:
	_run()

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, doc := false, crop := Rect2i(), half := true) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	img.save_png(OUT + name + ".png")
	if doc_too and doc:
		if half:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

func wait(t: float) -> void:
	await create_timer(t).timeout

func room(name: String, text: String, world: int, ink := 3, extra := "") -> void:
	var path := OUT + "raum_" + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	gs.notes = {}
	cls.theme_override_world = world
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

## Ausschnitt um eine Zelle (Fensterpixel), `w` x `h` Zellen.
func around(cell: Vector2i, w: float, h: float) -> Rect2i:
	var tf := root.get_final_transform()
	var c: Vector2 = tf * s.cell_screen(cell)
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var r := Rect2(c - Vector2(w, h) * px * 0.5, Vector2(w, h) * px)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, root.size))

func _run() -> void:
	await process_frame
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/ld-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var all := not (which.has("koi") or which.has("karte") or which.has("block") or which.has("papier")
		or which.has("frosch"))

	if all or which.has("koi"):
		# Koi ganz im Wasser, ein Echo darauf, dann Inky auf dem Echo
		await room("koi", KOI, 4, 3)
		await snap("koi_leer", true, around(v(3, 3), 6, 3), false)
		await drag(v(2, 2))
		await settle()
		await snap("koi_mit_echo", true, around(v(3, 3), 6, 4), false)
		await room("koi2", KOI, 4, 3)
		await tap(v(2, 3))
		await settle()
		await snap("koi_mit_inky", true, around(v(3, 3), 6, 4), false)

	if all or which.has("karte"):
		await room("karte1", CARD, 4, 3, "# note: bambus\n")
		s._show_notes()
		await wait(0.6)
		await snap("karte_oben_mittig", true)
		await room("karte2", CARD, 4, 3, "# note: bambus_schlaf,bambus\n")
		s._show_notes()
		await wait(0.6)
		await snap("karten_1_von_2", true)
		s.hud.next_note()
		await wait(0.6)
		await snap("karten_2_von_2", true)

	if all or which.has("block"):
		for kind: String in ["block", "brocken"]:
			await room(kind, BLOCK if kind == "block" else BOULDER, 1, 3)
			await tap(v(2, 2))
			await settle()
			await tap(v(3, 2))
			# mitten in der Auflösung: einsinken, dann zerlaufen
			var shots := [0.12, 0.2, 0.3]
			var t0 := 0.0
			for i in shots.size():
				await wait(float(shots[i]) - t0)
				t0 = float(shots[i])
				await snap("%s_loest_sich_%d" % [kind, i + 1], true, around(v(4, 3), 5, 3), false)
			await settle()
			await snap("%s_danach" % kind, false, around(v(4, 3), 5, 3))

	if all or which.has("frosch"):
		# Frosch wirft immer: Flug bis vor die Wand, Aufprall, dann Fall
		await room("frosch", FROG, 3, 3)
		await tap(v(2, 3))
		var t0 := 0.0
		for t: float in [0.25, 0.4, 0.55, 0.7, 0.85, 1.0]:
			await wait(t - t0)
			t0 = t
			await snap("frosch_aufprall_%03d" % int(t * 100), true, around(v(3, 3), 7, 4), false)
		await settle()
		await snap("frosch_aufprall_danach", true, around(v(3, 3), 7, 4), false)

	if all or which.has("papier"):
		await room("papier", PAPER, 3, 3)
		await drag(v(4, 2))
		var t0 := 0.0
		for t: float in [0.42, 0.56, 0.64, 0.7, 0.76, 0.82, 0.9]:
			await wait(t - t0)
			t0 = t
			await snap("seidenpapier_%03d" % int(t * 100), true, around(v(4, 3), 6, 5), false)
		await settle()
		await snap("seidenpapier_danach", true, around(v(4, 3), 6, 5), false)
	quit(0)
