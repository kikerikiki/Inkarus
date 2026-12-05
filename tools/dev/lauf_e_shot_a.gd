extends SceneTree

## Bilder zu Lauf E, Punkte 1 bis 4 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_e_shot_a.gd [-- doc] [ausgang|strich|licht|wind]
## Ausgang in jeder Welt; Strich mit Echo (waagerecht, eine Zelle, nach oben,
## Pinselpunkt in der Luft, Aufziehen, Vorschau beim Zielen); Tusche-Leiter
## neben echtem Bambus; Lichtkegel; Fächer links und rechts mit Windwellen,
## Windwellen in Welt 1; Prüfung aller Wind-Räume der Welt 3 (Fächer ganz im
## Raum und im Bild); Erklärkarte Wind.
## Ergebnis: build/le_a/<name>.png; mit `-- doc` verkleinert nach
## docs/screenshots/lauf_e/<name>.png.

const OUT := "res://../build/le_a/"
const DOC := "res://../docs/screenshots/lauf_e/"

const EXIT := "#######\n#.....#\n#S...E#\n#######"
const BRIDGE := "##########\n#........#\n#S......E#\n##e~~~~###\n##########"
const ONE := "#########\n#.......#\n#S.....E#\n##e~#####\n#########"
const LEFT := "##########\n#........#\n#E......S#\n###~~~~w##\n##########"
const LADDER := "#########\n#....#E##\n#....####\n#....####\n#S.n.####\n#########"
const AIR := "##########
#........#
#........#
#..e.....#
#S......E#
##########"
const BAMBOO := "##########\n#........#\n#........#\n#........#\n#S.n.Y..E#\n##########"
const LAMP := "##########\n#..l..l..#\n#........#\n#........#\n#S......E#\n##########"
const WIND := "##########\n#........#\n#........#\n#........#\n#S......E#\n##########"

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
	await room_file(path, world)

func room_file(path: String, world: int) -> void:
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

## Zielen und halten (Vorschau), ohne loszulassen.
func aim(cell: Vector2i) -> void:
	await touch(s.cell_screen(s.state.player), true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * s.cell_screen(cell)
	Input.parse_input_event(e)
	await process_frame
	await wait(0.3)

func drag(cell: Vector2i) -> void:
	await aim(cell)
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

## Rechteck in Feldkoordinaten -> Bildschirm.
func screen_rect(r: Rect2) -> Rect2:
	var a: Vector2 = s.to_screen(r.position)
	var b: Vector2 = s.to_screen(r.end)
	return Rect2(a, b - a)

## Der Fächer liegt ganz in seiner Zelle, im Raum und im Bild (Lauf E, 4).
func check_fan(label: String) -> bool:
	var rv: Node = s.current_room()
	if rv.fan == null:
		print("FAN %s: kein Fächer" % label)
		return false
	var cs := PuzzleGrid.CELL_SIZE
	var half: Vector2 = Vector2(cs, cs) * 0.5 * rv.fan.scale.abs()
	var fr := Rect2(rv.fan.position - half, half * 2.0)
	var cell: Vector2i = rv.grid.world_to_cell(rv.fan.position)
	var cell_r := Rect2(rv.grid.cell_top_left(cell), Vector2(cs, cs))
	var room_r := Rect2(rv.grid.cell_top_left(Vector2i.ZERO), Vector2(rv.data.cols, rv.data.rows) * cs)
	var scr := screen_rect(fr)
	var view := Rect2(Vector2.ZERO, s.get_viewport_rect().size)
	var ok: bool = cell_r.grow(0.5).encloses(fr) and room_r.grow(0.5).encloses(fr) and view.encloses(scr)
	print("FAN %s: Zelle %s, im Feld %s, Bildschirm %s, Sicht %s -> %s" % [label, cell, fr, scr, view,
		"OK" if ok else "ABGESCHNITTEN"])
	return ok

func _run() -> void:
	await process_frame
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/le-a-shot.save"
	gs.progress = {}
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var all := not (which.has("ausgang") or which.has("strich") or which.has("licht") or which.has("wind"))

	if all or which.has("ausgang"):
		for w in [1, 2, 3, 4]:
			await room("ausgang_w%d" % w, EXIT, w, 3)
			await snap("ausgang_w%d" % w, true, around(v(5, 2), 3, 3), false)

	if all or which.has("strich"):
		# waagerecht: Echo im Pinselpunkt, Strich über das Wasser; Inky und ein
		# zweites Echo stehen auf dem Strich
		await room("strich_waagerecht", BRIDGE, 4, 3)
		await aim(v(2, 3))
		await snap("strich_vorschau", true, around(v(4, 3), 8, 4), false)
		await touch(s.cell_screen(v(2, 3)), false)
		await settle()
		await tap(v(4, 2))
		await settle()
		await drag(v(6, 2))
		await settle()
		await snap("strich_waagerecht", true, around(v(4, 3), 8, 4), false)
		# eine Zelle: nur das Endbild
		await room("strich_eine_zelle", ONE, 4, 3)
		await drag(v(2, 3))
		await settle()
		await tap(v(3, 2))
		await settle()
		await snap("strich_eine_zelle", true, around(v(3, 3), 6, 4), false)
		# nach links gespiegelt
		await room("strich_links", LEFT, 4, 3)
		await drag(v(7, 3))
		await settle()
		await tap(v(5, 2))
		await settle()
		await snap("strich_links", true, around(v(5, 3), 8, 4), false)
		# nach oben: Bambus-Leiter aus Tusche, Inky klettert
		await room("strich_hoch", LADDER, 4, 3)
		await aim(v(3, 4))
		await snap("strich_hoch_vorschau", true, around(v(3, 3), 5, 5), false)
		await touch(s.cell_screen(v(3, 4)), false)
		await settle()
		await snap("strich_hoch", true, around(v(3, 3), 5, 5), false)
		await tap(v(3, 2))
		await settle()
		await snap("strich_hoch_inky", true, around(v(3, 3), 5, 5), false)
		# Pinselpunkt in der Luft: das Echo steht auf dem Sockel
		await room("strich_luft", AIR, 4, 3)
		await drag(v(3, 3))
		for i in 600:
			await process_frame
			var p: float = s.current_room().stroke_layer.progress(v(3, 3))
			if p > 0.4:
				break
		await snap("strich_luft_aufziehen", true, around(v(5, 3), 8, 3), false)
		await settle()
		await snap("strich_luft", true, around(v(5, 3), 8, 3), false)
		# Tusche-Leiter neben echtem Bambus
		await room("leiter_bambus", BAMBOO, 4, 3)
		for c: Vector2i in [v(4, 4), v(2, 4), v(4, 4), v(2, 4), v(4, 4), v(1, 4)]:
			await tap(c)
			await settle()
		await drag(v(3, 4))
		await settle()
		await snap("leiter_neben_bambus", true, around(v(4, 3), 7, 5), false)

	if all or which.has("licht"):
		for w in [4, 1]:
			await room("licht_w%d" % w, LAMP, w, 3)
			# links ein Echo unter der Lampe (nur dieses Stück beleuchtet bis zum
			# Echo), rechts frei bis zum Boden
			await drag(v(3, 4))
			await settle()
			await snap("lichtkegel_w%d" % w, true, around(v(4, 3), 8, 5), false)
		await room("licht_eine", "#######\n#.l...#\n#.....#\n#.#...#\n#S...E#\n#######", 4, 3)
		await snap("lichtkegel_eine_zelle", true, around(v(2, 2), 4, 4), false)

	if all or which.has("wind"):
		await room("wind_rechts", WIND, 3, 3, "# wind: 1\n")
		check_fan("Probe rechts")
		await wait(2.0)
		await snap("faecher_rechts", true, around(v(4, 3), 10, 5), false)
		await room("wind_links", WIND, 3, 3, "# wind: -1\n")
		check_fan("Probe links")
		await wait(2.0)
		await snap("faecher_links", true, around(v(5, 3), 10, 5), false)
		await room("wind_w1", WIND, 1, 3, "# wind: 1\n")
		await wait(2.5)
		await snap("windwellen_w1", true, around(v(4, 3), 10, 5), false)
		await room("wind_w2_links", WIND, 2, 3, "# wind: -1\n")
		await wait(2.5)
		await snap("windwellen_w2_links", true, around(v(5, 3), 10, 5), false)
		var bad := 0
		for f: String in ["w03_09_01", "w03_09_02", "w03_09_03"]:
			await room_file("res://levels/rooms/%s.txt" % f, 3)
			if not check_fan(f):
				bad += 1
			await wait(1.5)
			await snap("windraum_" + f, true)
		print("FAN: %d Räume abgeschnitten" % bad)
		# Erklärkarten Wind
		for id: String in ["wind_rechts", "wind_links"]:
			await room("karte_" + id, WIND, 3, 3, "# wind: %d\n# note: %s\n" % [1 if id == "wind_rechts" else -1, id])
			s._show_notes()
			await wait(0.6)
			await snap("karte_" + id, true, Rect2i(0, 0, 540, 560), false)
	quit(0)
