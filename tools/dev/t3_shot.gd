extends SceneTree

## Bilder zu Lauf T3, Teil A: die nachgebesserte Darstellung von Welt 4 (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor, siehe tools/dev/run_shots_t3.sh)
##   godot --path game --script res://../tools/dev/t3_shot.gd [-- doc] [haken|nass|stufen|schleier|pfeil|tipp|tod|karten]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t1/, fixtures_t2/ und
## fixtures_t3/, gezeigt im Thema von Welt 4.
## Ergebnis: build/t3_shot/<name>.png; mit `doc` nach docs/screenshots/t3/<name>.png.
## Abschnitt `karten` schreibt außerdem die Platzhalterbilder der Erklärkarten
## `nass_schieben`, `haken` und `wolke` nach game/textures/notes/<id>.png (480 x 300).

const OUT := "res://../build/t3_shot/"
const DOC := "res://../docs/screenshots/t3/"
const FIX1 := "res://../tools/dev/fixtures_t1/"
const FIX2 := "res://../tools/dev/fixtures_t2/"
const FIX3 := "res://../tools/dev/fixtures_t3/"
const NOTES := "res://textures/notes/"
const SECTIONS := ["haken", "nass", "stufen", "schleier", "pfeil", "tipp", "tod", "karten"]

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

func store(name: String, img: Image, half := false) -> void:
	img.save_png(OUT + name + ".png")
	if doc_too:
		if half:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, crop := Rect2i(), half := false) -> void:
	store(name, await grab(crop), half)

## Mehrere gleich hohe Bilder nebeneinander, mit schmalem hellen Steg.
func sheet(name: String, images: Array) -> void:
	if images.is_empty():
		return
	var gap := 6
	var w := 0
	var h := 0
	for img: Image in images:
		w += img.get_width() + gap
		h = maxi(h, img.get_height())
	var out := Image.create(w - gap, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(1, 1, 1))
	var x := 0
	for img: Image in images:
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, 0))
		x += img.get_width() + gap
	store(name, out)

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
		s.hud.set_tip("")
	await wait(0.35)

func fixture(name: String, world := 4) -> void:
	await room_file(FIX1 + name + ".txt", world)

func fixture2(name: String, world := 4) -> void:
	await room_file(FIX2 + name + ".txt", world)

func fixture3(name: String, world := 4, notes := false) -> void:
	await room_file(FIX3 + name + ".txt", world, notes)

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

## Skin wählen, als wäre er frei.
func wear(id: String) -> void:
	(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
	gs.settings["skin"] = id

## Ausschnitt um eine Zelle (Fensterpixel), `w` x `h` Zellen.
func around(cell: Vector2i, w: float, h: float, shift := Vector2.ZERO) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * s.cell_screen(cell) + shift * px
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

func top_half() -> Rect2i:
	return Rect2i(0, 0, root.size.x, int(root.size.y * 0.55))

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
	gs.save_path = "res://../build/t3-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = "schwarz"
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(1080, 2400)

	var all := true
	for name: String in SECTIONS:
		all = all and not args.has(name)

	if all or args.has("haken"):
		wear("schwarz")
		await fixture2("haken")
		await snap("haken_1_leer", field())
		var a: Image = await grab(around(v(3, 1), 4, 3.4, Vector2(0.5, 0.6)))
		await play([["t", [3, 1]]])
		await snap("haken_2_belastet_nass", field())
		var b: Image = await grab(around(v(3, 1), 4, 3.4, Vector2(0.5, 0.6)))
		await play([["t", [4, 1]]])
		await snap("haken_3_beide", field())
		var c: Image = await grab(around(v(3, 1), 4, 3.4, Vector2(0.5, 0.6)))
		sheet("haken_nah_leer_belastet_beide", [a, b, c])

	if all or args.has("nass"):
		# Inky, nasses Echo (im Regen), trockenes Echo (unter dem Dach) nebeneinander
		var near: Array = []
		for id: String in ["schwarz", "regen", "bleistift", "tusche"]:
			wear(id)
			await fixture3("nass_trocken")
			await play([["m", 1], ["t", [4, 3]], ["t", [3, 3]]])
			if id == "schwarz" or id == "regen":
				await snap("nass_echo_%s" % id, field())
			near.append(await grab(around(v(3, 3), 4.2, 2.4, Vector2(0, -0.35))))
		sheet("nass_echo_nah_vier_skins", near)
		# ein Stil-Skin: Die Form bleibt in Tintenschwarz
		wear("radiert")
		await fixture3("nass_trocken")
		await play([["m", 1], ["t", [4, 3]], ["t", [3, 3]]])
		await snap("nass_echo_stil_kuli_nah", around(v(3, 3), 4.2, 2.4, Vector2(0, -0.35)))
		# Welt 5, `wet: on`: unverändert
		wear("regen")
		await fixture3("nass_ohne_regen", 5)
		await play([["t", [3, 1]], ["m", 1]])
		await snap("nass_welt5_unveraendert_nah", around(v(3, 1), 5, 2.6))
		wear("schwarz")

	if all or args.has("stufen"):
		wear("schwarz")
		for spec: Array in [["dunkel", 2, 1], ["dunkel_rand", 3, 2], ["dunkel_4", 4, 3]]:
			var k: int = spec[1]
			if int(spec[2]) == 1:
				await fixture("dunkel")
			elif int(spec[2]) == 2:
				await fixture2("dunkel_rand")
			else:
				await fixture3(str(spec[0]))
			var shots: Array = []
			var dir := 1
			for i in k:
				shots.append(await grab(field()))
				if i < k - 1:
					var before: Vector2i = s.state.player
					await play([["m", dir]])
					if s.state.player == before:
						dir = -dir
						await play([["m", dir]])
					dir = -dir
			await play([["m", dir]])
			shots.append(await grab(field()))
			sheet("dunkel_stufen_dark%d" % k, shots)
		# nah: die vier Bilder bei dark 4
		await fixture3("dunkel_4")
		var near4: Array = []
		for i in 4:
			near4.append(await grab(around(v(7, 1), 3.2, 2.2)))
			if i < 3:
				await play([["m", 1 if i % 2 == 0 else -1]])
		sheet("dunkel_stufen_dark4_nah", near4)
		# mit Echo auf der Zelle und Inky daneben
		await fixture("dunkel")
		await play([["m", 1], ["t", [6, 1]], ["m", 1]])
		await snap("dunkel_stufe_mit_echo_und_inky", field())

	if all or args.has("schleier"):
		wear("schwarz")
		await fixture("wolke")
		await snap("regenschleier_wolke", field())
		await snap("regenschleier_wolke_nah", around(v(3, 1), 6, 4))
		await play([["m", 1], ["m", 1], ["t", [3, 2]]])
		await snap("regenschleier_wolke_inky_echo", field())
		await fixture("regen_dach")
		await snap("regenschleier_ueberall", field())
		await play([["t", [3, 3]], ["m", 1]])
		await snap("regenschleier_ueberall_echo", field())
		await fixture("regen_dach", 1)
		await snap("regenschleier_ueberall_welt1", field())

	if all or args.has("pfeil"):
		wear("schwarz")
		await fixture3("nass_schieben")
		await play([["t", [4, 2]], ["m", 1]])
		await wait(0.3)
		await snap("pfeil_nass_schieben", field())
		var p1: Image = await grab(around(v(4, 2), 4.4, 2.6, Vector2(-0.3, -0.3)))
		await play([["m", 1]])
		await wait(0.3)
		var p2: Image = await grab(around(v(4, 2), 4.4, 2.6, Vector2(-0.3, -0.3)))
		await put_inky(v(6, 2))
		await wait(0.3)
		var p3: Image = await grab(around(v(4, 2), 4.4, 2.6, Vector2(1.0, -0.3)))
		sheet("pfeil_nah_vorher_nachher_von_rechts", [p1, p2, p3])
		wear("regen")
		await fixture3("nass_schieben")
		await play([["t", [4, 2]], ["m", 1]])
		await wait(0.3)
		await snap("pfeil_nass_schieben_rot_nah", around(v(4, 2), 4.4, 2.6, Vector2(-0.3, -0.3)))
		await fixture3("nass_ohne_regen", 5)
		await play([["t", [3, 1]], ["m", 1]])
		await wait(0.3)
		await snap("pfeil_welt5_nah", around(v(3, 1), 5, 2.6))
		wear("schwarz")

	if all or args.has("tipp"):
		wear("schwarz")
		await fixture3("nass_schieben_3", 4, true)
		await wait(0.4)
		await snap("tipp_1_karte_beim_betreten", Rect2i(), true)
		await play([["t", [4, 2]]])
		await wait(0.4)
		await snap("tipp_2_tipp_oben_mitte", Rect2i(), true)
		await snap("tipp_2_tipp_oben_mitte_nah", top_half())
		await play([["m", 1]])   # Inky (2, 2) neben dem Echo (4, 2): noch kein Schub
		await wait(0.3)
		await snap("tipp_3_mit_pfeil", top_half())
		await play([["m", 1]])
		await wait(0.4)
		await snap("tipp_4_nach_dem_schub_weg", top_half())

	if all or args.has("tod"):
		for id: String in ["regen", "bleistift"]:
			wear(id)
			await fixture("regen_dach")
			await play([["m", 1], ["m", 1]])
			var before: Image = await grab(around(v(2, 3), 4, 2.6, Vector2(0, -0.3)))
			act(["m", -1])
			var melt: Array = [before]
			for f: int in [0, 2, 3, 5]:
				if await until_frame("TodRegen", f):
					melt.append(await grab(around(v(2, 3), 4, 2.6, Vector2(0, -0.3))))
			await settle()
			sheet("tod_regen_%s" % id, melt)
			# die Dunkelheit nimmt Inkys Zelle
			await fixture("dunkel")
			await put_inky(v(6, 1))
			await play([["m", 1]])
			var alive: Image = await grab(around(v(7, 1), 3.4, 2.4))
			act(["t", [5, 1]])
			var close: Array = [alive]
			for f: int in [0, 1, 2, 3, 4, 5]:
				if await until_frame("TodDunkel", f):
					close.append(await grab(around(v(7, 1), 3.4, 2.4)))
			await settle()
			sheet("tod_dunkel_%s" % id, close)
		wear("schwarz")
		await fixture("dunkel")
		await put_inky(v(6, 1))
		await play([["m", 1]])
		act(["t", [5, 1]])
		var black: Array = []
		for f: int in [0, 2, 3, 4, 5]:
			if await until_frame("TodDunkel", f):
				black.append(await grab(around(v(7, 1), 3.4, 2.4)))
		await settle()
		sheet("tod_dunkel_schwarz", black)

	if all or args.has("karten"):
		wear("schwarz")
		# Nass schieben: Inky neben dem nassen Echo, der Pfeil zeigt den Schub
		await fixture3("nass_schieben")
		await play([["t", [4, 2]], ["m", 1], ["m", 1]])   # Inky (1, 2) -> (3, 2), direkt neben dem Echo
		await wait(0.3)
		await card("nass_schieben", Vector2(3.9, 1.55), 4.6)
		# Haken: das hängende Echo und der Haken ganz im Bild
		await fixture2("haken")
		await play([["t", [3, 1]]])
		await card("haken", Vector2(3.3, 1.75), 5.6)
		# Wolke: die ganze Wolke, der Regen darunter, Inky und ein Echo
		await fixture("wolke")
		await play([["m", 1], ["t", [3, 3]]])
		await card("wolke", Vector2(3.0, 1.5), 6.6)
	gs.settings["skin"] = "schwarz"
	quit(0)
