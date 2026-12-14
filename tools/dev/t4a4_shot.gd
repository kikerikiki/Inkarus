extends SceneTree

## Bilder zu Lauf T4, Teil A4: die rissige Wand in Welt 2 (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t4a4_shot.gd [-- doc]
## Zeigt w02_02_02 (Lauf T7, neuer Raum): Wand ganz, Mitte des Bruchs (Bild 3 von
## 6) beim 4. Zug (der Brocken fällt aus dem Schacht), danach liegt er auf der Tür.
## Ergebnis: build/t4a4_shot/<name>.png; mit `doc` nach docs/screenshots/t4/welt2/.

const OUT := "res://../build/t4a4_shot/"
const DOC := "res://../docs/screenshots/t4/welt2/"
const FIX3 := "res://../tools/dev/fixtures_t3/"
const NOTES := "res://textures/notes/"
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
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t4a4-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = "schwarz"
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	await process_frame
	await real("w02_02_02")
	await snap("risswand_ganz", field())
	await play([["t", [2, 1]], ["m", 1], ["m", 1]])
	act(["m", 1])
	var mid := false
	for i in 900:
		await process_frame
		for c in layer().get_children():
			if str(c.name).begins_with("Bricht_") and not c.is_queued_for_deletion() and c.frame >= 2:
				mid = true
		if mid:
			break
	await snap("risswand_bricht_mitte", field())
	await settle()
	await snap("risswand_nach_dem_bruch", field())
	cls.theme_override_world = 0
	quit(0)
