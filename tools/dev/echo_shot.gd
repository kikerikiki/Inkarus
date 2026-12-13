extends SceneTree

## Bildfolgen zu Wurf, Echo und Zurückholen (Auftrag Wurf/Echo). Braucht ein
## Fenster. Schreibt JPG-Bildbögen nach docs/screenshots/wurf_echo/:
##   Godot --path game --script res://../tools/dev/echo_shot.gd
## Jedes Teilbild trägt oben links die Zeit seit dem Loslassen der Geste (ms).

const ROOM_DIR := "res://../build/death_rooms/"
const OUT_DIR := "res://../docs/screenshots/wurf_echo/"

var scene: Node
var stamp: Label
var cls: GDScript

func _init() -> void:
	_run()

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

## Zieht von `from` nach `to` und lässt los.
func drag(from: Vector2i, to: Vector2i) -> void:
	var a: Vector2 = scene.cell_screen(from)
	var b: Vector2 = scene.cell_screen(to)
	await touch(a, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * b
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	var up := InputEventScreenTouch.new()
	up.position = root.get_final_transform() * b
	up.pressed = false
	up.index = 0
	Input.parse_input_event(up)

func settle() -> void:
	for i in 2000:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			return

func load_room(name: String, text: String, header: String = "# ink: 2\n", world: int = 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOM_DIR))
	var path := ROOM_DIR + "echo_%s.txt" % name
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n%s%s\n" % [name, header, text])
	f.close()
	cls.next_level_path = path
	cls.theme_override_world = world
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await create_timer(0.5).timeout

## Bildausschnitt (Bildschirmpixel) um die Zellen `a` bis `b`, mit Rand.
func crop_of(a: Vector2i, b: Vector2i) -> Rect2i:
	var xf := root.get_final_transform()
	var half := Vector2(PuzzleGrid_cell() * scene.zoom * 0.5, PuzzleGrid_cell() * scene.zoom * 0.5)
	var p0: Vector2 = xf * (Vector2(scene.cell_screen(a)) - half)
	var p1: Vector2 = xf * (Vector2(scene.cell_screen(b)) + half)
	return Rect2i(Vector2i(p0), Vector2i(p1 - p0))

func PuzzleGrid_cell() -> float:
	return 72.0

func grab(crop: Rect2i, text: String) -> Image:
	stamp.text = text
	stamp.position = Vector2(crop.position) / root.get_final_transform().get_scale() + Vector2(6, 2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img.get_region(crop)

## Nimmt ab jetzt alle `step` ms ein Teilbild auf, `count` Stück.
func film(crop: Rect2i, count: int, step: int, t0: int = -1, prefix: String = "") -> Array:
	var out: Array = []
	if t0 < 0:
		t0 = Time.get_ticks_msec()
	for i in count:
		while Time.get_ticks_msec() - t0 < i * step:
			await process_frame
		out.append(await grab(crop, "%s%d ms" % [prefix, Time.get_ticks_msec() - t0]))
	return out

func sheet(label: String, shots: Array, cols: int) -> void:
	if shots.is_empty():
		return
	var w: int = shots[0].get_width()
	var h: int = shots[0].get_height()
	var rows := int(ceil(float(shots.size()) / float(cols)))
	var gap := 4
	var img := Image.create(cols * (w + gap) + gap, rows * (h + gap) + gap, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.2, 0.22))
	for i in shots.size():
		var s: Image = shots[i]
		s.convert(Image.FORMAT_RGB8)
		img.blit_rect(s, Rect2i(0, 0, w, h), Vector2i(gap + (i % cols) * (w + gap), gap + (i / cols) * (h + gap)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	img.save_jpg(OUT_DIR + label + ".jpg", 0.9)
	print("  %s.jpg  %d Teilbilder  %dx%d" % [label, shots.size(), img.get_width(), img.get_height()])

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/echo-shot.save"
	gs.progress = {}
	for i in 40:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.settings["skin"] = "schwarz"
	create_timer(240).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(720, 1280)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	stamp = Label.new()
	stamp.add_theme_font_size_override("font_size", 20)
	stamp.add_theme_color_override("font_color", Color(0.75, 0.1, 0.1))
	stamp.add_theme_color_override("font_outline_color", Color.WHITE)
	stamp.add_theme_constant_override("outline_size", 5)
	layer.add_child(stamp)
	print("== Bildfolgen Wurf/Echo ==")

	# 1) Wurf nach rechts, 3 Zellen
	await load_room("rechts", "#######\n#.....#\n#S....E\n#######")
	var crop := crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(1, 2), Vector2i(4, 2))
	sheet("wurf_rechts", await film(crop, 24, 50), 4)
	await settle()

	# 2) Stehendes Echo: zweimal im Abstand von 1 s, dazu Inky auf dem Echo
	var still: Array = []
	still.append(await grab(crop, "steht"))
	await create_timer(1.0).timeout
	still.append(await grab(crop, "steht, 1 s später"))
	await tap(Vector2i(4, 1))
	await settle()
	await create_timer(0.3).timeout
	still.append(await grab(crop, "Inky auf dem Echo"))
	sheet("echo_steht", still, 3)
	await tap(Vector2i(1, 2))
	await settle()

	# 3) Zurückholen von rechts
	await drag(Vector2i(4, 2), Vector2i(1, 2))
	sheet("saugen", await film(crop, 20, 50), 4)
	await settle()

	# 4) Wurf nach links
	await load_room("links", "#######\n#.....#\nE....S#\n#######")
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(5, 2), Vector2i(2, 2))
	sheet("wurf_links", await film(crop, 24, 50), 4)
	await settle()
	await drag(Vector2i(2, 2), Vector2i(5, 2))
	sheet("saugen_links", await film(crop, 20, 50), 4)
	await settle()

	# 4b) Eiliger Wurf: Schon beim Loslassen ist der nächste Schritt getippt.
	# Inky läuft nach rund 170 ms los, das Geschoss löst sich in dem Moment.
	await load_room("eilig", "#######\n#.....#\n#.S...E\n#######")
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(2, 2), Vector2i(5, 2))
	var t_hurry := Time.get_ticks_msec()
	await process_frame
	await tap(Vector2i(1, 2))
	sheet("wurf_eilig", await film(crop, 16, 40, t_hurry), 4)
	await settle()

	# 5) Verlorenes Echo: Wurf auf den Radiergummi
	await load_room("verloren", "#######\n#.....#\n#S..x.E\n#######")
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(1, 2), Vector2i(4, 2))
	sheet("echo_verloren", await film(crop, 20, 50), 4)
	await settle()

	# 6) Wurf mit Fall: Das Geschoss fällt weiter, das Echo entsteht unten
	await load_room("fall", "#######\n#S....#\n###...E\n###.###\n#######")
	crop = crop_of(Vector2i(1, 1), Vector2i(4, 3))
	await drag(Vector2i(1, 1), Vector2i(3, 1))
	sheet("wurf_fall", await film(crop, 20, 50), 5)
	await settle()

	# 7) Nasses Echo in Welt 3: entsteht, steht nass mit Tropfen, trocknet
	await load_room("nass", "#######\n#.....#\n#S....E\n#######", "# ink: 2\n# wet: on\n", 3)
	scene.hud.hide_notes()
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(1, 2), Vector2i(4, 2))
	var wet: Array = await film(crop, 12, 80)
	await settle()
	wet.append(await grab(crop, "nass, 2 Aktionen"))
	await create_timer(1.0).timeout
	wet.append(await grab(crop, "nass, 1 s später"))
	await tap(Vector2i(2, 2))
	await settle()
	wet.append(await grab(crop, "nass, 1 Aktion"))
	await tap(Vector2i(1, 2))
	var t0 := Time.get_ticks_msec()
	wet.append_array(await film(crop, 8, 50, t0, "trocknet "))
	await settle()
	wet.append(await grab(crop, "trocken"))
	sheet("nass_welt3", wet, 4)

	# 8) Lampe trocknet ein dauernasses Echo (wet: forever)
	await load_room("lampe", "#######\n#..l..#\n#.....#\n#S....E\n#######", "# ink: 2\n# wet: forever\n", 3)
	scene.hud.hide_notes()
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 3))
	await drag(Vector2i(1, 3), Vector2i(2, 3))
	await settle()
	var lamp: Array = []
	lamp.append(await grab(crop, "dauernass"))
	await create_timer(0.8).timeout
	lamp.append(await grab(crop, "dauernass, später"))
	# nasses Echo unter die Lampe schieben
	await tap(Vector2i(2, 3))
	t0 = Time.get_ticks_msec()
	lamp.append_array(await film(crop, 10, 60, t0, "Lampe "))
	await settle()
	lamp.append(await grab(crop, "trocken"))
	sheet("nass_lampe", lamp, 4)

	# 9) Farbiger Skin: nasse Bilder in Skin-Farbe, trockenes Echo grau
	for skin: String in ["regen", "bleistift"]:
		gs.settings["skin"] = skin
		await load_room("skin", "#######\n#.....#\n#S....E\n#######")
		crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
		await drag(Vector2i(1, 2), Vector2i(4, 2))
		var col: Array = await film(crop, 16, 75)
		await settle()
		col.append(await grab(crop, "trocken"))
		await drag(Vector2i(4, 2), Vector2i(1, 2))
		col.append_array(await film(crop, 11, 80, -1, "zurück "))
		await settle()
		sheet("skin_%s" % skin, col, 4)
	# nasses Echo im farbigen Skin
	await load_room("skin_nass", "#######\n#.....#\n#S....E\n#######", "# ink: 2\n# wet: on\n", 3)
	scene.hud.hide_notes()
	crop = crop_of(Vector2i(1, 1), Vector2i(5, 2))
	await drag(Vector2i(1, 2), Vector2i(4, 2))
	await settle()
	var cw: Array = []
	cw.append(await grab(crop, "nass, 2 Aktionen"))
	await tap(Vector2i(2, 2))
	await settle()
	cw.append(await grab(crop, "nass, 1 Aktion"))
	await tap(Vector2i(1, 2))
	await settle()
	cw.append(await grab(crop, "trocken"))
	sheet("skin_nachtblau_nass", cw, 3)
	gs.settings["skin"] = "schwarz"
	cls.theme_override_world = 0
	quit(0)
