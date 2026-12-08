extends SceneTree

## Bilder zu Lauf T2, Auftrag 4: die neue Grafik von Welt 4 „Regen“ (nur mit Fenster).
##   godot --path game --script res://../tools/dev/t2_shot.gd [-- doc] [haken|nass|wolke|dunkel|weich|blatt|tod|ende|hintergrund|vorhang|karten]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t1/ und fixtures_t2/,
## gezeigt im Thema von Welt 4.
## Ergebnis: build/t2_shot/<name>.png; mit `doc` nach docs/screenshots/t2/<name>.png.
## Abschnitt `karten` schreibt außerdem die Platzhalterbilder der sechs
## Erklärkarten nach game/textures/notes/<id>.png (480 x 300).

const OUT := "res://../build/t2_shot/"
const DOC := "res://../docs/screenshots/t2/"
const FIX1 := "res://../tools/dev/fixtures_t1/"
const FIX2 := "res://../tools/dev/fixtures_t2/"
const NOTES := "res://textures/notes/"
const SECTIONS := ["haken", "nass", "wolke", "dunkel", "weich", "blatt", "tod", "ende", "hintergrund", "vorhang", "karten"]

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

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, crop := Rect2i(), half := false) -> void:
	var img: Image = await grab(crop)
	img.save_png(OUT + name + ".png")
	if doc_too:
		if half:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

## Platzhalterbild einer Erklärkarte: Ausschnitt 8:5 um `cell`, `w` Zellen breit.
func card(id: String, cell: Vector2, w: float) -> void:
	var tf := root.get_final_transform()
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * (s.cell_screen(Vector2i(0, 0)) + cell * PuzzleGrid.CELL_SIZE * s.zoom)
	var size := Vector2(w, w * 300.0 / 480.0) * px
	var img: Image = await grab(Rect2i(Rect2(c - size * 0.5, size)).intersection(Rect2i(Vector2i.ZERO, root.size)))
	img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
	img.save_png(NOTES + id + ".png")
	img.save_png(OUT + "karte_" + id + ".png")
	if doc_too:
		img.save_png(DOC + "karte_" + id + ".png")
	print("Karte: ", id)

func wait(t: float) -> void:
	await create_timer(t).timeout

func room_file(path: String, world: int, notes := false) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.9)
	s = current_scene
	if not notes:
		s.hud.hide_notes()
	await wait(0.35)

func fixture(name: String, world := 4) -> void:
	await room_file(FIX1 + name + ".txt", world)

func fixture2(name: String, world := 4) -> void:
	await room_file(FIX2 + name + ".txt", world)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

## Aktionen wie in solutions.json: ["m", dx], ["t", [x, y]], ["s", [x, y]].
func act(a: Array) -> void:
	match a[0]:
		"m":
			s.act_walk([["m", int(a[1])]])
		"t":
			s.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s":
			s.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))

func play(actions: Array) -> void:
	for a: Array in actions:
		act(a)
		await settle()

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func put_inky(cell: Vector2i) -> void:
	s.state.player = cell
	s._place_player()
	s.sync_board()
	await process_frame

## Ausschnitt um eine Zelle (Fensterpixel), `w` x `h` Zellen.
func around(cell: Vector2i, w: float, h: float) -> Rect2i:
	var tf := root.get_final_transform()
	var c: Vector2 = tf * s.cell_screen(cell)
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var r := Rect2(c - Vector2(w, h) * px * 0.5, Vector2(w, h) * px)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, root.size))

## Das ganze Spielfeld mit etwas Rand.
func field() -> Rect2i:
	var d = s.data
	var tf := root.get_final_transform()
	var a: Vector2 = tf * s.cell_screen(v(0, 0))
	var b: Vector2 = tf * s.cell_screen(v(d.cols - 1, d.rows - 1))
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var r := Rect2(a - Vector2(px, px) * 0.75, b - a + Vector2(px, px) * 2.5)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, root.size))

func head() -> Rect2i:
	return Rect2i(0, 0, root.size.x, int(root.size.y * 0.3))

## Wartet, bis der Streifen `node_name` im Raum auf Bild `frame` steht.
func until_frame(node_name: String, frame: int) -> bool:
	for i in 900:
		await process_frame
		var fx: Node = s.current_room()._objects.get_node_or_null(node_name)
		if fx != null and not fx.is_queued_for_deletion() and fx.frame >= frame:
			return true
	return false

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t2-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var bd: GDScript = load("res://scripts/puzzle/level_backdrop.gd")
	root.size = Vector2i(540, 1200)

	var all := true
	for name: String in SECTIONS:
		all = all and not args.has(name)

	if all or args.has("haken"):
		await fixture2("haken")
		await snap("haken_1_leer", field())
		await snap("haken_1_leer_nah", around(v(3, 1), 4, 3))
		await play([["t", [3, 1]]])
		await snap("haken_2_belastet_nass", field())
		await snap("haken_2_belastet_nass_nah", around(v(3, 1), 4, 3))
		await play([["t", [4, 1]]])
		await snap("haken_3_beide", field())
		await snap("haken_3_beide_nah", around(v(3, 2), 5, 4))
		await fixture2("haken", 1)
		await play([["t", [3, 1]]])
		await snap("haken_welt1", field())

	if all or args.has("nass"):
		await fixture("regen_dach")
		await play([["t", [3, 3]], ["t", [5, 3]]])
		await snap("echo_nass", field())
		await snap("echo_nass_nah", around(v(4, 3), 5, 2.6))
		await fixture("regen_dach", 1)
		await play([["t", [3, 3]], ["t", [5, 3]]])
		await snap("echo_nass_welt1_nah", around(v(4, 3), 5, 2.6))

	if all or args.has("wolke"):
		await fixture("wolke")
		await snap("wolke_regenschleier", field())
		await snap("wolke_regenschleier_nah", around(v(3, 1), 6, 4))
		await snap("wolken_stopper_nah", around(v(7, 0), 3, 2))
		await play([["m", 1], ["m", 1], ["t", [3, 2]]])
		await snap("wolke_ueber_inky_echo", field())
		await fixture("wolke", 1)
		await snap("wolke_regenschleier_welt1", field())
		await fixture("regen_dach")
		await snap("regen_ueberall_schleier", field())

	if all or args.has("dunkel"):
		await fixture2("dunkel_rand")
		await snap("dunkel_1_rand", field())
		await snap("dunkel_1_rand_nah", around(v(5, 1), 4, 3.4))
		await play([["m", 1], ["m", 1]])
		await snap("dunkel_2_ansage", field())
		await snap("dunkel_2_ansage_nah", around(v(5, 1), 4, 3.4))
		act(["t", [4, 2]])
		var dl: Node = s.current_room().dark_layer
		for i in 900:
			await process_frame
			if dl.eating(v(4, 1)) and dl.alpha_of(v(4, 1)) > 0.35:
				break
		await snap("dunkel_3_frisst", field())
		await settle()
		await snap("dunkel_4_gewachsen", field())
		# ein Echo wird gefressen: die Zelle bleibt hell
		await fixture("dunkel")
		await play([["m", 1], ["t", [6, 1]], ["m", -1]])
		await snap("dunkel_5_ansage_am_echo", field())
		act(["m", -1])
		dl = s.current_room().dark_layer
		for i in 900:
			await process_frame
			if dl.snaps > 0 and dl._snaps.has(v(6, 1)) and float(dl._snaps[v(6, 1)][0]) > 2.0:
				break
		await snap("dunkel_6_frisst_echo", field())
		await settle()
		await snap("dunkel_7_echo_weg", field())
		await snap("dunkel_7_tinte_verloren", head())
		await fixture("dunkel_regen")
		await play([["m", 1], ["m", 1]])
		await snap("dunkel_regen", field())

	if all or args.has("weich"):
		await fixture("weichpapier")
		await snap("weichpapier_1_heil", field())
		await snap("weichpapier_1_heil_nah", around(v(4, 2), 4, 3))
		await play([["m", 1], ["m", 1]])
		await snap("weichpapier_2_belastet", field())
		await play([["m", 1]])
		await snap("weichpapier_3_gerissen", field())
		await snap("weichpapier_3_gerissen_nah", around(v(4, 2), 4, 3))
		await fixture("weichpapier", 1)
		await snap("weichpapier_welt1_nah", around(v(4, 2), 4, 3))

	if all or args.has("blatt"):
		await fixture("loeschblatt")
		await play([["t", [4, 2]], ["t", [3, 2]]])
		await snap("loeschblatt_gebunden")
		await snap("loeschblatt_gebunden_feld", field())
		await snap("loeschblatt_kopfzeile", head())
		await play([["m", 1], ["m", 1], ["m", 1]])
		await snap("loeschblatt_kopfzeile_spaeter", head())

	if all or args.has("tod"):
		await fixture("regen_dach")
		await play([["m", 1], ["m", 1]])
		act(["m", -1])
		for f: int in [0, 2, 3, 5]:
			if await until_frame("TodRegen", f):
				await snap("tod_regen_bild%d" % (f + 1), around(v(2, 3), 5, 3))
		await settle()
		# die Dunkelheit nimmt Inkys Zelle
		await fixture("dunkel")
		await put_inky(v(6, 1))
		await play([["m", 1]])
		act(["t", [5, 1]])
		for f: int in [0, 2, 3, 5]:
			if await until_frame("TodDunkel", f):
				await snap("tod_dunkel_bild%d" % (f + 1), around(v(7, 1), 5, 3))
		await settle()
		# Inky geht selbst hinein
		await fixture("dunkel")
		await play([["m", 1], ["m", 1], ["m", 1]])
		await snap("tod_dunkel_vor_dem_schritt", around(v(6, 1), 5, 3))
		act(["m", 1])
		for f: int in [2, 4]:
			if await until_frame("TodDunkel", f):
				await snap("tod_dunkel_hinein_bild%d" % (f + 1), around(v(6, 1), 5, 3))
		await settle()

	if all or args.has("ende"):
		await fixture2("end_dunkel")
		await play([["m", 1], ["m", 1]])
		await snap("ende_0_vor_dem_dunkel", field())
		act(["m", 1])
		for f: int in [2, 3, 4]:
			if await until_frame("TodDunkel", f):
				await snap("ende_1_tod_dunkel_bild%d" % (f + 1), field())
		await until_frame("TodDunkel", 5)
		await wait(0.3)
		await snap("ende_2_traene_allein", field())
		await snap("ende_2_traene_allein_ganz")
		await snap("ende_2_traene_nah", around(v(6, 1), 4, 3))
		for i in 900:
			await process_frame
			if s.level_done:
				break
		await wait(1.6)
		await snap("ende_3_level_geschafft")

	if all or args.has("hintergrund"):
		var path := "res://levels/w04_05.level" if FileAccess.file_exists("res://levels/w04_05.level") \
			else FIX1 + "regen_dach.txt"
		for l: int in [1, 3, 6, 9, 11]:
			bd.dark_level_override = l
			await room_file(path, 4)
			await snap("hintergrund_level_%02d" % l, Rect2i(), true)
		# ein breiter Raum bei voller Deckkraft: Das Feld bleibt lesbar
		await fixture("wolke")
		await snap("hintergrund_level_11_wolke", Rect2i(), true)
		await fixture2("dunkel_rand")
		await snap("hintergrund_level_11_dunkel", Rect2i(), true)
		bd.dark_level_override = 0

	if all or args.has("vorhang"):
		await fixture("regen_dach")
		var w: Node = s.wipe
		var tw: Tween = s.create_tween()
		w.cover(tw)
		for mark: float in [0.25, 0.6]:
			for i in 600:
				await process_frame
				if w.covered() >= mark:
					break
			await snap("vorhang_zu_%02d" % int(mark * 100.0), Rect2i(), true)
		for i in 600:
			await process_frame
			if not tw.is_running():
				break
		w.reveal()
		for i in 600:
			await process_frame
			if w.covered() <= 0.55:
				break
		await snap("vorhang_auf_55", Rect2i(), true)
		await wait(0.6)

	if all or args.has("karten"):
		# Platzhalter der sechs Erklärkarten: je ein Ausschnitt der Mechanik
		await fixture("regen_dach")
		await play([["t", [3, 3]], ["m", 1]])
		await card("regen", Vector2(4.0, 2.75), 5.6)
		await fixture2("haken")
		await play([["t", [3, 1]]])
		await card("haken", Vector2(3.5, 2.3), 5.2)
		await fixture("weichpapier")
		await play([["m", 1], ["m", 1]])
		await card("weichpapier", Vector2(4.0, 2.0), 5.2)
		await fixture("loeschblatt")
		await play([["t", [4, 2]], ["t", [3, 2]]])
		await card("loeschblatt", Vector2(4.0, 2.3), 5.2)
		await fixture("wolke")
		await play([["m", 1]])
		await card("wolke", Vector2(3.0, 1.9), 6.0)
		await fixture2("dunkel_rand")
		await play([["m", 1], ["m", 1]])
		await card("dunkel", Vector2(5.0, 1.75), 5.2)
	quit(0)
