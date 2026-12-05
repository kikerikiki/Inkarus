extends SceneTree

## Bilder zu Lauf F, Punkte 2.3, 2.5, 2.6 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_f_shot_b.gd [-- doc] [aufloesen|karte|inky|strich]
## Das Auflösen im Wasser als Bildfolge (Block, Brocken), die Hinweiskarte mit
## Klebestreifen unter der Kopfzeile (auch mit Notch-Rand), Inky neben einem
## trockenen Echo in Welt 4 und Welt 1 (auch auf dem Strich wie in Lauf E).
## Ergebnis: build/lf_b/<name>.png; mit `-- doc` verkleinert nach
## docs/screenshots/lauf_f/<name>.png.

const OUT := "res://../build/lf_b/"
const DOC := "res://../docs/screenshots/lauf_f/"

const CARD := "#########\n#.......#\n#.......#\n#.......#\n#S..Y..E#\n#########"
const BLOCK := "#########\n#.......#\n#S.B...E#\n####~~###\n#########"
const BOULDER := "#########\n#.......#\n#S.O...E#\n####~~###\n#########"
const BRIDGE := "##########
#........#
#S......E#
##e~~~~###
##########"
const FLAT := "#########\n#.......#\n#.......#\n#S......E\n#########"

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

func _dump_inky() -> void:
	var n: CanvasItem = s.player_sprite
	var line := ""
	while n != null:
		line += "%s m=%s sm=%s z=%d mat=%s | " % [n.name, n.modulate, n.self_modulate, n.z_index, n.material]
		n = n.get_parent() as CanvasItem
	print("Inky: ", line)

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
	gs.save_path = "res://../build/lf_b-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var keys := ["aufloesen", "karte", "inky", "strich"]
	var all := true
	for k: String in keys:
		if which.has(k):
			all = false

	if all or which.has("aufloesen"):
		for kind: String in ["block", "brocken"]:
			for w: int in [1, 4]:
				await room(kind, BLOCK if kind == "block" else BOULDER, w, 3)
				await tap(v(2, 2))
				await settle()
				await tap(v(3, 2))
				var shots: Array = []
				var t0 := 0.0
				for t: float in [0.03, 0.08, 0.13, 0.17, 0.22, 0.27, 0.34, 0.41, 0.48, 0.6]:
					await wait(t - t0)
					t0 = t
					shots.append(await grab(around(v(4, 3), 3, 3)))
				save(sheet(shots), "%s_aufloesen_folge_w%d" % [kind, w], w == 1, false)

	if all or which.has("karte"):
		for w: int in [1, 4]:
			await room("karte_w%d" % w, CARD, w, 3, "# note: bambus\n" if w == 4 else "# note: laufen,werfen\n")
			s._show_notes()
			await wait(0.8)
			await snap("karte_unter_kopfzeile_w%d" % w, true, Rect2i(0, 0, 540, 420), false)
		# mit Notch-Rand (59/34 pt bei 393 pt Breite, wie safe_area_test)
		var safe_cls: GDScript = load("res://scripts/ui/safe_area.gd")
		root.size = Vector2i(540, 1171)
		safe_cls.simulate(59.0, 34.0, 393.0)
		await room("karte_notch", CARD, 2, 3, "# note: laufen,werfen\n")
		s._show_notes()
		await wait(0.8)
		await snap("karte_unter_kopfzeile_notch", true, Rect2i(0, 0, 540, 520), false)
		safe_cls.stop_simulation()
		root.size = Vector2i(540, 1200)

	if all or which.has("inky"):
		# Inky wirft ein Echo zwei Zellen weiter und geht einen Schritt zurück:
		# trockenes Echo und Inky nebeneinander. Viel Tinte, damit Inky durch
		# das Werfen kaum blasser wird.
		var shots: Array = []
		for w: int in [1, 4]:
			for ink: int in [9, 3]:
				await room("inky_w%d_%d" % [w, ink], FLAT, w, ink)
				await drag(v(3, 3))
				await settle()
				var im := await grab(around(v(2, 3), 4, 3))
				save(im, "inky_echo_w%d_tinte%d" % [w, ink], false, false)
				shots.append(im)
		save(sheet(shots), "inky_neben_echo", true, false)

	if all or which.has("strich"):
		# wie lauf_e_shot_a "strich_waagerecht": zwei Echos, Inky auf dem Strich
		var shots: Array = []
		for w: int in [1, 4]:
			await room("strich_w%d" % w, BRIDGE, w, 3)
			await drag(v(2, 3))
			await settle()
			await tap(v(4, 2))
			await settle()
			await drag(v(6, 2))
			await settle()
			_dump_inky()
			var im := await grab(around(v(4, 3), 8, 4))
			save(im, "strich_inky_w%d" % w, false, false)
			shots.append(im)
		save(sheet(shots), "strich_inky_w1_w4", true, false)
	quit(0)
