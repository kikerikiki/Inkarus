extends SceneTree

## Bilder zu Lauf T4, Teil B3: Welt 3 „Origami“ (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t4b_shot.gd [-- doc] [frosch|tauchen|leer|knitter|entfalten|kraniche|streifen|bonus|tipp|karten]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t4/ und echte Räume.
## Ergebnis: build/t4b_shot/<name>.png; mit `doc` nach docs/screenshots/t4/welt3/.
## Abschnitt `karten` schreibt textures/notes/frosch_muede.png und ausgang_luft.png.

const OUT := "res://../build/t4b_shot/"
const DOC := "res://../docs/screenshots/t4/welt3/"
const FIX := "res://../tools/dev/fixtures_t4/"
const ROOMS := "res://levels/rooms/"
const NOTES := "res://textures/notes/"

var gs: Node
var cls: GDScript
var s: Node
var doc_too := false

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func grab(crop := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	return img

func snap(name: String, crop := Rect2i()) -> void:
	var img: Image = await grab(crop)
	img.save_png(OUT + name + ".png")
	if doc_too:
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

func open_path(path: String, world := 3) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.4)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func around(cell: Vector2i, w: float, h: float, shift := Vector2.ZERO) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = PuzzleGrid.CELL_SIZE * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * s.cell_screen(cell) + shift * px
	return Rect2i(Rect2(c - Vector2(w, h) * px * 0.5, Vector2(w, h) * px)).intersection(Rect2i(Vector2i.ZERO, root.size))

func card(id: String, cell: Vector2i, w: float, shift := Vector2.ZERO) -> void:
	var img: Image = await grab(around(cell, w, w * 300.0 / 480.0, shift))
	img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
	img.save_png(NOTES + id + ".png")
	img.save_png(OUT + "karte_" + id + ".png")
	if doc_too:
		img.save_png(DOC + "karte_" + id + ".png")
	print("Karte: ", id)

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	var all := true
	for a in args:
		if a != "doc":
			all = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t4b-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var RV: GDScript = load("res://scripts/puzzle/room_view.gd")

	if all or args.has("frosch"):
		for m in [0, 1, 2]:
			await open_path(FIX + ("frosch_zwei" if m == 1 else "frosch_stimmung_%d" % m) + ".txt")
			await wait(0.8)
			await snap("frosch_stimmung_%d" % m, around(v(3, 4), 5, 4))
		await open_path(FIX + "frosch_stimmung_2.txt")
		var f = s.current_room().frog_at(v(3, 4))
		f.blink()
		await wait(0.25)
		await snap("frosch_stimmung_2_blinzelt", around(v(3, 4), 5, 4))

	if all or args.has("tauchen"):
		await open_path(FIX + "frosch_zwei.txt")
		await snap("frosch_zahl_ueber_dem_frosch", around(v(3, 4), 6, 5))
		var f = s.current_room().frog_at(v(3, 4))
		f.spring(0)
		f.dive()
		await wait(0.12)
		await snap("tauchen_1_anlauf", around(v(3, 4), 5, 4))
		await wait(0.2)
		await snap("tauchen_2_mitte", around(v(3, 4), 5, 4))
		await wait(0.25)
		await snap("tauchen_3_ringe", around(v(3, 4), 5, 4))
		await wait(1.2)
		await snap("tauchen_4_wasser", around(v(3, 4), 5, 4))

	if all or args.has("leer"):
		await open_path(FIX + "frosch_zwei.txt")
		await snap("leere_stelle", around(v(7, 4), 5, 4))

	if all or args.has("knitter"):
		await open_path(FIX + "frosch_zwei.txt")
		for n in [1, 6, 12]:
			s.crumple.set_count(n)
			await wait(0.4)
			await snap("knitter_%02d_versuche" % n)
		s.crumple.set_count(0)

	if all or args.has("entfalten"):
		await open_path(FIX + "frosch_zwei.txt")
		var w = s.wipe
		var tw := create_tween()
		w.cover(tw)
		await wait(0.15)
		await snap("entfalten_1_zu")
		await wait(0.2)
		await snap("entfalten_2_flach")
		w.reveal()
		await wait(0.25)
		await snap("entfalten_3_auf")
		await wait(0.5)

	if all or args.has("kraniche"):
		var CL: GDScript = load("res://scripts/ui/crane_line.gd")
		var map: GDScript = load("res://scripts/ui/world_map.gd")
		gs.map_pos = {"world": 3}
		for n in [10, 41]:
			CL.places_override = 41
			CL.done_override = n
			# Levels der Reihe nach geschafft, damit die Karte offen ist
			gs.progress = {}
			var sum := 0
			for id: String in (load("res://scripts/puzzle/level_catalog.gd") as GDScript).path_ids(3):
				if sum + CL.rooms_of(id) > n:
					gs.save_run(id, 1, true, false)
					break
				gs.complete_level(id, true, false)
				sum += CL.rooms_of(id)
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.2)
			if current_scene.canvas.crane_line != null:
				current_scene.canvas.crane_line.refresh()
			await snap("kraniche_%02d_geschafft" % n)
		CL.places_override = 0
		CL.done_override = -1
		gs.map_pos = {}
		map.set("open_overview", false)

	if all or args.has("streifen"):
		for n in [7, 10]:
			RV.tape_level_override = n
			await open_path(ROOMS + "w03_06_01.txt")
			await snap("streifen_stufe_%d_level_%d" % [0 if n == 7 else 1, n], around(v(3, 2), 8, 6))
		RV.tape_level_override = 0

	if all or args.has("bonus"):
		await open_path(ROOMS + "w03_13_01.txt")
		await snap("bonus_optik_welt2_01")
		await open_path(ROOMS + "w03_13_03.txt")
		await snap("bonus_optik_welt2_03")

	if all or args.has("tipp"):
		gs.notes = {}
		cls.theme_override_world = 3
		cls.next_level_path = ROOMS + "w03_13_01.txt"
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.4)
		s = current_scene
		s.hud.hide_notes()
		await wait(0.6)
		await snap("tipp_ausgang_ohne_boden")

	if all or args.has("karten"):
		await open_path(FIX + "frosch_zwei.txt")
		var f = s.current_room().frog_at(v(3, 4))
		f.spring(1)
		await wait(1.2)
		await card("frosch_muede", v(3, 4), 4.6, Vector2(0, -0.4))
		await open_path(ROOMS + "w03_13_01.txt")
		await card("ausgang_luft", s.data.exit_cell, 4.6, Vector2(0, 0.3))
		# Die Karte, wie sie im Raum steht
		await open_path(FIX + "frosch_zwei.txt")
		s.hud.show_notes(PackedStringArray(["frosch_muede"]))
		await wait(0.8)
		await snap("karte_frosch_muede_im_raum")

	cls.theme_override_world = 0
	quit(0)
