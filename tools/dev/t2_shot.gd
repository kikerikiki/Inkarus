extends SceneTree

## Bilder zu Lauf T2, Auftrag 4: die neue Grafik von Welt 4 „Regen“ (nur mit Fenster).
##   godot --path game --script res://../tools/dev/t2_shot.gd [-- doc] [haken|nass|wolke|dunkel|weich|blatt|tod|ende|hintergrund|vorhang|karten]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t1/ und fixtures_t2/,
## gezeigt im Thema von Welt 4.
## Ergebnis: build/t2_shot/<name>.png; mit `doc` nach docs/screenshots/t2/<name>.png.
## Abschnitt `karten` (Lauf N9, Strang K): erzeugt die Bilder ALLER Erklärkarten (480 x 300) aus
## Spielausschnitten, gesteuert von tools/dev/n9_karten.json (je Karte Raum, Welt, Vorzüge,
## Ausschnitt). Aufruf:
##   godot --path game --script res://../tools/dev/t2_shot.gd -- karten --ausgabe=<ABSOLUTER Ordner> [--nur=id1,id2] [--katalog=<anderer Katalog>]
## Ohne --ausgabe schreibt er nach game/textures/notes/<id>.png (die echten Kartenbilder). Mit
## `doc` zusätzlich nach docs/screenshots/t2/karte_<id>.png. Die HUD-Ebene bleibt aus, Tipp und
## Hinweis auch, damit nichts den Ausschnitt verdeckt.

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
		# Fensterpixel -> Bildpunkte (Windows-Skalierung: das Bild ist größer als root.size)
		var k := float(img.get_width()) / float(root.size.x)
		var r := Rect2(Vector2(crop.position) * k, Vector2(crop.size) * k)
		img = img.get_region(Rect2i(r).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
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

# ---------------------------------------------------------------- Erklärkarten (Lauf N9, K)

const KATALOG := "res://../tools/dev/n9_karten.json"
const ROOMS := "res://levels/rooms/"
const KARTE_FENSTER := Vector2i(1080, 1920)
var karten_aus := ""

func karten_pfad(raum: String) -> String:
	if raum.begins_with("fix:"):
		return "res://../tools/dev/" + raum.substr(4) + ".txt"
	return ROOMS + raum + ".txt"

## Alles, was den Ausschnitt verdecken könnte, aus: Kopfzeile, Knöpfe, Tipp, Hinweis, Klecks-Vorführung.
func karten_leer() -> void:
	s.hud.visible = false
	s.hud.set_tip("")
	var rm: Node = s.current_room()
	if rm.hint != null:
		rm.hint.visible = false

func act_c(a: Array) -> void:
	if a[0] == "c":
		s.act_walk([["c", int(a[1])]])
	else:
		act(a)

## Ausschnitt in Bruchteilen des Fensters: [Mitte x, Mitte y, Breite] (für Karten, die ein Teil der Bedienung zeigen).
func card_fenster(id: String, f: Array) -> void:
	var sz := Vector2(root.size)
	var w := float(f[2]) * sz.x
	var size := Vector2(w, w * 300.0 / 480.0)
	var c := Vector2(float(f[0]) * sz.x, float(f[1]) * sz.y)
	var r := Rect2i(Rect2(c - size * 0.5, size))
	await card_speichern(id, await grab(r))

func card_speichern(id: String, img: Image) -> void:
	img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
	img.save_png(karten_aus + id + ".png")
	if doc_too:
		img.save_png(DOC + "karte_" + id + ".png")
	print("Karte: ", id)

## Zoom des Raums ändern (der Raum füllt sonst den Schirm; für weite Ausschnitte muss er kleiner sein).
func zoom_to(z: float) -> void:
	var rm: Node = s.current_room()
	var center: Vector2 = s.get_viewport_rect().size * 0.5
	s.zoom = z
	s.world.scale = Vector2(z, z)
	s.world.position = center * (1.0 - z) - rm.position * z + s._room_shift()

func zelle_rect(cell: Vector2, w: float) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * (s.cell_screen(Vector2i(0, 0)) + cell * PuzzleGrid.CELL_SIZE * s.zoom)
	var size := Vector2(w, w * 300.0 / 480.0) * px
	return Rect2i(Rect2(c - size * 0.5, size))

func card_zelle(id: String, cell: Vector2, w: float) -> void:
	var r := zelle_rect(cell, w)
	var tries := 0
	while not Rect2i(Vector2i.ZERO, root.size).encloses(r) and tries < 14:
		zoom_to(s.zoom * 0.93)
		await process_frame
		r = zelle_rect(cell, w)
		tries += 1
	if tries > 0:
		await wait(0.3)
		r = zelle_rect(cell, w)
	if not Rect2i(Vector2i.ZERO, root.size).encloses(r):
		printerr("WARNUNG ", id, ": Ausschnitt ragt aus dem Fenster")
	print("   ", id, ": Zoom ", snappedf(s.zoom, 0.01), " (", tries, " Schritte kleiner)")
	await card_speichern(id, await grab(r.intersection(Rect2i(Vector2i.ZERO, root.size))))

func karten_lauf(args: PackedStringArray) -> void:
	karten_aus = NOTES
	var katalog := KATALOG
	var nur := PackedStringArray()
	for a: String in args:
		if a.begins_with("--ausgabe="):
			karten_aus = a.substr(10)
			if not karten_aus.ends_with("/"):
				karten_aus += "/"
		elif a.begins_with("--nur="):
			nur = a.substr(6).split(",")
		elif a.begins_with("--katalog="):
			katalog = a.substr(10)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(karten_aus))
	root.size = KARTE_FENSTER
	var cat: Array = JSON.parse_string(FileAccess.get_file_as_string(katalog))
	for e: Dictionary in cat:
		var id: String = e["id"]
		if not nur.is_empty() and not nur.has(id):
			continue
		await room_file(karten_pfad(String(e["raum"])), int(e["welt"]))
		s.hud.hide_notes()
		await wait(float(e.get("warte", 0.6)))
		for a: Array in e.get("vor", []):
			match String(a[0]):
				"!":   # Aktion ohne Abwarten (Bild mitten in der Bewegung)
					act_c(a[1])
				"u":   # warten, bis der Streifen a[1] auf Bild a[2] steht
					await until_frame(String(a[1]), int(a[2]))
				"w":
					await wait(float(a[1]))
				_:
					act_c(a)
					await settle()
		if e.has("inky"):
			await put_inky(v(int(e["inky"][0]), int(e["inky"][1])))
		if e.has("zielen"):
			# Wurfvorschau wie beim Ziehen: vom Finger auf Inky bis zur Zielzelle (blau = gültig, blass = ungültig)
			var z: Array = e["zielen"]
			var gst = s.input.gesture
			var from: Vector2 = s.grid.cell_center(s.state.player)
			var to: Vector2 = s.grid.cell_center(Vector2i(int(z[0]), int(z[1])))
			gst.begin(0, from, s.figure_at(from))
			gst.classify(s.state.player, s.state)
			gst.move(0, to)
			s.input.call("_preview")
			await wait(0.3)
		var sonder := String(e.get("sonder", ""))
		if sonder == "sterne":
			s.hud.visible = true
			s.hud.show_level_end(s.level_name(), [true, true, true] as Array[bool], [false, false, false] as Array[bool], true, false)
			await wait(2.6)
		else:
			karten_leer()
		await wait(float(e.get("danach", 0.4)))
		if e.has("fenster"):
			if sonder != "sterne":
				s.hud.visible = true
			await card_fenster(id, e["fenster"])
		else:
			var fk := Vector2.ZERO
			var bw := 6.0
			if e.has("zeige"):
				# Zellbereich [x0, y0, x1, y1] (einschließlich), der ganz zu sehen sein muss, plus Rand.
				var z: Array = e["zeige"]
				var rand := float(e.get("rand", 1.0))
				fk = Vector2((float(z[0]) + float(z[2])) * 0.5, (float(z[1]) + float(z[3])) * 0.5)
				bw = maxf(float(z[2]) - float(z[0]) + 1.0 + rand, (float(z[3]) - float(z[1]) + 1.0) * 1.6 + rand)
			if e.has("fokus"):
				fk = Vector2(float(e["fokus"][0]), float(e["fokus"][1]))
			if e.has("w"):
				bw = float(e["w"])
			await card_zelle(id, fk, bw)
		if e.get("voll", false):
			await snap("karte_voll_" + id)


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
		await karten_lauf(args)
	quit(0)
