extends SceneTree

## Bilder zu Lauf F, Punkte 2.1, 2.2, 2.4, 2.7 (nur mit Fenster):
##   godot --path game --script res://../tools/dev/lauf_f_shot_a.gd [-- doc] [licht|strich|wind|ruhig]
## Lichtkegel in echten Lampenräumen der Welt 4; Strich nach oben mit dem
## neuen Ansatz (echter Raum w04_02_01: Vorschau, Aufziehen, Echo, Inky auf
## der Leiter) und der gespiegelte Ansatz nach unten; Wind Stärke 1 und 2
## (echte Räume, derselbe Raum mit Stärke 2, Testraum), Wind mit Karte;
## "Bewegung reduzieren" (keine Wellen, Fächer und Wirbel stehen).
## Ergebnis: build/lf_a/<name>.png; mit `-- doc` verkleinert nach
## docs/screenshots/lauf_f/<name>.png.

const OUT := "res://../build/lf_a/"
const DOC := "res://../docs/screenshots/lauf_f/"

const WIND := "##########\n#........#\n#........#\n#........#\n#S......E#\n##########"
const DOWN := "#########
#.......#
#S..n..E#
##.....##
#.......#
#########"

var gs: Node
var cls: GDScript
var doc_too := false
var s: Node

func _init() -> void:
	_run()

## `crop`: Ausschnitt in Fensterpixeln (leer = ganzes Bild).
func snap(name: String, doc := false, crop := Rect2i(), half := true, up := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	if up > 1:
		img.resize(img.get_width() * up, img.get_height() * up, Image.INTERPOLATE_LANCZOS)
	img.save_png(OUT + name + ".png")
	if doc_too and doc:
		if half:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

func wait(t: float) -> void:
	await create_timer(t).timeout

func room(name: String, text: String, world: int, ink := 3, extra := "", notes := false) -> void:
	var path := OUT + "raum_" + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	await room_file(path, world, notes)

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

## Ein echter Raum mit anderer Windstärke (Kopie in build/).
func room_wind(file: String, wind: int, world: int) -> void:
	var text := FileAccess.get_file_as_string("res://levels/rooms/%s.txt" % file)
	var lines := text.split("\n")
	for i in lines.size():
		if lines[i].begins_with("# wind:"):
			lines[i] = "# wind: %d" % wind
	var path := OUT + "raum_%s_wind%d.txt" % [file, wind]
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	await room_file(path, world)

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

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

## Aktionen wie in solutions.json: ["m", dx], ["c", dy], ["t", [x, y]], ["s", [x, y]].
func play(actions: Array) -> void:
	for a: Array in actions:
		match a[0]:
			"m":
				s.act_walk([["m", int(a[1])]])
			"c":
				s.act_walk([["c", int(a[1])]])
			"t":
				s.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
			"s":
				s.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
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

## Wellen zählen über `t` Sekunden: höchste Zahl zugleich, wie viele neu.
func count_waves(label: String, t: float) -> void:
	var wl: Node = s.current_room().wind_layer
	var top := 0
	var born := 0
	var last: int = wl.wave_count()
	var bad := 0
	var view: Vector2 = s.get_viewport_rect().size
	var head: float = load("res://scripts/puzzle/level_hud.gd").card_top(view)
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		var n: int = wl.wave_count()
		top = maxi(top, n)
		if n > last:
			born += n - last
		last = n
		for p: Vector2 in wl.wave_screen_points():
			if p.y < head:
				bad += 1
	print("WIND %s: Stärke %d, höchstens %d zugleich, %d neu in %.1f s (%.2f/s), Weg %.1f Zellen, %d Bild-Wellen in der Kopfzeile"
		% [label, wl.strength, top, born, t, float(born) / t, wl.travel(), bad])

## Zeichnet den Ansatz nach unten (keine Regel kennt den Strich nach unten;
## nur das Bild zeigen).
class DownAnsatz:
	extends Node2D
	var grid: PuzzleGrid
	var owner_cell: Vector2i
	func _draw() -> void:
		load("res://scripts/puzzle/paper_art.gd").draw_ansatz(self, grid, owner_cell,
			[owner_cell + Vector2i(0, 1)], 1.0)

func _run() -> void:
	await process_frame
	doc_too = OS.get_cmdline_user_args().has("doc")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/lf-a-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(540, 1200)
	var which: PackedStringArray = OS.get_cmdline_user_args()
	var all := not (which.has("licht") or which.has("strich") or which.has("wind") or which.has("ruhig"))

	if all or which.has("licht"):
		# echte Lampenräume der Welt 4
		await room_file("res://levels/rooms/w04_05_02.txt", 4)
		await snap("licht_w04_05_02", true)
		await snap("licht_w04_05_02_nah", true, around(v(5, 3), 6, 6), false)
		# ein Echo im Kegel: das Licht reicht bis zum Echo
		await play([["m", 1], ["t", [5, 7]], ["m", 1], ["m", 1], ["s", [5, 9]], ["m", 1], ["m", 1], ["t", [5, 5]]])
		await snap("licht_w04_05_02_echo", true, around(v(5, 3), 6, 6), false)
		await room_file("res://levels/rooms/w04_12_03.txt", 4)
		await snap("licht_w04_12_03", true)
		await snap("licht_w04_12_03_nah", true, around(v(3, 3), 6, 5), false)
		await room_file("res://levels/rooms/w04_05_01.txt", 4)
		await snap("licht_w04_05_01", true)

	if all or which.has("strich"):
		# echter Raum: Nach oben 1
		await room_file("res://levels/rooms/w04_02_01.txt", 4)
		await play([["m", 1], ["m", 1]])
		await aim(v(4, 4))
		await snap("hoch_vorschau", true, around(v(4, 4), 5, 6), false)
		await snap("hoch_vorschau_nah", true, around(v(4, 5), 3, 3), false, 2)
		await touch(s.cell_screen(v(4, 4)), false)
		for i in 900:
			await process_frame
			var sl = s.current_room().stroke_layer
			if sl.progress(v(4, 6)) > 0.15:
				break
		await snap("hoch_aufziehen", true, around(v(4, 5), 3, 3), false, 2)
		await settle()
		await snap("hoch_echo", true, around(v(4, 4), 5, 6), false)
		await snap("hoch_echo_nah", true, around(v(4, 5), 3, 3), false, 2)
		await snap("hoch_raum", true)
		await play([["m", 1], ["c", -1]])
		await snap("hoch_inky", true, around(v(4, 5), 3, 3), false, 2)
		await play([["c", -1], ["c", -1]])
		await snap("hoch_inky_oben", true, around(v(4, 4), 5, 6), false)
		# nach unten: nur der gespiegelte Ansatz (keine Regel kennt ihn)
		await room("ansatz_runter", DOWN, 4, 3)
		await play([["t", [4, 2]]])
		var d := DownAnsatz.new()
		d.grid = s.current_room().grid
		d.owner_cell = v(4, 2)
		d.z_index = 5
		s.current_room().add_child(d)
		await wait(0.2)
		await snap("ansatz_runter", true, around(v(4, 2), 3, 3), false, 2)

	if all or which.has("wind"):
		# Stärke 1, echte Räume
		await room_file("res://levels/rooms/w03_09_01.txt", 3)
		await count_waves("w03_09_01", 6.0)
		await snap("wind1_w03_09_01", true)
		await room_file("res://levels/rooms/w02_04_01.txt", 2)
		await count_waves("w02_04_01", 4.0)
		await snap("wind1_w02_04_01", true)
		# derselbe Raum mit Stärke 2 (Kopie; kein echter Raum hat Stärke 2)
		await room_wind("w03_09_01", -2, 3)
		await count_waves("w03_09_01 Stärke 2", 6.0)
		await snap("wind2_w03_09_01", true)
		await room_wind("w02_04_01", 2, 2)
		await count_waves("w02_04_01 Stärke 2", 4.0)
		await snap("wind2_w02_04_01", true)
		# Testraum, beide Stärken nebeneinander
		await room("wind1_test", WIND, 3, 3, "# wind: 1\n")
		await wait(3.0)
		await snap("wind1_test", true, around(v(4, 3), 10, 6), false)
		await room("wind2_test", WIND, 3, 3, "# wind: 2\n")
		await wait(3.0)
		await snap("wind2_test", true, around(v(4, 3), 10, 6), false)
		# mit Erklärkarte: keine Welle unter Karte oder Kopfzeile
		await room_file("res://levels/rooms/w02_04_01.txt", 2, true)
		await wait(2.5)
		await snap("wind_karte_w02_04_01", true, Rect2i(0, 0, 540, 900), false)

	if all or which.has("ruhig"):
		gs.settings["reduce_motion"] = true
		await room_file("res://levels/rooms/w03_09_01.txt", 3)
		await count_waves("ruhig w03_09_01", 3.0)
		var rv: Node = s.current_room()
		print("RUHIG: Fächer Bild %d, Ausgang Bild %d" % [rv.fan.frame, rv.exit_node.get_child(0).frame])
		await snap("ruhig_w03_09_01", true)
		# zurück: die Wellen kommen wieder, auch ohne neuen Raum
		gs.settings["reduce_motion"] = false
		await count_waves("wieder an w03_09_01", 3.0)
		gs.settings["reduce_motion"] = false
	quit(0)
