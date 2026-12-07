extends SceneTree

## Bilder zu Lauf E, Punkte 5 bis 9 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_e_shot_b.gd [-- doc] [nass|karte|block|aufloesen|bambus|frosch]
## Nasses Echo mit Anzeige (2, 1, trocknet), Karte mit Klebestreifen (auch
## mitten im Einfallen), Block und Brocken in Welt 1 bis 4, das Auflösen im
## Wasser als Bildfolge, Raum und Levelauswahl von Welt 4 mit dem neuen
## Bambus, die Frosch-Karte.
## Ergebnis: build/le_b/<name>.png; mit `-- doc` verkleinert nach
## docs/screenshots/lauf_e/<name>.png.

const OUT := "res://../build/le_b/"
const DOC := "res://../docs/screenshots/lauf_e/"

const FLAT := "#########\n#.......#\n#.......#\n#S......E\n#########"
const CARD := "#########\n#.......#\n#.......#\n#.......#\n#S..Y..E#\n#########"
const OBJECTS := "##########\n#........#\n#........#\n#S.B..O.E#\n##########"
const BLOCK := "#########\n#.......#\n#S.B...E#\n####~~###\n#########"
const BOULDER := "#########\n#.......#\n#S.O...E#\n####~~###\n#########"
const W4 := "##########\n#........#\n#........#\n#....B...#\n#S.####.E#\n##########"

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node

func _init() -> void:
	_run()

func grab(crop := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	return img

func save(img: Image, name: String, doc := false, half := true) -> void:
	img.save_png(OUT + name + ".png")
	if doc_too and doc:
		var d := img.duplicate() as Image
		if half:
			d.resize(d.get_width() / 2, d.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		d.save_png(DOC + name + ".png")
	print("Bild: ", name)

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, doc := false, crop := Rect2i(), half := true) -> void:
	save(await grab(crop), name, doc, half)

## Bilder nebeneinander, mit 6 px Abstand.
func sheet(imgs: Array) -> Image:
	var w := 0
	var h := 0
	for im: Image in imgs:
		w += im.get_width() + 6
		h = maxi(h, im.get_height())
	var out := Image.create(w - 6, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(1, 1, 1))
	var x := 0
	for im: Image in imgs:
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 0))
		x += im.get_width() + 6
	return out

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
	gs.save_path = "res://../build/le_b-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var keys := ["nass", "karte", "block", "aufloesen", "bambus", "frosch"]
	var all := true
	for k: String in keys:
		if which.has(k):
			all = false

	if all or which.has("nass"):
		# Welt 4, frische Tusche: werfen (noch 2), ein Schritt (noch 1),
		# noch ein Schritt: es trocknet (Bild 3 für 0,3 s)
		await room("nass", FLAT, 5, 3, "# wet: on\n")
		var cell := v(4, 3)
		await drag(cell)
		await settle()
		var two := await grab(around(cell, 4, 3))
		save(two, "nass_noch_2", false, false)
		await tap(v(2, 3))
		await settle()
		var one := await grab(around(cell, 4, 3))
		save(one, "nass_noch_1", false, false)
		await tap(v(1, 3))
		var shots: Array = [two, one]
		var t0 := 0.0
		for t: float in [0.1, 0.2, 0.3, 0.45]:
			await wait(t - t0)
			t0 = t
			var im := await grab(around(cell, 4, 3))
			save(im, "nass_trocknet_%03d" % int(t * 100), false, false)
			shots.append(im)
		await settle()
		var dry := await grab(around(cell, 4, 3))
		shots.append(dry)
		save(sheet(shots), "nass_anzeige_folge", true, false)
		await snap("nass_raum", false)

	if all or which.has("karte"):
		await room("karte", CARD, 5, 3, "# note: bambus\n")
		s._show_notes()
		var frames: Array = []
		var crop := Rect2i(0, 120, 540, 300)
		for i in 7:
			frames.append(await grab(crop))
		await wait(0.5)
		frames.append(await grab(crop))
		var mid: Image = frames[3]
		save(mid, "karte_klebt_mitten", false, false)
		save(sheet([frames[1], frames[4], frames[7]]), "karte_klebt_folge", true)
		await snap("karte_mit_klebestreifen", true)
		await room("karte2", CARD, 1, 3, "# note: laufen,werfen\n")
		s._show_notes()
		await wait(0.6)
		await snap("karte_mit_klebestreifen_w1", false)

	if all or which.has("block"):
		for w in [1, 2, 3, 5]:
			await room("objekte_w%d" % w, OBJECTS, w, 3)
			await snap("block_brocken_w%d" % w, w == 1 or w == 5, around(v(4, 3), 8, 3), false)
		# Inky auf dem Block
		await room("auf_block", OBJECTS, 5, 3)
		await tap(v(2, 3))
		await settle()
		await tap(v(3, 2))
		await settle()
		await snap("inky_auf_block_w4", false, around(v(4, 3), 8, 4), false)

	if all or which.has("aufloesen"):
		for kind: String in ["block", "brocken"]:
			await room(kind, BLOCK if kind == "block" else BOULDER, 1, 3)
			await tap(v(2, 2))
			await settle()
			await tap(v(3, 2))
			var shots: Array = []
			var t0 := 0.0
			for t: float in [0.03, 0.08, 0.13, 0.2, 0.27, 0.34, 0.41, 0.48, 0.6]:
				await wait(t - t0)
				t0 = t
				shots.append(await grab(around(v(4, 3), 3, 3)))
			save(sheet(shots), "%s_aufloesen_folge" % kind, true, false)
			await settle()
			await snap("%s_aufloesen_danach" % kind, false, around(v(4, 3), 3, 3), false)

	if all or which.has("bambus"):
		await room("w4_raum", W4, 5, 3)
		await snap("w4_raum_bambus", true)
		cls.theme_override_world = 0
		var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		for w in range(1, 4):
			for id: String in cat.ids_for_world(w):
				gs.complete_level(id, true, true)
		gs.set_map_pos(5, "w05_01")
		(load("res://scripts/ui/world_map.gd") as GDScript).set("open_overview", false)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.6)
		await snap("levelauswahl_w4", true)
		var map: Node = current_scene
		if map.get("scroll") is ScrollContainer:
			map.scroll.scroll_vertical = 0
			await wait(0.4)
			await snap("levelauswahl_w4_oben", true)

	if all or which.has("frosch"):
		await room("frosch_karte", CARD, 3, 3, "# note: frosch_aufprall\n")
		s._show_notes()
		await wait(0.6)
		await snap("karte_frosch_aufprall", true, Rect2i(0, 120, 540, 300), false)
	quit(0)
