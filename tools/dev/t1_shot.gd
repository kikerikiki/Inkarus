extends SceneTree

## Bilder zu Lauf T1, T1.2: die Mechaniken von Welt 4 „Regen“ (nur mit Fenster).
##   godot --path game --script res://../tools/dev/t1_shot.gd [-- doc] [regen|verlauf|wolke|weich|blatt|dunkel|vorschau|ruhig|tod]
##   godot --path game --script res://../tools/dev/t1_shot.gd -- [doc] room res://levels/rooms/<id>.txt <name> [welt]
## Ohne Auswahl alle Abschnitte. Die Räume sind die Fixtures aus
## tools/dev/fixtures_t1/. Mit `room` nur der genannte Raum (Anfangsstand,
## Thema der Welt `welt`, Vorgabe 1) als <name>.png.
## Ergebnis: build/t1_shot/<name>.png; mit `doc` in halber Größe nach
## docs/screenshots/t1/<name>.png.

const OUT := "res://../build/t1_shot/"
const DOC := "res://../docs/screenshots/t1/"
const FIX := "res://../tools/dev/fixtures_t1/"
const SECTIONS := ["regen", "verlauf", "wolke", "weich", "blatt", "dunkel", "vorschau", "ruhig", "tod"]

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node

func _init() -> void:
	_run()

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, crop := Rect2i(), half := true) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	img.save_png(OUT + name + ".png")
	if doc_too:
		if half:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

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

func fixture(name: String, world := 1, notes := false) -> void:
	await room_file(FIX + name + ".txt", world, notes)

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

func release(cell: Vector2i) -> void:
	await touch(s.cell_screen(cell), false)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

## Aktionen wie in solutions.json: ["m", dx], ["c", dy], ["t", [x, y]], ["s", [x, y]].
func act(a: Array) -> void:
	match a[0]:
		"m":
			s.act_walk([["m", int(a[1])]])
		"c":
			s.act_walk([["c", int(a[1])]])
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

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t1-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)

	var at := args.find("room")
	if at >= 0:
		if args.size() < at + 3:
			print("room braucht: <pfad> <name> [welt]")
			quit(1)
			return
		var world := int(args[at + 3]) if args.size() > at + 3 and args[at + 3].is_valid_int() else 1
		await room_file(args[at + 1], world)
		await snap(args[at + 2])
		await snap(args[at + 2] + "_feld", field(), false)
		quit(0)
		return

	var all := true
	for name: String in SECTIONS:
		all = all and not args.has(name)

	if all or args.has("regen"):
		# Regen und Dächer, Zähler über Inky und Echo
		await fixture("regen_dach")
		await snap("regen_start")
		await snap("regen_start_feld", field(), false)
		await play([["t", [3, 3]]])
		await snap("regen_echo_2", field(), false)
		await play([["m", 1]])
		await snap("regen_echo_1_inky_1", field(), false)
		# anderes Thema: nichts hängt an Welt 1
		await fixture("regen_dach", 3)
		await play([["t", [3, 3]]])
		await snap("regen_welt3", field(), false)
		await fixture("regen_dach", 2)
		await play([["t", [3, 3]]])
		await snap("regen_welt2")
		# Block, Schiff und Echo auf Echo als Dach
		await fixture("regen_objekte")
		await play([["t", [3, 1]], ["m", 1]])
		await snap("regen_objekte", field(), false)
		# andere Werte von rain: selbst gezeichnete Schildchen
		await fixture("regen_5")
		await play([["t", [3, 2]]])
		await snap("regen_zaehler_5", field(), false)
		await fixture("regen_7")
		await play([["t", [3, 2]]])
		await snap("regen_zaehler_7", field(), false)
		# mit Erklärkarte: kein Regen unter Karte oder Kopfzeile
		await fixture("regen_dach", 1, true)
		s.hud.show_notes(PackedStringArray(["letztes"]))
		await wait(0.6)
		await snap("regen_karte")

	if all or args.has("verlauf"):
		# Ein Echo verläuft: Zähler 2, 1, dann die sechs Bilder
		await fixture("regen_verlaeuft")
		await play([["t", [4, 2]]])
		await snap("verlauf_1_zwei", around(v(4, 2), 6, 3.4), false)
		await play([["m", 1]])
		await snap("verlauf_2_eins", around(v(4, 2), 6, 3.4), false)
		act(["m", -1])
		var n := 3
		var seen := -1
		for i in 900:
			await process_frame
			var fx: Node = s.current_room()._objects.get_node_or_null("Verlaeuft")
			if fx != null and fx.frame != seen and fx.frame in [1, 3, 5]:
				seen = fx.frame
				await snap("verlauf_%d_bild%d" % [n, seen + 1], around(v(4, 2), 6, 3.4), false)
				n += 1
			if fx == null and seen >= 0:
				break
		await settle()
		await snap("verlauf_6_weg", around(v(4, 2), 6, 3.4), false)
		await snap("verlauf_tinte_zurueck", Rect2i(0, 0, 540, 420), false)
		# Platzregen: rain 1, das Echo verläuft noch im selben Zug
		await fixture("regen_1")
		await aim(v(4, 2))
		await snap("verlauf_platzregen_vorschau", around(v(4, 2), 6, 3.4), false)
		await release(v(4, 2))
		await settle()

	if all or args.has("wolke"):
		await fixture("wolke")
		await snap("wolke_start")
		await snap("wolke_start_feld", field(), false)
		await play([["m", 1]])
		await snap("wolke_zieht", field(), false)
		await play([["m", 1]])
		await snap("wolke_ueber_inky", field(), false)
		# nach rechts bis zum Stopper: Die Wolke wird gehalten und ruckt an
		await fixture("wolke")
		s.state.player = v(6, 3)
		s._place_player()
		s.sync_board()
		await play([["m", -1], ["m", 1]])
		await snap("wolke_vor_dem_stopper", field(), false)
		act(["m", 1])
		var rl0: Node = s.current_room().rain_layer
		for i in 600:
			await process_frame
			if rl0.nudges > 0 and rl0.cloud_drawn_col() > float(rl0.cloud_col()) + 0.08:
				break
		await snap("wolke_am_stopper_ruck", field(), false)
		await settle()
		await snap("wolke_am_stopper", field(), false)
		await fixture("wolke", 3)
		await play([["t", [3, 2]]])
		await snap("wolke_welt3", field(), false)

	if all or args.has("weich"):
		await fixture("weichpapier")
		await snap("weichpapier_1_heil", field(), false)
		await play([["m", 1], ["m", 1]])
		await snap("weichpapier_2_belastet", field(), false)
		act(["m", 1])
		for i in 600:
			await process_frame
			if s.current_room().paper_at(v(3, 2)).tearing():
				break
		await snap("weichpapier_3_reisst", field(), false)
		await settle()
		await snap("weichpapier_4_gerissen", field(), false)
		await snap("weichpapier_4_gerissen_nah", around(v(4, 2), 4, 3), false)
		# Echo als Last
		await fixture("weichpapier")
		await play([["t", [3, 1]]])
		await snap("weichpapier_echo", field(), false)

	if all or args.has("blatt"):
		await fixture("loeschblatt")
		await snap("loeschblatt_1_leer", field(), false)
		await play([["t", [4, 2]], ["t", [3, 2]]])
		await snap("loeschblatt_2_gebunden", field(), false)
		await snap("loeschblatt_2_gebunden_nah", around(v(4, 2), 4, 3), false)
		await snap("loeschblatt_tinte", Rect2i(0, 0, 540, 420), false)

	if all or args.has("dunkel"):
		await fixture("dunkel")
		await snap("dunkel_1_start", field(), false)
		await play([["m", 1]])
		await snap("dunkel_2_ansage", field(), false)
		act(["t", [6, 1]])
		await wait(0.42)
		await snap("dunkel_3_schritt_blendet_ein", field(), false)
		await settle()
		await snap("dunkel_4_schritt", field(), false)
		await play([["m", -1]])
		await snap("dunkel_5_ansage_am_echo", field(), false)
		act(["m", -1])
		await wait(0.34)
		await snap("dunkel_6_echo_gefressen", field(), false)
		await settle()
		await snap("dunkel_7_danach", field(), false)
		await snap("dunkel_7_tinte_verloren", Rect2i(0, 0, 540, 420), false)
		await fixture("dunkel_regen", 2)
		await play([["m", 1], ["m", 1]])
		await snap("dunkel_regen", field(), false)

	if all or args.has("vorschau"):
		await fixture("regen_dach")
		await play([["m", 1]])
		await aim(v(3, 3))
		await snap("vorschau_nass", field(), false)
		await release(v(2, 3))
		await aim(v(4, 3))
		await snap("vorschau_trocken", field(), false)
		await release(v(2, 3))
		await fixture("regen_5")
		await aim(v(3, 2))
		await snap("vorschau_nass_rain5", field(), false)
		await release(v(1, 2))

	if all or args.has("ruhig"):
		gs.settings["reduce_motion"] = true
		await fixture("regen_dach")
		await play([["t", [3, 3]]])
		var rl: Node = s.current_room().rain_layer
		var frames := {}
		for i in 40:
			await process_frame
			frames[rl.rain_frame()] = true
		print("RUHIG: Regenbilder in 40 Bildern: ", frames.keys())
		await snap("ruhig_regen", field(), false)
		await fixture("wolke")
		await play([["m", 1]])
		await snap("ruhig_wolke", field(), false)
		await fixture("dunkel")
		await play([["m", 1]])
		await snap("ruhig_dunkel_ansage", field(), false)
		gs.settings["reduce_motion"] = false

	if all or args.has("tod"):
		# Tod im Regen: Inky zerfließt (Platzhalter)
		await fixture("regen_dach")
		await play([["m", 1], ["m", 1]])
		await snap("tod_regen_0_letzter_tropfen", field(), false)
		act(["m", -1])
		for i in 600:
			await process_frame
			if s.current_room()._objects.get_node_or_null("Zerfliesst") != null:
				break
		await wait(0.12)
		await snap("tod_regen_1", field(), false)
		await wait(0.15)
		await snap("tod_regen_2", field(), false)
		await settle()
		# Tod in der Dunkelheit: Sie nimmt die Zelle, in der Inky steht
		await fixture("dunkel")
		s.state.player = v(6, 1)
		s._place_player()
		s.sync_board()
		await play([["m", 1]])
		await snap("tod_dunkel_0_ansage", field(), false)
		act(["t", [5, 1]])
		for i in 600:
			await process_frame
			if s.state.dead and s.current_room().dark_layer.alpha_of(v(7, 1)) > 0.3:
				break
		await snap("tod_dunkel_1", field(), false)
		await settle()
	quit(0)
