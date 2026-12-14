extends SceneTree

## Bilder zu Lauf T3, Teil B: Welt 2 „Wüste“ als Wut (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t3b_shot.gd [-- doc] [glut|loeschen|riss|tod|neustart|fleck|welt|karte|look|karten|echt]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t3/, gezeigt im
## Thema von Welt 2. Ergebnis: build/t3b_shot/<name>.png; mit `doc` nach
## docs/screenshots/t3/welt2/<name>.png. Abschnitt `karten` schreibt die
## Platzhalterbilder der Erklärkarten `glut`, `glut_loeschen` und `risswand`
## nach game/textures/notes/<id>.png (480 x 300).

const OUT := "res://../build/t3b_shot/"
const DOC := "res://../docs/screenshots/t3/welt2/"
const FIX3 := "res://../tools/dev/fixtures_t3/"
const NOTES := "res://textures/notes/"
const SECTIONS := ["glut", "loeschen", "riss", "tod", "neustart", "fleck", "welt", "karte", "look", "karten", "echt"]
const ROOMS := "res://levels/rooms/"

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

func snap(name: String, crop := Rect2i(), half := false) -> void:
	store(name, await grab(crop), half)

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

func room_file(path: String, world: int) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.9)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.35)

func fixture(name: String, world := 2) -> void:
	await room_file(FIX3 + name + ".txt", world)

## Ein echter Raum aus game/levels/rooms/ (Welt 2).
func real(id: String) -> void:
	await room_file(ROOMS + id + ".txt", 2)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.6)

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

## Spielt die Züge; bricht dabei eine rissige Wand, gibt es ein Bild im
## Moment des Bruchs und eins nach dem Zug.
func has_rubble() -> bool:
	if layer() != null and layer().get_node_or_null("Rubble") != null:
		return true
	for c in s.effects.get_children():
		if str(c.name).begins_with("Rubble") and not c.is_queued_for_deletion():
			return true
	return false

func play_to_crack(actions: Array, name: String) -> void:
	var done := false
	var after := false
	for a: Array in actions:
		act(a)
		for i in 600:
			await process_frame
			if not done and has_rubble():
				await wait(0.08)
				await snap(name + "_bricht", field())
				done = true
			if not s._busy and not s.anim.visuals_busy():
				break
		await wait(0.3)
		if done and not after:
			await snap(name + "_nach_dem_bruch", field())
			after = true
	if not done:
		print("KEIN BRUCH: ", name)

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func wear(id: String) -> void:
	(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
	gs.settings["skin"] = id

func around(cell: Vector2i, w: float, h: float, shift := Vector2.ZERO) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * s.cell_screen(cell) + shift * px
	var r := Rect2(c - Vector2(w, h) * px * 0.5, Vector2(w, h) * px)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, root.size))

func field() -> Rect2i:
	var d = s.data
	var tf := root.get_final_transform()
	var a: Vector2 = tf * s.cell_screen(v(0, 0))
	var b: Vector2 = tf * s.cell_screen(v(d.cols - 1, d.rows - 1))
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var r := Rect2(a - Vector2(px, px) * 0.75, b - a + Vector2(px, px) * 2.5)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, root.size))

func layer() -> Node:
	return s.current_room().ember_layer

## Wartet, bis der Knoten `node_name` (in der Glut-Ebene oder unter den
## Effekten) existiert und, wenn er ein Streifen ist, auf Bild `frame` steht.
func until_node(node_name: String, frame := 0) -> bool:
	for i in 900:
		await process_frame
		var n: Node = null
		if layer() != null:
			n = layer().get_node_or_null(node_name)
		if n == null:
			for c in s.effects.get_children():
				if str(c.name).begins_with(node_name):
					n = c
		if n != null and not n.is_queued_for_deletion() and (not ("frame" in n) or n.frame >= frame):
			return true
	return false

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t3b-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = "schwarz"
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(1080, 2400)

	var all := true
	for name: String in SECTIONS:
		all = all and not args.has(name)

	if all or args.has("glut"):
		wear("schwarz")
		await fixture("glut_block")
		var near: Array = []
		await snap("glut_1_ruhig", field())
		near.append(await grab(around(v(4, 4), 5, 2.6, Vector2(0, -0.4))))
		await play([["t", [2, 2]]])
		await wait(0.2)
		await snap("glut_2_lodert", field())
		near.append(await grab(around(v(4, 4), 5, 2.6, Vector2(0, -0.4))))
		act(["s", [2, 2]])
		if await until_node("Frisst_5_4", 1):
			await snap("glut_3_frisst_mitten", field())
			near.append(await grab(around(v(4, 4), 5, 2.6, Vector2(0, -0.4))))
		await settle()
		await snap("glut_4_ausgebrannt", field())
		near.append(await grab(around(v(4, 4), 5, 2.6, Vector2(0, -0.4))))
		sheet("glut_nah_ruhig_lodert_frisst_ausgebrannt", near)
		await play([["t", [2, 2]]])
		await snap("glut_5_lodert_neben_block", field())
		await play([["s", [2, 2]]])
		await snap("glut_6_block_in_der_luecke", field())
		await snap("glut_6_block_in_der_luecke_nah", around(v(5, 4), 5, 2.6, Vector2(0, -0.4)))

	if all or args.has("loeschen"):
		wear("schwarz")
		await fixture("glut_loeschen")
		var q: Array = [await grab(around(v(3, 4), 4, 2.6, Vector2(0, -0.4)))]
		act(["t", [3, 3]])
		for f: int in [0, 2, 4]:
			if await until_node("Geloescht_3_4", f):
				q.append(await grab(around(v(3, 4), 4, 2.6, Vector2(0, -0.4))))
				if f == 2:
					await snap("glut_7_loeschen_mitten", field())
		await settle()
		q.append(await grab(around(v(3, 4), 4, 2.6, Vector2(0, -0.4))))
		sheet("glut_loeschen_nah_ablauf", q)
		await snap("glut_8_verkohlt", field())
		await play([["m", 1], ["m", 1]])
		await snap("glut_9_inky_auf_verkohltem_boden", field())

	if all or args.has("riss"):
		wear("schwarz")
		await fixture("riss_rollen")
		await snap("riss_1_heil", field())
		var r: Array = [await grab(around(v(5, 2), 5, 2.4))]
		await play([["m", 1]])
		act(["m", 1])
		if await until_node("Rubble"):
			await wait(0.08)
			r.append(await grab(around(v(5, 2), 5, 2.4)))
			await snap("riss_2_bricht", field())
		await settle()
		r.append(await grab(around(v(5, 2), 5, 2.4)))
		await snap("riss_3_zerschlagen", field())
		sheet("riss_nah_heil_bricht_zerschlagen", r)
		await fixture("riss_fallen")
		await snap("riss_4_fallend_vorher", field())
		await play([["m", 1], ["m", 1]])
		await snap("riss_5_fallend_nachher", field())

	if all or args.has("tod"):
		for id: String in ["schwarz", "regen"]:
			wear(id)
			await fixture("glut_tod")
			var d: Array = [await grab(around(v(2, 2), 4, 3))]
			act(["m", 1])
			for t: float in [0.06, 0.06, 0.06, 0.08, 0.1]:
				await wait(t)
				d.append(await grab(around(v(2, 2), 4, 3)))
			await settle()
			sheet("tod_welt2_zerplatzt_%s" % id, d)
		wear("schwarz")

	if all or args.has("neustart"):
		wear("schwarz")
		await fixture("wut_fall")
		await play([["m", 1], ["m", 1], ["t", [6, 4]]])
		s.restart_level()
		await wait(0.12)
		await snap("neustart_1_brand_frueh", Rect2i(), true)
		await wait(0.16)
		await snap("neustart_2_brand_spaet", Rect2i(), true)
		await wait(0.5)
		await snap("neustart_3_danach", Rect2i(), true)

	if all or args.has("fleck"):
		for id: String in ["schwarz", "regen"]:
			wear(id)
			await fixture("wut_fall")
			await play([["m", 1], ["m", 1]])
			await snap("fleck_1_nach_dem_fall_%s" % id, field())
			await play([["t", [6, 4]]])
			await snap("fleck_2_spritzfleck_wand_%s" % id, field())
			await snap("fleck_2_spritzfleck_wand_%s_nah" % id, around(v(5, 4), 5, 3, Vector2(0, -0.5)))
		wear("schwarz")

	if all or args.has("welt"):
		wear("schwarz")
		cls.theme_override_world = 0
		cls.next_level_path = "res://levels/w02_03.level"
		gs.notes = {}
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.2)
		s = current_scene
		s.hud.hide_notes()
		await wait(0.4)
		await snap("welt2_hintergrund_und_waende", Rect2i(), true)
		await snap("welt2_waende_nah", field())

	if all or args.has("look"):
		wear("schwarz")
		await fixture("rueckfall")
		await snap("look1_rueckfall_in_welt2", Rect2i(), true)
		await fixture("wut_fall")
		await snap("look1_vergleich_derselbe_typ_raum_welt2", Rect2i(), true)

	if all or args.has("karte"):
		for i in 13:
			gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false}
		for i in 3:
			gs.progress["w02_%02d" % (i + 1)] = {"done": true, "thrifty": false, "drop": false}
		var map: GDScript = load("res://scripts/ui/world_map.gd")
		map.set("open_overview", true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.0)
		await snap("weltkarte", Rect2i(), true)
		map.set("open_overview", false)
		var pos_before = gs.map_pos
		gs.map_pos = {"world": 2}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.0)
		await snap("levelkarte_welt2", Rect2i(), true)
		gs.map_pos = pos_before
		gs.progress = {}

	if all or args.has("karten"):
		wear("schwarz")
		# Die Karten zeigen die Lehrräume selbst (w02_06_01, w02_06_02, w02_02_02).
		# Glut: lodernd, mit der Warnung an der Nachbarzelle
		await real("w02_06_01")
		await play([["m", 1]])
		await wait(0.2)
		await card("glut", Vector2(5.6, 4.6), 6.0)
		# Löschen: das Echo landet auf der Glut, es zischt
		await real("w02_06_02")
		act(["t", [3, 2]])
		if await until_node("Geloescht_3_3", 1):
			await card("glut_loeschen", Vector2(3.0, 2.9), 5.0)
		await settle()
		# Rissige Wand (Lauf T7, neuer Raum w02_02_02: der Brocken fällt aus dem
		# Schacht, bricht die Wand in (5,4), fällt durch die Lücke und liegt auf der
		# Tür): das Bild zeigt den Brocken nach dem Fall in der Lücke darunter.
		await real("w02_02_02")
		await play([["t", [2, 1]], ["m", 1], ["m", 1], ["m", 1]])
		await wait(0.3)
		await card("risswand", Vector2(4.5, 5.5), 6.0)
	if all or args.has("echt"):
		# Die echten Räume von Welt 2 (redo/rooms 0279571)
		wear("schwarz")
		await real("w02_06_01")
		await snap("echt_w02_06_01_glut_ruhig", field())
		await play([["m", 1]])
		await snap("echt_w02_06_01_glut_lodert", field())
		await play([["m", 1]])
		await snap("echt_w02_06_01_glut_hat_gefressen", field())
		await real("w02_06_02")
		await snap("echt_w02_06_02_vorher", field())
		act(["t", [3, 2]])
		if await until_node("Geloescht_3_3", 2):
			await snap("echt_w02_06_02_loeschen_mitten", field())
		await settle()
		await snap("echt_w02_06_02_verkohlt", field())
		await play([["m", 1], ["m", 1], ["m", 1]])
		await snap("echt_w02_06_02_ueber_die_verkohlte_zelle", field())
		await real("w02_12_05")
		await snap("echt_w02_12_05_zorn", Rect2i(), true)
		await play([["m", 1]])
		await snap("echt_w02_12_05_nach_einem_zug", field())
		await real("w02_02_02")
		await snap("echt_w02_02_02_vorher", field())
		act(["m", 1])
		if await until_node("Rubble"):
			await wait(0.08)
			await snap("echt_w02_02_02_bricht", field())
		await settle()
		await snap("echt_w02_02_02_nachher", field())
		# Brocken zerschlägt die Wand im Fall: Lösung aus tools/dev/solutions.json
		await real("w02_02_03")
		await snap("echt_w02_02_03_vorher", field())
		await play_to_crack([["t", [4, 1]], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1],
			["m", 1], ["t", [7, 6]], ["m", -1], ["m", -1]], "echt_w02_02_03")
		await real("w02_10_02")
		await snap("echt_w02_10_02_vorher", field())
		await play_to_crack([["m", -1], ["t", [3, 1]], ["t", [5, 1]], ["m", 1], ["m", 1],
			["s", [5, 2]], ["t", [3, 1]], ["m", 1], ["m", -1], ["m", 1], ["m", 1], ["m", 1]],
			"echt_w02_10_02")
		await real("w02_13_01")
		await snap("echt_w02_13_01_alte_seite_look1", Rect2i(), true)

	gs.settings["skin"] = "schwarz"
	cls.theme_override_world = 0
	quit(0)
